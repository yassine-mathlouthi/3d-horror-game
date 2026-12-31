extends Node3D

const Door := preload("res://script/items/door.gd")

@export var locks: Dictionary[StringName, String] = {}


func _ready() -> void:
	var house := $"../NavigationRegion3D/Abandoned_House/Casa"
	var original: MeshInstance3D = house.get_node("Puerta")
	var panel := original.global_transform * original.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = panel.size

	for frame in house.find_children("Marco_P*", "MeshInstance3D", false, false):
		var bounds: AABB = frame.global_transform * frame.get_aabb()
		# The wide upstairs openings are not single-door frames.
		if maxf(bounds.size.x, bounds.size.z) > 1.2:
			continue
		var center := bounds.get_center()
		var entrance := center.distance_to(panel.get_center()) < 0.2
		var yaw := PI / 2.0 if bounds.size.z > bounds.size.x else 0.0
		var basis_y := Basis(Vector3.UP, yaw)
		if entrance:
			center = panel.get_center()
		else:
			center.y = bounds.position.y + panel.size.y * 0.5

		var door := Door.new()
		door.name = "Door_" + frame.name
		door.required_key = locks.get(frame.name, "")
		var offset := Vector3.RIGHT * panel.size.x * 0.5
		door.transform = global_transform.affine_inverse() * Transform3D(basis_y, center - basis_y * offset)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = offset
		door.add_child(collision)

		var leaf := MeshInstance3D.new()
		leaf.mesh = original.mesh
		leaf.transform = original.global_transform
		leaf.position += offset - panel.get_center()
		for i in leaf.mesh.get_surface_count():
			leaf.set_surface_override_material(i, original.get_surface_override_material(i))
		door.add_child(leaf)
		add_child(door)
	original.hide()
