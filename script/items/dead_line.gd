extends CanvasLayer


func open(actor: CharacterBody3D) -> void:
	actor.key_text.hide()
	$Message.text = "The line is dead. The wire’s been cut."
	$Hint.text = "Tap to continue" if actor.touch_enabled else "Press any key or click to continue"
	show()
	get_tree().paused = true


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		hide()
		# Let the dismissing press expire before the player polls actions again.
		await get_tree().physics_frame
		await get_tree().physics_frame
		get_tree().paused = false
