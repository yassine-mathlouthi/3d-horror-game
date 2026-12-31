extends RefCounted

signal stepped

const PLAYER := [
	preload("res://assets/audio/steps/wood_footstep.1.ogg"),
	preload("res://assets/audio/steps/wood_footstep.2.ogg"),
]
const ENEMY := [
	preload("res://assets/audio/steps/hard_footstep.1.ogg"),
	preload("res://assets/audio/steps/hard_footstep.2.ogg"),
	preload("res://assets/audio/steps/hard_footstep.3.ogg"),
]

var body: CharacterBody3D
var audio: AudioStreamPlayer3D
var remaining := 0.15


func _init(actor: CharacterBody3D, enemy := false) -> void:
	body = actor
	var sounds := AudioStreamRandomizer.new()
	sounds.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	sounds.random_pitch = 1.025
	for sample in (ENEMY if enemy else PLAYER):
		sounds.add_stream(-1, sample)

	audio = AudioStreamPlayer3D.new()
	audio.name = "Footsteps"
	audio.bus = &"Effects"
	audio.stream = sounds
	audio.unit_size = 4.0 if enemy else 2.0
	audio.max_distance = 18.0
	audio.panning_strength = 1.0 if enemy else 0.0
	audio.max_db = -10.0 if enemy else -16.0
	body.add_child(audio)


# Call after move_and_slide so collisions and gravity don't count as steps.
func advance(stride: float, volume_db: float) -> void:
	var motion := body.get_position_delta()
	var distance := Vector2(motion.x, motion.z).length()
	if not body.is_on_floor() or distance < 0.0001:
		remaining = 0.15
		return
	remaining -= distance
	if remaining <= 0.0:
		remaining += stride
		audio.volume_db = volume_db
		audio.play()
		stepped.emit()
