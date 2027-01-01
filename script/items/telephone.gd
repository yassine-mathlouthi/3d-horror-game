extends Area3D

signal answered

const BELL := preload("res://assets/audio/house/telephone.ogg")
const MESSAGE := preload("res://assets/audio/house/receiver.ogg")
const ROTARY := "res://assets/soviet_horror/Rotary.glb"
var ringing := false
var bell := AudioStreamPlayer3D.new()
var receiver := AudioStreamPlayer.new()
var indicator := StandardMaterial3D.new()
var cycle: Tween


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.54, 0.42, 0.43)
	hit.shape = shape
	add_child(hit)
	indicator.albedo_color = Color("581407")
	indicator.emission = Color("ff310d")
	indicator.emission_energy_multiplier = 2.5
	if ResourceLoader.exists(ROTARY):
		var phone: Node3D = load(ROTARY).instantiate()
		phone.scale = Vector3.ONE * 1.48
		phone.position.y = -0.13
		add_child(phone)
		_part(Vector3(0.132, -0.092, 0.149), Vector3(0.031, 0.015, 0.012), indicator)
		_cut_line()
	else:
		_wall_phone()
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


func _cut_line() -> void:
	var cable := StandardMaterial3D.new()
	cable.albedo_color = Color("231914")
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color("e58b47")
	var points := PackedVector3Array([
		Vector3(0.12, -0.09, -0.08), Vector3(0.25, -0.12, -0.06),
		Vector3(0.31, -0.12, 0.07), Vector3(0.29, -0.12, 0.25),
		Vector3(0.28, -0.26, 0.27), Vector3(0.3, -0.38, 0.27),
	])
	for i in range(1, points.size()):
		_wire(points[i-1], points[i], 0.008, cable)
	for side in [-1, 1]:
		_wire(points[-1], points[-1] + Vector3(side * 0.012, -0.036, 0), 0.003, copper)


func _wire(start: Vector3, end: Vector3, radius: float, finish: Material) -> void:
	var segment := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.radial_segments = 8
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = start.distance_to(end) + radius
	tube.material = finish
	segment.mesh = tube
	segment.position = (start + end) / 2
	segment.quaternion = Quaternion(Vector3.UP, start.direction_to(end))
	add_child(segment)


func _wall_phone() -> void:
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
	_part(Vector3(0.063, 0.155, 0.056), Vector3(0.08, 0.023, 0.018), indicator)


func _part(at: Vector3, size: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	part.mesh = mesh
	part.position = at
	add_child(part)


func ring() -> void:
	if ringing or receiver.playing:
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
	if receiver.playing:
		return ""
	return "Answer telephone" if ringing else "Try to call out"


func use_by_player(actor: CharacterBody3D) -> void:
	if not ringing:
		if not receiver.playing:
			$"../CallDialog".open(actor)
		return
	silence()
	answered.emit()
	$"../CallDialog".open(actor, true)


func silence() -> void:
	if cycle:
		cycle.kill()
	ringing = false
	indicator.emission_enabled = false
	bell.stop()
	receiver.stop()
