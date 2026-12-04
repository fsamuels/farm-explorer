extends Node
## The four seasons (D-211). Spring, summer, autumn and winter change the colour
## of the ground and the hills, the leaves on every tree (new and pale green,
## green, gold and orange, then bare), the fog (winter mist, autumn mornings),
## the snow lying on the ground and roofs, and drop falling leaves in autumn or
## blossom petals in spring.
##
## The year is a number from 0 to 4: 0 is spring, 1 summer, 2 autumn, 3 winter
## and 4 is spring again. `look_at()` blends the two KEYFRAMES it falls between,
## so moving through the year is a smooth change, not a switch. `set_season()`
## glides to a season over TRANSITION_SECONDS (U, `cycle_season`, steps to the
## next); `run_year()` lets the year turn by itself, a season a minute. The G sky
## menu has a button for each season and for the running year.
##
## It starts in summer, which leaves every colour as it was before seasons
## existed (the hills keep their winter snow until a season is picked).
##
## How it reaches the rest of the game: the trees' shared leaf materials are
## tinted and thinned here (they are static, so every tree and every stalk of
## the pond's wall follows at once); the ground shaders take a `season_tint`
## (the `season_ground` group's `set_season_tint`); the TimeOfDay node gets
## `season_fog`; the Weather node gets `snow_floor`; DistantTerrain gets its tint
## and snow.

const TimeOfDay := preload("res://scripts/time_of_day.gd")
const Weather := preload("res://scripts/weather.gd")
const Birch := preload("res://scripts/birch.gd")
const Willow := preload("res://scripts/willow.gd")
const RussianOlive := preload("res://scripts/russian_olive.gd")
const RainierCherry := preload("res://scripts/rainier_cherry.gd")

const SEASONS := ["spring", "summer", "autumn", "winter"]
const LABELS := {"spring": "Spring", "summer": "Summer", "autumn": "Autumn", "winter": "Winter"}

## Per season, the look at its height. Colours multiply what was there:
## `ground` the farm and world photos, `hills` the distant hills' summer colours.
## `fall` (0..1) is how far the leaves have turned, `fresh` how new and pale they
## are; `leaves` is the share of the leaves still on the trees. `fog` is extra fog
## density (see TimeOfDay); `petals` and `leaf_drift` are how much blossom and
## how many leaves are in the air (0..1), kept apart so that blending two seasons
## never drops autumn leaves in spring. `snow` is the
## snow that stays on the ground (0..1) and `hill_snow` the snow on the hills.
const KEYFRAMES := {
	"spring": {"ground": Color(0.88, 1.1, 0.85), "hills": Color(0.8, 1.15, 0.72), "fall": 0.0, "fresh": 1.0,
		"leaves": 0.9, "fog": 0.0012, "petals": 0.3, "leaf_drift": 0.0, "snow": 0.0, "hill_snow": 0.0},
	"summer": {"ground": Color(1, 1, 1), "hills": Color(1, 1, 1), "fall": 0.0, "fresh": 0.0,
		"leaves": 1.0, "fog": 0.0, "petals": 0.0, "leaf_drift": 0.0, "snow": 0.0, "hill_snow": 0.0},
	"autumn": {"ground": Color(1.1, 0.93, 0.72), "hills": Color(1.1, 0.88, 0.66), "fall": 1.0, "fresh": 0.0,
		"leaves": 0.8, "fog": 0.0025, "petals": 0.0, "leaf_drift": 1.0, "snow": 0.0, "hill_snow": 0.0},
	"winter": {"ground": Color(0.9, 0.92, 0.96), "hills": Color(1, 1, 1), "fall": 1.0, "fresh": 0.0,
		"leaves": 0.0, "fog": 0.007, "petals": 0.0, "leaf_drift": 0.0, "snow": 0.35, "hill_snow": 1.0},
}

## What a tree's green leaves become in autumn, by kind (multiplies the leaf
## texture): birches go gold, willows yellow, olives hardly change, cherries red.
const FALL_TINT := {
	"birch": Color(1.75, 1.0, 0.3),
	"willow": Color(1.9, 1.55, 0.4),
	"olive": Color(1.15, 1.0, 0.8),
	"cherry": Color(2.4, 0.65, 0.4),
}
const SPRING_TINT := Color(1.12, 1.22, 0.85)

