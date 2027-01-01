extends CanvasLayer

const DISPLAY := preload("res://assets/ui/pause/BebasNeue-Regular.ttf")
const PAPER := Color("eeeae1")
const SIGNAL := Color("ff493b")
const MUTED := Color("a2a8a7")

@onready var feed: ColorRect = $Feed
@onready var panel: Control = $Feed/Panel
@onready var music: AudioStreamPlayer = $Music


func _ready() -> void:
	feed.layout_direction = Control.LAYOUT_DIRECTION_LTR
	feed.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var factor := minf(feed.size.y / 648.0, feed.size.x / 520.0)
	panel.scale = Vector2.ONE * factor
	panel.position = Vector2(feed.size.x * 0.105, feed.size.y * 0.5 - 218 * factor)


func _button(caption: String, y: float, action: Callable, select_sound := true) -> Button:
	var button := Button.new()
	button.text = caption
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", DISPLAY)
	button.add_theme_font_size_override("font_size", 29)
	button.add_theme_color_override("font_color", MUTED)
	button.add_theme_color_override("font_focus_color", PAPER)
	var idle := StyleBoxEmpty.new()
	idle.content_margin_left = 18
	var active := StyleBoxFlat.new()
	active.bg_color = Color("a830242e")
	active.border_color = SIGNAL
	active.border_width_left = 4
	active.content_margin_left = 18
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, idle)
	button.add_theme_stylebox_override("focus", active)
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(_focus_sound)
	if select_sound:
		button.pressed.connect($Select.play)
	button.pressed.connect(action)
	# Resolve the panel's layout direction before converting positions to offsets.
	panel.add_child(button)
	button.size = Vector2(304, 52)
	button.position = Vector2(0, y)
	return button


func _focus_sound() -> void:
	if not $Select.playing and not $Back.playing:
		$Focus.play()
