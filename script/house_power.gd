extends Timer

const CRACKLE := preload("res://assets/audio/house/short_circuit.ogg")
const TRIP := preload("res://assets/audio/house/breaker_trip.ogg")
const RESTORE := preload("res://assets/audio/house/power_return.ogg")

@onready var house = $"../NavigationRegion3D/Abandoned_House"
@onready var player = $"../Player"
@onready var sound: AudioStreamPlayer = $ElectricalSound
var sequence: Tween
var last_outage := false


func _ready() -> void:
	timeout.connect(_trigger)
	player.jumpscare_started.connect(_cancel)
	start(randf_range(14.0, 24.0))


func _trigger() -> void:
	if not player.controls_enabled:
		return
	if Transition.visible or player.inventory_open:
		start(5.0)
		return
	last_outage = not last_outage and randf() < 0.35
	_fault(last_outage)


func _fault(outage: bool) -> void:
	# Match the two voltage dips to the bursts in short_circuit.ogg.
	_play(CRACKLE)
	house.set_house_power(randf_range(0.12, 0.35))
	sequence = create_tween()
	sequence.tween_callback(house.set_house_power.bind(0.85)).set_delay(0.14)
	sequence.tween_callback(house.set_house_power.bind(0.08)).set_delay(0.24)
	if outage:
		sequence.tween_callback(_trip).set_delay(0.28)
		sequence.tween_callback(_restore).set_delay(randf_range(4.0, 8.0))
	else:
		sequence.tween_callback(house.set_house_power.bind(1.0)).set_delay(0.28)
	start(randf_range(32.0, 62.0))


func _trip() -> void:
	house.set_house_power(0.0)
	_play(TRIP)


func _restore() -> void:
	house.set_house_power(1.0)
	_play(RESTORE)


func _play(clip: AudioStream) -> void:
	sound.stream = clip
	sound.play()


func _cancel() -> void:
	stop()
	if sequence and sequence.is_valid():
		sequence.kill()
		house.set_house_power(1.0)
	sound.stop()