const TRANSITION_SECONDS := 3.0
## Seconds the year takes to turn once while it is running.
const YEAR_SECONDS := 240.0
## Leaves or petals the emitter is built for, and how long one stays up.
const DRIFT_MAX := 1600
const DRIFT_LIFETIME := 12.0
const DRIFT_AREA := 22.0
const DRIFT_HEIGHT := 9.0

## The ground's colour right now, kept where the ground scripts can read it when
## they are built after the season has changed.
static var ground_tint := Color(1, 1, 1)
## Leaf materials made elsewhere (the pond's odd trees) that go bare in winter
## but keep their own colour: [material, ...].
static var _extra_leaf_materials: Array = []
static var _look_now: Dictionary = {}
## While the year turns, the look is pushed out only after it has moved this far
## (a season is 1.0), not every frame.
const RUNNING_STEP := 0.002

@export var time_of_day_path: NodePath = ^"../TimeOfDay"
@export var weather_path: NodePath = ^"../Weather"
@export var terrain_path: NodePath = ^"../DistantTerrain"
@export var start_season := "summer"

## The season the year is at or heading for, and where the year is (0..4).
var current := ""
var year := 1.0
var running := false

var _tod: Node
var _weather: Node
var _terrain: Node
var _tween: Tween
var _drift: GPUParticles3D
var _drift_process: ParticleProcessMaterial
var _drift_ramps: Array[GradientTexture1D] = []
var _brightness := 1.0
var _started := false
var _picked := false  # the hills follow the season only once one is picked
var _look: Dictionary = {}
var _applied_year := -1.0
var _drift_petal := -1  # which colours the drift has: 1 petals, 0 leaves

## The look at `t` in the year (0..4, wrapping): the blend of the two keyframes
## either side of it.
static func look_at(t: float) -> Dictionary:
	t = fposmod(t, 4.0)
	var i := int(floor(t))
	var a: Dictionary = KEYFRAMES[SEASONS[i]]
	var b: Dictionary = KEYFRAMES[SEASONS[(i + 1) % 4]]
	var f := t - i
	var out := {}
	for key in a:
		out[key] = lerpf(a[key], b[key], f) if a[key] is float else (a[key] as Color).lerp(b[key], f)
	return out

## The year at the middle of `season_name`.
static func year_of(season_name: String) -> float:
	return float(SEASONS.find(season_name))

## The season nearest `t` in the year.
static func season_at(t: float) -> String:
	return SEASONS[int(round(fposmod(t, 4.0))) % 4]

## What is in the air for `look`: how much (0..1) and whether it is petals.
static func drift_of(look: Dictionary) -> Dictionary:
	return {"amount": maxf(look.petals, look.leaf_drift), "petal": look.petals > look.leaf_drift}

## The season after `season_name`, winter wrapping to spring.
static func next_season(season_name: String) -> String:
	var i := SEASONS.find(season_name)
	return SEASONS[0] if i == -1 else SEASONS[(i + 1) % 4]

## Signed distance (-2..2) from year `from` to year `to` the short way round.
static func year_delta(from: float, to: float) -> float:
	return fposmod(to - from + 2.0, 4.0) - 2.0

## The tint on a tree's leaf texture: green in summer, `FALL_TINT` of its kind
## as `fall` rises, pale new growth as `fresh` does.
static func leaf_tint(kind: String, look: Dictionary) -> Color:
	var tint := Color(1, 1, 1).lerp(FALL_TINT.get(kind, Color(1.4, 1.0, 0.5)), look.fall)
	return tint.lerp(SPRING_TINT, look.fresh)

## The leaf materials the seasons dress, by kind.
static func leaf_materials() -> Dictionary:
	return {
		"birch": Birch.leaf_material(),
		"willow": Willow.leaf_material(),
		"olive": RussianOlive.leaf_material(),
		"cherry": RainierCherry.leaf_material(),
	}

