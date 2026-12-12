extends SceneTree
## Tests for capture mode (D-217): the measuring (lengths, bearings, area,
## landmark text), the Markdown and JSON it saves, the crosshair object note
## on a scene node, marking and saving with the capture node, and its place in
## main.tscn. Run headless from project/:
##   godot --headless -s res://tests/test_capture.gd

const CaptureMath := preload("res://scripts/capture_math.gd")
const CaptureMode := preload("res://scripts/capture_mode.gd")

const TMP_ROOT := "user://test_captures"

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	_test_measures()
	_test_landmarks()
	_test_output()
	await _test_object_note()
	await _test_capture_node()
	await _test_scene()
	print("capture: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)

## A 10 m square, north-west corner at the origin, walked clockwise
## (east, south, west).
func _square() -> Array:
	return [
		CaptureMath.make_point(0, 0, 90, 0.0),
		CaptureMath.make_point(10, 0, 180, 0.0),
		CaptureMath.make_point(10, 10, 270, 0.0),
		CaptureMath.make_point(0, 10, 0, 0.0),
	]

func _test_measures() -> void:
	_check(is_equal_approx(CaptureMath.feet(1.0), 3.28084), "a metre is 3.28 ft")
	_check(is_equal_approx(CaptureMath.metres(CaptureMath.feet(7.0)), 7.0), "feet and metres round trip")
	var p := CaptureMath.make_point(1.234, -5.67, -90.0, 0.04)
	_check(p.x == 1.2 and p.z == -5.7 and p.y == 0.0 and p.bearing == 270, "points round to 1 decimal, bearings wrap: %s" % p)
	_check(is_equal_approx(CaptureMath.make_point(0, 0, 0).y, 0.0), "the level farm's ground is at 0")
	_check(CaptureMath.make_point(0, 0, 359.7).bearing == 0, "359.7 degrees rounds to north")

	var sq := _square()
	var open := CaptureMath.segments(sq, false)
	_check(open.size() == 3, "an open path of 4 points has 3 legs")
	_check(open[0].bearing == 90 and open[1].bearing == 180 and open[2].bearing == 270, "legs run east, south, west: %s" % [open])
	_check(is_equal_approx(open[0].length_ft, 32.8), "a 10 m leg is 32.8 ft: %s" % open[0].length_ft)
	_check(open[2].from == 3 and open[2].to == 4, "legs are numbered from 1")
	var closed := CaptureMath.segments(sq, true)
	_check(closed.size() == 4 and closed[3].bearing == 0 and closed[3].to == 1, "a closed shape's last leg runs back north to #1")
	_check(absf(CaptureMath.length_ft(sq, false) - 98.43) < 0.01, "open length 98.4 ft: %s" % CaptureMath.length_ft(sq, false))
	_check(absf(CaptureMath.length_ft(sq, true) - 131.23) < 0.01, "closed length 131.2 ft")
	_check(absf(CaptureMath.area_sqft(sq) - 1076.39) < 0.1, "100 m² is 1076 sq ft: %s" % CaptureMath.area_sqft(sq))
	var reversed := sq.duplicate()
	reversed.reverse()
	_check(is_equal_approx(CaptureMath.area_sqft(reversed), CaptureMath.area_sqft(sq)), "either winding gives the same area")
	_check(CaptureMath.area_sqft(sq.slice(0, 2)) == 0.0 and CaptureMath.segments(sq.slice(0, 2), true).size() == 1, "two points close nothing")
	var tri := [CaptureMath.make_point(0, 0, 0, 0.0), CaptureMath.make_point(6, 0, 0, 0.0), CaptureMath.make_point(0, 8, 0, 0.0)]
	_check(absf(CaptureMath.area_sqft(tri) - 24.0 * CaptureMath.SQFT_PER_SQM) < 0.01, "a 6-8-10 triangle is 24 m²")
	_check(CaptureMath.segments(tri, true)[1].length_ft == CaptureMath.r1(CaptureMath.feet(10.0)), "and its long side is 10 m")
	_check(CaptureMath.centroid(sq).is_equal_approx(Vector2(5, 5)), "the square's middle")
	_check(CaptureMath.bearing_text(44.6) == "45° NE" and CaptureMath.bearing_text(-1.0) == "359° N", "bearing text: %s" % CaptureMath.bearing_text(44.6))

	# Auto-drop: the first point at once, then every N feet; never when off.
	_check(CaptureMath.should_auto_drop([], Vector2.ZERO, 10.0), "auto-drop starts a path at once")
	_check(not CaptureMath.should_auto_drop([], Vector2.ZERO, 0.0), "not with auto-drop off")
	var one := [CaptureMath.make_point(0, 0, 0, 0.0)]
	_check(not CaptureMath.should_auto_drop(one, Vector2(CaptureMath.metres(9.9), 0), 10.0), "not before 10 ft")
	_check(CaptureMath.should_auto_drop(one, Vector2(0, CaptureMath.metres(10.1)), 10.0), "at 10 ft")

	var path := {"type": "path", "points": sq}
	var area := {"type": "area", "points": sq}
	_check(CaptureMath.is_complete(path) and CaptureMath.is_complete(area), "4 points finish a path or an area")
	_check(not CaptureMath.is_complete({"type": "area", "points": sq.slice(0, 2)}), "an area needs 3")
	_check(CaptureMath.summary(path) == "Path · 4 points · 98 ft", "path summary: %s" % CaptureMath.summary(path))
	_check(CaptureMath.summary(area) == "Area · 4 points · 131 ft · 1076 sq ft", "area summary: %s" % CaptureMath.summary(area))

	_check(CaptureMath.surface_text(Vector3.UP) == "top", "a floor is a top")
	_check(CaptureMath.surface_text(Vector3.DOWN) == "underside", "a ceiling is an underside")
	_check(CaptureMath.surface_text(Vector3(1, 0, 0)) == "side facing E", "a wall facing +x faces east")
	_check(CaptureMath.surface_text(Vector3(0, 0, -1)) == "side facing N", "a wall facing -z faces north")

	_check(CaptureMath.folder_name({year = 2026, month = 3, day = 4, hour = 5, minute = 6, second = 7}) == "2026-03-04_05-06-07", "folder names are OS-safe")

func _barn() -> Dictionary:
	return {"name": "Back Barn", "poly": PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 20), Vector2(0, 20)])}

