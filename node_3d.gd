extends Node3D

func _ready() -> void:
	get_viewport().size = DisplayServer.screen_get_size()
	print($Hud/TextureRect.size)
	#preload("res://node_3ds.tscn")

var a = 0.0
var mult = randf_range(1, 1.5)
var tbool = false
@export var next_level_timer = 1
func _process(delta: float) -> void:	
	a += delta
	if 1: #debug purposes
		if a >= next_level_timer*mult and get_node_or_null("NavigationRegion3D/collision"):
			$NavigationRegion3D/collision.queue_free()
			$Character/Node3D.queue_free()
			$br/StaticBody3D/CollisionShape3D.queue_free()
			await get_tree().create_timer(1).timeout
			get_tree().change_scene_to_file("res://node_3ds.tscn")


func _on_area_3d_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void: if event is InputEventMouseButton and event.pressed: if event.button_index == MOUSE_BUTTON_LEFT: print("Clicked the 3D object!")
