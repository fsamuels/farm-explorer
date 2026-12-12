extends CanvasLayer
## Capture mode (D-217): mark what you want built or fixed while walking the
## farm, then paste it into an AI session. X turns it on and off. While it is
## on, a panel on the right shows the item being marked, and these keys work
## (they do their usual job again once it is off):
##
##   Q          drop a point where you stand (a Point item finishes at once)
##   Z          undo the last point
##   Enter      finish the item and type its note
##   Backspace  delete the item being marked, or else the last finished one
##   1 2 3      the next item is a point, a path or an area (an item in
##              progress is finished first, or becomes that kind if too short)
##   4          an object note: whatever is under the crosshair
##   5          auto-drop a path point every 5, 10, 25 or 50 ft, or off
##   6          save and copy now
##   7          open the captures folder
##
## Every finished item asks for a note in a text box (the game pauses while it
## is open, so typing never moves you or presses game keys) and takes a
## screenshot. Leaving capture mode (or 6) saves capture.json, capture.md and
## the screenshots in user://captures/<date-time>/ and copies capture.md to the
## clipboard. Walking, driving and looking work as usual throughout.
## capture_math.gd does the measuring and writes the files' text.

const CaptureMath := preload("res://scripts/capture_math.gd")
const CompassStrip := preload("res://scripts/compass_strip.gd")
const MapMath := preload("res://scripts/map_math.gd")
const MapCanvas := preload("res://scripts/map_canvas.gd")
const HudStyle := preload("res://scripts/hud_style.gd")

const ROOT_DIR := "user://captures"
## Auto-drop spacings key 5 steps through, in feet (0 is off).
const AUTO_STEPS := [0.0, 5.0, 10.0, 25.0, 50.0]
## How far the crosshair reaches for an object note, m (about 500 ft).
const OBJECT_REACH := 150.0
const ACCENT := Color(1.0, 0.55, 0.2)
const KEY_COLOR := Color(1.0, 0.86, 0.55)
const MUTED := Color(0.8, 0.82, 0.86)
const DONE_COLOR := Color(0.35, 0.85, 1.0)
const PANEL_WIDTH := 560.0
const FONT_SIZE := 20
const PANEL_MARGIN := 16.0
## Below the clock and the toasts (which settle at 56 px).
const PANEL_TOP := 140.0

@export var player_path: NodePath = ^"../Player"

## True while capture mode is on.
var active := false
## The kind of item Q starts: an index into CaptureMath.TYPES (0..2).
var kind_index := 1
## Finished items, oldest first (see capture_math.gd for their shape).
var items: Array = []
## The item being marked, or {} when none is.
var current := {}
## Auto-drop spacing in feet, 0 when off.
var auto_every_ft := 0.0
## Whether there are items not yet saved.
var dirty := false
## The folder of the last save (an OS path), or "".
var last_folder := ""
## Whether screenshots are taken (off headless, where there is nothing drawn).
var screenshots := DisplayServer.get_name() != "headless"

var _player: Node3D
var _panel: PanelContainer
var _title: Label
var _current_label: Label
var _done_label: Label
var _hints: Label
var _note_layer: Control
var _note_title: Label
var _note_edit: LineEdit
## The item whose note is being typed, or {} when the box is closed.
var _note_item := {}
var _mouse_before_note := Input.MOUSE_MODE_CAPTURED
var _leave_after_note := false
var _markers: Node3D
var _markers_dirty := false
var _place_data := {}

func _ready() -> void:
	layer = 9
	# The note box runs while the game is paused for typing.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("capture_mode")
	_player = get_node_or_null(player_path) as Node3D
	_build_panel()
	_build_note_box()
	_panel.visible = false

# --- turning it on and off -----------------------------------------------------------

