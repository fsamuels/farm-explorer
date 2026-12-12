extends Node3D
## An outside light by a door (D-215): a small fixture on the wall and a warm,
## unshadowed OmniLight3D that fades on as it gets dark. NightLights
## (night_lights.gd) sets the level for every node in the `night_lit` group
## through set_night_level(); a lamp starts off.
##
## Two looks, both made from primitives (no asset to credit):
##   SCONCE  a black lantern box with a glowing lens, beside a house door
##   BARN    a gooseneck arm and a dish shade, over a big barn or garage door
##
## The node sits on the wall's outside face with its local -Z pointing out of
## the wall and +Y up; building_shell.gd and shop_shell.gd place them.

enum Style { SCONCE, BARN }

const WARM := Color(1.0, 0.8, 0.52)
## Light energy and range when fully on.
const ENERGY := {Style.SCONCE: 1.1, Style.BARN: 1.6}
const RANGE := {Style.SCONCE: 5.5, Style.BARN: 8.0}
## How bright the glowing lens looks when on.
const LENS_GLOW := 4.0

@export var style := Style.SCONCE

var level := 0.0
var _light: OmniLight3D
var _lens_material: StandardMaterial3D

func _ready() -> void:
	add_to_group("night_lit")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.08)
	dark.roughness = 0.6
	dark.metallic = 0.4
	_lens_material = StandardMaterial3D.new()
	_lens_material.albedo_color = Color(0.95, 0.92, 0.82)
	_lens_material.emission_enabled = true
	_lens_material.emission = WARM
	_lens_material.emission_energy_multiplier = 0.0
	var light_at := Vector3.ZERO
	if style == Style.SCONCE:
		_box(Vector3(0.14, 0.06, 0.12), Vector3(0, -0.13, -0.06), dark)        # base
		_box(Vector3(0.12, 0.18, 0.1), Vector3(0, 0.0, -0.06), _lens_material)  # glass
		_box(Vector3(0.16, 0.05, 0.14), Vector3(0, 0.115, -0.06), dark)        # cap
		_box(Vector3(0.06, 0.3, 0.02), Vector3(0, 0.0, -0.01), dark)           # back plate
		light_at = Vector3(0, 0.0, -0.3)
	else:
		_box(Vector3(0.04, 0.04, 0.45), Vector3(0, 0.12, -0.22), dark)         # arm
		_box(Vector3(0.04, 0.16, 0.04), Vector3(0, 0.04, -0.01), dark)         # wall mount
		var shade := CylinderMesh.new()
		shade.top_radius = 0.05
		shade.bottom_radius = 0.22
		shade.height = 0.12
		_mesh(shade, Vector3(0, 0.06, -0.45), dark)
		var bulb := SphereMesh.new()
		bulb.radius = 0.07
		bulb.height = 0.1
		_mesh(bulb, Vector3(0, 0.0, -0.45), _lens_material)
		light_at = Vector3(0, -0.15, -0.5)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.position = light_at
	_light.light_color = WARM
	_light.omni_range = RANGE[style]
	_light.omni_attenuation = 1.2
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)

## 0 (off, daylight) .. 1 (fully on, night).
func set_night_level(v: float) -> void:
	level = clampf(v, 0.0, 1.0)
	if _light == null:
		return
	_light.visible = level > 0.001
	_light.light_energy = ENERGY[style] * level
	_lens_material.emission_energy_multiplier = LENS_GLOW * level

func _box(size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(mesh, pos, material)

func _mesh(mesh: Mesh, pos: Vector3, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
