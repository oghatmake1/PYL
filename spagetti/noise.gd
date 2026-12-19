extends TextureRect

func _process(delta: float) -> void:
	self.texture.noise.seed += randi_range(1,200)
	if self.texture.noise.seed >= 348053:
		self.texture.noise.seed = 0
