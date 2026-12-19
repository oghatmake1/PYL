extends AudioStreamPlayer3D

@export var stinger: AudioStream
@export var loop_stream: AudioStream
@export var release_stream: AudioStream

@export var stinger_done: bool



func start() -> void:
	self.stream = stinger
	self.play()
	await self.finished
	stinger_done = true
	self.stream = loop_stream
	self.play()


func release() -> void:
	self.stop()

	self.stream = release_stream
	self.play()
