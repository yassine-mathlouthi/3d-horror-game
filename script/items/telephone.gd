extends Area3D

signal answered

const BELL := preload("res://assets/audio/house/telephone.ogg")
const MESSAGE := preload("res://assets/audio/house/receiver.ogg")
var ringing := false
var heard := false
var bell := AudioStreamPlayer3D.new()
var receiver := AudioStreamPlayer.new()
var indicator := StandardMaterial3D.new()
var cycle: Tween


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.46, 0.55, 0.3)
	hit.shape = shape
	add_child(hit)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("b1a383")
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("26201d")
	rubber.roughness = 0.36
	_part(Vector3.ZERO, Vector3(0.33, 0.46, 0.1), enamel)
	_part(Vector3(-0.095, 0, 0.13), Vector3(0.055, 0.32, 0.06), rubber)
	for side in [-1, 1]:
		_part(Vector3(-0.095, side * 0.155, 0.095), Vector3(0.112, 0.094, 0.115), rubber)
	for row in 4:
		for col in 3:
			_part(Vector3(0.018 + 0.045 * col, 0.055 - 0.045 * row, 0.058),
				Vector3(0.034, 0.031, 0.02), rubber)
	indicator.albedo_color = Color("581407")
	indicator.emission = Color("ff310d")
	indicator.emission_energy_multiplier = 2.5
	_part(Vector3(0.063, 0.155, 0.056), Vector3(0.08, 0.023, 0.018), indicator)
	bell.stream = BELL
	bell.unit_size = 9.0
	bell.max_distance = 48.0
	bell.max_db = -8.0
	bell.bus = &"Effects"
	add_child(bell)
	receiver.stream = MESSAGE
	receiver.volume_db = -8
	receiver.bus = &"Effects"
	add_child(receiver)


func _part(at: Vector3, size: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	part.mesh = mesh
	part.position = at
	add_child(part)


func ring() -> void:
	if heard or ringing:
		return
	ringing = true
	cycle = create_tween()
	for i in 4:
		cycle.tween_callback(bell.play)
		cycle.tween_property(indicator, "emission_enabled", true, 0.0)
		cycle.tween_property(indicator, "emission_enabled", false, 0.0).set_delay(1.1)
		cycle.tween_interval(randf_range(1.9, 3.2))
	cycle.tween_callback(func(): ringing = false)


func interaction_prompt(_actor: CharacterBody3D) -> String:
	return "Answer telephone" if ringing else ""


func use_by_player(_actor: CharacterBody3D) -> void:
	if not ringing:
		return
	silence()
	heard = true
	receiver.play()
	answered.emit()


func silence() -> void:
	if cycle:
		cycle.kill()
	ringing = false
	indicator.emission_enabled = false
	bell.stop()
	receiver.stop()
