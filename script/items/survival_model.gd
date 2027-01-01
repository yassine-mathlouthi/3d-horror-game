extends RefCounted

# Optional Tri Hard Studio models installed by tools/install_survival_items.py.
const ATLAS := "res://assets/psx_survival/atlas.png"
const FLASHLIGHT := "res://assets/psx_survival/flashlight.obj"
const BATTERY := "res://assets/psx_survival/battery.obj"


static func create(path: String) -> MeshInstance3D:
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(ATLAS):
		return null
	var model := MeshInstance3D.new()
	model.mesh = load(path)
	var finish := StandardMaterial3D.new()
	finish.albedo_texture = load(ATLAS)
	finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	finish.roughness = 0.8
	model.material_override = finish
	return model
