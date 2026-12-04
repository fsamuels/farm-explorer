extends Node3D
## A floating fountain in the pond (D-202), out in the open water of the middle
## lobe, about 16 m from where the ditch comes in (D-210). A dark float carries a centre jet, a ring of
## FountainMath.RING_JETS jets and a lamp under each ring jet. The sky menu's
## Fountain section (sky_menu.gd) switches it on and off and picks its spray
## pattern, light colour, light pattern, brightness and whether the lights are
## off, on, or on from dusk to dawn (Auto, by the game clock).
##
## The float rides the water, and the pump runs only while there is
## FountainMath.MIN_DEPTH of water over the floor; in a dry pond the float sits
## on the mud and the lights can still be on. The patterns themselves are pure
## functions in fountain_math.gd.

const FountainMath := preload("res://scripts/fountain_math.gd")
const TerrainMath := preload("res://scripts/terrain_math.gd")

signal changed

## Where the fountain floats (x, z): the deep, flat middle of the pond's wide
## middle lobe, about 16 m out from the inlet pipe's mouth (D-210).
@export var spot := Vector2(68.0, 27.0)
@export var water_path: NodePath = ^"../Water"
@export var time_of_day_path: NodePath = ^"../TimeOfDay"

## The pump switch. With too little water the switch can be on but nothing sprays.
var pump_on := true
var pattern := "crown"
var light_mode := "auto"
var light_color := "rainbow"
var light_pattern := "steady"
## Index into FountainMath.BRIGHTNESS.
var brightness := 2

var _water: Node
var _tod: Node
var _float: Node3D
var _jets: Array[CPUParticles3D] = []
var _lenses: Array[StandardMaterial3D] = []
var _splash: CPUParticles3D
var _light: OmniLight3D
var _time := 0.0
var _spraying := false
var _lit := false

## Metres the nozzles stand above the drum's top, and the drum's half-height
## (its centre sits at the water line, so its top is FLOAT_HALF above the water).
const NOZZLE_RISE := 0.18
const FLOAT_HALF := 0.12