func _test_landmarks() -> void:
	var c := Vector2(5, 10)
	_check(CaptureMath.corner_name(Vector2(0, 0), c) == "NW", "north-west corner")
	_check(CaptureMath.corner_name(Vector2(10, 20), c) == "SE", "south-east corner")
	# A footprint turned 45 degrees has corners due N, E, S and W of its middle.
	_check(CaptureMath.corner_name(Vector2(0, -7), Vector2.ZERO) == "N", "a diamond's top corner is N")
	_check(CaptureMath.corner_name(Vector2(7, 0.1), Vector2.ZERO) == "E", "and its right corner E")

	var buildings := [_barn(), {"name": "Shop", "poly": PackedVector2Array([Vector2(50, 0), Vector2(60, 0), Vector2(60, 10), Vector2(50, 10)])}]
	var places := [{"name": "West Pasture", "at": Vector2(-200, 0)}]
	var west := Vector2(-CaptureMath.metres(12.0), 0)
	_check(CaptureMath.landmark_text(west, buildings, places) == "12 ft W of Back Barn NW corner", "the brief's example: %s" % CaptureMath.landmark_text(west, buildings, places))
	_check(CaptureMath.landmark_text(Vector2(61, 11), buildings, places) == "5 ft SE of Shop SE corner", "the nearest building wins: %s" % CaptureMath.landmark_text(Vector2(61, 11), buildings, places))
	_check(CaptureMath.landmark_text(Vector2(10.2, 20.1), buildings, places) == "at Back Barn SE corner", "right at a corner: %s" % CaptureMath.landmark_text(Vector2(10.2, 20.1), buildings, places))
	var inside := CaptureMath.landmark_text(Vector2(2, 3), buildings, places)
	_check(inside == "inside Back Barn, 12 ft SE of its NW corner", "inside a building: %s" % inside)
	var pasture := CaptureMath.landmark_text(Vector2(-200, -10), buildings, places)
	_check(pasture == "33 ft N of West Pasture", "a named place nearer than any building: %s" % pasture)
	_check(CaptureMath.landmark_text(Vector2.ZERO, [], []) == "out on the farm", "nothing to go by")

	var path := {"type": "path", "points": [CaptureMath.make_point(west.x, west.y, 0, 0.0), CaptureMath.make_point(61, 11, 0, 0.0)]}
	_check(CaptureMath.item_landmark(path, buildings, places) == "starts 12 ft W of Back Barn NW corner; ends 5 ft SE of Shop SE corner", "a path by both ends: %s" % CaptureMath.item_landmark(path, buildings, places))
	var area := {"type": "area", "points": [CaptureMath.make_point(1, 1, 0, 0.0), CaptureMath.make_point(3, 1, 0, 0.0), CaptureMath.make_point(2, 4, 0, 0.0)]}
	_check(CaptureMath.item_landmark(area, buildings, places).begins_with("centre inside Back Barn"), "an area by its middle: %s" % CaptureMath.item_landmark(area, buildings, places))

