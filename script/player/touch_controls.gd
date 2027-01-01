extends Control

signal look_requested(delta: Vector2)

const FONT := preload("res://assets/ui/pause/BebasNeue-Regular.ttf")
const ACTIONS := {
	"menu": "II", "Inventory": "BAG", "flash": "LIGHT", "throw_item": "THROW",
	"interact": "USE", "jump": "JUMP", "run": "RUN", "journal": "LOG",
}
const MOVE := ["left", "right", "forward", "back"]
const RADIUS := 24.0
const STICK := 44.0
var centers := {}
var fingers := {}
var stick_center: Vector2
var direction := Vector2.ZERO
var ui_scale := 1.0
var quick_slots: Control
var guide: Control


func _ready() -> void:
	resized.connect(_layout)
	visibility_changed.connect(_release_all)
	Inventory.equipped_changed.connect(_update_throw_button)
	_layout()


func _layout() -> void:
	_release_all()
	ui_scale = maxf(0.1, minf(size.x / 480.0, size.y / 360.0))
	var extent := size / ui_scale
	stick_center = Vector2(77, extent.y - 76)
	centers = {
		"menu": Vector2(extent.x - 38, 38),
		"Inventory": Vector2(extent.x - 98, 38),
		"journal": Vector2(extent.x - 38, 97),
		"flash": extent - Vector2(42, 165),
		"interact": extent - Vector2(96, 112),
		"jump": extent - Vector2(42, 59),
		"run": extent - Vector2(132, 48),
	}
	_update_throw_button(null)


func _update_throw_button(_view: PackedScene) -> void:
	if Inventory.equipped >= 0 and is_instance_valid(Inventory.items[Inventory.equipped].pickup):
		centers["throw_item"] = centers["flash"] - Vector2(62, 6)
	else:
		centers.erase("throw_item")
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * ui_scale)
	var dark := Color(0.04, 0.04, 0.04, 0.55)
	var edge := Color(0.9, 0.88, 0.83, 0.55)
	draw_circle(stick_center, 58, dark)
	draw_circle(stick_center, 58, edge, false, 1.5, true)
	draw_circle(stick_center + direction * STICK, 21, edge, true, -1, true)
	for action in centers:
		var center: Vector2 = centers[action]
		var pressed := fingers.values().has(action)
		draw_circle(center, RADIUS, Color("ad392bb0") if pressed else dark)
		draw_circle(center, RADIUS, edge, false, 1.0, true)
		draw_string(FONT, center + Vector2(-24, 6), tr(ACTIONS[action]), HORIZONTAL_ALIGNMENT_CENTER, 48, 15 if Language.arabic else 18)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Transition.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position / ui_scale)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		match fingers.get(event.index):
			"look":
				look_requested.emit(event.relative * (0.25 / ui_scale))
			"move":
				_move(event.position / ui_scale)
	else:
		return
	get_viewport().set_input_as_handled()


func _press(index: int, point: Vector2) -> void:
	if guide and guide.try_tap(point * ui_scale):
		return
	if quick_slots and quick_slots.try_tap(point * ui_scale):
		return
	for action in centers:
		if point.distance_to(centers[action]) <= RADIUS + 3:
			if fingers.values().has(action):
				return
			if action == "journal":
				var journal = get_tree().current_scene.get_node("Investigation/Journal")
				if journal.player.controls_enabled:
					journal.open_log.call_deferred()
				return
			if action == "menu" or action == "Inventory":
				# These menus listen for events rather than polling held actions.
				var event := InputEventAction.new()
				event.action = action
				event.pressed = true
				get_viewport().push_input.call_deferred(event)
				return
			fingers[index] = action
			Input.action_press(action)
			queue_redraw()
			return
	var role := "move" if point.distance_to(stick_center) <= 72 else "look"
	if not fingers.values().has(role):
		fingers[index] = role
		if role == "move":
			_move(point)


func _move(point: Vector2) -> void:
	direction = ((point - stick_center) / STICK).limit_length()
	var strengths := [-direction.x, direction.x, -direction.y, direction.y]
	for i in MOVE.size():
		if strengths[i] > 0:
			Input.action_press(MOVE[i], strengths[i])
		else:
			Input.action_release(MOVE[i])
	queue_redraw()


func _release(index: int) -> void:
	var role = fingers.get(index)
	fingers.erase(index)
	if role == "move":
		_move(stick_center)
	elif role in ACTIONS:
		Input.action_release(role)
	queue_redraw()


func _release_all() -> void:
	for index in fingers.keys():
		_release(index)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		_release_all()
