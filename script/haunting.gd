extends Node3D

# One clock for the house. Scene pauses, hiding and menus cannot build a backlog.
@onready var player = $"../Player"
@onready var hunter = $"../NavigationRegion3D/enemy"
@onready var house = $"../NavigationRegion3D/Abandoned_House"
@onready var doors := $"../Doors".get_children()
@onready var keys := $"../Items".get_children()
@onready var phone := $Telephone
@onready var radio := $Radio
@onready var mirror := $Mirror
@onready var subtitle = $Overlay/Subtitle

var discoveries := {}
var clock := 0.0
var quiet_until := 0.0
var next_check := 0.0
var next_sound := 0.0
var next_fault := 0.0
var next_whisper := 0.0
var next_ring := INF
var calls: Array[String] = []
var next_plea := 0.0
var plea := AudioStreamPlayer3D.new()
var next_watch := 0.0
var next_reflection := 0.0
var next_close := 0.0
var close_until := 0.0
var dark_since := -1.0
var captions: Tween


func _ready() -> void:
	plea.bus = &"Effects"
	plea.unit_size = 4
	plea.max_distance = 15
	plea.position.y = 1.5
	hunter.add_child(plea)
	set_physics_process(false)
	Inventory.changed.connect(_check_keys)
	for door in doors:
		if not door.required_key.is_empty():
			door.unlocked.connect(_discover.bind(door.name))
	phone.answered.connect(_answer)
	player.jumpscare_started.connect(_stop)


func begin() -> void:
	schedule_call("call1")
	radio.cooldown = 5.0
	next_sound = randf_range(10, 18)
	next_fault = randf_range(19, 32)
	set_physics_process(true)


func schedule_call(id: String) -> void:
	calls.append(id)
	if phone.ringing or calls.size() > 1:
		return
	next_ring = clock + 1.2
	quiet_until = clock
	radio.cooldown = clock + 15.0


func _stop() -> void:
	set_physics_process(false)
	phone.silence()
	plea.stop()
	radio.silence()
	if captions:
		captions.kill()
	subtitle.hide()


func _check_keys() -> void:
	for key in keys:
		if Inventory.has_item(key.key_name) and not discoveries.has(key.key_name):
			_discover(key.key_name)


func discover_evidence(id: String) -> void:
	_discover(StringName("evidence_" + id))


func _discover(id: StringName) -> void:
	discoveries[id] = true
	close_until = clock + 44.0
	next_close = maxf(next_close, clock + randf_range(2, 5))
	next_fault = minf(next_fault, clock + randf_range(14, 23))


func _answer() -> void:
	if not discoveries.has(&"call"):
		_discover(&"call")
	radio.silence()
	quiet_until = clock + 12.0
	if not calls.is_empty():
		next_ring = quiet_until
	if captions:
		captions.kill()
	subtitle.hide()


func _physics_process(delta: float) -> void:
	if not player.controls_enabled or player.inventory_open or Transition.visible:
		return
	clock += delta
	if clock < next_check:
		return
	next_check = clock + 0.25
	if player.hiding:
		dark_since = -1.0
		return
	var dark: bool = not player.flashlight.visible and house.is_dark_at(player.camera.global_position)
	if not dark:
		dark_since = -1.0
	elif dark_since < 0:
		dark_since = clock
	if clock < quiet_until or phone.receiver.playing:
		return
	if radio.speaker.playing:
		return
	if clock >= next_ring:
		phone.ring(calls.pop_front())
		subtitle.write("[ A telephone rings in the downstairs hall ]")
		captions = create_tween()
		captions.tween_callback(subtitle.hide).set_delay(3.8)
		next_ring = INF
		quiet_until = clock + 17.0
		return
	if next_ring - clock < 4.0:
		return
	if hunter.current_state == hunter.EnemyState.CHASE and clock >= next_plea:
		plea.stream = preload("res://script/story/voice.gd").clip("plea")
		plea.play()
		next_plea = clock + randf_range(32, 55)
		quiet_until = clock + 5.0
		return
	var strength := minf(1.0, discoveries.size() / 5.0)
	var pace := lerpf(1.0, 0.56, strength)
	if clock >= next_reflection and mirror.in_view:
		mirror.distort()
		next_reflection = clock + randf_range(65, 95) * pace
	elif clock >= next_watch and _near_discovery() and hunter.try_watch(randf_range(2.2, 3.9)):
		next_watch = clock + randf_range(60, 90) * pace
	elif clock >= next_close and clock < close_until and _close_door():
		close_until = 0.0
		next_close = clock + 28.0
	elif not phone.ringing and clock >= radio.cooldown and radio.station < radio.available() and player.global_position.distance_to(radio.global_position) < 6.0:
		radio.transmit()
	elif not phone.ringing and clock >= next_whisper and dark_since >= 0 and clock - dark_since > 3.0:
		radio.transmit(true)
		next_whisper = clock + randf_range(38, 62) * pace
	elif clock >= next_fault:
		$"../HousePower".malfunction(strength)
		next_fault = clock + randf_range(40, 65) * pace
		quiet_until = clock + 10.0
	elif clock >= next_sound:
		$"../HouseAmbience".play_event()
		next_sound = clock + randf_range(24, 43) * pace
	else:
		return
	quiet_until = maxf(quiet_until, clock + randf_range(8, 13) * pace)


func _near_discovery() -> bool:
	var at: Vector3 = player.global_position
	for clue in get_tree().get_nodes_in_group(&"evidence"):
		if not discoveries.has("evidence_" + clue.id) and at.distance_to(clue.global_position) < 3.0:
			return true
	for key in keys:
		if not discoveries.has(key.key_name) and at.distance_to(key.global_position) < 4.5:
			return true
	for door in doors:
		if not door.required_key.is_empty() and at.distance_to(door.global_position) < 3.5:
			return true
	return false


func _close_door() -> bool:
	for door in doors:
		if not door.is_open or player.global_position.distance_to(door.global_position) > 10.0:
			continue
		if door.close_unseen(player):
			return true
	return false