## Tint a leaf material and thin its leaves: `leaves` is the share left on the
## tree (1 = all, 0 = bare). Partial cover uses hashed transparency, which drops
## leaves one by one; full cover goes back to the usual cut-out leaves.
static func dress(mat: StandardMaterial3D, tint: Color, leaves: float) -> void:
	var full := leaves >= 0.995
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 1.0 if full else clampf(leaves, 0.0, 1.0))
	var mode := BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if full else BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	if mat.transparency != mode:
		mat.transparency = mode

## Let a leaf material made elsewhere (an odd tree of the pond's) follow the
## seasons' leaf fall, keeping its own colour.
static func track_leaf_material(mat: StandardMaterial3D) -> void:
	if mat in _extra_leaf_materials:
		return
	mat.set_meta("season_base", mat.albedo_color)
	_extra_leaf_materials.append(mat)
	if not _look_now.is_empty():
		dress(mat, mat.albedo_color, _look_now.leaves)

func _ready() -> void:
	_tod = get_node_or_null(time_of_day_path)
	_weather = get_node_or_null(weather_path)
	_terrain = get_node_or_null(terrain_path)
	_build_drift()
	if _tod and _tod.has_signal("lighting_changed"):
		_tod.lighting_changed.connect(_on_lighting_changed)
		if _tod.has_method("shown") and not _tod.shown().is_empty():
			_on_lighting_changed(_tod.shown())
	set_season(start_season, true)
	_started = true

func _exit_tree() -> void:
	# The pond's odd trees go with the scene; don't keep dressing freed materials.
	_extra_leaf_materials.clear()
	_look_now = {}

func _process(delta: float) -> void:
	if running:
		_set_year(year + 4.0 * delta / YEAR_SECONDS)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_drift.global_position = cam.global_position + Vector3(0, DRIFT_HEIGHT, 0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cycle_season") and not get_tree().paused:
		cycle_season()
		get_viewport().set_input_as_handled()

## Go to `season_name`: glide there, or jump with `instant`. Stops a running year.
func set_season(season_name: String, instant := false) -> void:
	if not KEYFRAMES.has(season_name):
		push_warning("Unknown season '%s'" % season_name)
		return
	_stop_tween()
	running = false
	current = season_name
	_picked = _picked or _started
	var target := year_of(season_name)
	var to := year + year_delta(year, target)
	if instant or TRANSITION_SECONDS <= 0.0:
		_set_year(target)
		return
	_tween = create_tween()
	_tween.tween_method(_set_year, year, to, TRANSITION_SECONDS)
	if _tod and _tod.has_method("show_toast"):
		_tod.show_toast(LABELS[season_name])

func cycle_season() -> void:
	set_season(next_season(current))

## Let the year turn by itself from where it is (or stop it where it is).
func run_year(on: bool) -> void:
	_stop_tween()
	running = on
	_picked = true
	if not on:
		current = season_at(year)

func _stop_tween() -> void:
	if _tween:
		_tween.kill()
		_tween = null

func _set_year(t: float) -> void:
	year = fposmod(t, 4.0)
	current = season_at(year) if running or _tween == null else current
	if running and _applied_year >= 0.0 and absf(year_delta(_applied_year, year)) < RUNNING_STEP:
		return
	_applied_year = year
	_apply(look_at(year))

## Push a look out to the trees, ground, hills, fog, snow and the falling leaves.
func _apply(look: Dictionary) -> void:
	_look = look
	var mats := leaf_materials()
	for kind in mats:
		dress(mats[kind], leaf_tint(kind, look), look.leaves)
	_look_now = look
	for mat in _extra_leaf_materials:
		dress(mat, mat.get_meta("season_base"), look.leaves)
	ground_tint = look.ground
	if is_inside_tree():
		get_tree().call_group("season_ground", "set_season_tint", look.ground)
	if _tod and _tod.has_method("set_season_fog"):
		_tod.set_season_fog(look.fog)
	if _weather:
		_weather.snow_floor = look.snow
	if _terrain and _picked and _terrain.has_method("set_season_look"):
		var hills := "winter" if season_at(year) == "winter" else "summer"
		if _terrain.season != hills:
			_terrain.set_season(hills)
		_terrain.set_season_look(look.hills, look.hill_snow)
	_configure_drift(look)

## A weather change can bring snow or rain over the leaves: nothing to do
## here, but the light does change how bright they are drawn.
func _on_lighting_changed(p: Dictionary) -> void:
	_brightness = Weather.particle_brightness(p)
	_tint_drift()

func _build_drift() -> void:
	_drift_process = ParticleProcessMaterial.new()
	_drift_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_drift_process.emission_box_extents = Vector3(DRIFT_AREA, 0.5, DRIFT_AREA)
	_drift_process.direction = Vector3(0.25, -1, 0.05)
	_drift_process.spread = 20.0
	_drift_process.initial_velocity_min = 0.6
	_drift_process.initial_velocity_max = 1.3
	_drift_process.gravity = Vector3(0, -0.25, 0)
	_drift_process.angle_min = 0.0
	_drift_process.angle_max = 360.0
	_drift_process.angular_velocity_min = -180.0
	_drift_process.angular_velocity_max = 180.0
	_drift_process.scale_min = 0.7
	_drift_process.scale_max = 1.3
	_drift_process.turbulence_enabled = true
	_drift_process.turbulence_noise_strength = 0.9
	_drift_process.turbulence_influence_min = 0.05
	_drift_process.turbulence_influence_max = 0.14
	_drift_process.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_drift_ramps = [_ramp([Color(0.9, 0.45, 0.1), Color(0.95, 0.7, 0.15), Color(0.7, 0.2, 0.08), Color(0.55, 0.38, 0.12)]),
		_ramp([Color(1.0, 0.86, 0.9), Color(1.0, 0.95, 0.96), Color(0.97, 0.75, 0.82)])]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = ImageTexture.create_from_image(leaf_shape_image())
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.14, 0.14)
	mesh.material = mat
	_drift = GPUParticles3D.new()
	_drift.name = "Drift"
	_drift.amount = DRIFT_MAX
	_drift.lifetime = DRIFT_LIFETIME
	_drift.preprocess = DRIFT_LIFETIME
	_drift.process_material = _drift_process
	_drift.draw_pass_1 = mesh
	_drift.emitting = false
	_drift.local_coords = false
	_drift.collision_base_size = 0.05
	_drift.visibility_aabb = AABB(Vector3(-DRIFT_AREA - 5, -DRIFT_HEIGHT - 10, -DRIFT_AREA - 5), Vector3(DRIFT_AREA * 2 + 10, DRIFT_HEIGHT + 15, DRIFT_AREA * 2 + 10))
	add_child(_drift)

