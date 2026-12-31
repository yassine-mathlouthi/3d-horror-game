extends MeshInstance3D

const MIRROR_LAYER := 1 << 18
const GLASS := preload("res://assets/basement_mirror.gdshader")
var view := SubViewport.new()
var reflected := Camera3D.new()
var glass := ShaderMaterial.new()
var next_frame := 0.0
var remaining := 0.0
var in_view := false
var check_after := 0.0


func _ready() -> void:
	layers = MIRROR_LAYER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pane := QuadMesh.new()
	pane.size = Vector2(0.78, 1.3)
	mesh = pane
	var frame := MeshInstance3D.new()
	var backing := BoxMesh.new()
	backing.size = Vector3(0.86, 1.38, 0.062)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("67513c")
	trim.albedo_texture = preload("res://assets/models/Abandoned_House/Textures/Madera4.jpg")
	backing.material = trim
	frame.mesh = backing
	frame.position.z = -0.034
	add_child(frame)
	view.size = Vector2i(192, 320)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.gui_disable_input = true
	view.positional_shadow_atlas_size = 0
	add_child(view)
	reflected.cull_mask = 3 # World and first-person body, never the glass itself.
	view.add_child(reflected)
	glass.shader = GLASS
	glass.set_shader_parameter("reflection", view.get_texture())
	material_override = glass


func distort() -> void:
	remaining = 3.6


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var eye := to_local(camera.global_position)
	check_after -= delta
	if eye.z <= 0.1 or eye.length_squared() >= 20.0 or not camera.is_position_in_frustum(global_position):
		in_view = false
		check_after = 0.0
	elif check_after <= 0.0:
		check_after = 0.15
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position, global_position, 1,
			[$"../../Player".get_rid()])
		in_view = get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	if remaining > 0:
		remaining = maxf(remaining - delta, 0.0)
		glass.set_shader_parameter("disturbance", sin(PI * remaining / 3.6))
	next_frame -= delta
	if not in_view or next_frame > 0:
		return
	# Off-axis projection: reflect the eye behind the pane and clip at the wall.
	# Hold frames during a distortion, as if the reflection has fallen behind.
	next_frame = 0.19 if remaining > 0 else 1.0 / 24.0
	reflected.global_transform = global_transform * Transform3D(
		Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, -eye.z))
	reflected.set_frustum(1.3, Vector2(eye.x, -eye.y), eye.z + 0.015, 24.0)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
