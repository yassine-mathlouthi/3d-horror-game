@abstract
extends StaticBody3D

signal landed

const PICKUP_LAYER := 4
const THROW_SPEED := 5.5
const SURFACE_GAP := 0.025

var _velocity: Vector3
var _gravity: Vector3
var _flight_query: PhysicsRayQueryParameters3D
var _flight_time := 0.0


func _ready() -> void:
	collision_layer = PICKUP_LAYER
	set_physics_process(false)


func collect(item_name: String, icon: Texture2D, view: PackedScene) -> void:
	if not visible or Inventory.has_item(item_name):
		return
	set_physics_process(false)
	_flight_query = null
	collision_layer = 0
	hide()
	Inventory.add_item(item_name, icon, view, self)


func launch(origin: Vector3, direction: Vector3, player: CharacterBody3D) -> void:
	_flight_time = 0.0
	_gravity = player.get_gravity()
	_velocity = direction * THROW_SPEED + Vector3.UP * 1.3
	_flight_query = PhysicsRayQueryParameters3D.create(origin, origin, 1, [player.get_rid(), get_rid()])
	global_position = origin
	show()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_flight_time += delta
	if _flight_time > 3.0:
		# Recover progression items thrown into a gap outside the level.
		interact()
		return
	_velocity += _gravity * delta
	_flight_query.from = global_position
	var step := _velocity * delta
	# Some imported floor colliders have a 100x scale and miss very short rays.
	# Probe farther, but only resolve impacts inside this physics step.
	_flight_query.to = global_position + step.normalized() * maxf(2.0, step.length())
	var hit := get_world_3d().direct_space_state.intersect_ray(_flight_query)
	if hit.is_empty() or global_position.distance_squared_to(hit.position) > step.length_squared():
		global_position += step
		rotate_y(7.0 * delta)
		return
	var normal: Vector3 = hit.normal
	global_position = hit.position + normal * SURFACE_GAP
	if normal.y < 0.55:
		_velocity = _velocity.bounce(normal) * 0.32
		return
	set_physics_process(false)
	_flight_query = null
	collision_layer = PICKUP_LAYER
	landed.emit()
	get_tree().call_group(&"hunters", &"hear_noise", global_position, 15.0)


@abstract func interact() -> void
