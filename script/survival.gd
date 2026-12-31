extends Node3D

const Storage := preload("res://script/items/storage.gd")
# Only ground-floor surfaces on the unlocked side of both progression doors.
const KEY_SITES := [
	Vector3(-2.77, 2.585, -27.52), # Hall table
	Vector3(9.86, 2.74, -23.69), # Living room
	Vector3(-2.15, 2.83, -32.55), # Bedroom desk
	Vector3(-11.45, 2.71, -22.76), # Dining table
	Vector3(-6.68, 2.59, -22.61), # West side table
	Vector3(19.80, 2.59, -27.91), # East side table
]

@onready var house := $"../NavigationRegion3D/Abandoned_House"


func _ready() -> void:
	var sites := KEY_SITES.duplicate()
	sites.shuffle()
	$"../Items/Key_living_room".global_position = sites.pop_back()
	$"../Items/Key_west_hall".global_position = sites.pop_back()

	# Fit sliding trays to the existing side tables.
	_place("WestDrawer", Storage.Kind.DRAWER, Vector3(-6.91, 2.43, -22.62), -90)
	_place("EastDrawer", Storage.Kind.DRAWER, Vector3(19.56, 2.43, -27.9), -90)
	# Reuse the wall recesses without stacking solid colliders.
	house.get_node("Libreros/Librero_002").queue_free()
	house.get_node("Libreros/Librero_004").queue_free()
	_place("WestCupboard", Storage.Kind.CUPBOARD, Vector3(-6.56, 1.84, -21.4), -90)
	_place("EastCupboard", Storage.Kind.CUPBOARD, Vector3(19.96, 1.84, -26.69), -90)
	house.get_node("Casa/Closet_003").queue_free()
	_place("BedroomWardrobe", Storage.Kind.WARDROBE, Vector3(4.28, 1.84, -29.0), -90)
	_place("WestWardrobe", Storage.Kind.WARDROBE, Vector3(-14.55, 1.84, -26.6), 90)
	_place("EastWardrobe", Storage.Kind.WARDROBE, Vector3(7.34, 1.84, -22.1), 90)


func _place(label: String, kind: Storage.Kind, at: Vector3, yaw: float) -> void:
	var fixture := Storage.new()
	fixture.name = label
	fixture.kind = kind
	fixture.position = at
	fixture.rotation_degrees.y = yaw
	add_child(fixture)