func set_active(on: bool) -> void:
	if on == active:
		return
	if on:
		active = true
		_panel.visible = true
		_toast("Capture mode: Q drops a point, Enter finishes, X leaves and saves")
		_refresh()
		return
	# Leaving: an item in progress is finished first (its note box comes up,
	# and leaving carries on once it closes); one too short to finish is dropped.
	if not current.is_empty():
		if CaptureMath.is_complete(current):
			_leave_after_note = true
			finish_current()
			return
		_toast("Unfinished %s dropped" % CaptureMath.TYPE_TITLES[current.type].to_lower())
		current = {}
	active = false
	_panel.visible = false
	if dirty:
		export_capture()
	elif items.is_empty():
		_toast("Capture mode off: nothing marked")
	items.clear()
	_markers_dirty = true

func is_typing() -> bool:
	return not _note_item.is_empty()

# --- marking ------------------------------------------------------------------------

## Drop a point at (x, z) facing `bearing` into the item being marked,
## starting one of the selected kind if none is. A Point item finishes at once.
func drop_point_at(x: float, z: float, bearing: float) -> void:
	if current.is_empty():
		current = {"type": CaptureMath.TYPES[kind_index], "note": "", "points": []}
	current.points.append(CaptureMath.make_point(x, z, bearing))
	_markers_dirty = true
	if current.type == "point":
		finish_current()
	_refresh()

func drop_point() -> void:
	var here := _here()
	drop_point_at(here.x, here.y, _bearing())

func undo_point() -> void:
	if current.is_empty() or current.points.is_empty():
		_toast("No point to undo")
		return
	current.points.pop_back()
	if current.points.is_empty():
		current = {}
	_markers_dirty = true
	_refresh()

## Finish the item being marked: it gets its landmark text, a screenshot and
## then a note. `ask_note` false skips the box (tests, and leaving in a hurry).
## Returns whether it was finished.
func finish_current(ask_note := true) -> bool:
	if current.is_empty():
		_toast("Nothing to finish: Q drops a point")
		return false
	if not CaptureMath.is_complete(current):
		_toast("A %s needs at least %d points" % [current.type, CaptureMath.MIN_POINTS[current.type]])
		return false
	var item := current
	current = {}
	_add_item(item, ask_note)
	return true

## Note whatever is under the crosshair. Returns whether something was there.
func note_object(ask_note := true) -> bool:
	if _player == null or not _player.has_method("crosshair_hit"):
		return false
	var hit: Dictionary = _player.crosshair_hit(OBJECT_REACH)
	if hit.is_empty():
		_toast("Nothing under the crosshair within %d ft" % roundi(CaptureMath.feet(OBJECT_REACH)))
		return false
	var cam := get_viewport().get_camera_3d()
	var from: Vector3 = cam.global_position if cam else _player.global_position
	add_object_note(hit, from, ask_note)
	return true

## Add an object note for a ray `hit` cast from `from` (the camera).
func add_object_note(hit: Dictionary, from: Vector3, ask_note := true) -> Dictionary:
	var here := _here()
	var item := {
		"type": "object",
		"note": "",
		"points": [CaptureMath.make_point(here.x, here.y, _bearing())],
		"object": CaptureMath.object_from_hit(hit, get_tree().current_scene, from),
	}
	_add_item(item, ask_note)
	return item

func _add_item(item: Dictionary, ask_note: bool) -> void:
	_ensure_place_data()
	item["landmark"] = CaptureMath.item_landmark(item, _place_data.get("buildings", []), _place_data.get("places", []))
	item["screenshot"] = ""
	items.append(item)
	dirty = true
	_markers_dirty = true
	_refresh()
	if ask_note:
		_ask_note(item)

## Delete the item being marked, or else the last finished one.
func delete_item() -> void:
	if not current.is_empty():
		_toast("Deleted the %s being marked" % CaptureMath.TYPE_TITLES[current.type].to_lower())
		current = {}
	elif not items.is_empty():
		var gone: Dictionary = items.pop_back()
		_toast("Deleted %s #%d" % [CaptureMath.TYPE_TITLES[gone.type].to_lower(), items.size() + 1])
		dirty = true
	else:
		_toast("Nothing to delete")
	_markers_dirty = true
	_refresh()