## Three items as capture mode keeps them.
func _items() -> Array:
	var buildings := [_barn()]
	var spot := {"type": "point", "note": "a tree here", "points": [CaptureMath.make_point(-3.7, 0, 135, 0.0)]}
	var fence := {"type": "path", "note": "a fence along here", "points": _square().slice(0, 3)}
	var bed := {"type": "area", "note": "", "points": _square()}
	var gate := {"type": "object", "note": "this gate swings the wrong way", "points": [CaptureMath.make_point(0, 30, 0, 0.0)],
		"object": {"node_path": "Paddocks/Gate/Panel", "interactable": "Paddocks/Gate", "hit": {"x": 0.0, "y": 1.0, "z": 24.5},
			"normal": Vector3(0, 0, 1), "surface": "side facing S", "distance_ft": 18.0}}
	var out := [spot, fence, bed, gate]
	for item: Dictionary in out:
		item["landmark"] = CaptureMath.item_landmark(item, buildings, [])
		item["screenshot"] = ""
	fence.screenshot = "item-02-path.png"
	return out

func _test_output() -> void:
	var items := _items()
	var md := CaptureMath.to_markdown(items, "2026-12-12 14:03", "/home/me/captures/2026-12-12_14-03-22")
	_check(md.begins_with("# Farm Explorer capture, 2026-12-12 14:03\n"), "a heading with the date")
	_check(md.contains("+x east, -z north") and md.contains("0 north, 90 east") and md.contains("in feet"), "it says what the numbers mean")
	_check(md.contains("## 1. Point: a tree here") and md.contains("## 2. Path: a fence along here") and md.contains("## 3. Area\n") and md.contains("## 4. Object note: this gate swings"), "one section per item, with its type and note:\n" + md)
	_check(md.contains("- Note: (none)"), "an item without a note says so")
	_check(md.contains("- Spot: x -3.7, ground y 0.0, z 0.0, facing 135° SE"), "a point's spot and facing")
	_check(md.contains("- Where: 12 ft W of Back Barn NW corner"), "the landmark text")
	_check(md.contains("| # | x | ground y | z | facing | to next point |"), "points as a table")
	_check(md.contains("| 1 | 0.0 | 0.0 | 0.0 | 90° E | 32.8 ft at 90° E to #2 |"), "each row has the leg to the next point")
	_check(md.contains("| 3 | 10.0 | 0.0 | 10.0 | 270° W |  |"), "an open path's last point has no leg")
	_check(md.contains("| 4 | 0.0 | 0.0 | 10.0 | 0° N | 32.8 ft at 0° N to #1 |"), "a closed area's last leg returns to #1")
	_check(md.contains("- 3 points, total length 65.6 ft"), "a path's total length")
	_check(md.contains("perimeter length 131.2 ft, area 1076 sq ft"), "an area's perimeter and size")
	_check(md.contains("- Node: `Paddocks/Gate/Panel`") and md.contains("- Interactable: `Paddocks/Gate`"), "an object note's node path")
	_check(md.contains("- Hit point: x 0.0, y 1.0, z 24.5, on its side facing S"), "where it was hit, and the surface")
	_check(md.contains("Screenshot: item-02-path.png"), "the screenshot is named")
	_check(md.strip_edges().ends_with("Saved in: `/home/me/captures/2026-12-12_14-03-22` (capture.json, capture.md, item-02-path.png)"), "it ends with the folder:\n" + md.right(200))

	var text := CaptureMath.to_json(items, "2026-12-12 14:03", "/x")
	var data: Variant = JSON.parse_string(text)
	_check(data is Dictionary, "the JSON parses")
	if not data is Dictionary:
		return
	_check(data.format == "farm-explorer-capture" and data.version == 1 and data.created == "2026-12-12 14:03" and data.folder == "/x", "the header")
	var out: Array = data["items"]
	_check(out.size() == 4 and out[0].type == "point" and out[0].note == "a tree here" and out[0].index == 1, "items in order with notes")
	_check(out[0].points[0].x == -3.7 and out[0].points[0].bearing == 135, "points keep x and bearing")
	_check(not out[0].has("segments") and out[1].segments.size() == 2 and out[1].closed == false, "only paths and areas have legs")
	_check(out[1].length_ft == 65.6 and out[1].segments[0].length_ft == 32.8 and out[1].segments[1].bearing == 180, "a path's lengths and bearings")
	_check(out[2].closed == true and out[2].area_sqft == 1076 and out[2].segments.size() == 4, "an area is closed, with its size")
	_check(out[3].object.node_path == "Paddocks/Gate/Panel" and out[3].object.surface == "side facing S" and out[3].object.hit.z == 24.5, "an object note's node, surface and hit")
	_check(out[1].screenshot == "item-02-path.png" and out[1].landmark != "", "screenshot and landmark")

