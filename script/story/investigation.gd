extends Node3D

signal progressed

const Evidence := preload("res://script/story/evidence.gd")
const OFFICE := ["owner", "diary", "relay"]
const CHAPTERS := ["I   /   Awakening", "II   /   The Forgotten Past", "III   /   03:17 AM", "IV   /   The Last Flush"]

@onready var player = $"../Player"
@onready var upstairs = $"../Doors/Door_Marco_P"
@onready var cellar = $"../Doors/Door_Marco_P_005"
@onready var exit = $"../Doors/Door_Marco_P_014"
@onready var journal = $Journal
var found: Array[String] = []
var chapter := 0
var solved := false
var hour := 12
var minute := 0
var clock: Node3D
var announcement: Tween


func _ready() -> void:
	cellar.blocked_prompt = "A second bolt. It’s wired to the hall clock."
	exit.blocked_prompt = "Front door locked. The key is in the basement."
	upstairs.blocked_prompt = "Check the papers beside the downstairs phone first."
	cellar.unlocked.connect(_advance.bind(3))
	exit.exit_requested.connect(journal.confirm_escape)
	player.jumpscare_started.connect($Notice.hide)
	_place("home", Vector3(-0.32, 3.32, -27.836))
	_place("wash", Vector3(0.37, 3.4, -27.836))
	clock = _place("clock", Vector3(3.37, 3.48, -27.74))
	_place("owner", Vector3(13.51, 6.96, -33.47))
	_place("diary", Vector3(14.15, 6.89, -33.47))
	_place("relay", Vector3(14.82, 6.93, -33.47))
	_place("last", Vector3(17.41, -0.32, -26.65), -PI / 2)


func _place(id: String, at: Vector3, yaw := 0.0) -> Node3D:
	var item := Evidence.new()
	item.id = id
	item.name = id
	item.position = at
	item.rotation.y = yaw
	add_child(item)
	return item


func title() -> String:
	if chapter == 2 and not solved:
		return "III   /   The stopped clock"
	return CHAPTERS[chapter]


func objective() -> String:
	if not player.has_flashlight:
		return "Take the flashlight beside the bathroom mirror."
	if chapter == 0:
		return "Leave the bathroom. Inspect the papers beside the hall phone."
	if chapter == 1:
		if not upstairs.required_key.is_empty():
			return "Find the Upstairs Key on a downstairs table. Equip it and unlock the room across the upstairs landing."
		return "Inspect the photograph, diary and tape on the back wall of the upstairs room."
	if chapter == 2:
		if not solved:
			return "Use the test records to set the clock beside the downstairs phone."
		return "Equip the Basement Key and open the door beside the mirror. Look on downstairs tables if you still need the key."
	if not found.has("last"):
		return "Descend the stairs. Play the tape at the basement workbench."
	return "Equip the Front Door Key to escape, or return to the workbench and destroy the pump."


func _advance(next: int) -> void:
	if next <= chapter:
		return
	chapter = next
	announce()


func announce() -> void:
	if announcement:
		announcement.kill()
	var label: Label = $Notice/Chapter
	label.text = tr(title()) + "    ·    " + tr("LOG" if player.touch_enabled else "[J] Journal")
	label.show()
	announcement = create_tween()
	announcement.tween_property(label, "modulate:a", 1.0, 0.4).from(0.0)
	announcement.tween_property(label, "modulate:a", 0.0, 1.0).set_delay(4.0)
	announcement.tween_callback(label.hide)


func inspect(id: String) -> void:
	if id == "clock":
		journal.open_clock()
		return
	if id in OFFICE and not upstairs.required_key.is_empty():
		return
	if not available(id):
		return
	if id not in found:
		found.append(id)
		$"../Haunting".discover_evidence(id)
		if id in ["home", "wash"]:
			upstairs.blocked_prompt = ""
			_advance(1)
		if id == "diary":
			$"../Haunting".schedule_call("call2")
		if OFFICE.all(func(key): return key in found):
			_advance(2)
		if id == "last":
			exit.blocked_prompt = ""
			exit.required_key = "Front Door Key"
			exit.exit_ready = true
			Inventory.add_item("Front Door Key", preload("res://assets/Key/front.png"), preload("res://scenes/held_front_key.tscn"))
		progressed.emit()
	journal.read_entry(id, true)


func available(id: String) -> bool:
	match id:
		"letter":
			return chapter >= 2
		"last":
			return chapter >= 3
		"zero":
			return "last" in found
	return id in Evidence.FILES


func adjust(hours: int, minutes: int) -> void:
	if solved:
		return
	hour = posmod(hour - 1 + hours, 12) + 1
	minute = posmod(minute + minutes, 60)
	clock.set_time(hour, minute)


func submit() -> bool:
	if solved or chapter != 2 or hour != 3 or minute != 17:
		return false
	solved = true
	$"../Haunting".schedule_call("call3")
	cellar.blocked_prompt = ""
	$Latch.play()
	announce()
	return true
