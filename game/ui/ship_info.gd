extends PanelContainer

const Fleet = preload("res://core/fleet_state.gd")


# Флаг braking реагирует даже на микрокоррекции скорости за один такт.
# Для HUD важны сам приказ и оставшийся до цели путь.
func _status(ship: Fleet.Ship) -> String:
	var horizontal := Vector2(ship.velocity.x, ship.velocity.z)
	if ship.final_approach:
		return "Разворот" if absf(ship.yaw_rate) > 0.001 else "Подход"
	if ship.has_course:
		var remaining := ship.destination_xz - Vector2(ship.position_m.x, ship.position_m.z)
		var stop_distance := horizontal.length_squared() / (2.0 * ship.profile.braking)
		if remaining.length() <= stop_distance + 1.0:
			return "Подход"
		var nose := ship.orientation * Vector3.FORWARD
		if Vector2(nose.x, nose.z).normalized().dot(remaining.normalized()) < cos(deg_to_rad(12)):
			return "Разворот"
		return "На курсе"
	if not horizontal.is_zero_approx():
		return "Остановка"
	if absf(ship.velocity.y) > 0.001:
		return "Набор высоты" if ship.velocity.y > 0 else "Снижение"
	return "Стоянка"


func _level(n: int) -> String:
	return "+1" if n > 0 else str(n)


func refresh(ship: Fleet.Ship, spacing: float) -> void:
	%Name.text = ship.callsign
	%Class.text = ship.ship_class
	%Status.text = _status(ship)
	%Speed.text = ("%.1f" % ship.velocity.length()).replace(".", ",") + " м/с"
	%Level.text = "УР. " + _level(ship.level)
	%Height.text = "%.0f м" % roundf(ship.position_m.y)
	%Target.visible = ship.level != ship.target_level or absf(ship.target_level * spacing - ship.position_m.y) > 0.01
	%Target.text = "→  %s" % _level(ship.target_level)
