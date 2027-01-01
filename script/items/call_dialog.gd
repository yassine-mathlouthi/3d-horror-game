extends CanvasLayer

const Voice := preload("res://script/story/voice.gd")
var cues: Array
var lines: Array
var line := -1
var hidden_layers: Array[CanvasLayer] = []
@onready var receiver: AudioStreamPlayer = $"../Telephone".receiver


func _ready() -> void:
	receiver.process_mode = Node.PROCESS_MODE_ALWAYS
	receiver.finished.connect(_close)
	set_process(false)


func open(actor: CharacterBody3D, id := "") -> void:
	actor.key_text.hide()
	for path in ["../Overlay", "../../Player/CanvasLayer", "../../Features/QuickSlots",
			"../../Features/MobileHUD", "../../Awakening/Overlay", "../../Investigation/Notice"]:
		var layer := get_node_or_null(path) as CanvasLayer
		if layer and layer.visible:
			hidden_layers.append(layer)
			layer.hide()
	show()
	get_tree().paused = true
	if not id.is_empty():
		receiver.stream = Voice.clip(id)
		cues = Voice.cues(id)
		lines = Voice.lines(id)
		$Hint.text = "Tap to skip" if actor.touch_enabled else "Space   Skip line     ·     Esc   Hang up"
		_play_line(0)
		set_process(true)
	else:
		$Message.write("The line is dead. The wire’s been cut.")
		$Hint.text = "Tap to continue" if actor.touch_enabled else "Any key to continue"


func _play_line(index: int) -> void:
	line = index
	receiver.play(cues[line])
	$Message.write(lines[line])


func _process(_delta: float) -> void:
	if line + 1 < cues.size() and receiver.get_playback_position() >= cues[line + 1]:
		line += 1
		$Message.write(lines[line])


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	var tap := event is InputEventMouseButton or event is InputEventScreenTouch
	if not (tap or event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if line < 0 or event.is_action_pressed("menu"):
		_close()
	elif tap or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if line + 1 < lines.size():
			_play_line(line + 1)
		else:
			_close()


func _close() -> void:
	if not visible:
		return
	set_process(false)
	line = -1
	receiver.stop()
	hide()
	for layer in hidden_layers:
		layer.show()
	hidden_layers.clear()
	# Consume the skip press before movement and interactions resume.
	await get_tree().physics_frame
	await get_tree().physics_frame
	get_tree().paused = false
