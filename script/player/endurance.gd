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
@export_range(-60, 0, 1, "suffix:dB") var heartbeat_db := -5.0
@export_range(0.1, 3, 0.1, "suffix:s") var heartbeat_fade_in := 0.4
@export_range(0.1, 4, 0.1, "suffix:s") var heartbeat_fade_out := 1.5

var remaining := 1.0
var exhausted := false
var _delay := 0.0
var _heartbeat_gain := 0.0
var _stress := 0.0
@onready var hunter := get_node_or_null("../../../NavigationRegion3D/enemy") as CharacterBody3D
@onready var actor: CharacterBody3D = $"../.."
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
		_update_heartbeat(delta)
		return
	elif _delay > 0.0:
		_delay -= delta
	else:
		remaining = minf(1.0, remaining + delta / recovery_time)
		if remaining >= resume_percent * 0.01:
			exhausted = false

	visible = remaining < 1.0
	_update_heartbeat(delta)
	queue_redraw()


func _update_heartbeat(delta: float) -> void:
	var threshold := red_percent * 0.01
	var proximity := 0.0
	if is_instance_valid(hunter) and hunter.is_physics_processing():
		var offset := hunter.global_position - actor.global_position
		offset.y *= 1.6
		proximity = 1.0 - smoothstep(2.0, 12.0, offset.length())
	var fatigue := maxf(0.0, 1.0 - remaining / threshold)
	var target := maxf(proximity, 1.0 if remaining <= threshold else 0.0)
	var duration := heartbeat_fade_in if target > _heartbeat_gain else heartbeat_fade_out
	_heartbeat_gain = move_toward(_heartbeat_gain, target, delta / duration)
	_stress = move_toward(_stress, 1.0 - (1.0 - fatigue) * (1.0 - proximity), delta / duration)
	if _heartbeat_gain == 0.0:
		if heartbeat.playing:
			heartbeat.stop()
		return

	# The loop averages 111 BPM; rise from 94 to 140 under strain.
	heartbeat.pitch_scale = lerpf(0.85, 1.26, _stress)
	var peak := db_to_linear(heartbeat_db - 4.0 * (1.0 - _stress))
	heartbeat.volume_linear = peak * smoothstep(0.0, 1.0, _heartbeat_gain)
	if not heartbeat.playing:
		heartbeat.play()


func _draw() -> void:
	var low := remaining <= red_percent * 0.01
	var track := Rect2(Vector2.ZERO, size)
	draw_rect(track.grow(2), Color(0, 0, 0, 0.55))
	draw_rect(track, Color(Menu.SIGNAL if low else Menu.PAPER, 0.28))
	track.size.x *= remaining
	draw_rect(track, Menu.SIGNAL if low else Menu.PAPER)
	var mark := size.x * red_percent * 0.01
	draw_rect(Rect2(mark, 0, 1, size.y), Color.BLACK)
