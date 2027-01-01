extends Node3D

@onready var player = $"../Player"
@onready var enemy = $"../NavigationRegion3D/enemy"
@onready var door = $"../Doors/Door_Marco_P_011"
@onready var objective: Label = $Overlay/Objective
@onready var guide := $"../Player/CanvasLayer/ControlGuide"
var caption: Tween


func _ready() -> void:
	var warning := Label3D.new()
	warning.text = "مهما حدث…\nلا تفتح باب القبو."
	warning.font = Language.ARABIC
	warning.font_size = 80
	warning.pixel_size = 0.0021
	warning.modulate = Color("820e08")
	warning.outline_size = 0
	warning.shaded = true
	$Warning.add_child(warning)
	warning.position.z = 0.003
	var update_warning := func():
		$Warning.modulate.a = 0.0 if Language.arabic else 1.0
		warning.visible = Language.arabic
	update_warning.call()
	Language.changed.connect(update_warning)
	set_physics_process(false)
	player.controls_enabled = false
	player.has_flashlight = false
	door.blocked_prompt = "I need the flashlight by the mirror."
	$Flashlight.taken.connect(_take_flashlight)
	player.jumpscare_started.connect($Overlay.hide)
	# Keep the hall quiet until the player actually leaves the bathroom.
	enemy.set_physics_process(false)
	enemy.global_position = Vector3(4.5, 2.87, -26.8)
	enemy.rotation.y = PI / 2
	enemy.footsteps.audio.pitch_scale = 0.78
	enemy.footsteps.audio.unit_size = 5.0
	# Transition pauses the tree while it warms both flashlight states.
	await get_tree().create_timer(0.12, false).timeout
	_wake()


func _wake() -> void:
	var mount: Node3D = player.camera_mount
	mount.position.y = 0.32
	mount.rotation.z = -0.48
	var eyes: ColorRect = $Overlay/Eyes
	var wake := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var focus := func(value: float): eyes.material.set_shader_parameter("awake", value)
	wake.tween_method(focus, 0.0, 1.0, 4.2)
	wake.tween_property(mount, "rotation:z", 0.0, 3.3).set_delay(0.9)
	wake.tween_property(mount, "position", player.base_camera_position, 2.7).set_delay(1.5)
	wake.tween_callback($Voice.play).set_delay(1.3)
	await wake.finished
	eyes.hide()
	player.controls_enabled = true
	$"../Investigation".announce()
	guide.remind(["move", "look", "use"], 12.0)
	_hint("Take the flashlight by the mirror.", false)


func _hint(text: String, fade := true) -> void:
	if caption:
		caption.kill()
	objective.text = text
	objective.show()
	caption = create_tween()
	caption.tween_property(objective, "modulate:a", 1.0, 0.35).from(0.0)
	if fade:
		caption.tween_property(objective, "modulate:a", 0.0, 1.0).set_delay(4.0)
		caption.tween_callback(objective.hide)


func _take_flashlight() -> void:
	player.has_flashlight = true
	player.switch_flashlight(true)
	player.battery_changed.emit()
	door.blocked_prompt = ""
	$Sconce.light_energy = 0.09
	guide.remind(["light", "door", "use"], 9.0)
	_hint("Investigate the papers beside the hall phone.")
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if player.global_position.z < -28.0:
		return
	set_physics_process(false)
	$Pipes.play()
	guide.remind(["run", "use", "pause"])
	$Sconce.hide()
	await get_tree().create_timer(1.65, false).timeout
	enemy.investigate_doorway(Vector3(-4.36, 1.85, -26.85))
	$"../Haunting".begin()
