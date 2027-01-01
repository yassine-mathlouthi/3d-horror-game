extends Node

# Run with godot --headless res://tests/ui_bounds.tscn
var failures := 0


func _check(control: Control) -> void:
	if not control.is_visible_in_tree():
		return
	var bounds := control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
	if not get_viewport().get_visible_rect().grow(1).encloses(bounds):
		failures += 1
		if failures <= 10:
			print(TranslationServer.get_locale(), " ", control.get_path(), " ", bounds)
	for child in control.get_children():
		if child is Control:
			_check(child)


func _menu(menu) -> void:
	menu.show()
	_check(menu.panel)
	for page in [menu.Page.SETTINGS, menu.Page.CONTROLS, menu.Page.QUIT]:
		menu._open(page)
		_check(menu.panel)
		menu._back()
	menu.hide()


func _ready() -> void:
	TranslationServer.set_locale("ar")
	var title = load("res://scenes/pause_menu.tscn").instantiate()
	add_child(title)
	var game_over = load("res://scenes/game_over.tscn").instantiate()
	add_child(game_over)
	var world = load("res://scenes/world.tscn").instantiate()
	add_child(world)
	var pause = world.get_node("PauseMenu")
	var journal = world.get_node("Investigation/Journal")
	journal.story.found.assign(journal.Evidence.FILES.keys())
	var inventory = world.get_node("Features/Inventory")
	get_tree().paused = true
	for locale in ["ar", "en", "ar"]:
		TranslationServer.set_locale(locale)
		title._size_buttons()
		pause._size_buttons()
		for resolution in [Vector2i(1920, 1009), Vector2i(1280, 720), Vector2i(800, 450), Vector2i(390, 844)]:
			get_window().size = resolution
			await get_tree().process_frame
			_menu(title)
			_menu(pause)
			_check(game_over.panel)
			inventory.show()
			_check(inventory.panel)
			inventory.hide()
			for id in journal.Evidence.FILES:
				journal.read_entry(id)
				await get_tree().process_frame
				_check(journal.sheet)
			for action in [journal.open_log, journal.open_clock, journal.open_pump, journal.confirm_escape, journal.open_tv, journal._insert.bind("relay")]:
				action.call()
				await get_tree().process_frame
				_check(journal.sheet)
			journal.story.chapter = 2
			journal.open_clock()
			await get_tree().process_frame
			_check(journal.sheet)
			for label in journal.sheet.get_children():
				if label is Label:
					for button in journal.sheet.get_children():
						if button is Button and label.get_rect().intersects(button.get_rect()):
							failures += 1
							print("Clock text overlaps a button: ", label.text, " / ", button.text)
			journal.story.chapter = 0
	print("UI bounds and overlap failures: ", failures)
	journal.close()
	title.music.stop()
	game_over.music.stop()
	title.queue_free()
	game_over.queue_free()
	world.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
