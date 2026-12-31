extends AudioStreamPlayer3D

enum Sound { WHISPER, CREAK, KNOCK }

const CLIPS := [
	[preload("res://assets/audio/house/whisper1.ogg"), preload("res://assets/audio/house/whisper2.ogg")],
	[preload("res://assets/audio/house/creak1.ogg"), preload("res://assets/audio/house/creak2.ogg")],
	[preload("res://assets/audio/house/knock1.ogg"), preload("res://assets/audio/house/knock2.ogg")],
]

@onready var player = $"../Player"
var previous := -1


func _ready() -> void:
	# Start at different points each run. The drips stay fixed as one-shots move.
	for layer in [$NightDraft, $CellarDrips]:
		layer.play(randf() * layer.stream.get_length())
	player.jumpscare_started.connect(_silence)


func _silence() -> void:
	$NightDraft.stop()
	$CellarDrips.stop()
	stop()


func play_event(whisper: bool) -> void:
	var kind := Sound.WHISPER if whisper else randi_range(Sound.CREAK, Sound.KNOCK)
	if not whisper and kind == previous:
		kind = Sound.KNOCK if kind == Sound.CREAK else Sound.CREAK
	previous = kind

	# Leave the sound at its source as the listener moves or turns.
	var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	match kind:
		Sound.WHISPER:
			var behind: Vector3 = player.camera.global_basis.z.rotated(Vector3.UP, randf_range(-0.65, 0.65))
			global_position = player.camera.global_position + behind * 1.4
			unit_size = 1.4
			volume_db = -13.0
		Sound.CREAK:
			global_position = player.global_position + side * randf_range(2.0, 4.0)
			unit_size = 3.0
			volume_db = -12.0
		Sound.KNOCK:
			global_position = player.camera.global_position + side * randf_range(8.0, 12.0)
			unit_size = 8.0
			volume_db = -9.0
	stream = CLIPS[kind].pick_random()
	pitch_scale = randf_range(0.89, 1.04)
	play()
