extends PanelContainer

const Fleet = preload("res://core/fleet_state.gd")


func _status(ship: Fleet.Ship) -> String:
	if ship.braking:
		return "Торможение"
	if absf(ship.yaw_rate) > 0.01:
		return "Разворот"
	if ship.has_course:
		if ship.velocity.is_zero_approx():
			return "Приказ принят"
		return "Разгон" if ship.local_acceleration.z < -0.1 else "Марш"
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
	%Level.text = _level(ship.level)
	%Height.text = "%.0f м" % roundf(ship.position_m.y)
	%Target.visible = ship.level != ship.target_level or absf(ship.target_level * spacing - ship.position_m.y) > 0.01
	%Target.text = "→  %s" % _level(ship.target_level)
