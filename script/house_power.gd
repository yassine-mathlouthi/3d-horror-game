extends Node

const CRACKLE := preload("res://assets/audio/house/short_circuit.ogg")
const TRIP := preload("res://assets/audio/house/breaker_trip.ogg")
const RESTORE := preload("res://assets/audio/house/power_return.ogg")

@onready var house = $"../NavigationRegion3D/Abandoned_House"
@onready var player = $"../Player"
@onready var sound: AudioStreamPlayer = $ElectricalSound
@onready var world: WorldEnvironment = $"../Environment/WorldEnvironment"
@onready var moon: DirectionalLight3D = world.get_node("DirectionalLight3D")
@onready var normal: Environment = world.environment
@onready var blackout: Environment = normal.duplicate()
@onready var moon_energy := moon.light_energy
var sequence: Tween
var last_outage := false


func _ready() -> void:
	blackout.ambient_light_energy = 0.003
	blackout.background_energy_multiplier = 0.002
	blackout.fog_light_energy = 0.0
	blackout.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	player.jumpscare_started.connect(_cancel)


func malfunction(strength: float) -> void:
	if sequence and sequence.is_valid():
		return
	last_outage = not last_outage and randf() < lerpf(0.18, 0.62, strength)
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
		sequence.tween_callback(_restore).set_delay(randf_range(25.0, 40.0))
	else:
		sequence.tween_callback(house.set_house_power.bind(1.0)).set_delay(0.28)


func _trip() -> void:
	_set_blackout(true)
	_play(TRIP)


func _restore() -> void:
	_set_blackout(false)
	_play(RESTORE)


func _set_blackout(active: bool) -> void:
	house.set_house_power(0.0 if active else 1.0)
	world.environment = blackout if active else normal
	moon.light_energy = 0.0 if active else moon_energy
	get_tree().set_group(&"paper_props", &"shaded", active)


func _play(clip: AudioStream) -> void:
	sound.stream = clip
	sound.play()


func _cancel() -> void:
	if sequence and sequence.is_valid():
		sequence.kill()
		_set_blackout(false)
	sound.stop()
