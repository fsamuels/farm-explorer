extends CharacterBody3D

const SPEED := 9.0
## Holding Shift (`walk`) slows to a real walking pace (D-90).
const WALK_SPEED := 1.5
## Holding Ctrl (`super_sprint`) is a much faster run for crossing the farm (D-131).
const SUPER_SPRINT_SPEED := 30.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.003

## Visual layer the player's own body renders on. The first-person camera
## leaves it out of its cull mask (player.tscn) so you don't see the inside of
## your own head, but the body still casts its shadow.
const BODY_LAYER := 2

## Native ground speeds of the walk/sprint cycles at the Model's 0.969 scale,
## measured from foot travel in player.glb (D-89). Playback speed is scaled
## against these so feet don't skate.
const WALK_ANIM_SPEED := 1.0
const SPRINT_ANIM_SPEED := 8.9
## The sprint cycle stops speeding up past this ground speed, so a super sprint
## doesn't make the legs a blur.
const MAX_ANIM_SPEED_SCALE := 2.0
const LOOPING_ANIMS := ["Idle", "Walk", "Jog", "Sprint", "Jump_Loop"]
const MODEL_TURN_RATE := 10.0
const DriveHud := preload("res://scripts/drive_hud.gd")
const SwimMath := preload("res://scripts/swim_math.gd")
const SwimPose := preload("res://scripts/swim_pose.gd")
const GamepadMath := preload("res://scripts/gamepad_math.gd")
const CaptureMath := preload("res://scripts/capture_math.gd")

## Mouse-wheel camera distance (D-91). Scrolling back from first person drops
## into third person at the closest distance; scrolling forward past it returns
## to first person. F (`toggle_view`) jumps straight between the two.
const TP_MIN_DISTANCE := 1.5
const TP_MAX_DISTANCE := 8.0
const TP_ZOOM_STEP := 0.5
## How far past the player's eyes the third-person interact ray reaches; hits
## are still limited to 2.5m from the eyes in _interact_target().
const TP_RAY_EXTRA := 3.0

## Boom length for the third-person view while driving: long enough to sit
## behind the whole car instead of inside the seat.
const DRIVE_TP_DISTANCE := 6.0
## While driving (D-106) you can turn your head this far either side of
## straight ahead.
const DRIVE_LOOK_LIMIT := deg_to_rad(120.0)

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var spring_arm: SpringArm3D = $Head/SpringArm3D
@onready var tp_camera: Camera3D = $Head/SpringArm3D/ThirdPersonCamera
@onready var tp_interact_ray: RayCast3D = $Head/SpringArm3D/ThirdPersonCamera/InteractRay
@onready var interact_prompt: Label = $HUD/InteractPrompt
@onready var model: Node3D = $Model
@onready var anim_player: AnimationPlayer = $Model/AnimationPlayer
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var third_person := true
var model_yaw := 0.0
## The car being driven (vehicle.gd), or null on foot. While set, this node is
## carried to the seat every physics frame and walking is off.
var vehicle: Node3D
var drive_look_yaw := 0.0
var _walk_head_height := 0.0
var drive_hud: Control
## The view and boom length to go back to after getting out of a car (D-113).
var _view_before_car := false
var _boom_before_car := 0.0
var _prompt_flash := ""
var _prompt_flash_left := 0.0
## True while swimming in the pond (D-152), and where the freestyle stroke is.
var swimming := false
## True while stripped to underwear for the hot tub (D-190).
var underwear := false
var swim_phase := 0.0
var _water: Node
var _skeleton: Skeleton3D
var _hip_local := Vector3.ZERO
var _swim_time := 0.0
## False until the player first takes the mouse (or frees it with Esc).
var _took_control := false

func _ready() -> void:
	# Launch with the mouse free: a click or key press takes control (below). That
	# keeps the editor, tests and scripted runs from grabbing the user's mouse.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	drive_hud = DriveHud.new()
	$HUD.add_child(drive_hud)
	_set_body_layer(model)
	# Neither the spring arm nor the third-person ray (which starts behind the
	# player) should hit the player's own capsule.
	spring_arm.add_excluded_object(get_rid())
	tp_interact_ray.add_exception(self)
	interact_ray.add_exception(self)
	# Interact-only door bodies (shop_door.gd) live on layer 8.
	interact_ray.collision_mask |= 1 << 7
	tp_interact_ray.collision_mask |= 1 << 7
	for anim_name in LOOPING_ANIMS:
		if anim_player.has_animation(anim_name):
			anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	anim_player.play("Idle")
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty() and (skeletons[0] as Skeleton3D).find_bone("pelvis") >= 0:
		_skeleton = skeletons[0] as Skeleton3D
		var pelvis := _skeleton.find_bone("pelvis")
		var to_model := model.global_transform.affine_inverse() * _skeleton.global_transform
		_hip_local = to_model * _skeleton.get_bone_global_rest(pelvis).origin
	_set_tp_distance(spring_arm.spring_length)
	_apply_view()

