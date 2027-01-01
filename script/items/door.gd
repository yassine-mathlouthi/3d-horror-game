extends AnimatableBody3D

signal unlocked
signal exit_requested
var exit_ready := false

const CREAK := preload("res://assets/audio/doors/creak.ogg")
const LATCH := preload("res://assets/audio/doors/latch.ogg")
const SWING_TIME := 0.65

var _audio := AudioStreamPlayer3D.new()
var is_open := false
var moving := false
var required_key := ""
var blocked_prompt := ""
var _closed_yaw: float


func _ready() -> void:
	_closed_yaw = rotation.y
	_audio.bus = &"Effects"
	_audio.unit_size = 2.0
	_audio.max_distance = 14.0
	_audio.max_db = -9.0
	add_child(_audio)


func use_by_player(actor: CharacterBody3D) -> void:
	if not blocked_prompt.is_empty():
		return
	if exit_ready:
		if Inventory.is_equipped(required_key):
			exit_requested.emit()
		else:
			_play(LATCH)
		return
	if not moving:
		get_tree().call_group(&"hunters", &"hear_noise", actor.global_position, 8.0)
	if not required_key.is_empty():
		if not Inventory.is_equipped(required_key):
			_play(LATCH)
			return
		required_key = ""
		unlocked.emit()
	interact_from(actor)


func close_unseen(actor: CharacterBody3D) -> bool:
	if moving or not is_open or _threshold_occupied():
		return false
	# Leave the entire arc clear, including the hinge side of the door.
	for body in get_tree().get_nodes_in_group(&"hunters") + [actor]:
		if global_position.distance_to(body.global_position) < 1.85:
			return false
	interact_from(actor)
	return moving


func interact_from(actor: CharacterBody3D) -> void:
	if moving or exit_ready or not required_key.is_empty() or not blocked_prompt.is_empty():
		return
	var target := _closed_yaw
	if not is_open:
		# Swing away from the actor on either side of the threshold.
		target += PI / 2.0 if to_local(actor.global_position).z >= 0.0 else -PI / 2.0
	elif _threshold_occupied():
		return
	moving = true
	var swing := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	swing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(self, "rotation:y", target, SWING_TIME)
	if is_open:
		# The latch impact occurs 80 ms into the recording.
		swing.parallel().tween_callback(_play.bind(LATCH)).set_delay(SWING_TIME - 0.08)
	else:
		_play(CREAK)
	await swing.finished
	is_open = not is_open
	moving = false


func _play(sound: AudioStream) -> void:
	_audio.stream = sound
	_audio.volume_db = -13.0 if sound == CREAK else -10.0
	_audio.pitch_scale = randf_range(0.96, 1.03)
	_audio.play()


func _threshold_occupied() -> bool:
	var collider := get_child(0) as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.exclude = [get_rid()]
	query.margin = 0.04
	query.transform = Transform3D(Basis(Vector3.UP, _closed_yaw), global_position) * collider.transform
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		if hit.collider is CharacterBody3D:
			return true
	return false
