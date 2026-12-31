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
	"slot": ["1 2 3", "Tap slot", "Equip / Stow"],
	"throw": ["G", "THROW", "Throw to distract"],
	"pause": ["Esc", "II", "Pause"],
	"screen": ["F11", "", "Fullscreen"],
}

@onready var player = $"../.."
var hints: Array = []
var expanded := false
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
	var held: bool = Input.is_key_pressed(KEY_H) and not player.touch_enabled
	if held != expanded:
		expanded = held
		queue_redraw()


func _draw() -> void:
	var touch: bool = player.touch_enabled
	var rows := COMMANDS.keys() if expanded else hints
	if touch and rows.is_empty():
		return
	var factor := clampf(minf(size.x / 960.0, size.y / 640.0), 0.78, 1.65)
	var origin := Vector2(12, 44)
	if touch:
		# Stay clear of quick slots above and the movement stick below.
		origin.y = size.y * 0.34
		factor = minf(factor, size.y / 490.0)
	draw_set_transform(origin, 0, Vector2.ONE * factor)
	var width := 250.0 if not rows.is_empty() else 145.0
	var height := 12.0 + rows.size() * 25.0 + (0.0 if touch else 24.0)
	draw_rect(Rect2(0, 0, width, height), Color(0.025, 0.023, 0.021, 0.8 if expanded else 0.62))
	draw_rect(Rect2(0, 0, 2, height), Menu.SIGNAL)
	var y := 6.0
	if not touch:
		draw_string(Menu.DISPLAY, Vector2(13, y + 17), "CONTROLS" if expanded else "HOLD  H  /  CONTROLS",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Menu.PAPER if expanded else Menu.MUTED)
		y += 24.0
	for id in rows:
		var command: Array = COMMANDS[id]
		draw_rect(Rect2(12, y + 2, 62, 21), Color(0.85, 0.82, 0.74, 0.14))
		draw_string(ThemeDB.fallback_font, Vector2(12, y + 17), command[1 if touch else 0],
			HORIZONTAL_ALIGNMENT_CENTER, 62, 13, Menu.PAPER)
		draw_string(ThemeDB.fallback_font, Vector2(84, y + 17), command[2],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Menu.PAPER)
		y += 25.0
