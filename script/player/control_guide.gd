extends Control

const Menu := preload("res://script/menu_frame.gd")
# Keyboard, touch, action. The pause menu and the in-world reminders share these.
const COMMANDS := {
	"move": ["WASD", "Stick", "Move"],
	"look": ["Mouse", "Drag", "Look around"],
	"run": ["Shift", "RUN", "Sprint (noisy)"],
	"jump": ["Space", "JUMP", "Jump"],
	"use": ["E", "USE", "Take / Search / Hide"],
	"door": ["F", "USE", "Open / Close door"],
	"light": ["L", "LIGHT", "Toggle flashlight"],
	"bag": ["Tab", "BAG", "Inventory"],
	"journal": ["J", "LOG", "Journal"],
	"slot": ["1 2 3", "Tap slot", "Equip / Stow"],
	"throw": ["G", "THROW", "Throw to distract"],
	"pause": ["Esc", "II", "Pause"],
	"screen": ["F11", "", "Fullscreen"],
}

@onready var player = $"../.."
var hints: Array = []
var expanded := false
var dismissed := false
var seen_key := false
var low_power := false
var expiry: Timer


func _ready() -> void:
	expiry = Timer.new()
	expiry.one_shot = true
	add_child(expiry)
	expiry.timeout.connect(_clear_hints)
	Inventory.changed.connect(_inventory_changed)
	player.battery_changed.connect(_battery_changed)


func _clear_hints() -> void:
	hints.clear()
	queue_redraw()


func remind(commands: Array, seconds := 6.0) -> void:
	if dismissed:
		return
	hints = commands
	expiry.start(seconds)
	queue_redraw()


func _inventory_changed() -> void:
	if not seen_key and not Inventory.items.is_empty():
		seen_key = true
		remind(["slot", "throw", "bag"], 8.0)


func _battery_changed() -> void:
	var low: bool = player.charge < 25.0 and player.spare_cells == 0
	if low and not low_power:
		remind(["light", "use"])
	low_power = low


func _process(_delta: float) -> void:
	visible = player.controls_enabled and not player.inventory_open and not Transition.visible


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	if event.keycode == KEY_H and event.pressed and not event.echo:
		_toggle()
		get_viewport().set_input_as_handled()


func _toggle() -> void:
	expanded = not expanded and hints.is_empty()
	# Once manually closed, new tutorial events must not reopen the panel.
	dismissed = true
	expiry.stop()
	_clear_hints()


func try_tap(point: Vector2) -> bool:
	if not visible or not _touch_button().has_point(point):
		return false
	_toggle()
	return true


func _touch_button() -> Rect2:
	return Rect2(4, 36, 44, 44)


func _draw() -> void:
	var touch: bool = player.touch_enabled
	var rows := COMMANDS.keys() if expanded else hints
	if touch:
		var button := _touch_button()
		draw_circle(button.get_center(), 13, Color("080908aa"))
		draw_string(Menu.DISPLAY, button.position + Vector2(0, 28), "?" if rows.is_empty() else "×",
			HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 18, Menu.PAPER)
	if rows.is_empty() and (touch or dismissed):
		return
	var factor := clampf(size.y / 900.0, 1.0, 1.25)
	var origin := Vector2(12, 38)
	if touch:
		origin.y = 78.0
		factor = minf(factor, (size.y - 78.0) / 295.0)
	draw_set_transform(origin, 0, Vector2.ONE * factor)
	var width := 162.0 if not rows.is_empty() else 64.0
	var height := 6.0 + rows.size() * 15.0 + (0.0 if touch else 15.0)
	draw_rect(Rect2(0, 0, width, height), Color(0.02, 0.02, 0.02, 0.65))
	var y := 14.0
	if not touch:
		draw_string(Menu.DISPLAY, Vector2(7, y), tr("H   /   KEYS" if rows.is_empty() else "H   /   HIDE"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Menu.MUTED)
		y += 15.0
	for id in rows:
		var command: Array = COMMANDS[id]
		var binding: String = command[1 if touch else 0]
		if binding.is_empty():
			continue
		draw_string(Menu.DISPLAY, Vector2(7, y), tr(binding), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Menu.PAPER)
		draw_string(ThemeDB.fallback_font, Vector2(49, y), tr(command[2]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Menu.PAPER)
		y += 15.0
