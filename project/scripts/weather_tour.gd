extends CanvasLayer
## The weather station tour (D-206): the five best places on the farm for a
## home weather station (a Davis or Ambient one), best first. Press V (or use
## the button on the Things to Do card) and the tour puts a station at the
## first spot, sets you down a few metres away looking at it, and shows why the
## spot is good and what holds it back. Every STOP_SECONDS it moves you on to
## the next one by itself. Right arrow skips ahead, left arrow goes back, down
## arrow pauses and resumes the countdown, and V or Esc ends the tour. You can
## walk and look around at any stop; the countdown keeps running unless paused.
##
## The spots and their numbers come from the scene: every building, the pond's
## willows and olives (pond_trees.gd, including the wall of single-stalk
## willows), the Russian olive forest and the back-yard trees, scored by how
## many times its own height away the nearest one is (a station wants at least
## 4, the wind sensor more), and by how far the radio has to reach to the House
## or a barn with Wi-Fi. tests/test_weather_tour.gd checks the clearances
## quoted here against the trees and buildings in the game.

const MapMath := preload("res://scripts/map_math.gd")
const WorldMath := preload("res://scripts/world_math.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const WeatherStation := preload("res://scripts/weather_station.gd")

## Seconds at each stop before moving on.
const STOP_SECONDS := 20.0
## How far from the station you are put down, m.
const VIEW_DISTANCE := 5.0
## You arrive turned this far to the right of the station, so it stands left
## of your body in the third-person view, clear of the panel on the right.
const AIM_OFFSET := deg_to_rad(20.0)
## Arrive looking a touch up, so the mast top and the beam are in view.
const VIEW_PITCH := 0.05

## The stops, best first. `at` is the station (scene x, z); `view_from` is the
## compass bearing (0 north, 90 east) from the station to where you stand.
## `clear` is the spot's clearance: the nearest tree or building is this many
## times its own height away (the test checks it).
const STOPS := [
	{"name": "Front lawn", "verdict": "The easy pick", "at": Vector2(112, -33), "view_from": 115.0, "clear": 2.7,
		"points": [
			"Open lawn north of the pond, 50 m east of the House: a short, clear radio path to a console on the House's Wi-Fi.",
			"Everything tall is at least 2.7 times its height away. That's short of the 4 times rule, but it's the most open ground near the House.",
			"What holds it back: the dark willow at the pond's east end (9 m tall, 24 m away) and the 18 m willows in the House's yard, 50 m west. A taller wind mast helps.",
			"Close enough for either brand: an Ambient WS-2902 or a Davis Vantage Vue.",
		]},
	{"name": "West Pasture", "verdict": "The best air within reach", "at": Vector2(-115, -45), "view_from": 70.0, "clear": 5.2,
		"points": [
			"Open pasture. The nearest trees, the west end of the Russian olive forest, are 57 m away, and the big pond willows 78 m. Everything tall is over 5 times its height away.",
			"133 m from the Back Barn's Wi-Fi: past Ambient's range (about 100 m), well inside Davis's (about 300 m).",
			"Put the Davis console or a WeatherLink Live in the Back Barn.",
			"If horses graze here, fence the station off: they chew and rub on posts.",
		]},
	{"name": "East Pasture", "verdict": "Open ground near the Front Barn", "at": Vector2(244, 15), "view_from": 250.0, "clear": 6.4,
		"points": [
			"Sally's House is 43 m north and the pump house 39 m. Everything tall is over 6 times its height away.",
			"106 m from the Front Barn's Wi-Fi: fine for Davis, past the limit for Ambient.",
			"The road is 20 m east, and the dirt arena is upwind: dust on windy days.",
			"Horses use these pastures: it needs a fence of its own.",
		]},
	{"name": "Northwest Pasture", "verdict": "The most open spot on the farm", "at": Vector2(-105, -130), "view_from": 135.0, "clear": 8.4,
		"points": [
			"The nearest trees, the west end of the Russian olive forest, are 80 m away. Everything tall is over 8 times its height away: the best wind and rain readings the farm can give.",
			"163 m from the Back Barn and 194 m from the House. Davis only, and likely with a repeater halfway.",
			"About 20 m from the property line by the road.",
			"A long walk to clean the rain gauge and change the batteries.",
		]},
	{"name": "South Pasture", "verdict": "Open, but cut off", "at": Vector2(-15, 112), "view_from": 20.0, "clear": 5.9,
		"points": [
			"Open pasture south of the pond. The nearest trees, olives on the pond's south bank, are 52 m north. Everything tall is nearly 6 times its height away.",
			"Upwind, to the south-west, is open, so the wind sensor sees clean air.",
			"137 m from the Back Barn with the pond and its willows in between: the radio link is the weak point.",
			"Davis with a repeater on the track fence would bridge it.",
		]},
]

const KEY_COLOR := Color(1.0, 0.86, 0.55)
const MUTED := Color(0.8, 0.82, 0.86)
const BAR_COLOR := Color(0.55, 0.85, 1.0)
const PANEL_WIDTH := 620.0
const FONT_SIZE := 22
## The panel's gap from the window's right edge, and from the top (below the clock).
const PANEL_MARGIN := 16.0
const PANEL_TOP := 76.0

@export var player_path: NodePath = ^"../Player"

## True while the tour is running.
var active := false
## The stop being shown, an index into STOPS.
var index := 0
## True while the countdown is held (down arrow).
var paused := false
## Seconds until the next stop.
var time_left := STOP_SECONDS
## The station model, while the tour runs.
var station: Node3D

var _player: Node3D
var _panel: PanelContainer
var _step: Label
var _title: Label
var _points: Label
var _bar: ProgressBar
var _status: Label
var _hints: Label

func _ready() -> void:
	layer = 8
	add_to_group("weather_tour")
	_player = get_node_or_null(player_path) as Node3D
	_build()
	_panel.visible = false

# --- the flow ------------------------------------------------------------------

## Start the tour at the first stop. Not while driving: the car would be left
## behind. Returns whether it started.
func start() -> bool:
	if _player == null:
		return false
	if _driving():
		_toast("Get out of the vehicle to take the weather station tour.")
		return false
	if station == null:
		station = WeatherStation.new()
		station.name = "TourWeatherStation"
		get_parent().add_child(station)
	active = true
	paused = false
	_panel.visible = true
	# The start-up list sits where you would look; tuck it away.
	get_tree().call_group("things_to_do", "set_hud_open", false)
	show_stop(0)
	return true

## End the tour: the station goes, and you stay where you are.
func stop() -> void:
	if not active:
		return
	active = false
	_panel.visible = false
	if station != null:
		station.queue_free()
		station = null
	_toast("Tour over. %s is the easy pick; %s has the best air within reach." % [STOPS[0].name, STOPS[1].name])

## Move the station to stop `i` and take the player there.
func show_stop(i: int) -> void:
	index = wrapi(i, 0, STOPS.size())
	time_left = STOP_SECONDS
	var stop_data: Dictionary = STOPS[index]
	var at: Vector2 = stop_data.at
	station.global_position = Vector3(at.x, WorldMath.height_at(at.x, at.y), at.y)
	station.set_caption("#%d  %s" % [index + 1, stop_data.name])
	_take_player(index)
	_refresh()

func next() -> void:
	show_stop(index + 1)

func previous() -> void:
	show_stop(index - 1)

func toggle_pause() -> void:
	paused = not paused
	_refresh()

## True on the last stop, where the countdown stops instead of moving on.
func on_last_stop() -> bool:
	return index == STOPS.size() - 1

func _process(delta: float) -> void:
	if not active:
		return
	var holding := paused or on_last_stop() or _driving()
	time_left = countdown(time_left, delta, holding)
	if time_left <= 0.0:
		next()
	else:
		_refresh_status()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("weather_tour"):
		if active:
			stop()
		else:
			start()
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if event.is_action_pressed("tour_next"):
		next()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("tour_prev"):
		previous()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("tour_pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		# Not handled: Esc still frees the mouse as usual.
		stop()

# --- pure helpers (tested) ----------------------------------------------------------

## The countdown after `delta` seconds; held, it does not move.
static func countdown(left: float, delta: float, held: bool) -> float:
	return left if held else left - delta

## Where you stand for stop `i`: VIEW_DISTANCE from the station along its
## `view_from` compass bearing (north is -z).
static func viewer_spot(i: int) -> Vector2:
	var stop_data: Dictionary = STOPS[i]
	var b := deg_to_rad(float(stop_data.view_from))
	return (stop_data.at as Vector2) + Vector2(sin(b), -cos(b)) * VIEW_DISTANCE

## The yaw you arrive with for stop `i`: facing the station, turned AIM_OFFSET
## to the right of it.
static func viewer_yaw(i: int) -> float:
	return MapMath.yaw_facing(viewer_spot(i), STOPS[i].at) - AIM_OFFSET

# --- the player -------------------------------------------------------------------------

func _driving() -> bool:
	return _player != null and _player.get("vehicle") != null

func _take_player(i: int) -> void:
	if _player == null or _driving():
		return
	var spot := viewer_spot(i)
	_player.global_transform = Transform3D(Basis(Vector3.UP, viewer_yaw(i)),
			Vector3(spot.x, WorldMath.height_at(spot.x, spot.y) + 0.2, spot.y))
	if _player is CharacterBody3D:
		(_player as CharacterBody3D).velocity = Vector3.ZERO
	if "model_yaw" in _player:
		_player.model_yaw = 0.0
	var head := _player.get_node_or_null("Head") as Node3D
	if head:
		head.rotation.x = VIEW_PITCH
	# The trail is where you've walked; a jump would draw a line across the farm.
	get_tree().call_group("minimap", "clear_trail")

func _toast(text: String) -> void:
	var toast := get_tree().get_first_node_in_group("toast")
	if toast != null:
		toast.show_toast(text, KEY_COLOR)

# --- the panel -------------------------------------------------------------------------

func _refresh() -> void:
	var stop_data: Dictionary = STOPS[index]
	_step.text = "Weather station tour  ·  stop %d of %d" % [index + 1, STOPS.size()]
	_title.text = "#%d  %s: %s" % [index + 1, stop_data.name, stop_data.verdict]
	var lines: Array[String] = []
	for point: String in stop_data.points:
		lines.append("•  " + point)
	_points.text = "\n".join(lines)
	_hints.text = "←  Back    ↓  %s    →  %s    V  End" % [
			"Resume" if paused else "Pause", "Start again" if on_last_stop() else "Next"]
	_refresh_status()

func _refresh_status() -> void:
	_bar.value = time_left / STOP_SECONDS * 100.0
	if _driving():
		_status.text = "Waiting: get out of the vehicle to go on"
	elif on_last_stop():
		_status.text = "Last stop. → starts again from #1, V ends the tour"
		_bar.value = 0.0
	elif paused:
		_status.text = "Paused. ↓ to resume"
	else:
		_status.text = "Next stop in %d s" % ceili(time_left)

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudStyle.dialog(KEY_COLOR))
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
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	_step = _label(FONT_SIZE - 6, KEY_COLOR)
	box.add_child(_step)
	_title = _label(FONT_SIZE + 6, Color.WHITE)
	box.add_child(_title)
	_points = _label(FONT_SIZE - 4, MUTED)
	_points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_points.custom_minimum_size = Vector2(PANEL_WIDTH - 40, 0)
	box.add_child(_points)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = BAR_COLOR
	fill.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)
	_status = _label(FONT_SIZE - 6, BAR_COLOR)
	box.add_child(_status)
	_hints = _label(FONT_SIZE - 4, KEY_COLOR)
	box.add_child(_hints)

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
