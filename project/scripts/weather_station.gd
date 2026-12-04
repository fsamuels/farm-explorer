extends Node3D
## A home weather station on a pole (D-209), the kind Davis and Ambient sell:
## a 3.2 m mast on a tripod, a crossarm at about 1.6 m with the stacked white
## radiation shield (temperature and humidity) on one end and the rain gauge on
## the other, a small solar panel facing south, and the anemometer cups and
## wind vane on top. The weather station tour (weather_tour.gd) moves one of
## these from stop to stop.
##
## The cups spin and the vane swings into the wind the fire uses (fire_system.gd,
## from the south-west unless the sky menu changes it). A tall, faint beam of
## light and a floating label mark the spot from a distance.

## Mast height to the anemometer hub, m.
const MAST_HEIGHT := 3.2
## Crossarm height (the shield and the rain gauge), m: sensors at 1.5 to 2 m.
const ARM_HEIGHT := 1.6
const ARM_LENGTH := 0.9
const MAST_RADIUS := 0.025
const SHIELD_PLATES := 8
const SHIELD_RADIUS := 0.09
const GAUGE_RADIUS := 0.085
const GAUGE_HEIGHT := 0.26
const CUP_ARM := 0.17
## Cup turns per second for each m/s of wind (real cups spin about this fast).
const CUP_TURNS_PER_MS := 0.35
## How fast the vane swings round to the wind, per second.
const VANE_RATE := 1.5
## The wind when there is no fire node (tests, other scenes), m/s toward +x +z.
const FALLBACK_WIND := Vector2(3.5, -3.5)
const BEAM_HEIGHT := 40.0
const LABEL_HEIGHT := 4.3

const WHITE := Color(0.93, 0.93, 0.9)
const STEEL := Color(0.62, 0.64, 0.66)
const DARK := Color(0.12, 0.12, 0.13)
const PANEL_BLUE := Color(0.08, 0.13, 0.3)
const BEAM_COLOR := Color(0.55, 0.85, 1.0, 0.22)

var label: Label3D
var cups: Node3D
var vane: Node3D

func _ready() -> void:
	add_to_group("weather_station")
	_build()

## Puts the label's words above the station.
func set_caption(text: String) -> void:
	label.text = text

func _process(delta: float) -> void:
	var wind := current_wind()
	var speed := wind.length()
	cups.rotate_y(-TAU * CUP_TURNS_PER_MS * speed * delta)
	if speed > 0.1:
		vane.rotation.y = lerp_angle(vane.rotation.y, vane_yaw(wind), clampf(VANE_RATE * delta, 0.0, 1.0))

## The wind blowing now, m/s as (x, z): the fire's, or FALLBACK_WIND.
func current_wind() -> Vector2:
	var fire := get_tree().get_first_node_in_group("fire") if is_inside_tree() else null
	if fire != null and fire.get("wind") is Vector2 and (fire.wind as Vector2).length() > 0.0:
		return fire.wind
	return FALLBACK_WIND

## The vane's yaw for `wind` (the way it blows): its nose (local -Z) points
## upwind, where the wind comes from, and its tail fin trails downwind.
static func vane_yaw(wind: Vector2) -> float:
	var nose := -wind.normalized()
	return atan2(-nose.x, -nose.y)