func _set_body_layer(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = 1 << (BODY_LAYER - 1)
	for child in node.get_children():
		_set_body_layer(child)

func _set_tp_distance(distance: float) -> void:
	spring_arm.spring_length = clamp(distance, TP_MIN_DISTANCE, TP_MAX_DISTANCE)
	tp_interact_ray.target_position = Vector3(0, 0, -(spring_arm.spring_length + TP_RAY_EXTRA))

func _apply_view() -> void:
	camera.current = not third_person
	tp_camera.current = third_person
	interact_ray.enabled = not third_person
	tp_interact_ray.enabled = third_person
	# In a seat that shows the body (the hot tub, D-190), it shows in third
	# person and hides in first, where the camera is inside the head.
	if vehicle and vehicle.get("show_body"):
		model.visible = third_person

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not get_tree().paused:
		# A controller has no click to give the mouse back, so a button does.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event.is_action_pressed("ui_cancel"):
		# B on a controller is also ui_cancel (it closes menus); it must not
		# free the mouse, which a controller player has no way to recapture.
		if not event is InputEventJoypadButton:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_took_control = true
	elif not _took_control and event is InputEventKey and event.pressed and not event.echo:
		# First launch only: any key (that no menu used) takes the mouse; after Esc
		# it takes a click, so typing doesn't grab the mouse back.
		_took_control = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		# A click recaptures the mouse; scrolling over the window doesn't.
		var button := (event as InputEventMouseButton).button_index
		if button != MOUSE_BUTTON_WHEEL_UP and button != MOUSE_BUTTON_WHEEL_DOWN:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if event.is_action_pressed("toggle_view"):
		third_person = not third_person
		if vehicle and third_person:
			_set_tp_distance(DRIVE_TP_DISTANCE)
		_apply_view()
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		pass  # mouse released (Esc): the wheel shouldn't move the camera
	elif event.is_action_pressed("camera_zoom_out"):
		if third_person:
			_set_tp_distance(spring_arm.spring_length + TP_ZOOM_STEP)
		else:
			_set_tp_distance(DRIVE_TP_DISTANCE if vehicle else TP_MIN_DISTANCE)
			third_person = true
			_apply_view()
	elif event.is_action_pressed("camera_zoom_in") and third_person:
		if spring_arm.spring_length - TP_ZOOM_STEP < TP_MIN_DISTANCE - 0.01:
			third_person = false
			_apply_view()
		else:
			_set_tp_distance(spring_arm.spring_length - TP_ZOOM_STEP)

	if event.is_action_pressed("interact"):
		if vehicle:
			leave_vehicle()
		else:
			var target := _interact_target()
			if target:
				target.interact(self)

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn_view(event.relative * MOUSE_SENSITIVITY)

## Shows `text` in the prompt for a moment while driving (why E did nothing).
func _flash_prompt(text: String) -> void:
	_prompt_flash = text
	_prompt_flash_left = 1.5

## Turn the view with the controller's right stick, the same way the mouse does.
func _gamepad_look(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or get_tree().paused:
		return
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick == Vector2.ZERO:
		return
	_turn_view(GamepadMath.look_step(stick, delta))

## Turn the view by `step` radians (x right, y down): the body, or the head
## inside a car. Shared by the mouse and the controller's right stick.
func _turn_view(step: Vector2) -> void:
	if vehicle:
		drive_look_yaw = clamp(drive_look_yaw - step.x, -DRIVE_LOOK_LIMIT, DRIVE_LOOK_LIMIT)
	else:
		rotate_y(-step.x)
	head.rotate_x(-step.y)
	head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))

func _process(delta: float) -> void:
	_gamepad_look(delta)
	if vehicle:
		# Driving: the big yellow prompt gives way to a quiet readout (D-113).
		interact_prompt.visible = false
		_prompt_flash_left -= delta
		if vehicle.has_method("speed_mph"):
			drive_hud.show_drive(vehicle.speed_mph(), vehicle.engine_rpm if vehicle.has_engine else -1.0, _prompt_flash if _prompt_flash_left > 0.0 else "")
		else:
			drive_hud.hide_drive()
		return
	drive_hud.hide_drive()
	var target := _interact_target()
	interact_prompt.visible = target != null
	if target:
		interact_prompt.text = "E — " + target.get_interact_prompt()

