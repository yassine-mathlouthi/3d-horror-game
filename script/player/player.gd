extends CharacterBody3D

signal jumpscare_started

const Door := preload("res://script/items/door.gd")
const KeyPickup := preload("res://script/items/key.gd")
const SurvivalModel := preload("res://script/items/survival_model.gd")
var touch_enabled := false
var has_flashlight := true
signal battery_changed
const FULL_CHARGE := 120.0
const CELL_CHARGE := 75.0
var charge := FULL_CHARGE
var spare_cells := 0
var hiding := false
var _previous_layer: int
var _mount_transform: Transform3D
@onready var hiding_mask: ColorRect = $CanvasLayer/HidingMask

const JUMP_VELOCITY := 4.5
const RUN_SPEED := 3.2
const WALKING_SPEED := 1.8
const MIN_LOOK_ANGLE := deg_to_rad(-60.0)
const MAX_LOOK_ANGLE := deg_to_rad(70.0)
const FIRST_PERSON_HIDDEN_LAYER := 2
const INTERACTION_DISTANCE := 3.0
const KEY_AIM_COS := cos(deg_to_rad(9.0))
const TOUCH_KEY_AIM_COS := cos(deg_to_rad(13.0))
var interaction_ray := PhysicsRayQueryParameters3D.new()
const FALL_LIMIT := -6.0 # Below the basement.
@onready var spawn_transform := global_transform
@onready var footsteps := preload("res://script/footsteps.gd").new(self)
@onready var endurance := $CanvasLayer/Endurance
@onready var flashlight_fill: OmniLight3D = $camera_mount/Camera3D/FlashlightFill
@onready var flashlight: SpotLight3D = $camera_mount/Camera3D/Flashlight
@onready var switch_sound: AudioStreamPlayer = $FlashlightSwitch
const SWITCH_ON := preload("res://assets/audio/house/flash_on.ogg")
const SWITCH_OFF := preload("res://assets/audio/house/flash_off.ogg")


@onready var jumpscare_animation_player: AnimationPlayer = $JumpscareAnimationPlayer
@onready var jumpscare_audio: AudioStreamPlayer = $JumpscareAudio

var controls_enabled := true
var inventory_open := false
var held_item: Node3D
var item_tween: Tween
var item_scene: PackedScene
var item_model: Node3D
var item_rest: Vector3
var fade_material: BaseMaterial3D
var jumpscare_active := false



@export var sensitivity := 0.12
@export var FLASH_BY_DEFAULT : bool = false
@onready var camera_mount: Node3D = $camera_mount
@onready var camera: Camera3D = $camera_mount/Camera3D
@onready var key_text: Label = $CanvasLayer/BoxContainer/KeyText
@onready var fps_label: Label = $CanvasLayer/FpsLabel
@onready var fps_refresh: Timer = $CanvasLayer/FpsLabel/Refresh
@onready var animation_player: AnimationPlayer = $visuals/mixamo_base/AnimationPlayer
@onready var visuals: Node3D = $visuals

var base_camera_position: Vector3
var bob_time := 0.0
var is_running := false
var look_pitch := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	base_camera_position = camera_mount.position
	footsteps.stepped.connect(_step_noise)
	camera.near = 0.05
	interaction_ray.exclude = [get_rid()]
	interaction_ray.collide_with_areas = true
	Inventory.equipped_changed.connect(_equip)
	jumpscare_started.connect(_equip.bind(null))
	camera.cull_mask &= ~FIRST_PERSON_HIDDEN_LAYER
	_mount_flashlight()
	_set_flashlight_visible(FLASH_BY_DEFAULT)
	_hide_from_first_person_camera(visuals)
	key_text.hide()
	fps_refresh.timeout.connect(_refresh_fps)
	set_fps_visible(true)


func warm_up_view() -> void:
	# Render the same spotlight, shadows and fill as the first real toggle.
	var initial_basis := camera.basis
	_warm_up_key()
	for enabled in [true, false]:
		_set_flashlight_visible(enabled)
		for turn in 4:
			camera.basis = initial_basis.rotated(Vector3.UP, turn * PI / 2.0)
			await RenderingServer.frame_post_draw
	camera.basis = initial_basis
	_set_flashlight_visible(FLASH_BY_DEFAULT)
	await RenderingServer.frame_post_draw


