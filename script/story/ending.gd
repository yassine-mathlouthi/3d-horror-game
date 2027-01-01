extends Control

const Voice := preload("res://script/story/voice.gd")
const Menu := preload("res://script/menu_frame.gd")
const ENDINGS := {
	"freedom": ["01   /   Freedom", "You escaped… and so did it."],
	"sacrifice": ["02   /   Sacrifice", "Some things are better left forgotten."],
	"replacement": ["03   /   The Replacement", "Don’t let him escape."],
}

var caption := Label.new()
var image := TextureRect.new()
var audio: AudioStreamPlayer


func play(player: AudioStreamPlayer, escaped: bool, heard_zero: bool) -> void:
	audio = player
	var id := "freedom" if escaped else ("replacement" if heard_zero else "sacrifice")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(image)
	image.texture = load("res://assets/story/%s.webp" % id)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = Vector2(664, 415)
	image.position = Vector2(133, 0)
	image.pivot_offset = image.size / 2
	add_child(caption)
	caption.size = Vector2(870, 80)
	caption.position = Vector2(30, 438)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 25)
	caption.add_theme_color_override("font_color", Menu.PAPER)
	var reveal := create_tween().set_parallel()
	reveal.tween_property(image, "modulate:a", 1.0, 1.5).from(0.0)
	reveal.tween_property(image, "scale", Vector2.ONE * 1.09, 12.0)
	if not escaped:
		_sound(preload("res://assets/audio/house/breaker_trip.ogg"))
		var pipes := _sound(preload("res://assets/audio/house/flush.ogg"))
		reveal.tween_property(pipes, "volume_db", -55, 4)
	await get_tree().create_timer(1.6).timeout
	await _speak(id)
	caption.text = ""
	if escaped:
		for i in 3:
			_sound(preload("res://assets/audio/house/flush.ogg"), -9 - i * 5)
			await get_tree().create_timer(0.8).timeout
		_sound(preload("res://assets/story/giggle.ogg"))
	elif heard_zero:
		var bell := _sound(preload("res://assets/audio/house/telephone.ogg"))
		await get_tree().create_timer(1.8).timeout
		bell.stop()
		await _speak("call4")
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0, 1.2)
	await fade.finished
	image.hide()
	caption.position.y = 235
	caption.text = ENDINGS[id][1]
	var title := Label.new()
	add_child(title)
	title.text = ENDINGS[id][0]
	title.position.y = 122
	title.size.x = size.x
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Menu.DISPLAY)
	title.add_theme_font_size_override("font_size", 42 if Language.arabic else 62)
	title.add_theme_color_override("font_color", Menu.SIGNAL)
	await create_tween().tween_property(self, "modulate:a", 1, 1.0).finished
	if id == "replacement":
		await get_tree().create_timer(3).timeout
		await create_tween().tween_property(self, "modulate:a", 0, 0.7).finished


func _speak(id: String) -> void:
	var lines := Voice.lines(id)
	var cues := Voice.cues(id)
	var subtitles := create_tween().set_parallel()
	for i in lines.size():
		subtitles.tween_callback(caption.set_text.bind(lines[i])).set_delay(cues[i])
	audio.stream = Voice.clip(id)
	audio.play()
	await get_tree().create_timer(audio.stream.get_length()).timeout


func _sound(clip: AudioStream, level := -10.0) -> AudioStreamPlayer:
	var effect := AudioStreamPlayer.new()
	effect.bus = &"Effects"
	effect.stream = clip
	effect.volume_db = level
	add_child(effect)
	effect.play()
	return effect
