extends Node3D

var corridors = 7
var tbooltwo = false #electric boogaloo
var corridorlength = 279
func _ready() -> void:
	preload("res://run.tscn")
	for i in range(1, corridors):
		var b = $Run2.duplicate()
		b.global_position.z = i * corridorlength 
		add_child(b)
	var c = $Run3.duplicate()
	c.global_position.z = corridors*corridorlength
	$Character/AudioStreamPlayer3D4.start()
func _process(_delta: float) -> void:
	if $Character/AudioStreamPlayer3D4.stinger_done and not tbooltwo:
		var speed = 20 * (0.84 / $Character/AudioStreamPlayer3D4.pitch_scale)
		$Character.speed = speed
		$Character.sprint_speed = speed
		tbooltwo = true
	if $Run3/Run3/Sketchfab_Scene.global_position.distance_to($Character.global_position) <= 3:
		get_tree().quit()