## The crosshair note on a real scene node: a gate panel 5 m north of a camera.
func _test_object_note() -> void:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	var gates := Node3D.new()
	gates.name = "Paddocks"
	world.add_child(gates)
	var gate_script := GDScript.new()
	gate_script.source_code = "extends Node3D\nfunc interact(_actor) -> void:\n\tpass\n"
	gate_script.reload()
	var gate := Node3D.new()
	gate.name = "Gate"
	gate.set_script(gate_script)
	gates.add_child(gate)
	var body := StaticBody3D.new()
	body.name = "Panel"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2, 2, 1)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, 1, -5)
	gate.add_child(body)
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var from := Vector3(0, 1.2, 0)
	var hit := CaptureMath.ray_hit(space, from, Vector3.FORWARD, 50.0, 1)
	_check(not hit.is_empty() and hit.collider == body, "the ray hits the panel")
	if hit.is_empty():
		world.queue_free()
		return
	var o := CaptureMath.object_from_hit(hit, world, from)
	_check(o.node_path == "Paddocks/Gate/Panel", "node path from the scene root: %s" % o.node_path)
	_check(o.interactable == "Paddocks/Gate", "and the node you could press E on: %s" % o.interactable)
	_check(o.hit.z == -4.5 and o.hit.y == 1.2, "the hit point on its face: %s" % o.hit)
	_check(o.surface == "side facing S", "the face looks back south at you: %s" % o.surface)
	_check(o.distance_ft == CaptureMath.r1(CaptureMath.feet(4.5)), "how far away: %s" % o.distance_ft)
	_check(CaptureMath.ray_hit(space, from, Vector3.FORWARD, 3.0, 1).is_empty(), "nothing within a shorter reach")
	_check(CaptureMath.ray_hit(space, from, Vector3.FORWARD, 50.0, 1, [body.get_rid()]).is_empty(), "an excluded body is skipped")
	var plain := CaptureMath.object_from_hit({"collider": body, "position": Vector3(0, 2, -4.5), "normal": Vector3.UP}, null, from)
	_check(plain.surface == "top" and plain.node_path.ends_with("World/Paddocks/Gate/Panel"), "without a root, the full path: %s" % plain.node_path)
	world.queue_free()
	await process_frame

