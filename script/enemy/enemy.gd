extends CharacterBody3D

const Door := preload("res://script/items/door.gd")

## The three behaviours available to the enemy.
enum EnemyState {
	PATROL,
	CHASE,
	SEARCH,
}

@export_group("References")
@export var player_path: NodePath

@export_group("Movement")
@export var walking_speed := 1.5
@export var chasing_speed := 2.2
@export var turn_speed := 8.0
@export var arrival_distance := 0.8
@export var model_faces_positive_z := false

@export_group("Patrol")
@export var patrol_wait_time := 1.5

@export_group("Vision")
@export var vision_distance := 18.0
@export_range(1.0, 179.0, 1.0) var vision_angle_degrees := 75.0
@export var eye_height := 1.6
@export var automatic_detection_distance := 1.5
@export var lose_sight_delay := 2.5
@export_flags_3d_physics var vision_collision_mask := 1

@export_group("Search")
@export var search_duration := 10.0
@export var search_point_wait_time := 1.0
@export var search_radius := 8.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

var player: Node3D
var current_state := EnemyState.PATROL
var patrol_points: Array[Node3D] = []
var current_destination := Vector3.ZERO
var last_known_player_position := Vector3.ZERO
var time_without_seeing_player := 0.0
var state_timer := 0.0
var wait_timer := 0.0
var last_patrol_point: Node3D
var random := RandomNumberGenerator.new()

@export_group("Jumpscare")
@export var catch_distance := 1.35
@export var catch_height_tolerance := 1.6

const IDLE := &"MonsterPSX_Rig|Idle_Watchful"
const WALK := &"MonsterPSX_Rig|Walk_Nervous"
const RUN := &"MonsterPSX_Rig|Run_Frantic"
const LUNGE := &"MonsterPSX_Rig|Attack_Lunge"
@onready var motion: AnimationPlayer = $Wrapper/AnimationPlayer
@onready var footsteps := preload("res://script/footsteps.gd").new(self, true)
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


var has_caught_player := false
var watch_remaining := 0.0





func _ready() -> void:
	motion.play(IDLE)
	add_to_group(&"hunters")
	random.randomize()

	player = get_node_or_null(player_path) as Node3D
	if player == null:
		push_error("Enemy could not find the player. Check player_path in the Inspector.")
		set_physics_process(false)
		return

	_collect_patrol_points()
	if patrol_points.is_empty():
		push_warning("No enemy patrol points were found. Add Marker3D nodes to the enemy_patrol_points group.")

	# Navigation maps synchronize after nodes enter the scene tree.
	# Waiting one physics frame prevents the first path request from happening too early.
	await get_tree().physics_frame
	_change_state(EnemyState.PATROL)


func investigate_doorway(point: Vector3) -> void:
	last_known_player_position = point
	_change_state(EnemyState.SEARCH)
	set_physics_process(true)


func try_watch(duration: float) -> bool:
	if not is_physics_processing() or has_caught_player or player.hiding or not is_on_floor():
		return false
	var distance := global_position.distance_to(player.global_position)
	if distance < 4.0 or distance > 13.0 or not _has_clear_line_to_player(0.7):
		return false
	watch_remaining = duration
	footsteps.audio.stop()
	_stop_horizontal_movement()
	motion.play(IDLE, 0.18)
	return true


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	if _try_catch_player():
		return
	if watch_remaining > 0:
		watch_remaining = maxf(0.0, watch_remaining - delta)
		if watch_remaining > 0 and not player.hiding and global_position.distance_to(player.global_position) > 2.5 and _has_clear_line_to_player(0.7):
			_turn_toward_direction(global_position.direction_to(player.global_position), delta)
			move_and_slide()
			return
		watch_remaining = 0.0

	_update_player_detection(delta)

	match current_state:
		EnemyState.PATROL:
			_update_patrol(delta)
		EnemyState.CHASE:
			_update_chase()
		EnemyState.SEARCH:
			_update_search(delta)

	move_and_slide()
	_update_motion()
	for i in get_slide_collision_count():
		var obstacle := get_slide_collision(i).get_collider()
		if obstacle is Door and not obstacle.is_open:
			obstacle.interact_from(self)
	footsteps.advance(0.86, -10.0 if current_state == EnemyState.CHASE else -13.0)


