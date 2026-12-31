extends CanvasLayer

const WORLD := "res://scenes/world.tscn"
@onready var black: ColorRect = $Black
@onready var loading: Label = $Black/Loading
var worker := Thread.new()


func _exit_tree() -> void:
	if worker.is_started():
		worker.wait_to_finish()


func _input(event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_pressed() and not event.echo and event.keycode == KEY_F11:
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()


func change(destination: String, music: AudioStreamPlayer = null) -> void:
	if visible:
		return
	var tree := get_tree()
	var was_paused := tree.paused
	var entering_world := destination == WORLD
	var original_volume := music.volume_db if music else 0.0
	# Only read resources on the worker. Scene creation stays on the main thread.
	var read_scene := ResourceLoader.load.bind(destination, "PackedScene")
	# The Web preset is single-threaded; draw the blackout before loading there.
	var threaded := not OS.has_feature("web") and worker.start(read_scene) == OK

	black.modulate.a = 0.0
	loading.visible = entering_world
	show()
	var fade := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	fade.tween_property(black, "modulate:a", 1.0, 0.28)
	if music:
		fade.tween_property(music, "volume_db", -60.0, 0.28)
	await fade.finished

	var pulse: Tween
	if entering_world:
		loading.modulate.a = 1.0
		pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(loading, "modulate:a", 0.28, 0.55)
		pulse.tween_property(loading, "modulate:a", 1.0, 0.55)

	# Present the black frame even when restarting an already cached scene.
	await RenderingServer.frame_post_draw
	while threaded and worker.is_alive():
		await tree.process_frame
	# On platforms without threads, load synchronously behind the black frame.
	var scene := (worker.wait_to_finish() if threaded else read_scene.call()) as PackedScene
	tree.paused = true
	if scene and tree.change_scene_to_packed(scene) == OK:
		if entering_world or destination == ProjectSettings.get_setting("application/run/main_scene"):
			Inventory.clear()
		await tree.scene_changed
		# Keep initial uploads and shader compilation behind the curtain.
		if entering_world:
			await tree.current_scene.get_node("Player").warm_up_view()
		else:
			await RenderingServer.frame_post_draw
		was_paused = false
	else:
		push_error("Could not enter " + destination)
		if music:
			music.volume_db = original_volume

	if pulse:
		pulse.kill()
	loading.hide()
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(black, "modulate:a", 0.0, 0.4).finished
	hide()
	tree.paused = was_paused
