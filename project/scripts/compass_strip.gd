extends CanvasLayer
## A slim heading bar across the top of the screen (D-216): the compass
## directions and degree ticks slide past a gold centre mark as you turn, with
## the bearing you face in a small box on the mark, inside the bar so the
## toasts below (from 56 px) never cover it. It reads the camera, so it is
## right walking, in first or third person, and driving. It hides while the
## game is paused (the full map, the sky menu and other dialogs).
##
## Bearings are compass degrees: 0 north, 90 east (+x), 180 south (+z).

const HudStyle := preload("res://scripts/hud_style.gd")
const MapMath := preload("res://scripts/map_math.gd")

## Strip size in px (before the HUD's content scale) and how many degrees of
## heading it spans edge to edge.
const WIDTH := 560.0
const HEIGHT := 38.0
const TOP := 8.0
const SPAN := 150.0
const FONT_SIZE := 18
const GOLD := Color(1.0, 0.86, 0.55)

var bearing := 0.0
var _bar: Control
var _readout: Label

## Compass bearing (0..360) of a horizontal facing `forward` (y ignored).
static func bearing_of(forward: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)

## Signed degrees from `from` to `to`, -180..180 (positive clockwise / east).
static func delta(from: float, to: float) -> float:
	return fposmod(to - from + 180.0, 360.0) - 180.0

## The ticks on show when facing `heading`: one per `step` degrees within half
## of `span` either side, each [x 0..1 across the strip, degrees 0..359].
static func ticks(heading: float, span: float = SPAN, step: float = 5.0) -> Array:
	var out := []
	var first := ceilf((heading - span / 2.0) / step) * step
	var d := first
	while d <= heading + span / 2.0 + 0.0001:
		out.append([(d - heading) / span + 0.5, fposmod(d, 360.0)])
		d += step
	return out

## What a tick at `deg` is labelled: a compass point every 45 degrees, the
## number every 15, nothing in between.
static func tick_label(deg: float) -> String:
	var d := roundi(fposmod(deg, 360.0)) % 360
	if d % 45 == 0:
		return MapMath.cardinal(d)
	if d % 15 == 0:
		return str(d)
	return ""

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_bar = Control.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.offset_left = -WIDTH / 2.0
	_bar.offset_right = WIDTH / 2.0
	_bar.offset_top = TOP
	_bar.offset_bottom = TOP + HEIGHT
	_bar.clip_contents = true
	_bar.draw.connect(_draw_bar)
	root.add_child(_bar)
	_readout = Label.new()
	_readout.name = "Readout"
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_readout.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_readout.offset_left = -30
	_readout.offset_right = 30
	_readout.offset_top = TOP + 11
	_readout.offset_bottom = TOP + HEIGHT - 3
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.06, 0.1, 0.95)
	box.border_color = GOLD
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	_readout.add_theme_stylebox_override("normal", box)
	_readout.add_theme_font_size_override("font_size", FONT_SIZE - 3)
	_readout.add_theme_color_override("font_color", GOLD)
	_readout.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_readout.add_theme_constant_override("outline_size", 4)
	root.add_child(_readout)

func _process(_delta: float) -> void:
	var paused := get_tree().paused
	var cam := get_viewport().get_camera_3d()
	visible = not paused and cam != null
	if not visible:
		return
	var b := bearing_of(-cam.global_basis.z)
	if absf(delta(bearing, b)) < 0.05 and _readout.text != "":
		return
	set_bearing(b)

## Point the strip at `b` degrees (the camera's facing; tests call it too).
func set_bearing(b: float) -> void:
	bearing = fposmod(b, 360.0)
	_readout.text = "%d°" % (roundi(bearing) % 360)
	_bar.queue_redraw()

func _draw_bar() -> void:
	var size := _bar.size
	var back := HudStyle.backing()
	_bar.draw_style_box(back, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	for t in ticks(bearing):
		var x: float = t[0] * size.x
		var deg: float = t[1]
		var text := tick_label(deg)
		var cardinal := roundi(deg) % 45 == 0
		var tick_h := 7.0 if text == "" else 11.0
		var colour := Color(1, 1, 1, 0.55) if text == "" else Color(1, 1, 1, 0.9)
		_bar.draw_line(Vector2(x, size.y - tick_h), Vector2(x, size.y - 2.0), colour, 2.0)
		if text != "":
			var fs := FONT_SIZE if cardinal else FONT_SIZE - 5
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			var c := GOLD if text == "N" else Color(1, 1, 1, 0.95 if cardinal else 0.7)
			_bar.draw_string(font, Vector2(x - w / 2.0, 4.0 + fs), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	# Fade the ends so ticks slide in and out softly.
	for i in 24:
		var a := (1.0 - float(i) / 24.0) * 0.5
		_bar.draw_rect(Rect2(float(i) * 2.0, 0.0, 2.0, size.y), Color(0, 0, 0, a * 0.6))
		_bar.draw_rect(Rect2(size.x - float(i + 1) * 2.0, 0.0, 2.0, size.y), Color(0, 0, 0, a * 0.6))
	# The centre mark: a gold notch pointing down into the strip.
	var cx := size.x / 2.0
	_bar.draw_colored_polygon(PackedVector2Array([Vector2(cx - 7, 0), Vector2(cx + 7, 0), Vector2(cx, 9)]), GOLD)