func _build() -> void:
	var steel := _mat(STEEL, 0.4, 0.6)
	var white := _mat(WHITE, 0.0, 0.5)
	var dark := _mat(DARK, 0.0, 0.7)

	# Tripod: three legs splayed out from a collar at 0.9 m.
	for i in 3:
		var a := TAU * i / 3.0
		var foot := Vector3(sin(a) * 0.7, 0.0, cos(a) * 0.7)
		_rod(foot, Vector3(0, 0.9, 0), 0.015, steel)
	_rod(Vector3.ZERO, Vector3(0, MAST_HEIGHT, 0), MAST_RADIUS, steel)

	# Crossarm, east to west.
	var arm_y := ARM_HEIGHT
	_rod(Vector3(-ARM_LENGTH * 0.5, arm_y, 0), Vector3(ARM_LENGTH * 0.5, arm_y, 0), 0.018, steel)

	# Radiation shield on the west end: a stack of white plates with a cap.
	var shield := Node3D.new()
	shield.name = "RadiationShield"
	shield.position = Vector3(-ARM_LENGTH * 0.5, arm_y - 0.12, 0)
	add_child(shield)
	for i in SHIELD_PLATES:
		var plate := _cylinder(SHIELD_RADIUS - i * 0.002, SHIELD_RADIUS - i * 0.002 + 0.012, 0.014, white)
		plate.position.y = i * 0.032
		shield.add_child(plate)
	var cap := _cylinder(0.02, SHIELD_RADIUS + 0.01, 0.03, white)
	cap.position.y = SHIELD_PLATES * 0.032 + 0.01
	shield.add_child(cap)

	# Rain gauge on the east end: a white cylinder with a dark funnel in the top.
	var gauge := Node3D.new()
	gauge.name = "RainGauge"
	gauge.position = Vector3(ARM_LENGTH * 0.5, arm_y, 0)
	add_child(gauge)
	var body := _cylinder(GAUGE_RADIUS, GAUGE_RADIUS, GAUGE_HEIGHT, white)
	body.position.y = GAUGE_HEIGHT * 0.5
	gauge.add_child(body)
	var funnel := _cylinder(GAUGE_RADIUS - 0.006, 0.015, 0.06, dark)
	funnel.position.y = GAUGE_HEIGHT - 0.025
	gauge.add_child(funnel)

	# Solar panel, tilted toward the south sun.
	var panel := MeshInstance3D.new()
	panel.name = "SolarPanel"
	var box := BoxMesh.new()
	box.size = Vector3(0.24, 0.012, 0.17)
	panel.mesh = box
	panel.material_override = _mat(PANEL_BLUE, 0.3, 0.25)
	panel.position = Vector3(0, ARM_HEIGHT - 0.3, 0.1)
	panel.rotation.x = deg_to_rad(45.0)
	add_child(panel)

	# Anemometer: three cups on arms round a hub on top of the mast.
	cups = Node3D.new()
	cups.name = "Cups"
	cups.position = Vector3(0, MAST_HEIGHT + 0.05, 0)
	add_child(cups)
	var hub := _cylinder(0.03, 0.03, 0.06, white)
	cups.add_child(hub)
	for i in 3:
		var a := TAU * i / 3.0
		var out := Vector3(sin(a), 0, cos(a))
		var stick := _rod(Vector3.ZERO, out * CUP_ARM, 0.006, white)
		stick.reparent(cups, false)
		var cup := MeshInstance3D.new()
		var half := SphereMesh.new()
		half.radius = 0.045
		half.height = 0.045
		half.is_hemisphere = true
		cup.mesh = half
		cup.material_override = white
		cup.position = out * CUP_ARM
		# Open side faces along the turn, so the cups catch the wind one way.
		cup.basis = Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, PI * 0.5)
		cups.add_child(cup)

	# Wind vane on a short arm below the cups: a nose weight upwind and a fin.
	vane = Node3D.new()
	vane.name = "Vane"
	vane.position = Vector3(0, MAST_HEIGHT - 0.25, 0)
	add_child(vane)
	var shaft := _rod(Vector3(0, 0, -0.22), Vector3(0, 0, 0.3), 0.006, white)
	shaft.reparent(vane, false)
	var nose := _cylinder(0.012, 0.025, 0.06, dark)
	nose.position = Vector3(0, 0, -0.22)
	nose.rotation.x = PI * 0.5
	vane.add_child(nose)
	var fin := MeshInstance3D.new()
	var fin_box := BoxMesh.new()
	fin_box.size = Vector3(0.006, 0.11, 0.14)
	fin.mesh = fin_box
	fin.material_override = white
	fin.position = Vector3(0, 0.02, 0.27)
	vane.add_child(fin)
	vane.rotation.y = vane_yaw(FALLBACK_WIND)

	# A faint beam so the station can be found from across the farm.
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var tube := CylinderMesh.new()
	tube.top_radius = 0.18
	tube.bottom_radius = 0.18
	tube.height = BEAM_HEIGHT
	tube.radial_segments = 12
	tube.cap_top = false
	tube.cap_bottom = false
	beam.mesh = tube
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = BEAM_COLOR
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = glow
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = MAST_HEIGHT + 0.6 + BEAM_HEIGHT * 0.5
	add_child(beam)

	label = Label3D.new()
	label.name = "Caption"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0012
	label.font_size = 40
	label.outline_size = 10
	label.modulate = Color(1.0, 0.86, 0.55)
	label.position.y = LABEL_HEIGHT
	add_child(label)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

func _cylinder(top: float, bottom: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	return node

## A round rod from `a` to `b` (local), added to this node and returned.
func _rod(a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var node := _cylinder(radius, radius, a.distance_to(b), mat)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD) if absf(up.dot(Vector3.FORWARD)) < 0.99 else up.cross(Vector3.RIGHT)
	side = side.normalized()
	node.basis = Basis(side, up, side.cross(up))
	node.position = (a + b) * 0.5
	add_child(node)
	return node
