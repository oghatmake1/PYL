extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

var fir = false
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Input.is_key_pressed(KEY_8) and not fir:
		fir = true
	if fir and Input.is_key_pressed(KEY_6):
		get_tree().change_scene_to_file("res://rule 86.tscn")
	if fir and (Input.is_anything_pressed() and not Input.is_key_pressed(KEY_8)):
		fir = false
	if (Input.is_key_pressed(KEY_EXCLAM)) or (Input.is_key_pressed(KEY_SHIFT) and Input.is_key_pressed(KEY_1)) :
		get_tree().change_scene_to_file("res://node_3ds.tscn")
		


func _exit() -> void:
	get_tree().quit()

func _play() -> void:
	$Label.show()
	get_tree().change_scene_to_file("res://node_3d.tscn")
