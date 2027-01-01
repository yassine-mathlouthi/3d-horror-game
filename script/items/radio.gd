extends Area3D

const VOLNA := "res://assets/soviet_horror/Volna.glb"
const TRANSMISSIONS := [
	preload("res://assets/audio/house/nursery.ogg"),
	preload("res://assets/audio/house/broadcast1.ogg"),
	preload("res://assets/audio/house/broadcast2.ogg"),
	preload("res://assets/audio/house/broadcast3.ogg"),
]
const CAPTIONS := [
	[[0.0, "[ A baby cries through the static ]"]],
	[[0.0, "If you hear a baby crying…"], [2.7, "Stay away from the drain."],
		[5.4, "There are no children in this house."]],
	[[0.0, "Dr. Vale, please pick up."], [4.0, "I can see you standing by the radio."],
		[7.9, "Who’s that behind you?"]],
	[[0.0, "This is an emergency broadcast."], [4.3, "Do not drink the water."],
		[7.4, "Do not answer when it calls your name."]],
]
const WHISPERS := [preload("res://assets/audio/house/whisper1.ogg"), preload("res://assets/audio/house/whisper2.ogg")]
@onready var speaker: AudioStreamPlayer3D = $Speaker
@onready var phone = $"../Telephone"
@onready var subtitle = $"../Overlay/Subtitle"
var captions: Tween
var station := 0
var cooldown := 0.0


func _ready() -> void:
	if ResourceLoader.exists(VOLNA):
		var cabinet: Node3D = load(VOLNA).instantiate()
		cabinet.scale = Vector3.ONE * 1.54
		add_child(cabinet)
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.59, 0.36, 0.24)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color("472d1c")
		box.material = wood
		var cabinet := MeshInstance3D.new()
		cabinet.mesh = box
		cabinet.position.y = 0.18
		add_child(cabinet)
		var dial := Label3D.new()
		dial.text = "V O L N A  •  317 kHz"
		dial.pixel_size = 0.001
		dial.position = Vector3(0, 0.23, 0.122)
		dial.shaded = true
		add_child(dial)
	speaker.finished.connect(subtitle.hide)


func interaction_prompt(_actor: CharacterBody3D) -> String:
	if speaker.playing or phone.ringing or phone.receiver.playing:
		return ""
	return "Tune radio"


func use_by_player(_actor: CharacterBody3D) -> void:
	if not speaker.playing and not phone.ringing and not phone.receiver.playing:
		transmit()


func transmit(whisper := false) -> void:
	if whisper:
		speaker.stream = WHISPERS.pick_random()
		speaker.volume_db = -10.0
	else:
		speaker.stream = TRANSMISSIONS[station]
		speaker.volume_db = -12.0 if station == 0 else -4.0
		captions = create_tween().set_parallel()
		for cue in CAPTIONS[station]:
			captions.tween_callback(subtitle.write.bind(cue[1])).set_delay(cue[0])
		station = (station + 1) % TRANSMISSIONS.size()
	speaker.play()
	cooldown = get_parent().clock + 36.0


func silence() -> void:
	if captions:
		captions.kill()
	if speaker.playing:
		speaker.stop()
		subtitle.hide()
