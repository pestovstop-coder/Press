extends RefCounted
## Один шаг симуляции. Направление корпуса не переопределяет скорость.

const Fleet = preload("res://core/fleet_state.gd")


# Из v² = 2as. Запас на один шаг нужен у цели, чтобы не переключаться
# между разгоном и торможением. Слишком поздний приказ допускает перелёт.
static func _approach(distance: float, limit: float, brake: float, dt: float) -> float:
	var margin := brake * dt
	return minf(limit, sqrt(margin * margin + 2.0 * brake * distance) - margin)


# На полном ходу сначала гасим старый импульс. По мере замедления
# разрешаем более крутой поворот. Учитываем время остановки вращения.
static func _steer(ship: Fleet.Ship, offset: Vector2, speed: float, dt: float) -> Vector2:
	var p := ship.profile
	var yaw := ship.orientation.get_euler().y
	var angle := angle_difference(yaw, atan2(-offset.x, -offset.y))
	var turn_accel := deg_to_rad(p.turn_accel_deg_s2)
	var limit := deg_to_rad(p.turn_deg_s) * lerpf(1.0, 0.22, smoothstep(0.0, p.max_speed, speed))
	var rate := signf(angle) * _approach(absf(angle), limit, turn_accel, dt)
	ship.yaw_rate = move_toward(ship.yaw_rate, rate, turn_accel * dt)
	var turn := ship.yaw_rate * dt
	ship.orientation = Quaternion(Vector3.UP, yaw + turn)

	# Пока нос отвёрнут, торможение направлено против текущей скорости.
	# При довороте тяга нарастает вдоль оси корпуса с малой поправкой к цели.
	var error := absf(angle - turn)
	var throttle := 1.0 - smoothstep(0.0, deg_to_rad(p.thrust_cutoff_deg), error)
	var forward := Vector2(-sin(yaw + turn), -cos(yaw + turn))
	# На коротком плече нет запаса места для дуги. Точнее выдерживаем
	# направление к точке и ограничиваем также скорость подхода.
	var stopping_distance := p.max_speed * p.max_speed / (2.0 * p.braking)
	var arc := smoothstep(0.0, stopping_distance, offset.length())
	var direction := offset.normalized().slerp(forward, 0.75 * arc)
	return direction * (_approach(offset.length(), p.max_speed, p.braking, dt) * throttle)


static func step(ship: Fleet.Ship, spacing: float, dt: float) -> void:
	var p := ship.profile
	var old := ship.velocity
	var pos := Vector2(ship.position_m.x, ship.position_m.z)
	var velocity := Vector2(old.x, old.z)
	var desired := Vector2.ZERO
	var offset := ship.destination_xz - pos
	var distance := offset.length()
	# На последнем метре убираем остаточное рассогласование малой тягой.
	# Иначе сантиметры боковой ошибки могут вызвать полный оборот корпуса.
	var trim := distance < 1.0 and velocity.length_squared() <= 2.0 * p.lateral_acceleration
	if not ship.has_course or trim:
		ship.yaw_rate = move_toward(ship.yaw_rate, 0.0, deg_to_rad(p.turn_accel_deg_s2) * dt)
		ship.orientation = Quaternion(Vector3.UP, ship.yaw_rate * dt) * ship.orientation
	if ship.has_course:
		if distance < 0.003 and velocity.length() <= p.braking * dt:
			pos = ship.destination_xz
			velocity = Vector2.ZERO
			ship.has_course = false
			ship.yaw_rate = 0.0
		elif trim:
			desired = offset.normalized() * _approach(distance, p.max_speed, p.lateral_acceleration, dt)
		else:
			desired = _steer(ship, offset, velocity.length(), dt)

	# При смене курса сохраняем прежний импульс и ограничиваем изменение всего вектора.
	var slowing := desired.length_squared() < velocity.length_squared()
	var rate := p.braking if slowing else p.acceleration
	if trim and not slowing:
		rate = minf(rate, p.lateral_acceleration)
	var next := velocity.move_toward(desired, rate * dt)
	# На ходу боковая коррекция слабее маршевой тяги. При остановке
	# сохраняем возможность погасить импульс независимо от ориентации.
	if not desired.is_zero_approx():
		var right := ship.orientation * Vector3.RIGHT
		var axis := Vector2(right.x, right.z)
		var side := (next - velocity).dot(axis)
		var cap := p.lateral_acceleration * dt
		next -= axis * (side - clampf(side, -cap, cap))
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
