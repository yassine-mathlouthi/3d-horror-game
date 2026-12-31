extends AnimatableBody3D

var is_open := false
var moving := false
var _closed_yaw: float


func _ready() -> void:
	_closed_yaw = rotation.y


func interact_from(actor: CharacterBody3D) -> void:
	if moving:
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
	swing.tween_property(self, "rotation:y", target, 0.65)
	await swing.finished
	is_open = not is_open
	moving = false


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
