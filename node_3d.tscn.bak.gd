extends Node3D

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var target: Node3D = $"../Character/Node3D"

@export var pathfinding_enabled := true
@export var speed := 5.0
## How fast the character rotates toward the target direction
@export var rotation_speed := 10.0

func _physics_process(delta: float) -> void:
	if not pathfinding_enabled or target == null:
		return

	agent.target_position = target.global_position

	if agent.is_navigation_finished():
		return

	var next_position := agent.get_next_path_position()
	
	# 1. Rotate without touching scale
	_rotate_towards_target(next_position, delta)
	
	# 2. Physical movement
	global_position = global_position.move_toward(next_position, speed * delta)

func _rotate_towards_target(next_position: Vector3, delta: float) -> void:
	var direction := (next_position - global_position).normalized()
	direction.y = 0.0
	
	if direction.length_squared() > 0.001:
		# Create a temporary basis facing the target direction
		var target_basis := Basis.looking_at(direction, Vector3.UP)
		
		# Convert both current and target rotations to Quaternions
		var current_quat := global_transform.basis.get_rotation_quaternion()
		var target_quat := target_basis.get_rotation_quaternion()
		
		# Smoothly interpolate only the rotation angles
		var next_quat := current_quat.slerp(target_quat, rotation_speed * delta)
		
		# Apply the new rotation while keeping your custom scale perfectly intact
		global_transform.basis = Basis(next_quat).scaled(global_transform.basis.get_scale())
