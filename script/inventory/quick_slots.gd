extends Control

const COUNT := 3
const EDGE := 44.0
const GAP := 7.0
const PAPER := Color("eeeae1")

@onready var inventory: CanvasLayer = $"../../Inventory"


func _ready() -> void:
	Inventory.changed.connect(queue_redraw)
	inventory.visibility_changed.connect(_sync_visibility)
	$"../../../Player".jumpscare_started.connect(hide)
	_sync_visibility()


func _sync_visibility() -> void:
	visible = not inventory.visible and $"../../../Player".controls_enabled


func _draw() -> void:
	var factor := minf(size.x / 800.0, size.y / 648.0)
	var right := size.x - 18.0 * factor
	# Leave space for the touch controls' bag and pause buttons.
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		right = size.x - 134.0 * minf(size.x / 480.0, size.y / 360.0)
	var start := Vector2(right - (COUNT * (EDGE + GAP) - GAP) * factor, 18.0 * factor)
	draw_set_transform(start, 0.0, Vector2.ONE * factor)
	for i in COUNT:
		var box := Rect2(i * (EDGE + GAP), 0, EDGE, EDGE)
		var occupied := i < Inventory.items.size()
		draw_rect(box, Color(0.02, 0.025, 0.03, 0.56))
		draw_rect(box, Color(PAPER, 0.94 if occupied else 0.45), false, 1.0, true)
		for corner in [box.position, box.end]:
			var direction := box.get_center().direction_to(corner) * -7.0
			draw_line(corner, corner + Vector2(direction.x, 0), PAPER, 1.5, true)
			draw_line(corner, corner + Vector2(0, direction.y), PAPER, 1.5, true)
		if not occupied:
			continue
		var item := Inventory.items[i]
		var icon: Texture2D = item.icon
		if icon:
			var extent := icon.get_size()
			extent *= (EDGE - 12.0) / maxf(extent.x, extent.y)
			draw_texture_rect(icon, Rect2(box.get_center() - extent * 0.5, extent), false)
		else:
			draw_string(ThemeDB.fallback_font, box.position + Vector2(0, 28),
				str(item.name).left(1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, EDGE, 18, PAPER)
