extends StaticBody3D

const KEY_ICON := preload("res://assets/Icons/brass_key.svg")
@export var key_name := "Key"


func interact() -> void:
	Inventory.add_item(key_name, KEY_ICON, preload("res://scenes/held_key.tscn"))
	queue_free()
