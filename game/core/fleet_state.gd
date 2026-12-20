extends RefCounted
## Данные соединения в системе координат операции. Состояние не зависит от сцены.

const Profile = preload("res://core/flight_profile.gd")

class Ship:
	var id: StringName
	var callsign: String
	var ship_class: String
	var profile: Profile
	var position_m: Vector3
	var orientation := Quaternion.IDENTITY
	var velocity := Vector3.ZERO
	var destination_xz := Vector2.ZERO
	var has_course := false
	# Нулевой вектор означает обычный приказ без конечной ориентации.
	var final_forward_xz := Vector2.ZERO
	var final_approach := false
	var level := 0
	var target_level := 0

	# Сигналы для будущего привода. Локальные X вправо, Y вверх, −Z вперёд.
	var local_acceleration := Vector3.ZERO
	var yaw_rate := 0.0
	var braking := false

	func _init(ship_id: StringName, offset_m: Vector3, flight: Profile) -> void:
		id = ship_id
		callsign = str(ship_id)
		position_m = offset_m
		profile = flight

	func order_move(point: Vector3, facing_xz := Vector2.ZERO) -> void:
		destination_xz = Vector2(point.x, point.z)
		final_forward_xz = facing_xz.normalized()
		final_approach = false
		has_course = true

	func order_stop() -> void:
		has_course = false
		final_forward_xz = Vector2.ZERO
		final_approach = false

	func level_after(step: int) -> int:
		return clampi(target_level + signi(step), maxi(level - 1, -1), mini(level + 1, 1))

	func order_level(step: int) -> void:
		# Можно вернуться в полёте, но нельзя пропустить промежуточный уровень.
		target_level = level_after(step)


var ships: Array[Ship] = []
const DEFAULT_SPACING_M := 120.0
var level_spacing_m := DEFAULT_SPACING_M
