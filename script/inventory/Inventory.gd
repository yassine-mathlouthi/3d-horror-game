extends Node

signal changed
signal equipped_changed(view: PackedScene)

const SLOT_COUNT := 3
var items: Array[Dictionary] = []
var equipped := -1


func add_item(
	item_name:String,
	icon:Texture2D = null,
	view: PackedScene = null,
	pickup: Node3D = null
):
	if has_item(item_name):
		return

	items.append({
		"name":item_name,
		"icon":icon,
		"view":view,
		"pickup":pickup
	})
	changed.emit()
	if equipped == -1 and items.size() <= SLOT_COUNT:
		select_slot(items.size() - 1)


func is_equipped(item_name: String) -> bool:
	return equipped >= 0 and items[equipped].name == item_name


func throw_equipped(camera: Camera3D, player: CharacterBody3D) -> void:
	if equipped < 0:
		return
	var item := items[equipped]
	if not is_instance_valid(item.pickup):
		return
	item.pickup.launch(camera.global_position, -camera.global_basis.z, player)
	remove_item(item.name)


func select_slot(index: int) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	var next := -1 if index == equipped or index >= items.size() else index
	if next == equipped:
		return
	equipped = next
	equipped_changed.emit(items[equipped].view if equipped >= 0 else null)


func clear() -> void:
	items.clear()
	equipped = -1
	equipped_changed.emit(null)
	changed.emit()



func remove_item(
	item_name:String
):
	for i in range(items.size()):
		if items[i]["name"]== item_name:
			items.remove_at(i)
			if equipped == i:
				equipped = -1
				equipped_changed.emit(null)
			elif equipped > i:
				equipped -= 1
			changed.emit()
			return
	
func has_item(item_name:String)-> bool:
	for item in items:
		if item["name"]== item_name:
			return true
	return false