## The nearest node under the crosshair that can be interacted with: the active
## view's ray collider or its closest ancestor with an `interact(actor)` method
## (e.g. gate.gd). In third person the ray starts at the camera behind the
## player, so a hit only counts if it is in front of the player's eyes and
## within reach (2.5m) of them.
func _interact_target() -> Node:
	if vehicle:
		return null
	if not third_person:
		return _interactable_at(interact_ray)
	# Third person: what the camera's crosshair is on, if it is within reach of
	# the player's eyes; failing that, whatever the player's own eyes look at.
	# The camera sits behind the player, so its ray often passes over a low car
	# or skims past a gate the player is standing right beside.
	if tp_interact_ray.is_colliding():
		var to_hit := tp_interact_ray.get_collision_point() - head.global_position
		if to_hit.length() <= 2.5 and to_hit.dot(-head.global_basis.z) > 0.0:
			var found := _interactable_of(tp_interact_ray.get_collider())
			if found:
				return found
	interact_ray.force_raycast_update()
	return _interactable_at(interact_ray)

## What the crosshair is on out to `reach` metres (capture mode's object
## notes, D-217): the active view's interact ray, cast from its camera much
## further, with the same layers (doors on layer 8 count) and skipping the
## player and the car they sit in. intersect_ray's result, or {} for nothing.
func crosshair_hit(reach: float) -> Dictionary:
	var ray := tp_interact_ray if third_person else interact_ray
	var cam := tp_camera if third_person else camera
	var exclude: Array[RID] = [get_rid()]
	if vehicle is CollisionObject3D:
		exclude.append((vehicle as CollisionObject3D).get_rid())
	return CaptureMath.ray_hit(get_world_3d().direct_space_state, cam.global_position, -cam.global_basis.z, reach, ray.collision_mask, exclude)

func _interactable_at(ray: RayCast3D) -> Node:
	return _interactable_of(ray.get_collider()) if ray.is_colliding() else null

func _interactable_of(collider: Object) -> Node:
	var node := collider as Node
	while node and not node.has_method("interact"):
		node = node.get_parent()
	return node

## Get into a car (vehicle.gd calls this from its `interact`): the player's
## capsule and body are switched off and the camera drops to the driver's eye.
func enter_vehicle(car: Node3D) -> void:
	_set_swimming(false)
	vehicle = car
	car.board(self)
	velocity = Vector3.ZERO
	drive_look_yaw = 0.0
	collision_shape.set_deferred("disabled", true)
	model.visible = false
	_walk_head_height = head.position.y
	head.position.y = car.eye_offset.y
	# Sit at the wheel: the driver's eye, not a boom hanging behind the seat
	# (which looked at the headrest). F still gives a chase view.
	_view_before_car = third_person
	_boom_before_car = spring_arm.spring_length
	third_person = false
	_apply_view()
	# The third-person camera boom starts inside the car, so ignore its body.
	spring_arm.add_excluded_object(car.get_rid())
	global_transform = car.seat_transform(0.0)

## Get out on the side of the car that has room, facing the way it points.
func leave_vehicle() -> void:
	var car := vehicle
	if not car.can_leave():
		_flash_prompt("Slow down to get out")
		return
	var found: Variant = car.find_exit_spot()
	if found == null:
		_flash_prompt("No room to get out")
		return
	var spot: Vector3 = found
	car.release()
	vehicle = null
	spring_arm.remove_excluded_object(car.get_rid())
	global_transform = Transform3D(Basis(Vector3.UP, car.global_rotation.y), spot)
	head.position.y = _walk_head_height
	head.rotation = Vector3.ZERO
	_set_tp_distance(_boom_before_car)
	third_person = _view_before_car
	_apply_view()
	model.visible = true
	model_yaw = 0.0
	collision_shape.set_deferred("disabled", false)

