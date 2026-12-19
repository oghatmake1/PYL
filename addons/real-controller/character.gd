## A horror body-cam character controller with physics lagging, camera deadzones, and heavy head bob.
## Requires a CameraPivot (Node3D) and Camera3D as children, and a character mesh as a child node.
extends CharacterBody3D

enum CameraMode {
	FIRST_PERSON
}

## Node References
## -----------------------------------------------------------------------------
@onready var camera_pivot: Node3D = %CameraPivot
@onready var camera_3d: Camera3D = %Camera3D
@onready var character: Node3D = $character

## Movement Settings
## -----------------------------------------------------------------------------
@export_group("Movement")
@export_range(0.1, 20.0, 0.1, "or_greater") var speed: float = 3.5
@export_range(0.1, 10.0, 0.1, "or_greater") var walk_speed: float = 1.8
@export_range(0.1, 30.0, 0.1, "or_greater") var sprint_speed: float = 6.0
@export_range(1.0, 20.0, 0.1) var jump_velocity: float = 3.5
@export var can_walk: bool = true

## Push Physics Settings
## -----------------------------------------------------------------------------
@export_group("Push Physics")
## Force multiplier applied to pushed objects. Increase this for a stronger "shove".
@export_range(1.0, 100.0, 0.5) var push_force: float = 25.0

## Camera Settings
## -----------------------------------------------------------------------------
@export_group("Camera")
@export_range(0.0, 1.0, 0.001) var mouse_sensitivity: float = 0.003
@export var controller_support: bool = true
@export_range(0.1, 10.0, 0.1) var controller_sensitivity: float = 1.5
@export_range(0.0, 1.57, 0.01) var tilt_limit: float = deg_to_rad(80)
@export_range(0.1, 50.0, 0.1) var rotation_speed: float = 10.0
@export var camera_mode: CameraMode = CameraMode.FIRST_PERSON
@export_range(0.0, 10.0, 0.1) var camera_distance: float = 3.5
@export_range(1.0, 20.0, 0.1) var camera_transition_speed: float = 8.0
@export var allow_camera_mode_switch: bool = false

## Body-Cam Horror Rig Settings
## -----------------------------------------------------------------------------
@export_group("Horror Body Cam Aesthetic")
## Matches the actual stride loop distance defined in your project
@export var footstep_distance: float = 2.0
@export var camera_bob_amplitude: float = 0.09      
@export var physical_tilt_angle: float = 0.08       

@export_subgroup("Horror Cam Lag & Inertia")
@export_range(1.0, 20.0, 0.1) var camera_follow_speed: float = 7.0 
@export_range(0.0, 0.5, 0.01) var look_deadzone: float = 0.15

var input_dir: Vector2 = Vector2.ZERO
var input_strength: float = 0.0
var direction: Vector3 = Vector3.ZERO
var is_sprinting: bool = false
var is_walking: bool = false
var is_jumping: bool = false
var frozen: bool = false

var target_camera_distance: float = 3.5
var is_transitioning_camera: bool = false

# Horror Cam internal tracking parameters
var t_bob: float = 0.0
@onready var default_cam_pos: Vector3 = camera_3d.transform.origin
@onready var ray: RayCast3D = $CameraPivot/Camera3D/RayCast3D
# Target rotations to simulate lagging camera physics
var target_pivot_rotation_y: float = 0.0
var target_pivot_rotation_x: float = 0.0
@export_group("Pickup")
@export_range(1.0, 100.0, 0.5) var pickup_strength: float = 15.0
@export_range(0.0, 20.0, 0.1) var held_damping: float = 8.0

var held_body: RigidBody3D = null
var held_body_previous_damp: float = 0.0
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	target_camera_distance = 0.0 if camera_mode == CameraMode.FIRST_PERSON else camera_distance
	if character:
		character.visible = false
	target_pivot_rotation_y = camera_pivot.rotation.y
	target_pivot_rotation_x = camera_pivot.rotation.x

func _physics_process(delta: float) -> void:
	_handle_gravity_and_jump(delta)
	_handle_controller_camera(delta)

	if frozen:
		handle_frozen_movement()
		move_and_slide()
		_handle_rigid_body_collisions()
		_handle_bodycam_motion(delta) 
		return

	_handle_movement_input()
	_apply_movement()
	move_and_slide()
	
	_handle_rigid_body_collisions()
	_handle_bodycam_motion(delta)

func handle_frozen_movement() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	input_dir = Vector2.ZERO
	is_sprinting = false
	is_walking = false

