extends Node3D

const LAMP_GLOW := 0.3

@export var mesh_visibility_range := 90.0
@export var mesh_visibility_margin := 10.0
@export var practical_light_energy := 0.48
@export var practical_light_range := 4.0
@export var max_practical_lights := 14
@export var key_practical_shadow_count := 0

var _lights: Array[Light3D] = []
var _bulbs: Array[StandardMaterial3D] = []
var _last_view := Vector3.INF
var _regular_materials: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
var _lamp_materials: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}


func _ready() -> void:
	_enable_house_collision()
	_fix_basement_access()
	_optimize_scene(self)
	_refresh_lights()
	_regular_materials.clear()
	_lamp_materials.clear()


func set_house_power(level: float) -> void:
	# Visibility is managed separately as the player changes rooms.
	for light in _lights:
		light.light_energy = _light_energy(light) * level
	for bulb in _bulbs:
		bulb.emission_energy_multiplier = LAMP_GLOW * level


func is_dark_at(point: Vector3) -> bool:
	for i in mini(max_practical_lights, _lights.size()):
		var light := _lights[i]
		if not light.visible or light.light_energy < 0.2:
			continue
		var offset := point - light.global_position
		if offset.length_squared() > practical_light_range * practical_light_range * 0.55:
			continue
		if light is SpotLight3D and -light.global_basis.z.dot(offset.normalized()) < cos(deg_to_rad(light.spot_angle)):
			continue
		var ray := PhysicsRayQueryParameters3D.create(point, light.global_position, 1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true


func _light_energy(light: Light3D) -> float:
	return practical_light_energy * (1.15 if light is SpotLight3D else 1.0)


func _enable_house_collision() -> void:
	# Bake the imported 100x scale into the existing faces once. Tiny local
	# triangles otherwise miss short physics queries near the walls.
	var body: StaticBody3D = $Casa/StaticBody3D
	var walls: CollisionShape3D = body.get_node("CollisionShape3D")
	var source := walls.shape as ConcavePolygonShape3D
	var baked_transform := walls.global_transform
	baked_transform.origin -= body.global_position
	body.global_basis = Basis.IDENTITY
	walls.transform = Transform3D.IDENTITY
	var shell := ConcavePolygonShape3D.new()
	shell.backface_collision = true
	shell.set_faces(baked_transform * source.get_faces())
	walls.shape = shell
	walls.disabled = false


func _fix_basement_access() -> void:
	# The imported convex patio hull fills the stairwell. Its 62-triangle
	# surface follows the exterior instead and leaves the opening clear.
	var patio: MeshInstance3D = $Casa/Patio
	var collider: CollisionShape3D = patio.get_node("StaticBody3D/CollisionShape3D")
	var surface := ConcavePolygonShape3D.new()
	surface.set_faces(collider.global_transform.affine_inverse() * patio.global_transform * patio.mesh.get_faces())
	collider.shape = surface


func _process(_delta: float) -> void:
	_refresh_lights()


func _refresh_lights() -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.global_position.distance_squared_to(_last_view) < 0.25:
		return
	_last_view = camera.global_position
	_lights.sort_custom(_closer_light)
	for i in _lights.size():
		_lights[i].visible = i < max_practical_lights
		_lights[i].shadow_enabled = i < key_practical_shadow_count


func _closer_light(a: Light3D, b: Light3D) -> bool:
	# Prioritize this floor over fixtures directly above or below the camera.
	var weight := Vector3(1, 2, 1)
	return ((_last_view - a.global_position) * weight).length_squared() < \
		((_last_view - b.global_position) * weight).length_squared()


func _optimize_scene(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if _uses_runtime_visibility_culling(mesh_instance):
			mesh_instance.visibility_range_end = mesh_visibility_range
			mesh_instance.visibility_range_end_margin = mesh_visibility_margin
		else:
			mesh_instance.visibility_range_end = 0.0
			mesh_instance.visibility_range_end_margin = 0.0
		_fix_room_surface_materials(mesh_instance)
	elif node is Light3D:
		_tune_practical_light(node)

	for child in node.get_children():
		_optimize_scene(child)


func _uses_runtime_visibility_culling(mesh_instance: MeshInstance3D) -> bool:
	return not String(mesh_instance.name).begins_with("Plane_")


func _fix_room_surface_materials(mesh_instance: MeshInstance3D) -> void:
	if mesh_instance.mesh == null:
		return

	for surface_index in mesh_instance.mesh.get_surface_count():
		var material := mesh_instance.get_active_material(surface_index) as StandardMaterial3D
		if material == null:
			continue

		# A shared source can appear on both a lamp and ordinary geometry.
		var is_lamp_surface := _is_lamp_surface(mesh_instance, material)
		var cache := _lamp_materials if is_lamp_surface else _regular_materials
		if cache.has(material):
			mesh_instance.set_surface_override_material(surface_index, cache[material])
			continue

		var fixed_material := material.duplicate() as StandardMaterial3D
		cache[material] = fixed_material
		if OS.has_feature("windows"):
			fixed_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		fixed_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		fixed_material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		fixed_material.vertex_color_use_as_albedo = false
		fixed_material.emission_enabled = is_lamp_surface
		if is_lamp_surface:
			fixed_material.emission = Color(1.0, 0.78, 0.52)
			fixed_material.emission_energy_multiplier = LAMP_GLOW
			_bulbs.append(fixed_material)
		fixed_material.metallic = 0.0
		fixed_material.roughness = 0.78 if is_lamp_surface else 0.65
		fixed_material.disable_receive_shadows = false
		if fixed_material.albedo_texture == null and fixed_material.albedo_color.get_luminance() < 0.08:
			fixed_material.albedo_color = Color(0.28, 0.23, 0.18, 1.0)
		mesh_instance.set_surface_override_material(surface_index, fixed_material)


func _tune_practical_light(light: Light3D) -> void:
	_lights.append(light)
	light.visible = false
	light.light_color = Color(1.0, 0.76, 0.56)
	light.light_energy = _light_energy(light)
	light.light_indirect_energy = 0.2

	if light is OmniLight3D:
		light.omni_range = practical_light_range
		light.omni_attenuation = 1.15
	elif light is SpotLight3D:
		light.spot_range = practical_light_range + 1.5
		light.spot_attenuation = 1.15
		light.spot_angle = clamp(light.spot_angle, 38.0, 70.0)
		light.spot_angle_attenuation = 1.25


func _is_lamp_surface(mesh_instance: MeshInstance3D, material: StandardMaterial3D) -> bool:
	var label := String(material.resource_name).to_lower()
	if material.albedo_texture != null:
		label += " " + material.albedo_texture.resource_path.to_lower()

	return label.contains("foco") or label.contains("emisor") or (
		mesh_instance.mesh.get_surface_count() == 1 and label.contains("lampara")
	)
