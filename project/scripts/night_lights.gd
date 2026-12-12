extends Node
## Lights that come on at night (D-215): windows glow warm and the lamps by the
## doors (porch_lamp.gd) light up as it gets dark, and go off again by day.
##
## Follows TimeOfDay's lighting the way the cars' headlights do (D-112): the
## target level comes from the scene's sun energy (demand()), so it is full at
## dusk and night, off at sunrise, day and sunset, and also comes on under a
## dark storm. The level fades at FADE_PER_SECOND rather than snapping, and is
## handed to every node in the `night_lit` group through set_night_level():
## porch lamps, and the building shells that own lit windows.

## Sun energy at or above which everything is off, and at or below which it is
## fully on (day 1.0, sunset 1.1, dawn 0.8; dusk 0.25 and night 0.3 or less).
const OFF_ABOVE := 0.75
const ON_BELOW := 0.45
const FADE_PER_SECOND := 0.8

@export var time_of_day_path: NodePath = ^"../TimeOfDay"

var level := 0.0
var target := 0.0

## How lit things should be (0..1) for a scene sun energy of `sun_energy`.
static func demand(sun_energy: float) -> float:
	return clampf((OFF_ABOVE - sun_energy) / (OFF_ABOVE - ON_BELOW), 0.0, 1.0)

## The window glass's glow (emission energy) for night level `v`.
static func window_glow(v: float) -> float:
	return 1.6 * clampf(v, 0.0, 1.0)

func _ready() -> void:
	var tod := get_node_or_null(time_of_day_path)
	if tod == null or not tod.has_signal("lighting_changed"):
		return
	tod.lighting_changed.connect(_on_lighting_changed)
	if tod.has_method("shown"):
		var now: Dictionary = tod.shown()
		if not now.is_empty():
			target = demand(now.sun_energy)
	# Start where the scene starts, without a fade on the first frame. Deferred
	# so every lamp and shell has joined the group by then.
	snap.call_deferred()

func _on_lighting_changed(p: Dictionary) -> void:
	target = demand(p.sun_energy)

## Jump straight to the target level (start-up, tests).
func snap() -> void:
	level = target
	_push()

func _process(delta: float) -> void:
	if is_equal_approx(level, target):
		return
	level = move_toward(level, target, FADE_PER_SECOND * delta)
	_push()

func _push() -> void:
	if is_inside_tree():
		get_tree().call_group("night_lit", "set_night_level", level)
