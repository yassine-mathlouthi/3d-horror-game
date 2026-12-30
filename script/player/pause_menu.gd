extends CanvasLayer

const DISPLAY := preload("res://assets/ui/pause/BebasNeue-Regular.ttf")
const PAPER := Color("eeeae1")
const SIGNAL := Color("ff493b")
const MUTED := Color("a2a8a7")

@onready var feed: ColorRect = $Feed
@onready var panel: Control = $Feed/Panel
@onready var music: AudioStreamPlayer = $Music
@onready var player = get_node_or_null("../Player")
@onready var title_screen := player == null
var main_buttons: Array[Button]
var back: Button
var confirm: Button
enum Page { MAIN, CONTROLS, AUDIO, RESTART, QUIT }
const AUDIO_FILE := "user://menu_audio.cfg"
var settings := ConfigFile.new()
var audio_buttons: Array[Button]
var page := Page.MAIN
var previous_mouse_mode: Input.MouseMode


func _ready() -> void:
	panel.draw.connect(_draw_panel)
	feed.resized.connect(_layout)
	_layout()
	main_buttons = [
		_button("START GAME" if title_screen else "RESUME", 170, _play),
		_button("CONTROLS", 226, _open.bind(Page.CONTROLS)),
		_button("AUDIO", 282, _open.bind(Page.AUDIO)),
		_button("RESTART", 338, _open.bind(Page.RESTART)),
		_button("QUIT GAME", 394, _open.bind(Page.QUIT)),
	]
	if not title_screen:
		for i in main_buttons.size():
			main_buttons[i].position.y = 158 + i * 48
			main_buttons[i].size.y = 45
	settings.load(AUDIO_FILE)
	for bus in ["Music", "Effects"]:
		var button := _button("", 170 + audio_buttons.size() * 56, _toggle_audio.bind(bus))
		button.hide()
		audio_buttons.append(button)
		_apply_audio(bus)
	back = _button("BACK", 338, _back)
	back.hide()
	confirm = _button("CONFIRM", 282, _confirm)
	confirm.hide()
	if title_screen:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		main_buttons[Page.RESTART].hide()
		main_buttons[Page.QUIT].position.y = 338
		music.play()
		show()
		main_buttons[0].grab_focus()


func _toggle_audio(bus: String) -> void:
	settings.set_value("muted", bus, not settings.get_value("muted", bus, false))
	_apply_audio(bus)
	if settings.save(AUDIO_FILE) != OK:
		push_warning("Could not save audio preferences.")


func _apply_audio(bus: String) -> void:
	var muted: bool = settings.get_value("muted", bus, false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), muted)
	var button := audio_buttons[0 if bus == "Music" else 1]
	var caption := "MUSIC" if bus == "Music" else "SOUND EFFECTS"
	button.text = caption + ("   /   OFF" if muted else "   /   ON")


func _play() -> void:
	if title_screen:
		set_process_input(false)
		for button in main_buttons:
			button.disabled = true
		var fade := create_tween().set_parallel()
		fade.tween_property(music, "volume_db", -60.0, 0.38)
		fade.tween_property(panel, "modulate:a", 0.0, 0.38)
		await fade.finished
		get_tree().change_scene_to_file("res://scenes/world.tscn")
	else:
		_resume()


func _layout() -> void:
	var factor := minf(feed.size.y / 648.0, feed.size.x / 520.0)
	panel.scale = Vector2.ONE * factor
	panel.position = Vector2(feed.size.x * 0.105, feed.size.y * 0.5 - 218 * factor)


func _draw_panel() -> void:
	var font := ThemeDB.fallback_font
	for x in [0, 7]:
		panel.draw_rect(Rect2(x, 3, 4, 14), SIGNAL)
	panel.draw_string(font, Vector2(24, 15), "CAM  01    /    ABANDONED HOUSE", 0, -1, 12, MUTED)
	var title: String = ["PAUSED", "CONTROLS", "AUDIO", "RESTART?", "QUIT?"][page]
	if title_screen and page == Page.MAIN:
		title = "MAIN MENU"
	panel.draw_string(DISPLAY, Vector2(-3, 122), title, 0, -1, 120 if title == "PAUSED" else 94, PAPER)
	panel.draw_line(Vector2(0, 144), Vector2(304, 144), Color("414445"))
	panel.draw_line(Vector2(0, 144), Vector2(48, 144), SIGNAL, 2)
	panel.draw_rect(Rect2(0, 410, 40, 24), Color("656969"), false)
	panel.draw_string(font, Vector2(9, 427), "ESC", 0, -1, 12, PAPER)
	var hint := "Quit game" if title_screen else "Return to game"
	panel.draw_string(font, Vector2(53, 427), "Back" if back.visible else hint, 0, -1, 13, MUTED)
	if confirm.visible:
		var message := "Exit the game?" if title_screen else "Current progress will be lost."
		panel.draw_string(font, Vector2(0, 186), message, 0, -1, 16, PAPER)
	elif page == Page.CONTROLS:
		var keys := ["W A S D", "Mouse", "Shift", "Space", "E", "F", "Tab"]
		var actions := ["Move", "Look", "Run", "Jump", "Interact", "Flashlight", "Inventory"]
		for i in keys.size():
			var y := 174 + i * 24
			panel.draw_string(font, Vector2(0, y), keys[i], 0, -1, 15, PAPER)
			panel.draw_string(font, Vector2(112, y), actions[i], 0, -1, 15, MUTED)


func _open(next: Page) -> void:
	page = next
	for button in main_buttons:
		button.hide()
	confirm.visible = page == Page.RESTART or page == Page.QUIT
	for button in audio_buttons:
		button.visible = page == Page.AUDIO
	confirm.text = "RESTART" if page == Page.RESTART else "QUIT GAME"
	back.text = "CANCEL" if confirm.visible else "BACK"
	back.show()
	if page == Page.AUDIO:
		audio_buttons[0].grab_focus()
	else:
		back.grab_focus()
	panel.queue_redraw()


func _back() -> void:
	$Back.play()
	for button in audio_buttons:
		button.hide()
	confirm.hide()
	back.hide()
	for button in main_buttons:
		button.show()
	main_buttons[Page.RESTART].visible = not title_screen
	main_buttons[page].grab_focus()
	page = Page.MAIN
	panel.queue_redraw()


func _confirm() -> void:
	if page == Page.QUIT:
		get_tree().quit()
	elif page == Page.RESTART:
		_resume()
		Inventory.items.clear()
		get_tree().reload_current_scene()


func _button(caption: String, y: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.position.y = y
	button.size = Vector2(304, 52)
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
	if action != _back:
		button.pressed.connect($Select.play)
	button.pressed.connect(action)
	panel.add_child(button)
	return button


func _focus_sound() -> void:
	if not $Select.playing and not $Back.playing:
		$Focus.play()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("menu"):
		return
	if visible and back.visible:
		_back()
	elif title_screen:
		$Select.play()
		_open(Page.QUIT)
	elif visible:
		$Back.play()
		_resume()
	elif player.controls_enabled and not get_tree().paused:
		previous_mouse_mode = Input.mouse_mode
		get_tree().paused = true
		$Select.play()
		music.play()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		show()
		main_buttons[0].grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()


func _resume() -> void:
	music.stop()
	hide()
	Input.mouse_mode = previous_mouse_mode
	get_tree().paused = false