func _warm_up_key() -> void:
	_prepare_item(preload("res://scenes/held_key.tscn"))
	var key := item_model as MeshInstance3D
	await RenderingServer.frame_post_draw
	if held_item or key != item_model:
		return
	key.material_override = fade_material
	await RenderingServer.frame_post_draw
	if not held_item and key == item_model:
		key.hide()
		key.material_override = null


func _equip(view: PackedScene) -> void:
	if item_tween and item_tween.is_valid():
		item_tween.kill()
	if not view or not controls_enabled or hiding:
		if held_item and controls_enabled:
			_stow_item()
		elif held_item:
			_clear_item()
		return

	var same_model := held_item != null and view == item_scene
	if view != item_scene:
		_prepare_item(view)
	held_item = item_model
	held_item.show()
	var reversing_stow := fade_material != null and (held_item as MeshInstance3D).material_override == fade_material
	if fade_material:
		(held_item as MeshInstance3D).material_override = null
	var lowered := item_rest + Vector3.DOWN * 0.08
	item_tween = held_item.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not same_model:
		held_item.position = lowered
	elif not reversing_stow:
		# Dip the current model before raising it again.
		item_tween.tween_property(held_item, "position", lowered, 0.11).set_ease(Tween.EASE_IN)
	item_tween.tween_property(held_item, "position", item_rest, 0.16)


func _prepare_item(view: PackedScene) -> void:
	# Keep only the last view, so repeated slot changes don't allocate meshes or materials.
	if item_model:
		item_model.hide()
		item_model.queue_free()
	item_scene = view
	item_model = view.instantiate()
	camera.add_child(item_model)
	item_rest = item_model.position
	fade_material = null
	var mesh := item_model as MeshInstance3D
	if mesh:
		var material := mesh.get_active_material(0) as BaseMaterial3D
		if material:
			fade_material = material.duplicate()
			fade_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS


func _stow_item() -> void:
	const DURATION := 0.18
	item_tween = held_item.create_tween().set_parallel()
	item_tween.tween_property(held_item, "position:y", -0.06, DURATION).as_relative().set_trans(Tween.TRANS_QUAD)
	# Compatibility renderer needs material alpha. Keep the shared mesh opaque.
	if fade_material:
		fade_material.albedo_color.a = 1.0
		(held_item as MeshInstance3D).material_override = fade_material
		item_tween.tween_property(fade_material, "albedo_color:a", 0.0, DURATION)
	item_tween.chain().tween_callback(_clear_item)


func _clear_item() -> void:
	held_item.hide()
	held_item = null


func set_fps_visible(enabled: bool) -> void:
	fps_label.visible = enabled
	if enabled:
		_refresh_fps()
		fps_refresh.start()
	else:
		fps_refresh.stop()


func _refresh_fps() -> void:
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _input(event: InputEvent) -> void:
	if not controls_enabled or inventory_open:
		return
	if event is InputEventMouseMotion:
		look(event.relative * sensitivity)


func look(look_delta: Vector2) -> void:
	if not controls_enabled or hiding:
		return
	rotate_y(deg_to_rad(-look_delta.x))
	visuals.rotate_y(deg_to_rad(look_delta.x))
	look_pitch = clamp(look_pitch + deg_to_rad(-look_delta.y), MIN_LOOK_ANGLE, MAX_LOOK_ANGLE)
	camera_mount.rotation.x = look_pitch