## Make `i` (0 point, 1 path, 2 area) the next kind. An item in progress is
## finished if it can be, else it becomes that kind, keeping its points.
func select_kind(i: int) -> void:
	kind_index = i
	var kind: String = CaptureMath.TYPES[i]
	if not current.is_empty():
		if current.type != kind and CaptureMath.is_complete(current):
			finish_current()
		else:
			current.type = kind
			if CaptureMath.is_complete(current) and kind == "point":
				current.points = [current.points[current.points.size() - 1]]
				finish_current()
	_markers_dirty = true
	_refresh()

func cycle_auto_drop() -> void:
	var i := AUTO_STEPS.find(auto_every_ft)
	auto_every_ft = AUTO_STEPS[(i + 1) % AUTO_STEPS.size()]
	_toast("Auto-drop off" if auto_every_ft == 0.0 else "Auto-drop a point every %d ft" % roundi(auto_every_ft))
	_refresh()

# --- saving --------------------------------------------------------------------------

## Save every item so far into a new folder under `root`, copy the Markdown to
## the clipboard and say where it went. Returns the folder (an OS path), or ""
## when there is nothing to save.
func export_capture(root := ROOT_DIR) -> String:
	if items.is_empty():
		_toast("Nothing to save yet")
		return ""
	var dt := Time.get_datetime_dict_from_system()
	var dir := root.path_join(CaptureMath.folder_name(dt))
	var n := 2
	while DirAccess.dir_exists_absolute(dir):
		dir = root.path_join("%s_%d" % [CaptureMath.folder_name(dt), n])
		n += 1
	DirAccess.make_dir_recursive_absolute(dir)
	var folder := ProjectSettings.globalize_path(dir)
	for i in items.size():
		var item: Dictionary = items[i]
		var image: Image = item.get("_image")
		if image != null and not image.is_empty():
			item.screenshot = "item-%02d-%s.png" % [i + 1, item.type]
			image.save_png(dir.path_join(item.screenshot))
	var created := CaptureMath.created_text(dt)
	var md := CaptureMath.to_markdown(items, created, folder)
	_write(dir.path_join("capture.md"), md)
	_write(dir.path_join("capture.json"), CaptureMath.to_json(items, created, folder))
	DisplayServer.clipboard_set(md)
	last_folder = folder
	dirty = false
	_toast("Saved %d item%s to %s. The Markdown is on the clipboard; 7 opens the folder." % [items.size(), "" if items.size() == 1 else "s", folder])
	_refresh()
	return folder

func open_folder() -> void:
	var path := last_folder
	if path == "":
		DirAccess.make_dir_recursive_absolute(ROOT_DIR)
		path = ProjectSettings.globalize_path(ROOT_DIR)
	OS.shell_show_in_file_manager(path)

static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()

# --- the note box --------------------------------------------------------------------

func _ask_note(item: Dictionary) -> void:
	_note_item = item
	if screenshots:
		# Without the capture panel in the shot.
		_panel.visible = false
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image != null and not image.is_empty():
			item["_image"] = image
		_panel.visible = active
	if not is_same(_note_item, item):
		return
	_note_title.text = "Note for %s #%d  ·  %s" % [CaptureMath.TYPE_TITLES[item.type].to_lower(), items.find(item) + 1, item.landmark]
	_note_edit.text = item.note
	_note_layer.visible = true
	_mouse_before_note = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_note_edit.grab_focus.call_deferred()

## Close the note box, keeping `text` as the note (null keeps what it had).
func close_note(text: Variant = null) -> void:
	if _note_item.is_empty():
		return
	if text != null:
		_note_item.note = String(text).strip_edges()
	_note_item = {}
	_note_layer.visible = false
	_note_edit.release_focus()
	get_tree().paused = false
	Input.mouse_mode = _mouse_before_note
	_refresh()
	if _leave_after_note:
		_leave_after_note = false
		set_active(false)

