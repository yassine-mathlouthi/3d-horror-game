extends StaticBody3D

const KEY_ICON := preload("res://assets/Icons/brass_key.svg")


func interact() -> void:
	Inventory.add_item("key", KEY_ICON, preload("res://scenes/held_key.tscn"))
	queue_free()
