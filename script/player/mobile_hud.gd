extends CanvasLayer


func _ready() -> void:
	# A laptop with a touchscreen is still a desktop build.
	if not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")):
		queue_free()
		return
	_setup_controls()


func _setup_controls() -> void:
	var player := get_node("../../Player")
	var inventory := get_node("../Inventory") as CanvasLayer
	var controls := load("res://scenes/touch_controllers.tscn").instantiate() as Control
	controls.look_requested.connect(player.look)
	controls.quick_slots = $"../QuickSlots/Slots"
	controls.guide = player.get_node("CanvasLayer/ControlGuide")
	player.jumpscare_started.connect(hide)
	inventory.visibility_changed.connect(func(): visible = not inventory.visible and player.controls_enabled)
	player.touch_enabled = true
	inventory.get_node("Root/InventoryPanel/Margin/VBox/Hint").text = "Tap to close"
	add_child(controls)