func _on_note_submitted(text: String) -> void:
	close_note(text)

# --- input and the frame ------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if is_typing():
		# Keys go to the text box; only Esc is ours (it keeps what is typed).
		if event.is_action_pressed("ui_cancel"):
			close_note(_note_edit.text)
			get_viewport().set_input_as_handled()
		return
	if get_tree().paused:
		return  # the map or a menu is open
	if event.is_action_pressed("toggle_capture"):
		set_active(not active)
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if event.is_action_pressed("capture_undo"):
		undo_point()
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var handled := true
	match key.physical_keycode:
		KEY_Q:
			drop_point()
		KEY_ENTER, KEY_KP_ENTER:
			finish_current()
		KEY_BACKSPACE, KEY_DELETE:
			delete_item()
		KEY_1:
			select_kind(0)
		KEY_2:
			select_kind(1)
		KEY_3:
			select_kind(2)
		KEY_4:
			note_object()
		KEY_5:
			cycle_auto_drop()
		KEY_6:
			if not current.is_empty() and CaptureMath.is_complete(current):
				finish_current(false)
			export_capture()
		KEY_7:
			open_folder()
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if active and not get_tree().paused and not current.is_empty() and current.type in ["path", "area"]:
		var here := _here()
		if CaptureMath.should_auto_drop(current.points, here, auto_every_ft):
			current.points.append(CaptureMath.make_point(here.x, here.y, _bearing()))
			_markers_dirty = true
			_refresh()
	if _markers_dirty:
		_markers_dirty = false
		_rebuild_markers()

## Where the player is, flattened to (x, z).
func _here() -> Vector2:
	return MapMath.flatten(_player.global_position) if _player else Vector2.ZERO

## The compass bearing the view faces, as the compass strip shows it.
func _bearing() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam:
		return CompassStrip.bearing_of(-cam.global_basis.z)
	return MapMath.yaw_to_bearing(_player.global_rotation.y) if _player else 0.0

func _ensure_place_data() -> void:
	if not _place_data.is_empty():
		return
	var data := MapCanvas.collect(get_tree())
	var buildings := []
	for b: Dictionary in data.buildings:
		buildings.append({"name": b.name, "poly": b.poly})
	_place_data = {"buildings": buildings, "places": data.places.map(func(p): return {"name": p.name, "at": p.at})}

## Use these buildings ([{name, poly}]) and places ([{name, at}]) for the
## landmark text instead of the scene's (tests).
func set_place_data(buildings: Array, places: Array) -> void:
	_place_data = {"buildings": buildings, "places": places}

func _toast(text: String) -> void:
	var toast := get_tree().get_first_node_in_group("toast")
	if toast != null:
		toast.show_toast(text, ACCENT)

# --- markers in the world -----------------------------------------------------------

## Orange posts and lines for the item being marked, blue for finished ones,
## and a ball where each object note hit. Gone when capture mode is left.
func _rebuild_markers() -> void:
	if _markers == null:
		_markers = Node3D.new()
		_markers.name = "CaptureMarkers"
		var parent := get_parent()
		if parent == null:
			return
		parent.add_child.call_deferred(_markers)
	for child in _markers.get_children():
		child.queue_free()
	for item: Dictionary in items:
		_draw_item(item, DONE_COLOR)
	if not current.is_empty():
		_draw_item(current, ACCENT)

