extends RefCounted
## The pond fountain's patterns, as pure functions of time (D-202): what each
## jet does for a spray pattern, what colour each lamp shows for a light colour
## and pattern, whether the lights are on, and whether there is water enough to
## run. fountain.gd draws what these return; tests/test_fountain.gd checks them.
##
## The rig is one centre jet and RING_JETS jets in a ring around it, with
## RING_JETS lamps under the ring, one below each jet.

const RING_JETS := 8
const JET_COUNT := RING_JETS + 1
## Metres from the centre jet to the ring jets, and to the lamps on the float's rim.
const RING_RADIUS := 0.55
const LAMP_RADIUS := 0.74
const GRAVITY := 9.8

## The spray patterns, in menu order: key and label.
const PATTERNS := [
	["geyser", "Geyser"],
	["crown", "Crown"],
	["tiers", "Three tiers"],
	["arches", "Arches"],
	["dance", "Dancing"],
]

## The light colours, in menu order: key, label and colour. "rainbow" gives each
## lamp its own hue round the ring.
const COLORS := [
	["white", "White", Color(1.0, 1.0, 1.0)],
	["warm", "Warm", Color(1.0, 0.78, 0.5)],
	["red", "Red", Color(1.0, 0.12, 0.1)],
	["amber", "Amber", Color(1.0, 0.55, 0.05)],
	["green", "Green", Color(0.15, 1.0, 0.3)],
	["aqua", "Aqua", Color(0.1, 0.9, 1.0)],
	["blue", "Blue", Color(0.15, 0.35, 1.0)],
	["purple", "Purple", Color(0.7, 0.2, 1.0)],
	["rainbow", "Rainbow", Color(1.0, 1.0, 1.0)],
]

## The light patterns, in menu order: key and label.
const LIGHT_PATTERNS := [
	["steady", "Steady"],
	["pulse", "Pulse"],
	["chase", "Chase"],
	["wheel", "Colour wheel"],
	["twinkle", "Twinkle"],
	["follow", "Follow the water"],
]

## Off, on, or on from dusk to dawn by the clock.
const LIGHT_MODES := [["off", "Off"], ["on", "On"], ["auto", "Auto"]]
## Brightness steps: label and multiplier.
const BRIGHTNESS := [["Low", 0.35], ["Medium", 0.65], ["High", 1.0]]

## Auto lights come on at this clock hour (after sunset) and go off at this one (before sunrise).
const AUTO_ON_HOUR := 19.0
const AUTO_OFF_HOUR := 6.0
## The pump needs this much water over the pond floor where the fountain sits.
const MIN_DEPTH := 0.8

## Seconds for one turn of the Dancing pattern's routine, and of the Chase and
## Colour wheel light patterns.
const DANCE_SECONDS := 24.0
const CHASE_SECONDS := 2.4
const WHEEL_SECONDS := 12.0

## The index of `key` in one of the tables above, or -1.
static func index_of(table: Array, key: String) -> int:
	for i in table.size():
		if table[i][0] == key:
			return i
	return -1

static func pattern_keys() -> Array:
	return PATTERNS.map(func(p): return p[0])

static func color_keys() -> Array:
	return COLORS.map(func(c): return c[0])

static func light_pattern_keys() -> Array:
	return LIGHT_PATTERNS.map(func(p): return p[0])

## Which way round the ring jet `i` (0..RING_JETS-1) faces, in radians from +x.
static func ring_angle(i: int) -> float:
	return TAU * float(i) / float(RING_JETS)

## What every jet does at `t` seconds for spray pattern `pattern`: JET_COUNT
## entries, the centre jet first, each [height, tilt]. Height is how high the
## water climbs above the nozzle in metres (0 = off); tilt is radians out from
## straight up, away from the centre (the centre jet ignores it).
static func jets(pattern: String, t: float) -> Array:
	var out: Array = []
	out.resize(JET_COUNT)
	match pattern:
		"geyser":
			out[0] = [6.0 + 0.4 * sin(t * 1.7), 0.0]
			for i in RING_JETS:
				out[i + 1] = [0.0, 0.0]
		"crown":
			out[0] = [2.2, 0.0]
			for i in RING_JETS:
				out[i + 1] = [3.0, 0.3]
		"tiers":
			out[0] = [5.5, 0.0]
			for i in RING_JETS:
				out[i + 1] = [3.2, 0.12] if i % 2 == 0 else [1.5, 0.55]
		"arches":
			out[0] = [1.2, 0.0]
			for i in RING_JETS:
				out[i + 1] = [1.6, 0.7]
		"dance":
			out = _dance(t)
		_:
			for i in JET_COUNT:
				out[i] = [0.0, 0.0]
	return out

