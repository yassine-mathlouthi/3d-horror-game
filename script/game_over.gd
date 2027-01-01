extends "res://script/menu_frame.gd"


func _ready() -> void:
	super()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.draw.connect(_draw_result)
	var restart := _button("RESTART", 246, _leave.bind(Transition.WORLD))
	var home := _button("MAIN MENU", 328, _leave.bind(ProjectSettings.get_setting("application/run/main_scene")))
	for button in [restart, home]:
		button.size = Vector2(348, 76)
		button.add_theme_font_size_override("font_size", 36)
	show()
	restart.grab_focus()
	var target_volume := music.volume_db
	music.volume_db = -40.0
	music.play()
	panel.modulate.a = 0.0
	var reveal := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	reveal.tween_property(panel, "modulate:a", 1.0, 0.38).set_delay(0.16)
	reveal.tween_property(music, "volume_db", target_volume, 0.4)


func _layout() -> void:
	var factor := minf(feed.size.y / 550.0, feed.size.x / 460.0)
	panel.scale = Vector2.ONE * factor
	panel.position = Vector2(feed.size.x * 0.09, feed.size.y * 0.5 - 208 * factor)


func _draw_result() -> void:
	panel.draw_circle(Vector2(6, 8), 5, SIGNAL)
	panel.draw_string(ThemeDB.fallback_font, Vector2(22, 13), tr("CAM  01    /    SIGNAL LOST"), 0, -1, 14, MUTED)
	panel.draw_string(DISPLAY, Vector2(-1, 82), tr("YOU WERE"), 0, -1, 61, PAPER)
	panel.draw_string(DISPLAY, Vector2(-4, 186), tr("CAUGHT"), 0, -1, 74 if Language.arabic else 136, SIGNAL)
	panel.draw_line(Vector2(0, 214), Vector2(348, 214), Color("414445"))
	panel.draw_line(Vector2(0, 214), Vector2(56, 214), SIGNAL, 2)


func _leave(destination: String) -> void:
	Transition.change(destination, music)