func _draw_item(item: Dictionary, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var post := CylinderMesh.new()
	post.top_radius = 0.05
	post.bottom_radius = 0.05
	post.height = 1.4
	post.material = mat
	for p: Dictionary in item.points:
		var mi := MeshInstance3D.new()
		mi.mesh = post
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(p.x, p.y + 0.7, p.z)
		_markers.add_child(mi)
	var pts: Array = item.points
	if item.type in ["path", "area"] and pts.size() >= 2:
		var line := ImmediateMesh.new()
		line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
		for p: Dictionary in pts:
			line.surface_add_vertex(Vector3(p.x, p.y + 1.4, p.z))
		if item.type == "area" and pts.size() >= 3:
			line.surface_add_vertex(Vector3(pts[0].x, pts[0].y + 1.4, pts[0].z))
		line.surface_end()
		var mi := MeshInstance3D.new()
		mi.mesh = line
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_markers.add_child(mi)
	if item.type == "object":
		var ball := SphereMesh.new()
		ball.radius = 0.12
		ball.height = 0.24
		ball.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = ball
		var hit: Dictionary = item.object.hit
		mi.position = Vector3(hit.x, hit.y, hit.z)
		_markers.add_child(mi)

# --- the panel ----------------------------------------------------------------------

func _refresh() -> void:
	if _title == null:
		return
	var auto := "off" if auto_every_ft == 0.0 else "every %d ft" % roundi(auto_every_ft)
	_title.text = "CAPTURE MODE  ·  auto-drop %s" % auto
	if current.is_empty():
		_current_label.text = "Next: %s  (Q drops the first point)" % CaptureMath.TYPE_TITLES[CaptureMath.TYPES[kind_index]].to_lower()
	else:
		_current_label.text = "%s #%d  ·  %s" % [CaptureMath.TYPE_TITLES[current.type], items.size() + 1, CaptureMath.summary(current).split(" · ", true, 1)[1]]
	var done := "%d item%s done" % [items.size(), "" if items.size() == 1 else "s"]
	if not items.is_empty():
		done += ", last: " + CaptureMath.summary(items[items.size() - 1])
	if dirty:
		done += "  (not saved yet)"
	_done_label.text = done
	var kinds := []
	for i in 3:
		var title: String = CaptureMath.TYPE_TITLES[CaptureMath.TYPES[i]]
		kinds.append(("[%d %s]" if i == kind_index else "%d %s") % [i + 1, title])
	_hints.text = "Q drop point   Z undo   Enter finish + note   ⌫ delete\n%s   4 object under crosshair\n5 auto-drop   6 save + copy   7 open folder   X leave + save" % "   ".join(kinds)

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudStyle.dialog(ACCENT))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = -PANEL_WIDTH - PANEL_MARGIN
	_panel.offset_right = -PANEL_MARGIN
	_panel.offset_top = PANEL_TOP
	add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_title = _label(FONT_SIZE - 4, ACCENT)
	box.add_child(_title)
	_current_label = _label(FONT_SIZE + 4, Color.WHITE)
	box.add_child(_current_label)
	_done_label = _label(FONT_SIZE - 4, MUTED)
	_done_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_done_label.custom_minimum_size = Vector2(PANEL_WIDTH - 40, 0)
	box.add_child(_done_label)
	_hints = _label(FONT_SIZE - 4, KEY_COLOR)
	box.add_child(_hints)
	_refresh()

func _build_note_box() -> void:
	_note_layer = Control.new()
	_note_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_note_layer.visible = false
	add_child(_note_layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", HudStyle.dialog(ACCENT))
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_note_title = _label(FONT_SIZE, ACCENT)
	_note_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_title.custom_minimum_size = Vector2(720, 0)
	box.add_child(_note_title)
	_note_edit = LineEdit.new()
	_note_edit.placeholder_text = "What should be built or fixed here?"
	_note_edit.add_theme_font_size_override("font_size", FONT_SIZE + 2)
	_note_edit.custom_minimum_size = Vector2(720, 0)
	_note_edit.text_submitted.connect(_on_note_submitted)
	box.add_child(_note_edit)
	var hint := _label(FONT_SIZE - 4, MUTED)
	hint.text = "Enter or Esc saves the note (it can be left empty)  ·  the game is paused while you type"
	box.add_child(hint)

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
