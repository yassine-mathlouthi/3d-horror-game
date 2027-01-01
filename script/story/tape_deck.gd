extends SubViewportContainer

const Props := preload("res://script/story/tape_props.gd")
const Voice := preload("res://script/story/voice.gd")
const STATIC := preload("res://assets/story/lesed/screen_static.png")
const ENTITY := preload("res://assets/story/lesed/screen_entity.png")
const OFF := preload("res://assets/story/lesed/screen_no_signal.png")
const REVEAL_LINE := {"relay": 3, "last": 6, "zero": 0}
const PAGE_SIZE := 4

var screen := ShaderMaterial.new()
var audio: AudioStreamPlayer
var reveal_at: float
var channel: Texture2D
var counter: Label
var progress: ProgressBar
var section_buttons: Array[Button] = []
var cues: Array
var lines: Array
var transcript: Label
var page := -1


func setup(id: String, player: AudioStreamPlayer, timecode: Label, bar: ProgressBar, text: Label) -> void:
	audio = player
	audio.finished.connect(_finished)
	counter = timecode
	progress = bar
	transcript = text
	progress.max_value = audio.stream.get_length()
	cues = Voice.cues(id)
	lines = Voice.lines(id)
	reveal_at = cues[REVEAL_LINE[id]]
	screen.shader = preload("res://assets/story/lesed/crt_screen.gdshader")
	screen.set_shader_parameter("frames", STATIC)
	screen.set_shader_parameter("snap_resolution", Vector2(768, 432))
	screen.set_shader_parameter("brightness", 0.8)
	Props.apply_materials($Stage/CRT, screen)
	Props.apply_materials($Stage/VCR)
	var tape := Props.tape(id, 0.21 if id == "zero" else 0.28)
	tape.position = Vector3(0.21, 0.09, 0.37)
	tape.rotation_degrees = Vector3(67, -12, -4)
	$Stage.add_child(tape)


func page_count() -> int:
	return ceili(float(lines.size()) / PAGE_SIZE)


func play_page(index: int) -> void:
	_show_page(index)
	audio.play(cues[index * PAGE_SIZE])


func _show_page(index: int) -> void:
	if page == index:
		return
	page = index
	var start := index * PAGE_SIZE
	transcript.text = "\n".join(lines.slice(start, start + PAGE_SIZE))
	transcript.size.y = 0
	for i in section_buttons.size():
		section_buttons[i].modulate = Color.WHITE if i == index else Color("92918e")


func _finished() -> void:
	progress.value = progress.max_value


func _process(_delta: float) -> void:
	var seconds := audio.get_playback_position()
	var next := STATIC if audio.playing else OFF
	if audio.playing and seconds >= reveal_at and seconds < reveal_at + 2.4:
		next = ENTITY
	if next != channel:
		channel = next
		screen.set_shader_parameter("frames", channel)
	if audio.playing:
		progress.value = seconds
		var line := maxi(0, cues.bsearch(seconds, false) - 1)
		_show_page(floori(float(line) / PAGE_SIZE))
	counter.text = "%s   /   %s" % [_time(progress.value), _time(progress.max_value)]


func _time(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds / 60), int(seconds) % 60]