const DROP_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
instance uniform vec3 glow = vec3(0.0);
instance uniform float cut_y = -100.0;
uniform float opacity = 0.5;
void vertex() {
	// Face the camera, as StandardMaterial3D's particle billboard does.
	mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = dot(d, d);
	if (r > 1.0) discard;
	// Drops that have fallen back into the pond are gone.
	if ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < cut_y) discard;
	ALBEDO = vec3(0.86, 0.92, 0.97);
	ROUGHNESS = 0.2;
	EMISSION = glow * 2.2;
	ALPHA = opacity * (1.0 - r) * COLOR.a;
}
"""

func _ready() -> void:
	add_to_group("fountain")
	_water = get_node_or_null(water_path)
	_tod = get_node_or_null(time_of_day_path)
	_build()
	_update(0.0)

func _process(delta: float) -> void:
	_time += delta
	_update(delta)

# --- what the sky menu calls -------------------------------------------------

func set_pump_on(on: bool) -> void:
	pump_on = on
	_changed()

func set_pattern(key: String) -> void:
	if FountainMath.index_of(FountainMath.PATTERNS, key) >= 0:
		pattern = key
		_changed()

func set_light_mode(key: String) -> void:
	if FountainMath.index_of(FountainMath.LIGHT_MODES, key) >= 0:
		light_mode = key
		_changed()

func set_light_color(key: String) -> void:
	if FountainMath.index_of(FountainMath.COLORS, key) >= 0:
		light_color = key
		_changed()

func set_light_pattern(key: String) -> void:
	if FountainMath.index_of(FountainMath.LIGHT_PATTERNS, key) >= 0:
		light_pattern = key
		_changed()

func set_brightness(index: int) -> void:
	brightness = clampi(index, 0, FountainMath.BRIGHTNESS.size() - 1)
	_changed()

## Metres of water over the pond floor where the fountain sits (0 when dry).
func water_depth() -> float:
	if _water == null:
		return 0.0
	return maxf(0.0, _water.pond_level - _floor_y())

## True while water is coming out of the jets.
func is_spraying() -> bool:
	return pump_on and FountainMath.can_run(water_depth())

## True while the lamps are lit.
func lights_on() -> bool:
	var hour: float = _tod.hour if _tod else 13.0
	return FountainMath.lights_lit(light_mode, hour)

## One line for the menu: what the fountain is doing and why.
func status_text() -> String:
	if not pump_on:
		return "Pump off"
	if not FountainMath.can_run(water_depth()):
		return "Pond too low"
	return "Running"

func _changed() -> void:
	_update(0.0)
	changed.emit()

# --- per frame ---------------------------------------------------------------

func _floor_y() -> float:
	return TerrainMath.height_at(spot.x, spot.y)

func _update(_delta: float) -> void:
	if _float == null:
		return
	var floor_y := _floor_y()
	var surface := floor_y + FLOAT_HALF
	if _water:
		surface = maxf(_water.pond_level, floor_y + FLOAT_HALF)
	_float.position = Vector3(spot.x, surface, spot.y)

	var spraying := is_spraying()
	var heights := FountainMath.jets(pattern, _time)
	var ring_heights: Array = []
	for i in FountainMath.RING_JETS:
		# "Follow the water" lamps stay dim while nothing sprays.
		ring_heights.append(heights[i + 1][0] if spraying else 0.0)
	for i in _jets.size():
		var p := _jets[i]
		var h: float = heights[i][0]
		var tilt: float = heights[i][1]
		var on := spraying and h > 0.05
		p.emitting = on
		p.set_instance_shader_parameter("cut_y", surface - 0.02)
		if not on:
			continue
		var angle := FountainMath.ring_angle(i - 1) if i > 0 else 0.0
		p.direction = FountainMath.jet_direction(angle, tilt) if i > 0 else Vector3.UP
		var v := FountainMath.launch_speed(h, tilt)
		p.initial_velocity_min = v * 0.95
		p.initial_velocity_max = v * 1.03
		var life := FountainMath.flight_seconds(maxf(h, 0.5)) + 0.3
		# Grow at once so no drop dies in mid-air; shrink only past 15% so
		# the Dancing pattern doesn't reset it every frame.
		if life > p.lifetime or p.lifetime - life > p.lifetime * 0.15:
			p.lifetime = life
	_splash.emitting = spraying
	_splash.set_instance_shader_parameter("cut_y", surface - 0.02)
	if spraying:
		var reach := 0.0
		for i in range(1, heights.size()):
			reach = maxf(reach, FountainMath.reach(heights[i][0], heights[i][1]))
		_splash.emission_ring_radius = maxf(0.6, reach)
		_splash.emission_ring_inner_radius = maxf(0.0, reach - 0.6)

	_spraying = spraying
	_lit = lights_on()
	var level: float = FountainMath.BRIGHTNESS[brightness][1]
	var colors := FountainMath.lamp_colors(light_color, light_pattern, _time, ring_heights, level) if _lit else []
	for i in _lenses.size():
		var c: Color = colors[i] if _lit else Color.BLACK
		_lenses[i].emission = c
		_lenses[i].emission_energy_multiplier = 3.0 if _lit else 0.0
		# Each ring jet glows in its lamp's colour; the centre takes the average.
		_jets[i + 1].set_instance_shader_parameter("glow", Vector3(c.r, c.g, c.b))
	var avg := FountainMath.average(colors) if _lit else Color.BLACK
	_jets[0].set_instance_shader_parameter("glow", Vector3(avg.r, avg.g, avg.b))
	var peak := maxf(avg.r, maxf(avg.g, avg.b))
	_light.visible = _lit and peak > 0.01
	if _light.visible:
		_light.light_color = Color(avg.r / peak, avg.g / peak, avg.b / peak)
		_light.light_energy = 3.0 * peak

# --- building ----------------------------------------------------------------

func _build() -> void:
	_float = Node3D.new()
	_float.name = "Float"
	add_child(_float)

	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.06, 0.06, 0.07)
	black.roughness = 0.6
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.58, 0.6)
	steel.metallic = 0.8
	steel.roughness = 0.35

	# The float: a squat black drum, most of it under the surface.
	var drum := CylinderMesh.new()
	drum.top_radius = 0.85
	drum.bottom_radius = 0.75
	drum.height = FLOAT_HALF * 2.0
	_float.add_child(_mesh(drum, Vector3.ZERO, black, "Drum"))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.22
	cap.bottom_radius = 0.3
	cap.height = 0.14
	_float.add_child(_mesh(cap, Vector3(0, FLOAT_HALF + 0.07, 0), steel, "Pump"))

	_jets.append(_make_jet(Vector3(0, FLOAT_HALF + NOZZLE_RISE, 0), 360, 0.035))
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.035
	stem.height = NOZZLE_RISE
	for i in FountainMath.RING_JETS:
		var a := FountainMath.ring_angle(i)
		var at := Vector3(cos(a), 0, sin(a)) * FountainMath.RING_RADIUS
		_float.add_child(_mesh(stem, at + Vector3(0, FLOAT_HALF + NOZZLE_RISE * 0.5, 0), steel, "Nozzle%d" % i))
		_jets.append(_make_jet(at + Vector3(0, FLOAT_HALF + NOZZLE_RISE, 0), 150, 0.03))
		# A lamp on the drum's rim below each ring jet, shining up the water.
		var lens_mat := StandardMaterial3D.new()
		lens_mat.albedo_color = Color(0.15, 0.15, 0.17)
		lens_mat.emission_enabled = true
		lens_mat.emission = Color.BLACK
		_lenses.append(lens_mat)
		var lens := CylinderMesh.new()
		lens.top_radius = 0.07
		lens.bottom_radius = 0.08
		lens.height = 0.05
		var lamp_at := Vector3(cos(a), 0, sin(a)) * FountainMath.LAMP_RADIUS + Vector3(0, FLOAT_HALF + 0.02, 0)
		_float.add_child(_mesh(lens, lamp_at, lens_mat, "Lamp%d" % i))

	_splash = _make_splash()
	_float.add_child(_splash)

	_light = OmniLight3D.new()
	_light.name = "Glow"
	_light.position = Vector3(0, 1.4, 0)
	_light.omni_range = 11.0
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = false
	_light.visible = false
	_float.add_child(_light)

func _mesh(mesh: Mesh, at: Vector3, material: Material, node_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = node_name
	m.mesh = mesh
	m.position = at
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _drop_material(opacity: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = DROP_SHADER
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("opacity", opacity)
	return m

## One jet: drops thrown up and pulled down by gravity, emitted in world space
## so a moving float doesn't drag the water already in the air.
func _make_jet(at: Vector3, amount: int, drop: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Jet%d" % _jets.size()
	p.position = at
	p.amount = amount
	p.lifetime = 1.5
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 2.0
	p.gravity = Vector3(0, -FountainMath.GRAVITY, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	p.emitting = false
	var quad := QuadMesh.new()
	quad.size = Vector2(drop * 2.0, drop * 2.0)
	quad.material = _drop_material(0.55)
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_float.add_child(p)
	return p

## White water where the jets come down: a ring of short-lived spray.
func _make_splash() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Splash"
	p.amount = 120
	p.lifetime = 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.05
	p.emission_ring_radius = 1.5
	p.emission_ring_inner_radius = 1.0
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3(0, -FountainMath.GRAVITY, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.6
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.emitting = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	quad.material = _drop_material(0.35)
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
