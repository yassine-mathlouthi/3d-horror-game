extends Control

const COUNT := Inventory.SLOT_COUNT
const EDGE := 48.0
const GAP := 5.0
const Menu := preload("res://script/menu_frame.gd")

@onready var inventory: CanvasLayer = $"../../Inventory"
@onready var player = $"../../../Player"


func _ready() -> void:
	Inventory.changed.connect(queue_redraw)
	player.battery_changed.connect(queue_redraw)
	Inventory.equipped_changed.connect(_on_equipped)
	inventory.visibility_changed.connect(_sync_visibility)
	player.jumpscare_started.connect(hide)
	_sync_visibility()


func _sync_visibility() -> void:
	visible = not inventory.visible and player.controls_enabled


func _on_equipped(_view: PackedScene) -> void:
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Transition.visible or not player.controls_enabled:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key >= KEY_1 and key <= KEY_3:
			Inventory.select_slot(key - KEY_1)
			get_viewport().set_input_as_handled()


func try_tap(point: Vector2) -> bool:
	if not is_visible_in_tree() or not player.controls_enabled:
		return false
	var local := _layout().affine_inverse() * point
	for i in COUNT:
		if _box(i).grow(GAP * 0.5).has_point(local):
			Inventory.select_slot(i)
			return true
	return false


func _box(index: int) -> Rect2:
	return Rect2(index * (EDGE + GAP), 0, EDGE, EDGE)


func _layout() -> Transform2D:
	var factor := minf(size.x / 800.0, size.y / 648.0)
	var margin := 18.0
	if player.touch_enabled:
		factor = minf(size.x / 480.0, size.y / 360.0)
		margin = 134.0
	var start := Vector2(size.x - (margin + _box(COUNT - 1).end.x) * factor, 16 * factor)
	return Transform2D(0, Vector2.ONE * factor, 0, start)


func _draw() -> void:
	draw_set_transform_matrix(_layout())
	if player.has_flashlight:
		var level: float = player.charge / player.FULL_CHARGE
		var tint := Menu.SIGNAL if level < 0.2 else Menu.PAPER
		var y := EDGE + 31.0
		draw_rect(Rect2(0, y, 51, 15), Color("0c0c0bd0"))
		draw_rect(Rect2(0, y, 51, 15), tint, false, 1.0)
		draw_rect(Rect2(51, y + 4, 3, 7), tint)
		draw_rect(Rect2(3, y + 3, 45 * level, 9), tint)
		var status := tr("EMPTY") if level <= 0 else tr("%d%%   +%d SPARE") % [ceili(level * 100), player.spare_cells]
		draw_string(Menu.DISPLAY, Vector2(61, y + 14), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tint)
	if Inventory.equipped >= 0:
		var title := tr(Inventory.items[Inventory.equipped].name).to_upper()
		var width := _box(COUNT - 1).end.x
		draw_rect(Rect2(0, EDGE + GAP, width, 21), Color("0c0c0bb0"))
		draw_string(Menu.DISPLAY, Vector2(0, EDGE + GAP + 16), title,
			HORIZONTAL_ALIGNMENT_CENTER, width, 16, Menu.PAPER)
	for i in COUNT:
		var box := _box(i)
		var occupied := i < Inventory.items.size()
		var active := Inventory.equipped == i
		draw_rect(box, Color("211b18ee") if active else Color("0c0c0bb0"))
		draw_rect(box, Color(Menu.PAPER, 0.55 if active else 0.18), false, 1)
		draw_string(Menu.DISPLAY, box.position + Vector2(5, 16), str(i + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Menu.PAPER if occupied else Menu.MUTED)
		if active:
			draw_rect(Rect2(box.position + Vector2(0, EDGE - 3), Vector2(EDGE, 3)), Menu.SIGNAL)
		if not occupied:
			draw_rect(Rect2(box.get_center() - Vector2(4, 1), Vector2(8, 2)), Color(Menu.PAPER, 0.24))
			continue
		var item := Inventory.items[i]
		var icon: Texture2D = item.icon
		if icon:
			var extent := icon.get_size()
			extent *= (EDGE - 16.0) / maxf(extent.x, extent.y)
			draw_texture_rect(icon, Rect2(box.get_center() + Vector2(3, 2) - extent * 0.5, extent), false)
		else:
			draw_string(ThemeDB.fallback_font, box.position + Vector2(0, 28),
				str(item.name).left(1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, EDGE, 18, Menu.PAPER)
