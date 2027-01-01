extends Area3D

const DIAL := preload("res://assets/story/dial.webp")
const PAGE := preload("res://assets/story/page.webp")
const TapeProps := preload("res://script/story/tape_props.gd")
const FILES := {
	"home": {"title": "Margaret’s warning", "kind": "Diary", "prop": PAGE},
	"wash": {
		"title": "Before I woke", "kind": "Photograph", "prop": preload("res://assets/story/wash.webp"),
		"text": "The bathroom. My back is to the camera. The figure in the glass is looking straight at it."
	},
	"owner": {
		"title": "The owner", "kind": "Photograph", "prop": preload("res://assets/story/owner.webp"),
		"text": "On the back: “Dr. Adrian Vale, owner. Start of pump test.” The flashlight has the same split in the grip as mine."
	},
	"diary": {"title": "Adrian’s confession", "kind": "Diary", "prop": PAGE},
	"letter": {"title": "Margaret’s last letter", "kind": "Diary", "prop": PAGE},
	"relay": {"title": "Experiment nine", "kind": "Recording"},
	"last": {"title": "Adrian’s last recording", "kind": "Recording"},
	"zero": {"title": "Experiment zero", "kind": "Recording"},
}

var id: String
var hour_hand: Node3D
var minute_hand: Node3D
var prop: Node3D


static func make_prop(key: String, width: float) -> Node3D:
	if key in TapeProps.TAPES:
		return TapeProps.tape(key, width)
	var prop := Sprite3D.new()
	prop.texture = DIAL if key == "clock" else FILES[key].prop
	prop.pixel_size = width / prop.texture.get_width()
	prop.double_sided = false
	prop.modulate = Color(0.81, 0.79, 0.72)
	prop.add_to_group(&"paper_props")
	return prop


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	prop = make_prop(id, 0.63 if id == "clock" else 0.32)
	add_child(prop)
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


func collect_tape() -> void:
	prop.hide()
	if id != "last":
		collision_layer = 0
		return
	# The final tape covers the pump cut-off at the workbench.
	var plate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.25, 0.31, 0.04)
	plate.mesh = box
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("484944")
	plate.material_override = metal
	add_child(plate)
	var button := MeshInstance3D.new()
	var cap := CylinderMesh.new()
	cap.top_radius = 0.074
	cap.bottom_radius = 0.074
	cap.height = 0.06
	button.mesh = cap
	button.rotation.x = PI / 2
	button.position.z = 0.04
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("ac2014")
	red.emission_enabled = true
	red.emission = Color("641307")
	button.material_override = red
	add_child(button)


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
	if id in TapeProps.TAPES:
		if id not in get_parent().found:
			return "Take tape"
		return "Pump controls" if id in get_parent().played else "Play the tape on the hall TV first"
	return "Inspect " + FILES[id].kind.to_lower()


func use_by_player(_actor: CharacterBody3D) -> void:
	get_parent().inspect(id)