func _update_motion() -> void:
	var travel := get_real_velocity()
	var moving := Vector2(travel.x, travel.z).length_squared() > 0.04
	var clip := IDLE
	if moving:
		clip = RUN if current_state == EnemyState.CHASE else WALK
	if motion.current_animation != clip:
		motion.play(clip, 0.16, 1.35 if clip == WALK else 1.0)


func _try_catch_player() -> bool:
	if has_caught_player or player == null or player.hiding:
		return has_caught_player

	var flat_offset := player.global_position - global_position
	if absf(flat_offset.y) > catch_height_tolerance:
		return false
	flat_offset.y = 0.0

	if flat_offset.length_squared() > catch_distance * catch_distance:
		return false
	# Check body height as well as sight: a low wall can leave the head visible.
	if not _has_clear_line_to_player() or not _has_clear_line_to_player(0.8):
		return false

	_catch_player()
	return true

func _catch_player() -> void:
	if has_caught_player:
		return

	has_caught_player = true
	_stop_horizontal_movement()
	velocity = Vector3.ZERO
	footsteps.audio.stop()
	navigation_agent.target_position = global_position

	# Face the player for the final scare pose.
	var look_target := player.global_position
	look_target.y = global_position.y
	if global_position.distance_squared_to(look_target) > 0.0001:
		look_at(look_target, Vector3.UP)

	# Prevent the two CharacterBody3D capsules from pushing each other.
	collision_shape.set_deferred(&"disabled", true)

	# Start both sides of the jumpscare during the same frame.
	if player.has_method("start_jumpscare"):
		player.start_jumpscare(self)
	else:
		push_error("The player does not implement start_jumpscare(enemy).")

	motion.play(LUNGE, 0.08)
	set_physics_process(false)



func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0


func _update_player_detection(delta: float) -> void:
	if _can_see_player():
		last_known_player_position = player.global_position
		time_without_seeing_player = 0.0

		if current_state != EnemyState.CHASE:
			_change_state(EnemyState.CHASE)
		return

	if current_state == EnemyState.CHASE:
		time_without_seeing_player += delta
		if time_without_seeing_player >= lose_sight_delay:
			_change_state(EnemyState.SEARCH)


func _can_see_player() -> bool:
	if player == null or player.hiding:
		return false

	var to_player := player.global_position - global_position
	var distance_to_player := to_player.length()

	if distance_to_player > vision_distance:
		return false

	# Very close players are detected even if they stand slightly behind the enemy.
	if distance_to_player <= automatic_detection_distance:
		return _has_clear_line_to_player()

	var flat_direction := Vector3(to_player.x, 0.0, to_player.z).normalized()
	var enemy_forward := global_basis.z if model_faces_positive_z else -global_basis.z
	enemy_forward.y = 0.0
	enemy_forward = enemy_forward.normalized()

	var minimum_dot := cos(deg_to_rad(vision_angle_degrees * 0.5))
	if enemy_forward.dot(flat_direction) < minimum_dot:
		return false

	return _has_clear_line_to_player()


func _has_clear_line_to_player(height: float = eye_height) -> bool:
	var ray_start: Vector3 = $Wrapper.global_position + Vector3.UP * height
	var ray_end := player.global_position + Vector3.UP * height
	var query := PhysicsRayQueryParameters3D.create(
		ray_start,
		ray_end,
		vision_collision_mask
	)
	query.exclude = [self]
	query.collide_with_areas = false

	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	# An empty result means no wall blocked the ray before it reached the player.
	if hit.is_empty():
		return true

	var collider := hit.get("collider") as Node
	return collider == player or (collider != null and player.is_ancestor_of(collider))


func _change_state(new_state: EnemyState) -> void:
	if current_state == new_state and new_state != EnemyState.PATROL:
		return

	current_state = new_state
	wait_timer = 0.0

	match current_state:
		EnemyState.PATROL:
			time_without_seeing_player = 0.0
			_choose_random_patrol_point()

		EnemyState.CHASE:
			time_without_seeing_player = 0.0
			last_known_player_position = player.global_position
			navigation_agent.target_position = last_known_player_position

		EnemyState.SEARCH:
			state_timer = search_duration
			_set_destination(last_known_player_position)

	print("Enemy state changed to: ", EnemyState.keys()[current_state])