## The capture node itself, with a stand-in player and the brief's barn.
func _test_capture_node() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var player := Node3D.new()
	player.name = "Player"
	world.add_child(player)
	var cam := Camera3D.new()
	player.add_child(cam)
	cam.current = true
	var cap: CanvasLayer = CaptureMode.new()
	cap.player_path = ^"../Player"
	cap.screenshots = false
	world.add_child(cap)
	await process_frame
	cap.set_place_data([_barn()], [])
	cap.set_active(true)
	_check(cap.active and cap._panel.visible, "X turns it on and shows the panel")

	# A path, walked by hand: three points, undo one, finish.
	cap.select_kind(1)
	cap.drop_point_at(0, -0.3, 90)
	cap.drop_point_at(10, -0.3, 180)
	cap.drop_point_at(10, 9.7, 270)
	_check(cap.current.points.size() == 3, "three points dropped")
	_check(cap._current_label.text == "Path #1  ·  3 points · 66 ft", "the HUD shows the item, count and length: %s" % cap._current_label.text)
	cap.undo_point()
	_check(cap.current.points.size() == 2, "Z undoes the last one")
	_check(cap.finish_current(false) and cap.items.size() == 1 and cap.current.is_empty(), "Enter finishes it")
	_check(cap.items[0].landmark == "starts at Back Barn NW corner; ends at Back Barn NE corner", "it gets its landmark: %s" % cap.items[0].landmark)

	# An area too short to finish stays open; switching to a point keeps it as one.
	cap.select_kind(2)
	cap.drop_point_at(0, 0, 0)
	cap.drop_point_at(5, 0, 0)
	_check(not cap.finish_current(false) and cap.current.points.size() == 2, "an area needs three points")
	cap.drop_point_at(5, 5, 0)
	_check(cap.finish_current(false) and cap.items[1].type == "area", "then it finishes")

	# Auto-drop along a walk.
	cap.select_kind(1)
	cap.auto_every_ft = 10.0
	player.global_position = Vector3(20, 0, 0)
	cap.drop_point()
	player.global_position = Vector3(20, 0, -CaptureMath.metres(11.0))
	await process_frame
	_check(cap.current.points.size() == 2, "a point dropped by itself 11 ft on: %d" % cap.current.points.size())
	_check(cap.current.points[0].bearing == 0, "facing north (the camera's way)")
	cap.auto_every_ft = 0.0

	# Backspace drops the item in progress, then the last finished one.
	cap.delete_item()
	_check(cap.current.is_empty() and cap.items.size() == 2, "delete drops the item being marked")
	cap.delete_item()
	_check(cap.items.size() == 1, "then the last finished item")

	# A Point finishes as soon as it is dropped; an object note from a hit.
	cap.select_kind(0)
	player.global_position = Vector3(-CaptureMath.metres(12.0), 0, 0)
	cap.drop_point()
	_check(cap.items.size() == 2 and cap.items[1].type == "point" and cap.items[1].landmark == "12 ft W of Back Barn NW corner", "a point is finished at once: %s" % cap.items[1].landmark)
	_check(cap.is_typing() and cap._note_layer.visible and paused, "and asks for its note, with the game paused")
	cap._note_edit.text = "  a tree here "
	cap._note_edit.text_submitted.emit(cap._note_edit.text)
	_check(not cap.is_typing() and not paused and cap.items[1].note == "a tree here", "Enter keeps the note: '%s'" % cap.items[1].note)
	var body := StaticBody3D.new()
	body.name = "Thing"
	world.add_child(body)
	cap.add_object_note({"collider": body, "position": Vector3(1, 1, -3), "normal": Vector3(0, 0, 1)}, Vector3(1, 1, 0), false)
	_check(cap.items.size() == 3 and cap.items[2].object.surface == "side facing S", "an object note")
	# A hit on the barn's west wall reads from outside it, not inside.
	var wall := {"type": "object", "points": [CaptureMath.make_point(-5, 5, 90, 0.0)],
		"object": {"hit": {"x": 0.0, "y": 1.0, "z": 5.0}, "normal": Vector3(-1, 0, 0)}}
	_check(CaptureMath.item_landmark(wall, [_barn()], []) == "16 ft S of Back Barn NW corner", "a wall hit is outside: %s" % CaptureMath.item_landmark(wall, [_barn()], []))

	# Saving.
	_remove_dir(TMP_ROOT)
	var folder: String = cap.export_capture(TMP_ROOT)
	_check(folder != "" and DirAccess.dir_exists_absolute(folder), "it saves into a new folder: %s" % folder)
	_check(not cap.dirty and cap.last_folder == folder, "and remembers it")
	var md := FileAccess.get_file_as_string(folder.path_join("capture.md"))
	_check(md.contains("## 2. Point: a tree here") and md.contains(folder), "capture.md has the items and its folder")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("capture.json")))
	_check(data is Dictionary and (data["items"] as Array).size() == 3, "capture.json has the items")
	var again: String = cap.export_capture(TMP_ROOT)
	_check(again != folder and DirAccess.dir_exists_absolute(again), "a second save in the same second gets its own folder")

	# Leaving saves only what changed, and starts afresh.
	cap.select_kind(1)
	cap.drop_point_at(1, 1, 0)
	cap.drop_point_at(2, 2, 0)
	cap.set_active(false)
	_check(cap.active and cap.is_typing(), "leaving with a path in progress finishes it and asks for its note first")
	cap.close_note("a path")
	_check(not cap.active and cap.items.is_empty() and not cap._panel.visible, "X leaves and clears")
	_check(cap.last_folder != again, "leaving saved the new point")
	_remove_dir(TMP_ROOT)
	world.queue_free()
	await process_frame

