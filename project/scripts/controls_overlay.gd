extends Control
## Read-only controls help panel (D-90). F1 (`toggle_help`) hides/shows it. It no
## longer opens at the start: the Things to Do list does (D-168). While hidden, a
## small "F1 — Controls" hint stays in the corner. Purely informational: it never
## takes the mouse.
##
## It also tucks itself away once you've been moving for AUTO_HIDE_MOVE_SECONDS
## (walking or driving), so it never sits over the view for long (D-132).
##
## Pressing any other key (anything but the movement keys, Space, Shift and F1
## itself) tucks the panel away, so a key you use for something is also the
## moment the screen clears. It watches input without consuming it.

const CONTROLS := [
	["W A S D", "Move (sprint by default)"],
	["Hold Shift", "Walk"],
	["Hold Ctrl", "Super sprint: run three times as fast, or swim fast"],
	["Mouse", "Look around"],
	["Space", "Jump"],
	["E", "Open / close a gate or door you're looking at; get in or out of a car; at the propane tank by the road, refill the torch and start the ditch burn"],
	["1", "Take out / put away the propane torch (to burn the ditch)"],
	["Left mouse", "Hold to burn with the torch out (it only lights grass it points at)"],
	["Driving", "W gas / brake / reverse, A D steer, Space handbrake, mouse looks around"],
	["B", "Tip the Cub Cadet's dump bed up or down (slow down first)"],
	["F", "Switch first- / third-person view"],
	["Mouse wheel", "Zoom the camera out into third person, or in to first person"],
	["M", "Open / close the map (pauses the game)"],
	["Tab", "Change the minimap's size: medium, large, small"],
	["C", "What's New: the changelog and the game's size (pauses the game)"],
	["H", "Things to do: what to try on the farm, with buttons that take you there (pauses the game)"],
	["G", "Sky menu: pick the time of day, weather, season and the water (weir, pond level, speed) and the fire (regrow, wind); pauses the game"],
	["T", "Change the time of day: day, sunset, dusk, night, dawn, sunrise"],
	["U", "Change the season: spring, summer, autumn, winter (ground colour, leaves, falling leaves, fog and snow change; the G menu can also let the year run)"],
	["Y", "Start / stop the clock (time shown top right)"],
	["N", "Show / hide constellation lines (and, at night, their names)"],
	["R", "Change the weather: rain, storm, fog, snow, rainbow, aurora, clear"],
	["P", "Music on / off (it starts off); [ and ] turn it down and up. There is a button for it in the bottom bar"],
	["L / J / K", "In a hot tub (E on the water to get in): L cycles the lights, J turns the jets on and off, K steps through sky scenes (night, light snow, aurora, sunset)"],
	["V", "Weather station tour: the five best places for a weather station. ← → step back and on, ↓ pauses, V or Esc ends it"],
	["O", "Back yard ideas: step through mockups of a new outdoor space behind the House (Shift+O goes back)"],
	["X", "Capture mode: mark spots, paths, areas and things to fix, each with a note, for an AI session. X again leaves, saves to your computer and copies it to the clipboard as Markdown"],
	["Q / Z / Enter", "In capture mode: drop a point where you stand, undo the last point, finish the item and type its note"],
	["1 2 3 / 4", "In capture mode: next item is a point (with the way you face), a path or an area; 4 notes what's under the crosshair"],
	["Backspace / 5 6 7", "In capture mode: delete the item; 5 auto-drops a point every 5, 10, 25 or 50 ft; 6 saves and copies now; 7 opens the captures folder"],
	["Esc", "Release the mouse (click to recapture). The game starts with the mouse free: click or press a key to take control"],
	["Controller", "Left stick move, right stick look, A jump (handbrake), X get in / out and open doors, Y sky menu, Start things to do, Back map"],
	["Controller", "Hold left trigger to super sprint, click the left stick to walk, right trigger burns with the torch, bumpers zoom the camera"],
	["Controller", "D-pad: up torch, down dump bed, left time of day, right weather; click the right stick for this help; B closes a menu"],
	["F1", "Show / hide this help (it hides itself after a few seconds of moving, or when you press another key)"],
]

## Keys that only move you around: they never minimize the panel.
const MOVE_ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "walk", "super_sprint"]

## Seconds of walking or driving after which the open panel hides itself.
const AUTO_HIDE_MOVE_SECONDS := 5.0

const HudStyle := preload("res://scripts/hud_style.gd")
## Only these count as "moving" for the auto-hide: holding Shift or Ctrl alone doesn't.
const DIRECTION_ACTIONS := ["move_forward", "move_back", "move_left", "move_right"]

const FONT_SIZE := 22
const KEY_COLOR := Color(1.0, 0.86, 0.55)

var _panel: PanelContainer
var _hint: Label
var _moved := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel = _build_panel()
	add_child(_panel)
	_hint = _outlined_label("F1 — Controls   ·   H — Things to do")
	_hint.position = Vector2(16, 16)
	_hint.add_theme_stylebox_override("normal", HudStyle.backing())
	add_child(_hint)
	add_to_group("controls_overlay")
	_set_open(false)

func is_open() -> bool:
	return _panel.visible

## True for a fresh key press that is something other than moving (or F1,
## which toggles the panel itself). Echoes from a held key don't count.
static func is_action_key(event: InputEvent) -> bool:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	if event.is_action("toggle_help"):
		return false
	# Bare modifiers and OS shortcuts (Cmd+Tab, Ctrl+C) aren't game controls.
	if event.keycode in [KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_SHIFT] or event.physical_keycode in [KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK] or event.ctrl_pressed or event.meta_pressed or event.alt_pressed:
		return false
	for action in MOVE_ACTIONS:
		if event.is_action(action):
			return false
	return true

## Moving time so far: grows by `delta` while `moving`, holds when you pause.
static func advance_move_time(moved: float, moving: bool, delta: float) -> float:
	return moved + delta if moving else moved

static func should_auto_hide(moved: float) -> bool:
	return moved >= AUTO_HIDE_MOVE_SECONDS

func _process(delta: float) -> void:
	if not _panel.visible:
		return
	var moving := false
	for action in DIRECTION_ACTIONS:
		if Input.is_action_pressed(action):
			moving = true
			break
	_moved = advance_move_time(_moved, moving, delta)
	if should_auto_hide(_moved):
		_set_open(false)

func _input(event: InputEvent) -> void:
	if _panel.visible and is_action_key(event):
		_set_open(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_set_open(not _panel.visible)
		get_viewport().set_input_as_handled()

func _set_open(open: bool) -> void:
	_panel.visible = open
	_moved = 0.0
	_hint.visible = not open

func _build_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.6)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title := _outlined_label("Controls")
	title.add_theme_font_size_override("font_size", FONT_SIZE + 6)
	box.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for row in CONTROLS:
		var key := _outlined_label(row[0])
		key.add_theme_color_override("font_color", KEY_COLOR)
		grid.add_child(key)
		grid.add_child(_outlined_label(row[1]))

	var footer := _outlined_label("Explore the farm: walk up to gates and doors and press E to open them. You can go inside the House (find the trap door), Sally's House, the Shop and the barns.\nThe minimap (bottom left) shows where you are; press M for the full map.")
	footer.add_theme_font_size_override("font_size", FONT_SIZE - 4)
	footer.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	box.add_child(footer)
	return panel

func _outlined_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	return label
