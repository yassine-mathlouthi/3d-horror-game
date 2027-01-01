extends Area3D

const VOLNA := "res://assets/soviet_horror/Volna.glb"
const Voice := preload("res://script/story/voice.gd")
const WHISPERS := [preload("res://assets/audio/house/whisper1.ogg"), preload("res://assets/audio/house/whisper2.ogg")]
@onready var story = $"../../Investigation"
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
	Language.changed.connect(_language_changed)


func _language_changed() -> void:
	if speaker.playing:
		var replay := captions != null
		silence()
		if replay:
			station = maxi(station - 1, 0)
			transmit()


func interaction_prompt(_actor: CharacterBody3D) -> String:
	if speaker.playing or phone.ringing or phone.receiver.playing:
		return ""
	return "Tune radio"


func use_by_player(_actor: CharacterBody3D) -> void:
	if not speaker.playing and not phone.ringing and not phone.receiver.playing:
		transmit()


func available() -> int:
	if story.solved:
		return 4
	return 3 if story.chapter >= 1 else 2


func transmit(whisper := false) -> void:
	if whisper:
		captions = null
		speaker.stream = WHISPERS.pick_random()
		speaker.volume_db = -10.0
	else:
		# The containment warning supersedes missed broadcasts once the bolt opens.
		station = 4 if story.solved else mini(station + 1, available())
		var id := "radio%d" % station
		speaker.stream = Voice.clip(id)
		speaker.volume_db = -4.0
		captions = create_tween().set_parallel()
		var lines := Voice.lines(id)
		var cues := Voice.cues(id)
		if station == 1:
			subtitle.write("[ A child sobs through the static ]")
		for i in lines.size():
			captions.tween_callback(subtitle.write.bind(lines[i])).set_delay(cues[i])
	speaker.play()
	cooldown = get_parent().clock + 36.0


func silence() -> void:
	if captions:
		captions.kill()
	if speaker.playing:
		speaker.stop()
		subtitle.hide()
