@tool
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	var body: MeshInstance3D = scene.get_node("MonsterPSX_Rig/Skeleton3D/MonsterPSX")
	var material := body.get_active_material(0) as StandardMaterial3D
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.roughness = 0.92
	var player: AnimationPlayer = scene.get_node("AnimationPlayer")
	for clip in [&"MonsterPSX_Rig|Idle_Watchful", &"MonsterPSX_Rig|Walk_Nervous", &"MonsterPSX_Rig|Run_Frantic"]:
		var animation := player.get_animation(clip)
		animation.loop_mode = Animation.LOOP_LINEAR
		# Idle and walk were authored 32 cm behind the run and attack origins.
		# Keep navigation in charge of travel and preserve the lunge's root motion.
		var root := animation.find_track(^"MonsterPSX_Rig/Skeleton3D:root", Animation.TYPE_POSITION_3D)
		if root >= 0:
			var offset: Vector3 = animation.track_get_key_value(root, 0)
			for key in animation.track_get_key_count(root):
				animation.track_set_key_value(root, key, animation.track_get_key_value(root, key) - offset)
	return scene
