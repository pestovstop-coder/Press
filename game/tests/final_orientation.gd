extends "res://tests/active_pause.gd"
## Манёвры с независимой ориентацией и реальные события мыши в главной сцене.


func _arrival(degrees: float, distance := 640.0) -> void:
	var ship := Fleet.Ship.new(&"Test", Vector3.ZERO, PROFILE)
	var goal := Vector3.FORWARD * distance
	var facing := Vector2.UP.rotated(deg_to_rad(degrees))
	ship.order_move(goal, facing)
	var first_turn_speed := 0.0
	var ticks := 0
	var peak_rate := 0.0
	while ship.has_course and ticks < 3600:
		var old_rate := ship.yaw_rate
		var nose := ship.orientation * Vector3.FORWARD
		_advance(ship, 1)
		ticks += 1
		peak_rate = maxf(peak_rate, absf(ship.yaw_rate))
		if absf(ship.yaw_rate - old_rate) > deg_to_rad(PROFILE.turn_accel_deg_s2) * DT + 0.00002 \
				or nose.angle_to(ship.orientation * Vector3.FORWARD) > deg_to_rad(PROFILE.turn_deg_s) * DT + 0.00001:
			_check(false, "Скачок доворота на такте %d" % ticks)
			break
		if first_turn_speed == 0.0 and absf(ship.yaw_rate) > 0.001:
			first_turn_speed = ship.velocity.length()
	var final := ship.orientation * Vector3.FORWARD
	var error := absf(rad_to_deg(Vector2(final.x, final.z).angle_to(facing)))
	print("facing=%.0f distance=%.1f time=%.2f start_m_s=%.2f peak_deg_s=%.2f error_deg=%.6f" % [
		degrees, distance, ticks * DT, first_turn_speed, rad_to_deg(peak_rate), error])
	_check(not ship.has_course and ship.position_m == goal and ship.velocity == Vector3.ZERO
		and ship.yaw_rate == 0 and error < 0.001, "Завершение манёвра %.0f°" % degrees)
	if distance > 1:
		_check(first_turn_speed > 1, "Доворот должен начаться на ходу")
	_advance(ship, 120)
	_check(final.is_equal_approx(ship.orientation * Vector3.FORWARD), "Удержание ориентации")


func _arc() -> void:
	var samples: Array[Array] = []
	for speed in [1, 2]:
		_start()
		game.clock.set_speed(speed)
		var arc_samples := 0
		var goal := Vector3.ZERO
		for i in 1800:
			if i == 0:
				unit.order_move(Vector3.FORWARD * 1500)
			if i == 270:
				goal = unit.position_m + Vector3(230, 0, -145)
				unit.order_move(goal, Vector2.DOWN)
				unit.order_level(1)
			var old_nose := unit.orientation * Vector3.FORWARD
			var before := Vector2(unit.velocity.x, unit.velocity.z)
			var remaining := unit.destination_xz.distance_to(Vector2(unit.position_m.x, unit.position_m.z))
			for j in (2 if speed == 1 else 1):
				game._physics_process(DT)
			var velocity := Vector2(unit.velocity.x, unit.velocity.z)
			var nose := unit.orientation * Vector3.FORWARD
			var distance := unit.destination_xz.distance_to(Vector2(unit.position_m.x, unit.position_m.z))
			if unit.final_approach and distance < remaining and velocity.length() > 2.0 \
					and nose.z > old_nose.z and absf(before.angle_to(velocity)) > 0.0001 and absf(unit.yaw_rate) > 0.01 \
					and absf(velocity.angle_to(Vector2(nose.x, nose.z))) > 0.05:
				arc_samples += 1
			if speed == 1:
				samples.append(_state())
			elif samples[i] != _state():
				_check(false, "Расхождение на 2×, такт %d" % (2 * i + 2))
				break
		goal.y = SPACING
		_check(arc_samples >= 10 and not unit.has_course and unit.position_m == goal and unit.level == 1
			and (unit.orientation * Vector3.FORWARD).dot(Vector3.BACK) > 0.99999, "Дуга и доворот")
		print("arc_samples=", arc_samples, " speed=", speed, " end=", unit.position_m, " nose=", unit.orientation * Vector3.FORWARD)
		game.free()
	print("1x/2x state pairs=", samples.size())


