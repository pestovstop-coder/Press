extends RefCounted
## Один шаг симуляции. Направление корпуса не переопределяет скорость.

const Fleet = preload("res://core/fleet_state.gd")


# Из v² = 2as. Запас на один шаг нужен у цели, чтобы не переключаться
# между разгоном и торможением. Слишком поздний приказ допускает перелёт.
static func _approach(distance: float, limit: float, brake: float, dt: float) -> float:
	var margin := brake * dt
	return minf(limit, sqrt(margin * margin + 2.0 * brake * distance) - margin)


static func step(ship: Fleet.Ship, spacing: float, dt: float) -> void:
	var p := ship.profile
	var old := ship.velocity
	var pos := Vector2(ship.position_m.x, ship.position_m.z)
	var velocity := Vector2(old.x, old.z)
	var desired := Vector2.ZERO
	ship.yaw_rate = 0.0
	if ship.has_course:
		var offset := ship.destination_xz - pos
		var distance := offset.length()
		if distance < 0.003 and velocity.length() <= p.braking * dt:
			pos = ship.destination_xz
			velocity = Vector2.ZERO
			ship.has_course = false
		else:
			desired = offset.normalized() * _approach(distance, p.max_speed, p.braking, dt)
			if distance > 0.1:
				var yaw := ship.orientation.get_euler().y
				var angle := angle_difference(yaw, atan2(-offset.x, -offset.y))
				var limit := deg_to_rad(p.turn_deg_s) * dt
				var turn := clampf(angle, -limit, limit)
				ship.orientation = Quaternion(Vector3.UP, yaw + turn)
				ship.yaw_rate = turn / dt

	# При смене курса сохраняем прежний импульс и ограничиваем изменение всего вектора.
	var slowing := velocity.dot(desired - velocity) < 0.0
	var rate := p.braking if slowing else p.acceleration
	var next := velocity.move_toward(desired, rate * dt)
	ship.braking = next.length_squared() < velocity.length_squared() - 0.00001
	pos += (velocity + next) * (0.5 * dt)

	var height := ship.position_m.y
	var gap := ship.target_level * spacing - height
	var a := p.climb_acceleration
	var vy := 0.0
	if absf(gap) < 0.003 and absf(old.y) <= a * dt:
		height = ship.target_level * spacing
		ship.level = ship.target_level
	else:
		var climb := signf(gap) * _approach(absf(gap), p.climb_speed, a, dt)
		vy = move_toward(old.y, climb, a * dt)
		height += (old.y + vy) * (0.5 * dt)

	ship.velocity = Vector3(next.x, vy, next.y)
	ship.position_m = Vector3(pos.x, height, pos.y)
	ship.local_acceleration = ship.orientation.inverse() * ((ship.velocity - old) / dt)
