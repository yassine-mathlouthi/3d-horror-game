extends Area3D

@onready var story = get_parent()
@onready var tv = $Television


func _ready() -> void:
	story.progressed.connect(_refresh)


func _refresh() -> void:
	tv.tune(tv.STATIC if story.has_unplayed_tape() else tv.OFF)


func interaction_prompt(_actor: CharacterBody3D) -> String:
	return "Insert tape" if story.has_unplayed_tape() else "Use TV"


func use_by_player(_actor: CharacterBody3D) -> void:
	story.journal.open_tv()
