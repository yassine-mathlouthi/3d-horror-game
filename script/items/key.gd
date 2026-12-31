extends "res://script/items/throwable_pickup.gd"

const KEY_ICON := preload("res://assets/Icons/brass_key.svg")
@export var key_name := "Key"


func interact() -> void:
	collect(key_name, KEY_ICON, preload("res://scenes/held_key.tscn"))
