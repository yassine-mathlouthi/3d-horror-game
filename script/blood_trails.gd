extends Node3D

# Low flat meshes work in the Compatibility renderer, which lacks projected decals.
const GROUND := 1.85
const UPSTAIRS := 5.419
const CELLAR := -1.736


func _ready() -> void:
	var pool := _stain(preload("res://assets/blood/pool.webp"))
	var spill := _stain(preload("res://assets/blood/spill.webp"))
	var drops := _stain(preload("res://assets/blood/drops.webp"))
	var drag := _stain(preload("res://assets/blood/drag.webp"))

	# From the bathroom tiles into the telephone hall.
	_place(spill, Vector3(-4.94, GROUND, -30.98), 1.36, 1.05, 33)
	_place(drops, Vector3(-4.37, GROUND, -30.01), 1.67, 0.92, -66)
	_place(drag, Vector3(-4.15, GROUND, -28.62), 1.51, 0.72, -84)
	_place(drops, Vector3(-3.94, GROUND, -27.23), 1.32, 0.94, -48)
	_place(pool, Vector3(-0.14, GROUND, -26.57), 1.68, 1.45, 15)
	_place(drops, Vector3(0.78, GROUND, -26.96), 1.31, 0.92, 172)
	_place(drag, Vector3(2.74, GROUND, -26.12), 2.18, 0.79, 9)
	_place(drops, Vector3(4.77, GROUND, -26.54), 1.74, 0.62, -16)

	# Side rooms, basement entrance and front door.
	_place(pool, Vector3(-11.59, GROUND, -25.47), 2.55, 1.84, 75)
	_place(drops, Vector3(-10.04, GROUND, -25.21), 1.91, 1.4, 12)
	_place(drag, Vector3(-7.35, GROUND, -26.15), 2.23, 0.91, 161)
	_place(spill, Vector3(-0.94, GROUND, -31.14), 1.87, 1.18, -33)
	_place(drops, Vector3(5.88, GROUND, -28.88), 1.22, 1.16, 32)
	_place(spill, Vector3(8.84, GROUND, -25.89), 2.32, 1.68, 144)
	_place(drops, Vector3(11.83, GROUND, -26.05), 2.08, 0.94, 8)
	_place(drag, Vector3(13.62, GROUND, -22.33), 2.4, 1.09, -97)
	_place(drops, Vector3(13.44, GROUND, -21.16), 0.96, 0.84, 68)
	_place(pool, Vector3(18.09, GROUND, -26.94), 1.78, 1.45, 186)

	# Upper landing and the room with the test records.
	_place(spill, Vector3(6.73, UPSTAIRS, -28.85), 1.76, 1.23, 101)
	_place(drops, Vector3(7.26, UPSTAIRS, -27.29), 1.78, 1.14, -38)
	_place(drag, Vector3(10.49, UPSTAIRS, -27.22), 2.57, 0.79, -4)
	_place(drops, Vector3(14.17, UPSTAIRS, -29.47), 1.85, 0.82, 74)
	_place(pool, Vector3(13.72, UPSTAIRS, -31.96), 2.61, 1.95, 124)
	_place(drops, Vector3(15.23, UPSTAIRS, -32.74), 1.26, 1.14, -11)
	_place(spill, Vector3(17.26, UPSTAIRS, -25.52), 1.9, 1.45, 24)

	# Larger, overlapping stains near the pump.
	_place(drops, Vector3(12.61, CELLAR, -28.93), 1.82, 1.35, 21)
	_place(drag, Vector3(13.61, CELLAR, -28.03), 2.55, 1.23, -49)
	_place(pool, Vector3(15.79, CELLAR, -26.79), 3.37, 2.62, -16)
	_place(spill, Vector3(16.55, CELLAR, -26.17), 1.78, 1.62, -135)
	_place(drops, Vector3(15.24, CELLAR, -25.38), 2.17, 1.78, 55)
	_place(spill, Vector3(10.08, CELLAR, -24.32), 2.63, 1.91, -18)
	_place(drag, Vector3(11.91, CELLAR, -24.91), 2.46, 0.92, 18)


func _stain(texture: Texture2D) -> PlaneMesh:
	var surface := StandardMaterial3D.new()
	surface.albedo_texture = texture
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.roughness = 0.52
	surface.metallic_specular = 0.22
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = surface
	return plane


func _place(plane: PlaneMesh, at: Vector3, width: float, depth: float, yaw: float) -> void:
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.position = at
	mark.rotation_degrees.y = yaw
	mark.scale = Vector3(width, 1, depth)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visibility_range_end = 22.0
	add_child(mark)
