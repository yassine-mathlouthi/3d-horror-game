extends Control

const Menu := preload("res://script/menu_frame.gd")

@export_group("Sprint")
## Half the width of the house. Increase for larger maps.
@export_range(1, 200, 0.5, "suffix:m") var sprint_distance := 18.0
@export_range(0, 5, 0.1, "suffix:s") var recovery_delay := 1.4
## Time to recover from empty after the delay.
@export_range(1, 30, 0.5, "suffix:s") var recovery_time := 8.0
@export_range(5, 100, 1, "suffix:%") var resume_percent := 35.0
@export_group("Low stamina")
@export_range(5, 90, 1, "suffix:%") var red_percent := 25.0
@export_range(-60, 0, 1, "suffix:dB") var heartbeat_db := -15.0

var remaining := 1.0
var exhausted := false
var _delay := 0.0
@onready var heartbeat: AudioStreamPlayer = $Heartbeat


func _ready() -> void:
	hide()
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		# Keep the bar clear of the movement stick.
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
		position.y -= 18


func advance(delta: float, sprint_metres: float) -> void:
	if sprint_metres > 0.0:
		remaining = maxf(0.0, remaining - sprint_metres / sprint_distance)
		_delay = recovery_delay
		if remaining == 0.0:
			exhausted = true
	elif remaining == 1.0:
		return
	elif _delay > 0.0:
		_delay -= delta
	else:
		remaining = minf(1.0, remaining + delta / recovery_time)
		if remaining >= resume_percent * 0.01:
			exhausted = false

	visible = remaining < 1.0
	if remaining <= red_percent * 0.01:
		var stress := 1.0 - remaining / (red_percent * 0.01)
		heartbeat.pitch_scale = 1.0 + stress * 0.2
		heartbeat.volume_db = heartbeat_db - 4.0 * (1.0 - stress)
		if not heartbeat.playing:
			heartbeat.play()
	elif heartbeat.playing:
		heartbeat.stop()
	queue_redraw()


func _draw() -> void:
	var low := remaining <= red_percent * 0.01
	var track := Rect2(Vector2.ZERO, size)
	draw_rect(track.grow(2), Color(0, 0, 0, 0.55))
	draw_rect(track, Color(Menu.SIGNAL if low else Menu.PAPER, 0.28))
	track.size.x *= remaining
	draw_rect(track, Menu.SIGNAL if low else Menu.PAPER)
	var mark := size.x * red_percent * 0.01
	draw_rect(Rect2(mark, 0, 1, size.y), Color.BLACK)