static func _ramp(colors: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / maxf(colors.size() - 1, 1))
	g.offsets = offsets
	g.colors = PackedColorArray(colors)
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var tex := GradientTexture1D.new()
	tex.gradient = g
	return tex

## A pointed oval, white on transparent, with a midrib line a little darker.
static func leaf_shape_image() -> Image:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in size:
		for x in size:
			var u := (x + 0.5) / size * 2.0 - 1.0
			var v := (y + 0.5) / size * 2.0 - 1.0
			var width := 0.62 * (1.0 - absf(v) * absf(v)) * (1.0 - 0.25 * v)
			if absf(u) <= width and absf(v) < 0.95:
				img.set_pixel(x, y, Color(0.82, 0.82, 0.82, 1) if absf(u) < 0.04 else Color(1, 1, 1, 1))
	return img

## Leaves or petals in the air: how many, and which colours.
func _configure_drift(look: Dictionary) -> void:
	var d := drift_of(look)
	var amount: float = d.amount
	_drift.amount_ratio = clampf(amount, 0.02, 1.0)
	var on := amount > 0.02
	if on and not _drift.emitting:
		_drift.restart()
	_drift.emitting = on
	var petal := 1 if d.petal else 0
	if petal != _drift_petal:
		_drift_petal = petal
		_drift_process.color_initial_ramp = _drift_ramps[petal]
		(_drift.draw_pass_1 as QuadMesh).size = Vector2(0.09, 0.09) if petal else Vector2(0.14, 0.14)

func _tint_drift() -> void:
	var mat := (_drift.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	var b := _brightness
	mat.albedo_color = Color(b, b, b, 1)
