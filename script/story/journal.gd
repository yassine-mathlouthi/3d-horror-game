extends CanvasLayer

const Evidence := preload("res://script/story/evidence.gd")
const Menu := preload("res://script/menu_frame.gd")
const PAPER := Menu.PAPER
const MUTED := Color("b8b4a9")
const RED := Color("ef6754")
const PAGE := Vector2(930, 540)

@onready var story = get_parent()
@onready var player = $"../../Player"
@onready var sheet: Control = $Shade/Sheet
@onready var audio: AudioStreamPlayer = $Audio
var previous_mouse_mode: Input.MouseMode
var selected := ""
var ended := false
var at_bench := false


func _ready() -> void:
	hide()
	$Shade.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var extent: Vector2 = $Shade.size
	var zoom := minf(extent.x / PAGE.x, extent.y / PAGE.y) * 0.96
	sheet.scale = Vector2.ONE * zoom
	sheet.position = (extent - PAGE * zoom) / 2


func _input(event: InputEvent) -> void:
	if Transition.visible or ended:
		return
	var journal_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J
	if visible and (journal_key or event.is_action_pressed("menu")):
		close()
	elif journal_key and not get_tree().paused and player.controls_enabled and not player.inventory_open:
		open_log()
	else:
		return
	get_viewport().set_input_as_handled()


func close() -> void:
	if ended or not visible:
		return
	audio.stop()
	hide()
	get_tree().paused = false
	Input.mouse_mode = previous_mouse_mode


func _begin() -> void:
	if not visible:
		previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
		show()
	audio.stop()
	for node in sheet.get_children():
		sheet.remove_child(node)
		node.queue_free()


func _label(text: String, at: Vector2, width: float, size: int, tint := PAPER, display := false) -> Label:
	var label := Label.new()
	label.position = at
	label.size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", size)
	if display:
		label.add_theme_font_override("font", Menu.DISPLAY)
	sheet.add_child(label)
	return label


func _button(text: String, x: float, y: float, width: float, action: Callable, active := false) -> Button:
	var button := Button.new()
	button.text = text
	button.position = Vector2(x, y)
	button.size = Vector2(width, 40)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Menu.DISPLAY)
	button.add_theme_font_size_override("font_size", 23)
	button.add_theme_color_override("font_color", PAPER)
	var idle := StyleBoxFlat.new()
	idle.bg_color = Color("782f28") if active else Color("282a28")
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("963f32")
	button.add_theme_stylebox_override("normal", idle)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(action)
	sheet.add_child(button)
	return button


