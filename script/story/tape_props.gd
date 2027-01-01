extends RefCounted

# LESED Found Footage props share one texture atlas. Keep their PSX effects local.
const LIT := preload("res://assets/story/lesed/psx_lit.gdshader")
const ATLAS := preload("res://assets/story/lesed/lesed_found_footage_atlas.png")
const TAPES := {
	"relay": preload("res://assets/story/lesed/vhs_tape_01.glb"),
	"last": preload("res://assets/story/lesed/vhs_tape_04.glb"),
	"zero": preload("res://assets/story/lesed/cassette_tape.glb"),
}
static var surfaces: Dictionary[bool, ShaderMaterial] = {}


static func tape(id: String, width: float) -> Node3D:
	var model: Node3D = TAPES[id].instantiate()
	var mesh := model.find_children("*", "MeshInstance3D")[0] as MeshInstance3D
	model.scale = Vector3.ONE * width / mesh.get_aabb().size.x
	model.rotation.x = PI / 2
	apply_materials(model)
	return model


static func apply_materials(model: Node3D, screen: ShaderMaterial = null) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		for index in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(index)
			if source.resource_name.begins_with("screen"):
				mesh.set_surface_override_material(index, screen)
				continue
			var glow := source.resource_name.begins_with("atlas_glow")
			if not surfaces.has(glow):
				var material := ShaderMaterial.new()
				material.shader = LIT
				material.set_shader_parameter("albedo_texture", ATLAS)
				material.set_shader_parameter("snap_resolution", Vector2(768, 432))
				material.set_shader_parameter("affine_strength", 0.4)
				material.set_shader_parameter("emission_strength", 1.2 if glow else 0.2)
				surfaces[glow] = material
			mesh.set_surface_override_material(index, surfaces[glow])
