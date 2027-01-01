extends Area3D

const SurvivalModel := preload("res://script/items/survival_model.gd")

signal taken


func _ready() -> void:
	var model := SurvivalModel.create(SurvivalModel.FLASHLIGHT)
	if model:
		$Grip.hide()
		model.rotation = $Grip.rotation
		model.scale = Vector3.ONE * 1.65
		model.position = model.basis.y * -0.067
		add_child(model)


func interact() -> void:
	if visible:
		hide()
		collision_layer = 0
		taken.emit()
