extends "res://script/menu_frame.gd"

const PORTRAIT := preload("res://assets/ui/pause/lost.webp")
const WORLD := "res://scenes/world.tscn"


func _ready() -> void:
	super()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	feed.draw.connect(_draw_portrait)
	panel.draw.connect(_draw_result)
	var restart := _button("RESTART", 246, _leave.bind(WORLD))
	var home := _button("MAIN MENU", 328, _leave.bind(ProjectSettings.get_setting("application/run/main_scene")))
	for button in [restart, home]:
		button.size = Vector2(348, 76)
		button.add_theme_font_size_override("font_size", 36)
	show()
	restart.grab_focus()
	music.play()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.32)


func _layout() -> void:
	var factor := minf(feed.size.y / 550.0, feed.size.x / 460.0)
	panel.scale = Vector2.ONE * factor
	panel.position = Vector2(feed.size.x * 0.09, feed.size.y * 0.5 - 208 * factor)
	feed.queue_redraw()


func _draw_portrait() -> void:
	var size := PORTRAIT.get_size() * (feed.size.y * 1.32 / PORTRAIT.get_height())
	var center := Vector2(feed.size.x * 0.76, feed.size.y * 0.44)
	var tint := Color.WHITE
	if feed.size.aspect() < 1.35:
		tint = Color(0.38, 0.38, 0.38)
	feed.draw_texture_rect(PORTRAIT, Rect2(center - size * Vector2(0.42, 0.475), size), false, tint)


func _draw_result() -> void:
	panel.draw_circle(Vector2(6, 8), 5, SIGNAL)
	panel.draw_string(ThemeDB.fallback_font, Vector2(22, 13), "CAM  01    /    SIGNAL LOST", 0, -1, 14, MUTED)
	panel.draw_string(DISPLAY, Vector2(-1, 82), "YOU WERE", 0, -1, 61, PAPER)
	panel.draw_string(DISPLAY, Vector2(-4, 186), "CAUGHT", 0, -1, 136, SIGNAL)
	panel.draw_line(Vector2(0, 214), Vector2(348, 214), Color("414445"))
	panel.draw_line(Vector2(0, 214), Vector2(56, 214), SIGNAL, 2)


func _leave(destination: String) -> void:
	for button in panel.get_children():
		button.disabled = true
	var fade := create_tween().set_parallel()
	fade.tween_property(music, "volume_db", -60.0, 0.22)
	fade.tween_property(feed, "modulate:a", 0.0, 0.22)
	await fade.finished
	Inventory.items.clear()
	get_tree().change_scene_to_file(destination)
