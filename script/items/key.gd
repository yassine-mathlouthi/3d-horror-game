extends "res://script/items/throwable_pickup.gd"

@export_enum("Upstairs Key", "Basement Key") var key_name := "Upstairs Key"
@export var icon: Texture2D = preload("res://assets/Key/upstairs.png")
@export var view: PackedScene = preload("res://scenes/held_key.tscn")


func _ready() -> void:
	super()
	var model := view.instantiate() as MeshInstance3D
	model.position = Vector3.ZERO
	model.rotation_degrees = Vector3(-90, 16, 0)
	model.scale = Vector3.ONE * 2.1
	model.visibility_range_end = 10.0
	add_child(model)


func interact() -> void:
	collect(key_name, icon, view)
