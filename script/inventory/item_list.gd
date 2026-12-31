extends CanvasLayer

const Menu := preload("res://script/menu_frame.gd")
const SLOT_COUNT := 12
const SLOT_SIZE := Vector2(112, 92)

@onready var grid: GridContainer = $Root/InventoryPanel/Margin/VBox/Grid
@onready var panel: PanelContainer = $Root/InventoryPanel
@onready var player = $"../../Player"


func _ready() -> void:
	hide()
	player.jumpscare_started.connect(_close)
	Inventory.changed.connect(update_inventory)
	$Root.resized.connect(_fit_panel)
	panel.resized.connect(_fit_panel)
	update_inventory()
	_fit_panel()


func _fit_panel() -> void:
	var bounds: Vector2 = $Root.size * 0.77
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * minf(bounds.x / panel.size.x, bounds.y / panel.size.y)


func _input(event: InputEvent) -> void:
	if not player.controls_enabled or Transition.visible:
		return
	var tapped: bool = event is InputEventScreenTouch and event.pressed
	if visible and (tapped or event.is_action_pressed("menu") or event.is_action_pressed("Inventory")):
		_close()
	elif event.is_action_pressed("Inventory"):
		player.inventory_open = true
		show()
	else:
		return
	get_viewport().set_input_as_handled()


func _close() -> void:
	player.inventory_open = false
	hide()


func update_inventory() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()

	var count := Inventory.items.size()
	%Count.text = "ITEMS   /   %02d" % count
	for index in maxi(SLOT_COUNT, count):
		var slot := _create_slot(index, index < count)
		grid.add_child(slot)
		if index < count:
			_add_item(slot, Inventory.items[index])
	panel.reset_size.call_deferred()


func _create_slot(index: int, occupied: bool) -> PanelContainer:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("281715") if occupied else Color("101517")
	style.border_color = Menu.SIGNAL if occupied else Color("303739")
	style.set_border_width_all(1)
	if occupied:
		style.border_width_left = 3
	style.set_content_margin_all(6)

	var slot := PanelContainer.new()
	slot.custom_minimum_size = SLOT_SIZE
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slot.add_theme_stylebox_override("panel", style)

	var number := Label.new()
	number.text = "%02d" % (index + 1)
	number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	number.add_theme_font_size_override("font_size", 12)
	number.add_theme_color_override("font_color", Menu.SIGNAL if occupied else Color("687273"))
	slot.add_child(number)
	return slot


func _add_item(slot: PanelContainer, item: Dictionary) -> void:
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	slot.add_child(content)

	if item.get("icon"):
		var icon := TextureRect.new()
		icon.texture = item.icon
		icon.custom_minimum_size.y = 46
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		content.add_child(icon)

	var label := Label.new()
	label.text = str(item.name).capitalize().to_upper()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", Menu.DISPLAY)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Menu.PAPER)
	content.add_child(label)
