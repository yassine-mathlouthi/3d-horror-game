extends Area3D

signal taken

func interact() -> void:
	if visible:
		hide()
		collision_layer = 0
		taken.emit()