func _picture(image: Texture2D, bounds: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = image
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.position = bounds.position
	picture.size = bounds.size
	sheet.add_child(picture)
	return picture


func _index() -> void:
	_begin()
	_label("INVESTIGATION   /   %02d OF %02d" % [story.found.size(), Evidence.FILES.size()], Vector2(26, 18), 260, 18, RED, true)
	_button("Current objective", 26, 57, 240, open_log, selected.is_empty())
	var y := 110
	for id in story.found:
		_button(Evidence.FILES[id].title, 26, y, 240, read_entry.bind(id), selected == id)
		y += 46
	if at_bench:
		_button("Pump controls", 26, 396, 240, _pump, true)
	_button("Close" if player.touch_enabled else "Close   /   J   ·   Esc", 26, 474, 240, close)


func open_log() -> void:
	if not visible:
		at_bench = false
	selected = ""
	_index()
	_label("CASE NOTES     /     VALE HOUSE", Vector2(309, 36), 560, 16, MUTED)
	_label(story.title(), Vector2(308, 74), 600, 54, PAPER, true)
	_label(story.objective(), Vector2(310, 161), 560, 23)
	_label("FIELD NOTES", Vector2(310, 310), 570, 23, RED, true)
	var note := "The keys move between tables. Search the hall, bedroom, dining room and both ends of the ground floor."
	if story.solved:
		note = "03:17 AM. The second bolt slid back. I heard it through the pipes."
	elif story.chapter == 2:
		note = "The pump test began on the hour. The photograph and tape nine give the time of failure."
	if story.found.has("last"):
		note = "The body in the hall is mine. It has been trying to keep me here. The front door key was taped to the recorder."
	_label(note, Vector2(310, 350), 550, 19, MUTED)


func read_entry(id: String, from_world := false) -> void:
	if from_world:
		at_bench = id == "last"
	selected = id
	_index()
	var entry: Dictionary = Evidence.FILES[id]
	_label(entry.kind.to_upper(), Vector2(310, 24), 550, 16, RED)
	_label(entry.title, Vector2(308, 50), 590, 44, PAPER, true)
	if entry.kind == "Photograph":
		_picture(entry.prop, Rect2(310, 110, 580, 302))
		var caption: String = entry.text
		if id == "owner":
			caption = "VALE  /  PUMP TEST  /  03:00\n" + caption
		_label(caption, Vector2(310, 425), 562, 18, MUTED)
	else:
		_label(entry.text, Vector2(310, 120), 560, 20)
	if entry.has("audio"):
		audio.stream = entry.audio
		audio.play()
		_button("Replay tape", 310, 465, 170, audio.play)
		_button("Stop", 490, 465, 98, audio.stop)
	if id == "last" and at_bench:
		_label("Front door key recovered", Vector2(610, 472), 290, 21, RED, true)


func open_clock() -> void:
	at_bench = false
	_begin()
	_label("HALL CLOCK    /    VALE HOUSE", Vector2(40, 28), 540, 19, RED, true)
	var dial := _picture(Evidence.DIAL, Rect2(45, 91, 357, 357))
	dial.draw.connect(func():
		var center := dial.size / 2
		var hours: float = (story.hour + story.minute / 60.0) * TAU / 12
		dial.draw_line(center, center + Vector2.UP.rotated(hours) * 86, Color("28221a"), 8, true)
		dial.draw_line(center, center + Vector2.UP.rotated(story.minute * TAU / 60) * 127, Color("28221a"), 4, true)
		dial.draw_circle(center, 7, Color("8b261a"))
	)
	_label("Time of failure", Vector2(455, 60), 435, 50, PAPER, true)
	var message := _label("", Vector2(456, 145), 416, 20, MUTED)
	if story.solved:
		message.text = "03:17 AM. The bolt is open."
	elif story.chapter < 2:
		message.text = "The reset instructions are missing. Find the test records in the locked upstairs room."
	else:
		var time := _label("", Vector2(455, 267), 425, 54, PAPER, true)
		time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var adjust := func(hours: int, minutes: int):
			message.text = "Set the clock to the moment the relay failed. The pump started before dawn."
			story.adjust(hours, minutes)
			time.text = "%02d  :  %02d  AM" % [story.hour, story.minute]
			dial.queue_redraw()
		adjust.call(0, 0)
		_button("Hour  −", 455, 219, 100, adjust.bind(-1, 0))
		_button("Hour  +", 562, 219, 100, adjust.bind(1, 0))
		_button("Min  −", 669, 219, 100, adjust.bind(0, -1))
		_button("Min  +", 776, 219, 100, adjust.bind(0, 1))
		_button("Set clock", 455, 348, 421, func():
			if story.submit():
				open_clock()
			else:
				message.text = "A click. The bolt stays shut. Check the start hour and elapsed minutes."
		, true)
	_button("Journal", 455, 457, 196, open_log)
	_button("Leave", 665, 457, 211, close)


func _pump() -> void:
	_begin()
	_label("IV    /    THE LAST FLUSH", Vector2(80, 54), 720, 23, RED, true)
	_label("The pump is still running.", Vector2(78, 115), 800, 58, PAPER, true)
	_label("The key from the recorder opens the front door. I can still walk away.\n\nIf I break the pump, the water stays here. So do I.", Vector2(80, 224), 755, 23)
	_button("Return to the house", 80, 421, 336, close)
	_button("Destroy the pump", 453, 421, 336, _finish.bind(false), true)


func confirm_escape() -> void:
	_begin()
	_label("IV    /    THE LAST FLUSH", Vector2(80, 54), 720, 23, RED, true)
	_label("There’s a street beyond the door.", Vector2(78, 115), 810, 51, PAPER, true)
	_label("Through the keyhole I hear a child turning on a tap. The water in my mouth starts to move.", Vector2(80, 235), 750, 23)
	_button("Stay inside", 80, 421, 336, close)
	_button("Step outside", 453, 421, 336, _finish.bind(true), true)


func _finish(escaped: bool) -> void:
	ended = true
	_begin()
	$Shade.color = Color.BLACK
	_label("FREEDOM" if escaped else "SACRIFICE", Vector2(80, 90), 750, 74, PAPER, true)
	var text := "In the parked car’s window, my reflection is all teeth.\nOne by one, the houses down the street begin to flush.\n\nYou escaped. So did it."
	if not escaped:
		text = "The pipes fall silent. He kneels beside the broken pump.\nFor the first time, I hear my voice without the water.\n\n“Thank you.”"
	_label(text, Vector2(80, 217), 775, 23)
	audio.stream = preload("res://assets/audio/house/flush.ogg") if escaped else preload("res://assets/story/thanks.ogg")
	audio.play()
	_button("Restart", 80, 425, 255, _leave.bind(Transition.WORLD))
	_button("Main menu", 355, 425, 255, _leave.bind(ProjectSettings.get_setting("application/run/main_scene")))


func _leave(path: String) -> void:
	audio.stop()
	Transition.change(path)
