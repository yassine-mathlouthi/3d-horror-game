extends CanvasLayer

const Evidence := preload("res://script/story/evidence.gd")
const Voice := preload("res://script/story/voice.gd")
const LETTERS := preload("res://assets/story/letters.json")
const DECK := preload("res://scenes/tape_deck.tscn")
const Menu := preload("res://script/menu_frame.gd")
const PAPER := Menu.PAPER
const MUTED := Color("b8b4a9")
const RED := Color("ef6754")
const PAGE := Vector2(930, 540)
const NOTE := Vector2(800, 1000)
const STOCK := preload("res://assets/story/notebook.webp")
const PEN := preload("res://assets/story/Kalam-Regular.ttf")
const INK := Color("242128")
const RUST := Color("79291f")

@onready var story = get_parent()
@onready var player = $"../../Player"
@onready var sheet: Control = $Shade/Sheet
@onready var audio: AudioStreamPlayer = $Audio
var previous_mouse_mode: Input.MouseMode
var reading := false
var ended := false


func _ready() -> void:
	$Shade.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hide()
	$Shade.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var extent: Vector2 = $Shade.size
	var page := NOTE if reading else PAGE
	var zoom := minf(extent.x / page.x, extent.y / page.y) * 0.96
	sheet.size = page
	sheet.pivot_offset = page / 2
	sheet.scale = Vector2.ONE * zoom
	sheet.position = (extent - page) / 2
	sheet.rotation_degrees = -1.1 if reading else 0.0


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


func _begin(on_paper := false) -> void:
	if not visible:
		previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
		show()
	audio.stop()
	reading = on_paper
	sheet.self_modulate.a = 0.0 if reading else 1.0
	$Shade.color.a = 0.65 if reading else 0.88
	_layout()
	for node in sheet.get_children():
		sheet.remove_child(node)
		node.queue_free()


func _label(text: String, at: Vector2, width: float, size: int, tint := PAPER, display := false) -> Label:
	var label := Label.new()
	sheet.add_child(label)
	label.size.x = width
	label.position = at
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", roundi(size * 0.72) if display and Language.arabic else size)
	if Language.arabic:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if not display:
			label.add_theme_constant_override("line_spacing", -roundi(size * 0.6))
	if display:
		label.add_theme_font_override("font", Menu.DISPLAY)
	label.text = text
	return label


func _button(text: String, x: float, y: float, width: float, action: Callable, active := false) -> Button:
	var button := Button.new()
	button.text = text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Menu.DISPLAY)
	button.add_theme_font_size_override("font_size", 18)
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
	button.size = Vector2(width, 40)
	button.position = Vector2(x, y)
	return button