## The Dancing routine: four moves of DANCE_SECONDS / 4 each. A jet running
## round the ring, the ring rising and falling together, alternate ring jets
## taking turns, then the centre shooting up while the ring opens out.
static func _dance(t: float) -> Array:
	var out: Array = []
	out.resize(JET_COUNT)
	var move_len := DANCE_SECONDS / 4.0
	var phase := fposmod(t, DANCE_SECONDS)
	var move := int(phase / move_len)
	var into := (phase - move * move_len) / move_len   # 0..1 through the move
	match move:
		0:  # chase: the high jet runs round the ring twice
			var lead := into * 2.0 * RING_JETS
			out[0] = [1.0, 0.0]
			for i in RING_JETS:
				var behind := fposmod(lead - i, float(RING_JETS))
				out[i + 1] = [0.6 + 3.4 * maxf(0.0, 1.0 - behind / 2.5), 0.3]
		1:  # breathe: the whole ring rises and falls together, three times
			var swell := 0.5 - 0.5 * cos(into * TAU * 3.0)
			out[0] = [1.5 + 2.0 * swell, 0.0]
			for i in RING_JETS:
				out[i + 1] = [0.8 + 2.6 * swell, 0.35]
		2:  # alternate: odd and even ring jets take turns
			var even_up := sin(into * TAU * 4.0) > 0.0
			out[0] = [0.8, 0.0]
			for i in RING_JETS:
				out[i + 1] = [3.2, 0.25] if (i % 2 == 0) == even_up else [0.5, 0.25]
		_:  # finale: the centre climbs while the ring opens out into arches
			out[0] = [1.0 + 6.0 * into, 0.0]
			for i in RING_JETS:
				out[i + 1] = [1.2 + 1.2 * into, 0.2 + 0.4 * into]
	return out

## Launch speed (m/s) for a jet that climbs `height` metres when tilted `tilt`
## radians from vertical: the upward part is sqrt(2 g h).
static func launch_speed(height: float, tilt: float) -> float:
	if height <= 0.0:
		return 0.0
	return sqrt(2.0 * GRAVITY * height) / maxf(cos(tilt), 0.1)

## Seconds a drop from a jet climbing `height` metres is in the air before it
## falls back to the nozzle's level.
static func flight_seconds(height: float) -> float:
	return 2.0 * sqrt(2.0 * GRAVITY * maxf(height, 0.0)) / GRAVITY

## Metres from the fountain's centre to where a ring jet climbing `height`
## metres at `tilt` comes back down to the water (0 for a jet that is off).
static func reach(height: float, tilt: float) -> float:
	if height <= 0.0:
		return 0.0
	var v := launch_speed(height, tilt)
	return RING_RADIUS + v * sin(tilt) * flight_seconds(height)

## The unit direction a ring jet at angle `angle` points when tilted `tilt` out from vertical.
static func jet_direction(angle: float, tilt: float) -> Vector3:
	return Vector3(cos(angle) * sin(tilt), cos(tilt), sin(angle) * sin(tilt))

## True if the lights should be lit for light mode `mode` at clock hour `hour`.
static func lights_lit(mode: String, hour: float) -> bool:
	match mode:
		"on":
			return true
		"auto":
			var h := fposmod(hour, 24.0)
			return h >= AUTO_ON_HOUR or h < AUTO_OFF_HOUR
	return false

## True if the pump has water enough to run, with `depth` metres over the floor.
static func can_run(depth: float) -> bool:
	return depth >= MIN_DEPTH

## The colour for light colour `key` (white for an unknown key). For "rainbow",
## lamp `lamp` of RING_JETS gets its own hue.
static func base_color(key: String, lamp: int) -> Color:
	if key == "rainbow":
		return Color.from_hsv(float(lamp) / RING_JETS, 0.85, 1.0)
	var i := index_of(COLORS, key)
	return COLORS[i][2] if i >= 0 else Color.WHITE

## Each lamp's colour at `t` seconds: RING_JETS colours, the brightness folded
## into the colour (black is off). `jet_heights` are the ring jets' heights
## (from jets(), without the centre), used by "follow"; `brightness` scales the lot.
static func lamp_colors(color_key: String, light_pattern: String, t: float, jet_heights: Array, brightness: float) -> Array:
	var out: Array = []
	for i in RING_JETS:
		var c := base_color(color_key, i)
		var level := 1.0
		match light_pattern:
			"pulse":
				level = 0.25 + 0.75 * (0.5 - 0.5 * cos(t * TAU / 3.0))
			"chase":
				var lead := fposmod(t / CHASE_SECONDS, 1.0) * RING_JETS
				var behind := fposmod(lead - i, float(RING_JETS))
				level = 0.12 + 0.88 * maxf(0.0, 1.0 - behind / 3.0)
			"wheel":
				# Every lamp turns through the hues, a little apart round the
				# ring, whatever colour is picked.
				c = Color.from_hsv(fposmod(t / WHEEL_SECONDS + float(i) / (RING_JETS * 4.0), 1.0), 0.85, 1.0)
			"twinkle":
				level = 0.35 + 0.65 * _twinkle(t, i)
			"follow":
				var h: float = jet_heights[i] if i < jet_heights.size() else 0.0
				level = 0.15 + 0.85 * clampf(h / 4.0, 0.0, 1.0)
		out.append(Color(c.r * level * brightness, c.g * level * brightness, c.b * level * brightness))
	return out

## A sparkle for lamp `i` at `t`: mostly dim with brief bright flashes, each
## lamp out of step with the others. Deterministic, so it tests and replays.
static func _twinkle(t: float, i: int) -> float:
	var rate := 1.3 + 0.37 * i
	var s := sin(t * rate + i * 2.1) * sin(t * rate * 0.61 + i * 0.7)
	return pow(clampf(s, 0.0, 1.0), 3.0)

## The average of `colors`, for the one real light over the fountain.
static func average(colors: Array) -> Color:
	if colors.is_empty():
		return Color.BLACK
	var sum := Color(0, 0, 0)
	for c in colors:
		sum = Color(sum.r + c.r, sum.g + c.g, sum.b + c.b)
	var n := float(colors.size())
	return Color(sum.r / n, sum.g / n, sum.b / n)