func _update_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		_stop_horizontal_movement()
		return

	if _has_reached_destination():
		_stop_horizontal_movement()
		wait_timer += delta

		if wait_timer >= patrol_wait_time:
			wait_timer = 0.0
			_choose_random_patrol_point()
		return

	_move_along_navigation_path(walking_speed, delta)


func _update_chase() -> void:
	# Update the destination every frame while the player is visible or during
	# the short lose_sight_delay memory period.
	current_destination = last_known_player_position
	navigation_agent.target_position = last_known_player_position
	_move_along_navigation_path(chasing_speed, get_physics_process_delta_time())


func _update_search(delta: float) -> void:
	state_timer -= delta

	if state_timer <= 0.0:
		_change_state(EnemyState.PATROL)
		return

	if _has_reached_destination():
		_stop_horizontal_movement()
		wait_timer += delta

		if wait_timer >= search_point_wait_time:
			wait_timer = 0.0
			_choose_nearby_search_point()
		return

	_move_along_navigation_path(walking_speed, delta)


func _move_along_navigation_path(speed: float, delta: float) -> void:
	if navigation_agent.is_navigation_finished():
		_stop_horizontal_movement()
		return

	var next_path_position := navigation_agent.get_next_path_position()
	# The baked west hall path clips the key table at the bathroom doorway.
	# Keep the capsule in the open strip of carpet until it clears the table.
	if global_position.y > 2.5 and global_position.y < 3.5 and \
			global_position.x > -3.65 and global_position.x < -1.3 and \
			global_position.z > -27.4 and global_position.z < -26.1 and \
			current_destination.x < -3.65 and next_path_position.x < global_position.x:
		next_path_position = Vector3(-3.75, global_position.y, -26.32)
	var direction := next_path_position - global_position
	direction.y = 0.0

	if direction.length_squared() < 0.0001:
		_stop_horizontal_movement()
		return

	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_turn_toward_direction(direction, delta)


func _turn_toward_direction(direction: Vector3, delta: float) -> void:
	var target_yaw := (
		atan2(direction.x, direction.z)
		if model_faces_positive_z
		else atan2(-direction.x, -direction.z)
	)
	rotation.y = lerp_angle(rotation.y, target_yaw, turn_speed * delta)


func _stop_horizontal_movement() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _set_destination(destination: Vector3) -> void:
	current_destination = destination
	navigation_agent.target_position = destination


func _has_reached_destination() -> bool:
	var flat_offset := current_destination - global_position
	flat_offset.y = 0.0
	return (
		flat_offset.length() <= arrival_distance
		or navigation_agent.is_navigation_finished()
	)


func _collect_patrol_points() -> void:
	patrol_points.clear()

	for node in get_tree().get_nodes_in_group("enemy_patrol_points"):
		if node is Node3D:
			patrol_points.append(node as Node3D)


func _choose_random_patrol_point() -> void:
	if patrol_points.is_empty():
		return

	var candidates := patrol_points.duplicate()
	if last_patrol_point != null and candidates.size() > 1:
		candidates.erase(last_patrol_point)

	var chosen_point: Node3D = candidates[random.randi_range(0, candidates.size() - 1)]
	last_patrol_point = chosen_point
	_set_destination(chosen_point.global_position)


func _choose_nearby_search_point() -> void:
	var nearby_points: Array[Node3D] = []

	for point in patrol_points:
		if point.global_position.distance_to(last_known_player_position) <= search_radius:
			nearby_points.append(point)

	if nearby_points.is_empty():
		# If there are no markers nearby, check the last known position again.
		_set_destination(last_known_player_position)
		return

	var chosen_point: Node3D = nearby_points[random.randi_range(0, nearby_points.size() - 1)]
	_set_destination(chosen_point.global_position)


func hear_noise(source: Vector3, radius: float) -> void:
	if not is_physics_processing() or has_caught_player or current_state == EnemyState.CHASE:
		return
	var offset := source - global_position
	# Floors muffle impacts. A closed door or wall also cuts the audible range.
	offset.y *= 2.0
	if offset.length_squared() > radius * radius:
		return
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.4,
		source + Vector3.UP * 0.5, vision_collision_mask, [get_rid(), player.get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(ray) and offset.length() > radius * 0.55:
		return
	last_known_player_position = source
	if current_state != EnemyState.SEARCH:
		_change_state(EnemyState.SEARCH)
	else:
		state_timer = search_duration
		wait_timer = 0.0
		_set_destination(source)