func _picture(image: Texture2D, bounds: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = image
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sheet.add_child(picture)
	picture.size = bounds.size
	picture.position = bounds.position
	return picture


func _write(text: String, y: float, size := 34, tint := INK) -> Label:
	var line := _label(text, Vector2(119, y), 613, size, tint)
	var font := Language.ARABIC if Language.arabic else PEN
	line.add_theme_font_override("font", font)
	line.add_theme_constant_override("line_spacing", 45 - roundi(font.get_height(size)))
	return line


func _link(text: String, x: float, y: float, width: float, action: Callable, footer := false) -> void:
	var link := _button(text, x, y, width, action)
	link.flat = true
	link.alignment = HORIZONTAL_ALIGNMENT_RIGHT if Language.arabic else HORIZONTAL_ALIGNMENT_LEFT
	link.add_theme_font_override("font", Language.ARABIC if Language.arabic else PEN)
	link.add_theme_font_size_override("font_size", 20)
	link.size.y = 43
	link.add_theme_color_override("font_color", PAPER if footer else INK)
	link.add_theme_color_override("font_hover_color", RED if footer else RUST)
	link.add_theme_color_override("font_pressed_color", RED if footer else RUST)
	for state in ["normal", "hover", "pressed"]:
		link.add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _paper(entry: bool) -> void:
	_begin(true)
	_picture(STOCK, Rect2(0, 0, 800, 940))
	if entry:
		_link("‹  Journal", 75, 936, 260, open_log, true)
	_link("Close" if player.touch_enabled else "Close   [Esc]", 540, 936, 220, close, true)


func open_log() -> void:
	_paper(false)
	_write(story.title(), 57, 34, RUST)
	_write(story.objective(), 136, 26)
	var note := "The keys move between tables. Search the hall, bedroom, dining room and both ends of the ground floor."
	if story.solved:
		note = "03:17 AM. The second bolt slid back. I heard it through the pipes."
	elif story.chapter == 2:
		note = "The pump test began on the hour. The photograph and tape nine give the time of failure."
	if story.chapter >= 2 and "letter" not in story.found and "last" not in story.found:
		note = "A line in the margin: “I left you a letter in the west cupboard. — M.”"
	if "last" in story.played:
		note = "He was trying to keep me here. A brass tag on the key reads: EAST HALL · DRAWER."
	if "zero" in story.played:
		note = "Twelve. How many times have I stood here with his key?"
	_write(note, 304, 25)
	_write(tr("Evidence   %d / %d") % [story.found.size(), Evidence.FILES.size()], 440, 30, RUST)
	for i in story.found.size():
		var id: String = story.found[i]
		_link("%02d.   %s" % [i + 1, tr(Evidence.FILES[id].title)], 119, 500 + i * 44, 610, read_entry.bind(id))


func read_entry(id: String) -> void:
	var entry: Dictionary = Evidence.FILES[id]
	_paper(true)
	if entry.kind == "Recording":
		_write(entry.title, 58, 36, RUST)
		_write("Use the TV beside the downstairs hall phone to listen to this tape.", 168, 28)
		return
	if entry.kind == "Diary":
		var parts: Array = LETTERS.data[id][TranslationServer.get_locale()]
		_write(parts[0], 67, 39, RUST)
		_write(parts[1], 160, 27)
		return
	_write(entry.title, 58, 36, RUST)
	if entry.kind == "Photograph":
		_picture(entry.prop, Rect2(102, 157, 630, 390))
		var caption := tr(entry.text)
		if id == "owner":
			caption = tr("VALE  /  PUMP TEST  /  03:00") + "\n" + caption
		_write(caption, 589, 29)


func open_tv() -> void:
	_begin()
	sheet.add_child(DECK.instantiate())
	_label("Hall TV", Vector2(425, 35), 460, 23, RED, true)
	_label("Insert tape", Vector2(425, 78), 460, 46, PAPER, true)
	var row := 0
	var first: Button
	for id in Evidence.TapeProps.TAPES:
		if id not in story.found:
			continue
		var fresh: bool = id not in story.played
		var title := tr(Evidence.FILES[id].title)
		var caption := tr("New · %s") % title if fresh else title
		var button := _button(caption, 425, 185 + row * 66, 460, _insert.bind(id), fresh)
		button.size.y = 52
		if not first or fresh:
			first = button
		row += 1
	if row == 0:
		_label("No tapes yet. Look in the upstairs room.", Vector2(425, 190), 460, 20, MUTED)
	var leave := _button("Leave", 425, 457, 460, close)
	(first if first else leave).grab_focus()


func _insert(id: String) -> void:
	if not story.play_tape(id):
		return
	_begin()
	audio.stream = Voice.clip(id)
	var deck = DECK.instantiate()
	sheet.add_child(deck)
	var counter := _label("", Vector2(425, 23), 461, 18, RED, true)
	counter.text_direction = Control.TEXT_DIRECTION_LTR
	_label(Evidence.FILES[id].title, Vector2(425, 56), 461, 38, PAPER, true)
	var transcript := _label("", Vector2(425, 114), 465, 18)
	transcript.add_theme_constant_override("line_spacing", 26 - roundi(transcript.get_theme_font("font").get_height(18)))
	var progress := ProgressBar.new()
	sheet.add_child(progress)
	progress.position = Vector2(425, 338)
	progress.show_percentage = false
	progress.step = 0.01
	var track := StyleBoxFlat.new()
	track.bg_color = Color("414445")
	var fill := StyleBoxFlat.new()
	fill.bg_color = RED
	progress.add_theme_stylebox_override("background", track)
	progress.add_theme_stylebox_override("fill", fill)
	progress.size = Vector2(461, 4)
	deck.setup(id, audio, counter, progress, transcript)
	_button("Replay tape", 425, 365, 148, deck.play_page.bind(0), true).grab_focus()
	_button("Stop", 581, 365, 87, audio.stop)
	for page in deck.page_count():
		deck.section_buttons.append(_button(str(page + 1), 691 + page * 50, 365, 45, deck.play_page.bind(page)))
	_button("Eject tape", 43, 457, 156, open_tv)
	_button("Close" if player.touch_enabled else "Close   [Esc]", 210, 457, 156, close)
	if id == "last":
		_label("Front door key recovered", Vector2(425, 460), 461, 16, MUTED)
	deck.play_page(0)


func open_clock() -> void:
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
	var message := _label("", Vector2(456, 133), 416, 18, MUTED)
	if story.solved:
		message.text = "03:17 AM. The bolt is open."
	elif story.chapter < 2:
		message.text = "The reset instructions are missing. Find the test records in the locked upstairs room."
	else:
		var time := _label("", Vector2(455, 267), 425, 48, PAPER, true)
		time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var adjust := func(hours: int, minutes: int):
			message.text = "Set the clock to the moment the relay failed. The pump started before dawn."
			story.adjust(hours, minutes)
			time.text_direction = Control.TEXT_DIRECTION_LTR
			time.text = tr("%02d  :  %02d  AM") % [story.hour, story.minute]
			dial.queue_redraw()
		adjust.call(0, 0)
		_button("Hour  −", 455, 219, 100, adjust.bind(-1, 0))
		_button("Hour  +", 562, 219, 100, adjust.bind(1, 0))
		_button("Min  −", 669, 219, 100, adjust.bind(0, -1))
		_button("Min  +", 776, 219, 100, adjust.bind(0, 1))
		_button("Set clock", 455, 378, 421, func():
			if story.submit():
				open_clock()
			else:
				message.text = "A click. The bolt stays shut. Check the start hour and elapsed minutes."
		, true)
	_button("Journal", 455, 457, 196, open_log)
	_button("Leave", 665, 457, 211, close)


func open_pump() -> void:
	_begin()
	_label("IV    /    THE LAST FLUSH", Vector2(80, 54), 720, 23, RED, true)
	_label("The pump is still running.", Vector2(78, 115), 800, 58, PAPER, true)
	var thought := "The key opens the front door. I can still walk away.\n\nHe says breaking the pump will keep the water here. With me."
	if "zero" in story.played:
		thought = "He called it a transfer. If I break the pump, which one of us stays here?"
	_label(thought, Vector2(80, 224), 755, 23)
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
	sheet.self_modulate.a = 0
	var ending := preload("res://script/story/ending.gd").new()
	sheet.add_child(ending)
	await ending.play(audio, escaped, "zero" in story.played)
	_button("Restart", 190, 425, 255, _leave.bind(Transition.WORLD))
	_button("Main menu", 485, 425, 255, _leave.bind(ProjectSettings.get_setting("application/run/main_scene")))


func _leave(path: String) -> void:
	audio.stop()
	Transition.change(path)