func _handle_gravity_and_jump(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
		is_jumping = velocity.y > 0
	else:
		is_jumping = false

	if not frozen and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		is_jumping = true

func _handle_movement_input() -> void:
	input_dir = -Input.get_vector("right", "left", "backward", "forward")
	input_strength = minf(input_dir.length(), 1.0)
	
	var camera_basis = Transform3D(Basis(Vector3.UP, camera_pivot.rotation.y), Vector3.ZERO).basis
	direction = (camera_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

func _handle_character_rotation(delta: float) -> void:
	if camera_mode == CameraMode.FIRST_PERSON:
		return
	character.rotation.y = lerp_angle(character.rotation.y, camera_pivot.rotation.y + PI, rotation_speed * delta)

func _handle_controller_camera(delta: float) -> void:
	if not controller_support or frozen:
		return
	if not InputMap.has_action("look_left") or not InputMap.has_action("look_right"):
		return
	var look_dir = Input.get_vector("look_left", "look_right", "look_down", "look_up")
	if look_dir != Vector2.ZERO:
		target_pivot_rotation_y -= look_dir.x * controller_sensitivity * delta
		target_pivot_rotation_x += look_dir.y * controller_sensitivity * delta
		target_pivot_rotation_x = clampf(target_pivot_rotation_x, -tilt_limit, tilt_limit)

func _update_camera_mode() -> void:
	if camera_mode == CameraMode.FIRST_PERSON:
		target_camera_distance = 0.0
	else:
		target_camera_distance = camera_distance

func _apply_movement() -> void:
	var is_moving = input_dir != Vector2.ZERO and is_on_floor()
	is_sprinting = Input.is_action_pressed("sprint") and is_moving and not Input.is_action_pressed("walk")
	is_walking = Input.is_action_pressed("walk") and is_moving and not Input.is_action_pressed("sprint") and can_walk
	
	var current_speed: float = speed
	if is_sprinting:
		current_speed = sprint_speed
	elif is_walking and can_walk:
		current_speed = walk_speed
	
	if direction:
		velocity.x = direction.x * current_speed * input_strength
		velocity.z = direction.z * current_speed * input_strength
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

## Cycles through active collisions to locate physical objects and apply dynamic momentum.
func _handle_rigid_body_collisions() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		
		# Confirm the target is an active physics entity
		if collider is RigidBody3D:
			# Direction pointing straight away from the character body's contact plane
			var push_direction := -collision.get_normal()
			
			# Strip out vertical velocity so running against a box doesn't lift it up
			push_direction.y = 0.0
			push_direction = push_direction.normalized()
			
			# Base force calculation on current player momentum in the pushing plane
			var lateral_velocity := Vector3(velocity.x, 0.0, velocity.z)
			var speed_current := lateral_velocity.length()
			
			# Scale applied momentum against player input speed rather than raw frame delta
			# to prevent physics objects from instantly halting or clipping during wall friction.
			var impulse_vector := push_direction * speed_current * push_force
			
			# Calculate exact localized spatial position where contact was introduced
			var contact_offset: Vector3 = collision.get_position() - collider.global_position


			# Execute the physical push at the target's relative point of collision
			collider.apply_impulse(impulse_vector, contact_offset)

func _handle_bodycam_motion(delta: float) -> void:
	# Camera rotation lag
	camera_pivot.rotation.y = lerp_angle(
		camera_pivot.rotation.y,
		target_pivot_rotation_y,
		delta * camera_follow_speed
	)

	camera_pivot.rotation.x = lerp(
		camera_pivot.rotation.x,
		target_pivot_rotation_x,
		delta * camera_follow_speed
	)

	var horizontal_velocity := Vector3(
		velocity.x,
		0.0,
		velocity.z
	)

	var speed_current := horizontal_velocity.length()

	# Distance based head bob
	var target_camera_pos := default_cam_pos

	if speed_current > 0.1 and is_on_floor():
		var bob_frequency := (
			speed_current / footstep_distance
		) * PI * 2.0

		t_bob += delta * bob_frequency
		var step := sin(t_bob)

		# Step impact
		target_camera_pos.y += (
			abs(step) *
			-camera_bob_amplitude
		)

		# Body sway
		target_camera_pos.x += (
			cos(t_bob * 0.5) *
			camera_bob_amplitude *
			0.5
		)
	else:
		t_bob = 0.0

	camera_3d.position = camera_3d.position.lerp(
		target_camera_pos,
		delta * 12.0
	)

	# Physical camera roll
	var target_roll := (
		-input_dir.x *
		physical_tilt_angle
	)

	if is_sprinting:
		target_roll *= 1.5

	camera_3d.rotation.z = lerp(
		camera_3d.rotation.z,
		target_roll,
		delta * 5.0
	)

	# Small handheld camera shake
	var shake_amount := speed_current * 0.002

	if is_sprinting:
		shake_amount *= 2.0

	camera_3d.rotation.y = lerp(
		camera_3d.rotation.y,
		randf_range(
			-shake_amount,
			shake_amount
		),
		delta * 10.0
	)

func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return

	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		
		target_pivot_rotation_x -= event.relative.y * mouse_sensitivity
		target_pivot_rotation_x = clampf(target_pivot_rotation_x, -tilt_limit, tilt_limit)
		target_pivot_rotation_y += -event.relative.x * mouse_sensitivity
		#pass
func _input(event: InputEvent) -> void:
	if InputMap.has_action("camera_mode_switch") and event.is_action_pressed("camera_mode_switch") and allow_camera_mode_switch:
		_update_camera_mode()