func _physics_process(delta: float) -> void:
	if global_position.y < FALL_LIMIT:
		global_transform = spawn_transform
		velocity = Vector3.ZERO
		look_pitch = 0.0
		camera_mount.rotation.x = 0.0
		reset_physics_interpolation()
		return
	if not controls_enabled:
		velocity = Vector3.ZERO
		return
	if hiding:
		endurance.advance(delta, 0.0)
		key_text.visible = not inventory_open
		if not inventory_open and Input.is_action_just_pressed("interact"):
			_leave_wardrobe()
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	if has_flashlight and FLASH_BY_DEFAULT:
		_drain_battery(delta)

	if inventory_open:
		endurance.advance(delta, 0.0)
		key_text.hide()
		velocity.x = 0.0
		velocity.z = 0.0
		_play_animation("idle")
		move_and_slide()
		return
	if Input.is_action_just_pressed("throw_item") and not Transition.visible:
		Inventory.throw_equipped(camera, self)
	else:
		_handle_interaction()
		if hiding or get_tree().paused:
			return

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		
	if has_flashlight and charge > 0.0 and Input.is_action_just_pressed("flash"):
		switch_flashlight(not FLASH_BY_DEFAULT)
		
	var input_dir := Input.get_vector("left", "right", "forward", "back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	is_running = Input.is_action_pressed("run") and not endurance.exhausted and direction != Vector3.ZERO
	var speed := RUN_SPEED if is_running else WALKING_SPEED
	if direction:
		_play_movement_animation()
		visuals.look_at(direction + position)
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		_play_animation("idle")
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	_update_camera_bob(delta, direction)
	move_and_slide()
	var motion := get_position_delta()
	var distance := Vector2(motion.x, motion.z).length()
	endurance.advance(delta, distance if is_running and distance > 0.0001 else 0.0)
	footsteps.advance(1.02 if is_running else 0.82, -18.0 if is_running else -21.0)

func can_hide() -> bool:
	if not is_on_floor():
		return false
	for hunter in get_tree().get_nodes_in_group(&"hunters"):
		if hunter.is_physics_processing() and hunter._can_see_player():
			return false
	return true


func enter_wardrobe(wardrobe: Node3D) -> void:
	hiding = true
	velocity = Vector3.ZERO
	footsteps.audio.stop()
	switch_flashlight(false)
	_equip(null)
	# Leave the body at its safe entrance point without blocking the hunter.
	_previous_layer = collision_layer
	collision_layer = 0
	_mount_transform = camera_mount.transform
	camera_mount.global_transform = wardrobe.global_transform * Transform3D(
		Basis(Vector3.UP, PI), Vector3(0, 1.55, 0.37))
	hiding_mask.show()
	key_text.text = "Tap USE to leave" if touch_enabled else "[E]  Leave wardrobe"


func _leave_wardrobe() -> void:
	hiding = false
	collision_layer = _previous_layer
	camera_mount.transform = _mount_transform
	hiding_mask.hide()
	key_text.hide()
	if Inventory.equipped >= 0:
		_equip(Inventory.items[Inventory.equipped].view)
	get_tree().call_group(&"hunters", &"hear_noise", global_position, 4.0)


func _step_noise() -> void:
	get_tree().call_group(&"hunters", &"hear_noise", global_position, 12.0 if is_running else 3.5)


func collect_cell() -> void:
	if charge <= 0.0:
		charge = CELL_CHARGE
		switch_flashlight(true)
	else:
		spare_cells += 1
	battery_changed.emit()


func _drain_battery(delta: float) -> void:
	var previous := ceili(charge)
	charge = maxf(0.0, charge - delta)
	if charge == 0.0:
		if spare_cells > 0:
			spare_cells -= 1
			charge = CELL_CHARGE
		else:
			FLASH_BY_DEFAULT = false
			_set_flashlight_visible(false)
	if ceili(charge) != previous:
		battery_changed.emit()


func start_jumpscare(enemy: Node3D) -> void:
	if jumpscare_active:
		return

	jumpscare_active = true
	endurance.hide()
	endurance.heartbeat.stop()
	footsteps.audio.stop()
	controls_enabled = false
	jumpscare_started.emit()
	velocity = Vector3.ZERO
	key_text.hide()

	# Remove camera bob before aiming at the enemy.
	camera_mount.position = base_camera_position
	camera_mount.rotation = Vector3.ZERO
	look_pitch = 0.0
	camera.rotation = Vector3.ZERO

	# Turn the player's horizontal forward direction toward the enemy.
	var look_target := enemy.global_position
	look_target.y = global_position.y
	if global_position.distance_squared_to(look_target) > 0.0001:
		look_at(look_target, Vector3.UP)

	# Stop the first-person body from keeping an unrelated visual direction.
	visuals.rotation.y = 0.0

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if jumpscare_audio.stream != null:
		jumpscare_audio.play()
		var duration := jumpscare_animation_player.get_animation(&"jumpscare_camera").length
		create_tween().tween_property(jumpscare_audio, "volume_db", -60.0, 0.2).set_delay(duration - 0.2)

	jumpscare_animation_player.play(&"jumpscare_camera")
	await jumpscare_animation_player.animation_finished

	Transition.change("res://scenes/game_over.tscn")


func _interaction_target() -> Object:
	var space := get_world_3d().direct_space_state
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	interaction_ray.from = origin
	interaction_ray.to = origin + forward * INTERACTION_DISTANCE
	var target: Object = space.intersect_ray(interaction_ray).get("collider")
	if target and (target.has_method("use_by_player") or target.has_method("interact")):
		return target

	# Only test visibility for keys within reach and close to the crosshair.
	var best := TOUCH_KEY_AIM_COS if touch_enabled else KEY_AIM_COS
	var candidate: KeyPickup
	for key in get_tree().get_nodes_in_group(&"key_pickups"):
		if not key is KeyPickup or not key.visible or not key.collision_layer:
			continue
		var offset: Vector3 = key.global_position - origin
		if offset.length_squared() > INTERACTION_DISTANCE * INTERACTION_DISTANCE:
			continue
		var alignment := forward.dot(offset.normalized())
		if alignment <= best:
			continue
		interaction_ray.to = key.global_position
		if space.intersect_ray(interaction_ray).get("collider") == key:
			candidate = key
			best = alignment
	return candidate


func _handle_interaction() -> void:
	var collider := _interaction_target()
	if collider == null:
		key_text.hide()
		return

	if collider is Door:
		key_text.visible = not collider.moving
		if not collider.blocked_prompt.is_empty():
			key_text.text = collider.blocked_prompt
			return
		var action := "Close door" if collider.is_open else "Open door"
		var prompt := "Tap USE  " if touch_enabled else "[F]  "
		if not collider.required_key.is_empty():
			var key_name: String = collider.required_key
			if Inventory.is_equipped(key_name):
				action = tr("Unlock with %s") % tr(key_name)
			else:
				prompt = "Locked — "
				action = tr("Equip %s" if Inventory.has_item(key_name) else "Needs %s") % tr(key_name)
		key_text.text = tr(prompt) + tr(action)
		if Input.is_action_just_pressed("open_close") or (touch_enabled and Input.is_action_just_pressed("interact")):
			collider.use_by_player(self)
	elif collider.has_method("interaction_prompt"):
		var action: String = collider.interaction_prompt(self)
		key_text.visible = not action.is_empty()
		key_text.text = (tr("Tap USE  ") if touch_enabled else "[E]  ") + tr(action)
		if not action.is_empty() and Input.is_action_just_pressed("interact"):
			collider.use_by_player(self)
	elif collider.has_method("interact"):
		key_text.text = tr("Tap USE to collect" if touch_enabled else "[E]  Collect")
		if collider is KeyPickup:
			key_text.text += " " + tr(collider.key_name)
		elif collider.is_in_group("flashlight_pickup"):
			key_text.text += " " + tr("flashlight")
		key_text.show()
		if Input.is_action_just_pressed("interact"):
			collider.interact()
	else:
		key_text.hide()


func _play_movement_animation() -> void:
	if is_running:
		_play_animation("running")
	else:
		_play_animation("walking")


func _play_animation(animation_name: StringName) -> void:
	if animation_player.current_animation != animation_name:
		animation_player.play(animation_name)


func _update_camera_bob(delta: float, direction: Vector3) -> void:
	var is_moving := direction.length() > 0.1 and is_on_floor()
	if is_moving:
		bob_time += delta * (2.0 if is_running else 1.2)
		var bob_strength := 0.05 if is_running else 0.03
		camera_mount.position.y = base_camera_position.y + sin(bob_time * 8.0) * bob_strength
		camera_mount.position.x = base_camera_position.x + cos(bob_time * 4.0) * bob_strength * 0.5
	else:
		bob_time = 0.0
		camera_mount.position = camera_mount.position.lerp(base_camera_position, 0.1)


func _hide_from_first_person_camera(node: Node) -> void:
	if node is VisualInstance3D:
		node.layers = FIRST_PERSON_HIDDEN_LAYER

	for child in node.get_children():
		_hide_from_first_person_camera(child)


func _mount_flashlight() -> void:
	var model := SurvivalModel.create(SurvivalModel.FLASHLIGHT)
	if not model:
		return
	# The lens points down the beam, leaving the right side clear for keys.
	model.position = Vector3(-0.233, -0.187, -0.087)
	model.rotation_degrees = Vector3(-84, -11, 0)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flashlight.add_child(model)
	jumpscare_started.connect(model.hide)


func switch_flashlight(enabled: bool) -> void:
	if FLASH_BY_DEFAULT == enabled:
		return
	FLASH_BY_DEFAULT = enabled
	_set_flashlight_visible(enabled)
	switch_sound.stream = SWITCH_ON if enabled else SWITCH_OFF
	switch_sound.play()


func _set_flashlight_visible(visible: bool) -> void:
	flashlight.visible = visible
	flashlight_fill.visible = visible