func _drag_order(a: Vector2, b: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = b - a
	event.position = b
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event, true)


func _gestures() -> void:
	_start()
	await process_frame
	await process_frame
	_click(camera.unproject_position(unit.position_m))
	_key(KEY_F)
	_wheel(-10)
	_orbit(Vector2(-125, 136))
	_simulate(0)
	var plot := tactical.get_node("Plot")
	var center := root.get_visible_rect().size * 0.5
	var a := center + Vector2(155, 30)
	var b := a + Vector2(70, -68)
	for level in [0, 1, 0, -1]:
		unit.order_level(level - unit.level)
		_simulate(760)
		_check(unit.level == level, "Уровень перед приказом")
		_key(KEY_SPACE)
		var frozen := _state()
		var view := camera.transform
		_button(a, MOUSE_BUTTON_RIGHT, true)
		_drag_order(a, b)
		await process_frame
		_check(plot.preview_forward.is_normalized() and not unit.has_course, "Предпросмотр без приказа")
		await _shot("preview_%d" % level)
		var facing: Vector2 = plot.preview_forward
		_button(b, MOUSE_BUTTON_RIGHT, false)
		var dest := Vector3(unit.destination_xz.x, unit.position_m.y, unit.destination_xz.y)
		var end := camera.unproject_position(dest + Vector3(facing.x, 0, facing.y) * 10)
		_check(unit.has_course and unit.final_forward_xz.is_equal_approx(facing)
			and camera.unproject_position(dest).distance_to(a) < 0.1 and a.direction_to(end).dot(a.direction_to(b)) > 0.999
			and plot.preview_forward == Vector2.ZERO and camera.transform.is_equal_approx(view), "Приказ в XZ")
		_hold("Ввод при остановленных часах")
		await _shot("confirmed_%d" % level)
		_button(a, MOUSE_BUTTON_RIGHT, true)
		_drag_order(a, a - (b - a))
		_button(a - (b - a), MOUSE_BUTTON_RIGHT, false)
		_check(facing.dot(unit.final_forward_xz) < -0.999 and frozen == _state(), "Замена направления")
		_resume(1)
		_simulate(3000)
		var nose := unit.orientation * Vector3.FORWARD
		_check(unit.position_m == dest and not unit.has_course and Vector2(nose.x, nose.z).dot(-facing) > 0.9999,
			"Прибытие на уровне %d" % level)
	_button(a, MOUSE_BUTTON_RIGHT, true)
	_drag_order(a, b)
	_button(b, MOUSE_BUTTON_RIGHT, false)
	var saved := unit.final_forward_xz
	var yaw := camera.yaw
	_orbit(Vector2(90, -15))
	_simulate(0)
	_check(absf(camera.yaw - yaw) > 0.1 and saved == unit.final_forward_xz, "Камера без изменения приказа")
	_button(a, MOUSE_BUTTON_RIGHT, true)
	_drag_order(a, a + Vector2(3, 2))
	_button(a + Vector2(3, 2), MOUSE_BUTTON_RIGHT, false)
	_check(unit.has_course and unit.final_forward_xz == Vector2.ZERO, "Клик с малым смещением")
	_button(a, MOUSE_BUTTON_RIGHT, true)
	_drag_order(a, b)
	_button(b, MOUSE_BUTTON_RIGHT, false)
	_key(KEY_E)
	_key(KEY_B)
	_check(not unit.has_course and unit.final_forward_xz == Vector2.ZERO and unit.target_level == 0,
		"Отмена курса независимо от высоты")


func _run() -> void:
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		output = OS.get_cmdline_user_args()[0]
	for angle in [45.0, -90.0, 180.0]:
		_arrival(angle)
	_arrival(180, 0.0)
	_arrival(90, 0.3)
	_arc()
	await _gestures()
	print("FAILED" if failed else "OK: final orientation, arc, time, height, input, camera")
	quit(1 if failed else 0)
