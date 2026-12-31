extends AudioStreamPlayer3D

enum Sound { WHISPER, CREAK, KNOCK }

const CLIPS := [
	[preload("res://assets/audio/house/whisper1.ogg"), preload("res://assets/audio/house/whisper2.ogg")],
	[preload("res://assets/audio/house/creak1.ogg"), preload("res://assets/audio/house/creak2.ogg")],
	[preload("res://assets/audio/house/knock1.ogg"), preload("res://assets/audio/house/knock2.ogg")],
]

@onready var player = $"../Player"
@onready var timer: Timer = $Interval
var previous := -1


func _ready() -> void:
	# Start at different points each run. The drips stay fixed as one-shots move.
	for layer in [$NightDraft, $CellarDrips]:
		layer.play(randf() * layer.stream.get_length())
	timer.timeout.connect(_play_event)
	player.jumpscare_started.connect(_silence)
	timer.start(randf_range(7.0, 13.0))


func _silence() -> void:
	timer.stop()
	$NightDraft.stop()
	$CellarDrips.stop()
	stop()


func _play_event() -> void:
	if not player.controls_enabled:
		return
	if Transition.visible or player.inventory_open:
		timer.start(4.0)
		return

	var kind := randi_range(0, CLIPS.size() - 1)
	if kind == previous:
		kind = (kind + randi_range(1, CLIPS.size() - 1)) % CLIPS.size()
	previous = kind

	# Leave the sound at its source as the listener moves or turns.
	var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	match kind:
		Sound.WHISPER:
			var behind: Vector3 = player.global_basis.z.rotated(Vector3.UP, randf_range(-1.1, 1.1))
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
	timer.start(randf_range(15.0, 34.0))
