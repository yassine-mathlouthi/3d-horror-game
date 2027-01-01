extends Label

var writing: Tween


func write(line: String) -> void:
	if writing:
		writing.kill()
	text = line
	# Lay out the whole line first so it doesn't slide sideways as it appears.
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	visible_characters = 0
	show()
	writing = create_tween()
	writing.tween_property(self, "visible_characters", line.length(), line.length() / 27.0)
