extends "res://script/menu_frame.gd"
const Guide := preload("res://script/player/control_guide.gd")
@onready var player = get_node_or_null("../Player")
@onready var title_screen := player == null
var main_buttons: Array[Button]
var back: Button
var confirm: Button
enum Page { MAIN, CONTROLS, SETTINGS, RESTART, QUIT }
const SETTINGS_FILE := "user://menu_audio.cfg"
var settings := ConfigFile.new()
var settings_buttons: Array[Button]
var fps_button: Button
var page := Page.MAIN
var previous_mouse_mode: Input.MouseMode


func _ready() -> void:
	panel.draw.connect(_draw_panel)
	super()
	main_buttons = [
		_button("START GAME" if title_screen else "RESUME", 170, _play),
		_button("CONTROLS", 226, _open.bind(Page.CONTROLS)),
		_button("SETTINGS", 282, _open.bind(Page.SETTINGS)),
		_button("RESTART", 338, _open.bind(Page.RESTART)),
		_button("QUIT GAME", 394, _open.bind(Page.QUIT)),
	]
	if not title_screen:
		for i in main_buttons.size():
			main_buttons[i].position.y = 158 + i * 48
			main_buttons[i].size.y = 45
	settings.load(SETTINGS_FILE)
	for bus in ["Music", "Effects"]:
		var button := _button("", 170 + settings_buttons.size() * 56, _toggle_audio.bind(bus))
		button.hide()
		settings_buttons.append(button)
		_apply_audio(bus)
	fps_button = _button("", 282, _toggle_fps)
	fps_button.hide()
	settings_buttons.append(fps_button)
	var language := _button("English  /  العربية", 0, _toggle_language)
	language.hide()
	settings_buttons.append(language)
	_apply_fps()
	back = _button("BACK", 338, _back, false)
	back.hide()
	confirm = _button("CONFIRM", 282, _confirm)
	confirm.hide()
	_size_buttons()
	if title_screen:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		main_buttons[Page.RESTART].hide()
		main_buttons[Page.QUIT].position.y = 338
		music.play()
		show()
		main_buttons[0].grab_focus()


func _size_buttons() -> void:
	for button in main_buttons + [back, confirm]:
		button.add_theme_font_size_override("font_size", 21 if not title_screen or Language.arabic else 24)
		button.size = Vector2(304, 52 if title_screen else 45)
	for i in settings_buttons.size():
		var button := settings_buttons[i]
		button.position.y = 151 + 45 * i
		button.add_theme_font_size_override("font_size", 19)
		button.size = Vector2(304, 43)


func _toggle_language() -> void:
	Language.toggle()
	_apply_fps()
	for bus in ["Music", "Effects"]:
		_apply_audio(bus)
	_size_buttons()
	panel.queue_redraw()


func _toggle_audio(bus: String) -> void:
	settings.set_value("muted", bus, not settings.get_value("muted", bus, false))
	_apply_audio(bus)
	_save_settings()


func _toggle_fps() -> void:
	settings.set_value("display", "show_fps", not settings.get_value("display", "show_fps", true))
	_apply_fps()
	_save_settings()


func _apply_fps() -> void:
	var enabled: bool = settings.get_value("display", "show_fps", true)
	fps_button.text = tr("FPS COUNTER") + "   /   " + tr("ON" if enabled else "OFF")
	if player:
		player.set_fps_visible(enabled)


func _save_settings() -> void:
	if settings.save(SETTINGS_FILE) != OK:
		push_warning("Could not save menu settings.")


func _apply_audio(bus: String) -> void:
	var muted: bool = settings.get_value("muted", bus, false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), muted)
	var button := settings_buttons[0 if bus == "Music" else 1]
	var caption := "MUSIC" if bus == "Music" else "SOUND EFFECTS"
	button.text = tr(caption) + "   /   " + tr("OFF" if muted else "ON")


func _play() -> void:
	if title_screen:
		Transition.change(Transition.WORLD, music)
	else:
		_resume()


func _draw_panel() -> void:
	var font := ThemeDB.fallback_font
	for x in [0, 7]:
		panel.draw_rect(Rect2(x, 3, 4, 14), SIGNAL)
	panel.draw_string(font, Vector2(24, 15), tr("CAM  01    /    ABANDONED HOUSE"), 0, -1, 12, MUTED)
	var title: String = ["PAUSED", "CONTROLS", "SETTINGS", "RESTART?", "QUIT?"][page]
	if title_screen and page == Page.MAIN:
		title = "MAIN MENU"
	var heading_size := 120 if title == "PAUSED" else 94
	if Language.arabic:
		heading_size = 48
	var divider := 110 if page == Page.CONTROLS else 144
	if page == Page.CONTROLS:
		heading_size = 40 if Language.arabic else 70
	panel.draw_string(DISPLAY, Vector2(-3, divider - 29), tr(title), 0, -1, heading_size, PAPER)
	panel.draw_line(Vector2(0, divider), Vector2(304, divider), Color("414445"))
	panel.draw_line(Vector2(0, divider), Vector2(48, divider), SIGNAL, 2)
	panel.draw_rect(Rect2(0, 410, 40, 24), Color("656969"), false)
	var touch := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	panel.draw_string(font, Vector2(9, 427), tr("TAP") if touch else "ESC", 0, -1, 12, PAPER)
	var hint := "Quit game" if title_screen else "Return to game"
	panel.draw_string(font, Vector2(53, 427), tr("Back" if back.visible else hint), 0, -1, 13, MUTED)
	if confirm.visible:
		var message := "Exit the game?" if title_screen else "Current progress will be lost."
		panel.draw_string(font, Vector2(0, 186), tr(message), 0, -1, 16, PAPER)
	elif page == Page.CONTROLS:
		var y := 128
		for command in Guide.COMMANDS.values():
			var binding: String = command[1 if touch else 0]
			if binding.is_empty():
				continue
			panel.draw_string(font, Vector2(0, y), tr(binding), 0, -1, 14, PAPER, 0, TextServer.DIRECTION_LTR)
			panel.draw_string(font, Vector2(92, y), tr(command[2]), 0, -1, 14, MUTED)
			y += 16
		if not touch:
			panel.draw_string(font, Vector2(0, y), "H", 0, -1, 14, PAPER)
			panel.draw_string(font, Vector2(92, y), tr("Toggle controls"), 0, -1, 14, MUTED)


func _open(next: Page) -> void:
	page = next
	for button in main_buttons:
		button.hide()
	confirm.visible = page == Page.RESTART or page == Page.QUIT
	for button in settings_buttons:
		button.visible = page == Page.SETTINGS
	confirm.text = "RESTART" if page == Page.RESTART else "QUIT GAME"
	back.text = "CANCEL" if confirm.visible else "BACK"
	back.position.y = 350 if page == Page.CONTROLS else 338
	back.show()
	if page == Page.SETTINGS:
		settings_buttons[0].grab_focus()
	else:
		back.grab_focus()
	panel.queue_redraw()


func _back() -> void:
	$Back.play()
	for button in settings_buttons:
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
		Transition.change(Transition.WORLD, music)


func _input(event: InputEvent) -> void:
	if Transition.visible or not event.is_action_pressed("menu"):
		return
	if visible and back.visible:
		_back()
	elif title_screen:
		$Select.play()
		_open(Page.QUIT)
	elif visible:
		$Back.play()
		_resume()
	elif player.controls_enabled and not player.inventory_open and not get_tree().paused:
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
