extends RefCounted
## Данные соединения общие для представлений. Позы заданы относительно центра операции.

class Ship:
	var id: StringName
	var position_m: Vector3
	var orientation := Quaternion.IDENTITY

	func _init(ship_id: StringName, offset_m: Vector3) -> void:
		id = ship_id
		position_m = offset_m


var ships: Array[Ship] = []
