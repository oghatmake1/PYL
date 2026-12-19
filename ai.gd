extends CharacterBody3D

@export var speed := 5.0

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var target: Node3D = $"/Character/Node3D"

func _physics_process(delta: float) -> void:
	agent.target_position = target.global_position

	if agent.is_navigation_finished():
		velocity = Vector3.ZERO
		return

	var next_pos = agent.get_next_path_position()

	var direction = next_pos - global_position
	direction.y = 0
	direction = direction.normalized()

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	move_and_slide()