## Strip to underwear for the hot tub (D-190), or dress again: the body's
## skin-and-clothes surface becomes plain skin with dark boxer shorts at the
## hips, and the boots and cap are hidden. Off puts the clothes back.
func set_underwear(on: bool) -> void:
	var body_mesh := model.find_child("Forrest", true, false) as MeshInstance3D
	if body_mesh == null:
		return
	underwear = on
	for s in body_mesh.mesh.get_surface_count():
		body_mesh.set_surface_override_material(s, null)
	if not on:
		return
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec4 skin : source_color = vec4(0.86, 0.66, 0.53, 1.0);
uniform vec4 shorts : source_color = vec4(0.11, 0.14, 0.26, 1.0);
uniform float band_lo = 0.78;
uniform float band_hi = 1.02;
varying float height;
void vertex() { height = VERTEX.y; }
void fragment() {
	bool in_shorts = height > band_lo && height < band_hi;
	ALBEDO = in_shorts ? shorts.rgb : skin.rgb;
	ROUGHNESS = in_shorts ? 0.9 : 0.6;
}
"""
	var skin := ShaderMaterial.new()
	skin.shader = shader
	body_mesh.set_surface_override_material(0, skin)
	var hidden := StandardMaterial3D.new()
	hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hidden.albedo_color = Color(0, 0, 0, 0)
	# Surfaces 2 to 6 are the boots and the cap (surface 1 is the hair).
	for s in range(2, body_mesh.mesh.get_surface_count()):
		body_mesh.set_surface_override_material(s, hidden)

## Ground speed for the held keys: walking (Shift) wins over super sprinting
## (Ctrl) so holding both never speeds you up.
static func move_speed(walking: bool, super_sprinting: bool) -> float:
	if walking:
		return WALK_SPEED
	return SUPER_SPRINT_SPEED if super_sprinting else SPEED

func _physics_process(delta: float) -> void:
	if vehicle:
		global_transform = vehicle.seat_transform(drive_look_yaw)
		return
	_update_swimming()
	if swimming:
		_swim(delta)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Keep the stick's push (a light push is a slow walk); keys are already full length.
	var direction := transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	var speed := move_speed(Input.is_action_pressed("walk"), Input.is_action_pressed("super_sprint"))
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	_animate(input_dir, delta)

## Start or stop swimming as the water under the player gets deep or shallow.
func _update_swimming() -> void:
	if not is_instance_valid(_water):
		_water = get_tree().get_first_node_in_group("water")
	var depth: float = _water.water_depth_at(global_position.x, global_position.z) if _water else 0.0
	_set_swimming(SwimMath.is_swimming(depth, swimming))

func _set_swimming(on: bool) -> void:
	if on == swimming:
		return
	swimming = on
	anim_player.active = not on
	if on:
		swim_phase = 0.0
	else:
		# Stand the body back up; the animation player takes the bones again.
		model.rotation = Vector3(0.0, PI + model_yaw, 0.0)
		model.position = Vector3.ZERO
		if _skeleton:
			_skeleton.reset_bone_poses()

## Freestyle: float at the surface, move with the keys at stroke speed.
func _swim(delta: float) -> void:
	_swim_time += delta
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var slow := Input.is_action_pressed("walk")
	var fast := Input.is_action_pressed("super_sprint") and not slow
	var speed := SwimMath.swim_speed(slow, fast)
	velocity.x = direction.x * speed if direction else move_toward(velocity.x, 0, 4.0 * delta)
	velocity.z = direction.z * speed if direction else move_toward(velocity.z, 0, 4.0 * delta)
	var surface: float = _water.water_surface_at(global_position.x, global_position.z)
	velocity.y = SwimMath.float_velocity(global_position.y, SwimMath.float_y(surface, _swim_time)) if not is_nan(surface) else 0.0
	move_and_slide()
	swim_phase = SwimMath.advance_phase(swim_phase, delta, direction != Vector3.ZERO, fast)
	var target_yaw := atan2(-input_dir.x, -input_dir.y) if input_dir != Vector2.ZERO else 0.0
	model_yaw = lerp_angle(model_yaw, target_yaw, clamp(MODEL_TURN_RATE * delta, 0.0, 1.0))
	# Lie flat, rolling with the stroke, pivoting about the hips so the body
	# floats at the surface.
	var tilt := Basis(Vector3.UP, PI + model_yaw) * Basis(Vector3.RIGHT, SwimMath.BODY_PITCH) \
			* Basis(Vector3.UP, SwimMath.body_roll(swim_phase))
	model.basis = tilt.scaled(model.basis.get_scale())
	model.position = Vector3(0.0, SwimMath.DRAFT - 0.05, 0.0) - model.basis * _hip_local
	if _skeleton:
		SwimPose.apply(_skeleton, model, swim_phase)

## Face the body toward the movement direction (relative to the camera yaw) and
## pick the animation from ground speed / airborne state.
func _animate(input_dir: Vector2, delta: float) -> void:
	var target_yaw := 0.0
	if input_dir != Vector2.ZERO:
		target_yaw = atan2(-input_dir.x, -input_dir.y)
	model_yaw = lerp_angle(model_yaw, target_yaw, clamp(MODEL_TURN_RATE * delta, 0.0, 1.0))
	model.rotation.y = PI + model_yaw

	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		_play("Jump_Loop", 1.0)
	elif ground_speed > 3.0:
		_play("Sprint", min(ground_speed / SPRINT_ANIM_SPEED, MAX_ANIM_SPEED_SCALE))
	elif ground_speed > 0.2:
		_play("Walk", max(ground_speed / WALK_ANIM_SPEED, 0.5))
	else:
		_play("Idle", 1.0)

func _play(anim_name: String, speed_scale: float) -> void:
	if anim_player.current_animation != anim_name:
		anim_player.play(anim_name, 0.2)
	anim_player.speed_scale = speed_scale
