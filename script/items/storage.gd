extends StaticBody3D

enum Kind { DRAWER, CUPBOARD, WARDROBE }

const WOOD := preload("res://assets/models/Abandoned_House/Textures/Madera4.jpg")
const CREAK := preload("res://assets/audio/doors/creak.ogg")
const LATCH := preload("res://assets/audio/doors/latch.ogg")
const CELL := preload("res://assets/audio/key_drop.wav")
const SurvivalModel := preload("res://script/items/survival_model.gd")

var kind: Kind
var drawer_mesh: MeshInstance3D
var moving := false
var opened := false
var looted := false
var evidence_id := ""
var hidden_item: Sprite3D
@onready var story = $"../../Investigation"
var front := Node3D.new()
var cell: Node3D
var sound := AudioStreamPlayer3D.new()
var wood := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()


func _ready() -> void:
	wood.albedo_texture = WOOD
	wood.albedo_color = Color("c9bba8")
	brass.albedo_color = Color("b28854")
	brass.metallic = 0.45
	brass.roughness = 0.38
	brass.emission_enabled = true
	brass.emission = Color("654420")
	brass.emission_energy_multiplier = 0.55
	dark.albedo_color = Color("211c18")
	add_child(front)
	add_child(sound)
	sound.bus = &"Effects"
	sound.unit_size = 1.5
	sound.max_distance = 12.0
	var shape := BoxShape3D.new()
	var hit := CollisionShape3D.new()
	hit.shape = shape
	add_child(hit)
	if kind == Kind.DRAWER:
		# The imported drawer includes its own handle and starts partly open.
		drawer_mesh.reparent(front)
		var bounds := front.global_transform.affine_inverse() * drawer_mesh.global_transform * drawer_mesh.get_aabb()
		drawer_mesh.position.z += 0.08 - bounds.end.z
		collision_layer = 4
		shape.size = Vector3(0.81, 0.29, 0.48)
		hit.position.z = 0.2
		_battery(front, Vector3(0, -0.016, -0.21))
	else:
		shape.size = Vector3(1.04, 2.12, 0.64)
		hit.position.y = 1.06
		_box(self, Vector3(0, 1.06, -0.29), Vector3(1.03, 2.1, 0.06), dark)
		for side in [-1, 1]:
			_box(self, Vector3(side * 0.49, 1.06, 0), Vector3(0.055, 2.1, 0.61), wood)
		for y in [0.06, 2.09]:
			_box(self, Vector3(0, y, 0), Vector3(1.08, 0.09, 0.68), wood)
		front.position = Vector3(-0.46, 1.07, 0.313)
		_box(front, Vector3(0.46, 0, 0), Vector3(0.91, 1.91, 0.046), wood)
		_box(front, Vector3(0.81, 0, 0.056), Vector3(0.04, 0.19, 0.074), brass)
		if kind == Kind.WARDROBE:
			for y in range(5):
				_box(front, Vector3(0.46, 0.34 + y * 0.065, 0.026), Vector3(0.56, 0.03, 0.012), dark)
		else:
			for y in [0.58, 1.08, 1.58]:
				_box(self, Vector3(0, y, 0), Vector3(0.93, 0.04, 0.55), wood)
			_battery(self, Vector3(0, 1.14, 0.15))


func _box(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> void:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	block.mesh = mesh
	block.position = center
	parent.add_child(block)


func _battery(parent: Node3D, center: Vector3) -> void:
	cell = Node3D.new()
	parent.add_child(cell)
	cell.position = center
	cell.hide()
	var model := SurvivalModel.create(SurvivalModel.BATTERY)
	if model:
		model.rotation.z = -PI / 2
		model.scale = Vector3.ONE * 4.2
		model.position.x = -0.106
		cell.add_child(model)
		return
	var wrapper := StandardMaterial3D.new()
	wrapper.albedo_color = Color("f6ac32")
	wrapper.emission_enabled = true
	wrapper.emission = Color("c47b17")
	for end in [false, true]:
		var part := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.037
		cylinder.bottom_radius = 0.037
		cylinder.height = 0.055 if end else 0.14
		cylinder.material = wrapper if end else dark
		part.mesh = cylinder
		part.rotation.z = PI / 2
		part.position.x = 0.097 if end else 0.0
		cell.add_child(part)
	_box(cell, Vector3(0.13, 0, 0), Vector3(0.015, 0.026, 0.026), brass)


func _has_evidence() -> bool:
	if not opened or evidence_id.is_empty() or evidence_id in story.found:
		return false
	return story.available(evidence_id)


func conceal(id: String) -> void:
	evidence_id = id
	hidden_item = Sprite3D.new()
	hidden_item.texture = preload("res://script/story/evidence.gd").FILES[id].prop
	hidden_item.pixel_size = 0.24 / hidden_item.texture.get_width()
	if kind == Kind.DRAWER:
		front.add_child(hidden_item)
		hidden_item.rotation.x = -PI / 2
		hidden_item.position = Vector3(0.23, 0.02, -0.16)
	else:
		add_child(hidden_item)
		hidden_item.position = Vector3(0, 1.74, 0.12)
	hidden_item.hide()
	story.progressed.connect(_refresh_item)


func _refresh_item() -> void:
	if hidden_item:
		hidden_item.visible = _has_evidence()


func _locked() -> bool:
	return evidence_id == "zero" and looted and not opened and not story.available(evidence_id)


func interaction_prompt(actor: CharacterBody3D) -> String:
	if moving:
		return ""
	if kind == Kind.WARDROBE:
		if to_local(actor.global_position).z < 0.32:
			return ""
		if actor.global_position.distance_squared_to(global_position) > 4.0:
			return "Move closer to hide"
		return "Hide in wardrobe" if actor.can_hide() else "Break line of sight first"
	if _has_evidence():
		return "Read folded letter" if evidence_id == "letter" else "Play hidden tape"
	if _locked():
		return "Lower compartment locked"
	if opened and cell.visible:
		return "Take battery"
	return ("Close " if opened else "Open ") + ("drawer" if kind == Kind.DRAWER else "cupboard")


func use_by_player(actor: CharacterBody3D) -> void:
	if moving:
		return
	if _has_evidence():
		story.inspect(evidence_id)
		return
	if _locked():
		return
	if kind == Kind.WARDROBE:
		if to_local(actor.global_position).z >= 0.32 and actor.global_position.distance_squared_to(global_position) <= 4.0 and actor.can_hide():
			_play(LATCH)
			actor.enter_wardrobe(self)
		return
	if opened and cell.visible:
		actor.collect_cell()
		looted = true
		cell.hide()
		_play(CELL)
		return
	moving = true
	opened = not opened
	_refresh_item()
	if opened and not looted:
		cell.show()
	_play(CREAK if opened else LATCH)
	get_tree().call_group(&"hunters", &"hear_noise", actor.global_position, 7.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if kind == Kind.DRAWER:
		tween.tween_property(front, "position:z", 0.365 if opened else 0.0, 0.38)
	else:
		tween.tween_property(front, "rotation:y", -1.62 if opened else 0.0, 0.56)
	await tween.finished
	moving = false


func _play(clip: AudioStream) -> void:
	sound.stream = clip
	sound.volume_db = -10
	sound.pitch_scale = 1.32 if kind == Kind.DRAWER else 0.87
	sound.play()
