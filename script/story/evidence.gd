extends Area3D

const DIAL := preload("res://assets/story/dial.webp")
const PAGE := preload("res://assets/story/page.webp")
const TAPE := preload("res://assets/story/tape.webp")
const FILES := {
	"home": {
		"title": "The house rules", "kind": "Diary", "prop": PAGE,
		"text": "8 October\n\nHe put a second lock on the basement today. The key turns, but the bolt won’t move until the hall clock reads the minute the pump failed.\n\nHe keeps the test records upstairs, in the room beyond the stair rail. Both keys are downstairs. He never leaves them in the same place twice.\n\n— M."
	},
	"wash": {
		"title": "Before I woke", "kind": "Photograph", "prop": preload("res://assets/story/wash.webp"),
		"text": "The bathroom. My back is to the camera. The figure in the glass is looking straight at it."
	},
	"owner": {
		"title": "The owner", "kind": "Photograph", "prop": preload("res://assets/story/owner.webp"),
		"text": "On the back: “Dr. Adrian Vale, owner. Start of pump test.” The flashlight has the same split in the grip as mine."
	},
	"diary": {
		"title": "In my handwriting", "kind": "Diary", "prop": PAGE,
		"text": "9 October · A. Vale\n\nI started the pump in the early hours, before sunrise. I asked the water to say my name. It answered in my voice. It even took a breath first.\n\nIf I forget again: start with the hour on the photograph. Add the minutes on tape nine. Set the clock beside the downstairs phone.\n\nThe signature is mine. I remember signing it."
	},
	"relay": {
		"title": "Test nine", "kind": "Field recording", "prop": TAPE,
		"audio": preload("res://assets/story/relay.ogg"),
		"text": "Test nine. The relay held for seventeen minutes after the hour. Then every tap began to breathe.\n\nI pulled the plug. The clock kept ticking. Inside the wall."
	},
	"last": {
		"title": "Camera four", "kind": "Surveillance audio", "prop": TAPE,
		"audio": preload("res://assets/story/last.ogg"),
		"text": "I am Doctor Vale. I built this house around the well. I thought I could teach the water to speak. I was wrong. It learned to be me.\n\nI am still here, in the ruined body by the stairs. If you are holding my light, you are the thing I was trying to keep inside.\n\nPlease. Break the pump."
	}
}

var id: String
var hour_hand: Node3D
var minute_hand: Node3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var prop := Sprite3D.new()
	prop.texture = DIAL if id == "clock" else FILES[id].prop
	prop.pixel_size = (0.63 if id == "clock" else 0.32) / prop.texture.get_width()
	prop.double_sided = false
	prop.modulate = Color(0.81, 0.79, 0.72)
	add_child(prop)
	prop.add_to_group(&"paper_props")
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.71, 0.71, 0.12) if id == "clock" else Vector3(0.48, 0.53, 0.14)
	hit.shape = shape
	add_child(hit)
	if id == "clock":
		hour_hand = _hand(0.135, 0.015)
		minute_hand = _hand(0.215, 0.009)
	else:
		add_to_group(&"evidence")


func _hand(length: float, width: float) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	var hand := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, length, 0.006)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("271d19")
	mesh.material = mat
	hand.mesh = mesh
	hand.position = Vector3(0, length / 2, width)
	pivot.add_child(hand)
	return pivot


func set_time(hour: int, minute: int) -> void:
	hour_hand.rotation.z = -TAU * (hour + minute / 60.0) / 12.0
	minute_hand.rotation.z = -TAU * minute / 60.0


func interaction_prompt(_actor: CharacterBody3D) -> String:
	if id == "clock":
		return "Examine hall clock"
	return "Inspect " + FILES[id].kind.to_lower()


func use_by_player(_actor: CharacterBody3D) -> void:
	get_parent().inspect(id)