func _test_scene() -> void:
	for action in ["toggle_capture", "capture_undo"]:
		_check(InputMap.has_action(action), "input action %s" % action)
	var keys := {}
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				keys[(e as InputEventKey).physical_keycode] = keys.get((e as InputEventKey).physical_keycode, []) + [String(action)]
	_check(keys.get(KEY_X, []) == ["toggle_capture"], "X is capture mode alone: %s" % [keys.get(KEY_X)])
	_check(keys.get(KEY_Z, []) == ["capture_undo"], "Z is undo alone: %s" % [keys.get(KEY_Z)])
	_check(not keys.has(KEY_Q), "Q is free for dropping points")
	var listed := []
	for row in preload("res://scripts/controls_overlay.gd").CONTROLS:
		listed.append(row[0])
	_check("X" in listed and "Q / Z / Enter" in listed, "the F1 help lists capture mode: %s" % [listed])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	var cap = main.get_node_or_null("CaptureMode")
	_check(cap != null and cap.get("_player") == main.get_node("Player"), "CaptureMode is in main.tscn and finds the player")
	if cap == null:
		return
	var player = main.get_node("Player")
	_check(player.has_method("crosshair_hit"), "the player can say what the crosshair is on")
	var sky: Dictionary = player.crosshair_hit(0.01)
	_check(sky.is_empty(), "nothing within a centimetre")
	cap._ensure_place_data()
	var names: Array = cap._place_data.buildings.map(func(b): return b.name)
	_check("Back Barn" in names and "House" in names, "landmarks come from the map's buildings: %s" % [names])
	cap.set_active(true)
	cap.drop_point_at(0, 0, 0)
	cap.drop_point_at(5, 0, 0)
	_check(cap.finish_current(false) and cap.items[0].landmark.begins_with("starts "), "a path on the farm gets a landmark: %s" % cap.items[0].landmark)
	cap.dirty = false
	cap.set_active(false)

	# The same with real key presses.
	await _press(KEY_X)
	_check(cap.active, "X turns capture mode on")
	await _press(KEY_2)
	await _press(KEY_Q)
	player.global_position += Vector3(3, 0, 0)
	await _press(KEY_Q)
	_check(cap.current.get("type") == "path" and cap.current.points.size() == 2, "2 then Q Q marks a path: %s" % [cap.current])
	await _press(KEY_Z)
	_check(cap.current.points.size() == 1, "Z undoes")
	await _press(KEY_Q)
	await _press(KEY_ENTER)
	_check(cap.is_typing() and paused, "Enter finishes it and opens the note box")
	for k in [KEY_X, KEY_Q, KEY_M]:
		await _press(k)
	_check(cap.is_typing() and cap.active and cap._note_edit.text == "xqm", "typed keys go into the note, not to the game: '%s'" % cap._note_edit.text)
	_check(not main.get_node("Minimap/Root").is_open(), "M typed in a note doesn't open the map")
	await _press(KEY_ENTER)
	_check(not cap.is_typing() and not paused and cap.items[0].note == "xqm", "Enter saves the note and the game goes on")
	await _press(KEY_1)
	var fire := main.get_node_or_null("Fire")
	_check(cap.kind_index == 0 and fire != null and not fire.torch_equipped, "1 picks Point, not the torch")
	cap.dirty = false
	await _press(KEY_X)
	_check(not cap.active, "X turns it off")
	main.queue_free()
	await process_frame

## Press and release a key, by its physical code, as the keyboard would.
func _press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		var text := OS.get_keycode_string(code)
		if text.length() == 1:
			e.unicode = text.to_lower().unicode_at(0)
		root.push_input(e)
		await process_frame

static func _remove_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	for sub in dir.get_directories():
		_remove_dir(path.path_join(sub))
	for f in dir.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)
