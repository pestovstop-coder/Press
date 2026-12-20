extends "res://tests/movement.gd"
## Один и тот же мир и ввод в headless и в графическом запуске.

var bar: PanelContainer


func _start() -> void:
	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	tactical = game.get_node("Tactical")
	camera = tactical.get_node("Camera")
	unit = game.fleet.ships[0]
	bar = tactical.get_node("HUD/TimeControls")


func _state() -> Array:
	return [game.clock.elapsed_seconds, unit.position_m, unit.velocity, unit.orientation,
		unit.yaw_rate, unit.local_acceleration, unit.braking, unit.level,
		tactical.get_node("Ships/Rubezh").transform]


func _trajectory() -> void:
	var samples: Array[Array] = []
	var max_error := 0.0
	for speed in [1, 2]:
		_start()
		game.clock.set_speed(speed)
		for sample in 1200:
			match sample:
				0:
					unit.order_move(Vector3(0, 0, -900))
				270:
					unit.order_move(unit.position_m + Vector3(550, 0, 0))
					unit.order_level(1)
				620:
					unit.order_level(-1)
				810:
					unit.order_move(unit.position_m + Vector3(-300, 0, 100))
				1050:
					unit.order_stop()
			for i in (2 if speed == 1 else 1):
				game._physics_process(DT)
			if speed == 1:
				samples.append(_state())
			else:
				var reference := samples[sample]
				max_error = maxf(max_error, unit.position_m.distance_to(reference[1]))
				if reference != _state():
					_check(false, "Различие 1× и 2× на шаге %d" % (2 * sample + 2))
					break
		_check(is_equal_approx(game.clock.elapsed_seconds, 40.0), "Длительность манёвра")
		game.free()
	print("1x/2x samples=", samples.size(), " max_position_error_m=", max_error)


func _mode(expected: int) -> void:
	_check(game.clock.speed == expected and bar.visible, "Режим времени %d" % expected)
	var buttons := bar.get_node("Row")
	_check(buttons.get_node("Pause").button_pressed == (expected == 0)
		and buttons.get_node("Normal").button_pressed == (expected == 1)
		and buttons.get_node("Double").button_pressed == (expected == 2), "Подсветка скорости")


func _tap(control: String) -> void:
	_click(bar.get_node("Row/" + control).get_global_rect().get_center())


func _hold(message: String) -> void:
	_mode(0)
	var snapshot := _state()
	_simulate(240)
	_check(snapshot == _state(), message)


func _resume(speed: int) -> void:
	var old := _state()
	_key(KEY_SPACE)
	_mode(speed)
	_check(_state() == old, "Скачок при снятии паузы")
	_simulate(1)
	var dt := speed * DT
	_check(is_equal_approx(game.clock.elapsed_seconds, old[0] + dt)
		and unit.position_m.distance_to(old[1]) <= unit.profile.max_speed * dt + 0.001
		and unit.velocity.distance_to(old[2]) <= Vector2(unit.profile.braking, unit.profile.climb_acceleration).length() * dt + 0.001
		and unit.orientation.angle_to(old[3]) <= deg_to_rad(unit.profile.turn_deg_s) * dt + 0.001,
		"Скачок после снятия паузы")


func _run() -> void:
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		output = OS.get_cmdline_user_args()[0]
	_trajectory()
	_start()
	await process_frame
	await process_frame
	_mode(1)
	# Работает и до первого выбора.
	_tap("Double")
	_mode(2)
	_tap("Double")
	_mode(2)
	_tap("Pause")
	_hold("До выбора")
	_tap("Pause")
	_mode(2)
	_key(KEY_1)
	_mode(1)
	_click(camera.unproject_position(unit.position_m))
	_key(KEY_F)
	_wheel(-10)
	_simulate(0)
	unit.order_move(Vector3.FORWARD * 1500)
	_simulate(540)
	_check(is_equal_approx(unit.velocity.length(), PROFILE.max_speed), "Полный ход")
	_key(KEY_SPACE)
	_hold("Пауза на полном ходу")
	var frozen := _state()
	# Проверяем также автоматические тики движка, без ручной подачи delta.
	game.set_physics_process(true)
	for i in 12:
		await physics_frame
	game.set_physics_process(false)
	_check(_state() == frozen and bar.get_node("Row/Elapsed").text == "00:00:09", "Часы на паузе")
	_click(Vector2(510, 160))
	_check(tactical.selected == null, "Снять выделение на паузе")
	var hud := tactical.get_node("HUD")
	var card: Button = hud.cards[unit.id]
	_click(card.get_global_rect().get_center())
	_check(tactical.selected == unit and card.button_pressed, "Выбор через карточку")
	_drag(MOUSE_BUTTON_MASK_MIDDLE, Vector2(90, 50))
	_simulate(0)
	_check(camera.focus.distance_to(unit.position_m) > 5.0, "Панорама на паузе")
	_click(card.get_node("Focus").get_global_rect().get_center())
	_simulate(0)
	_check(camera.focus.distance_to(unit.position_m) < 0.01, "Фокус на паузе")
	var before := camera.transform
	_wheel(-11)
	_orbit(Vector2(-270, 110))
	_simulate(0)
	_check(camera.transform != before and camera.distance > camera.initial_distance, "Камера на паузе")
	_click(camera.unproject_position(unit.position_m))
	_check(tactical.selected == unit, "Выбор в 3D")
	_key(KEY_E)
	for delta_x in [-120.0, 170.0]:
		var goal := unit.position_m + Vector3(delta_x, 0, 0)
		_click(camera.unproject_position(goal), MOUSE_BUTTON_RIGHT)
		_check(unit.has_course and unit.destination_xz.distance_to(Vector2(goal.x, goal.z)) < 0.01
			and unit.target_level == 1 and _state() == frozen, "Замена только горизонтальной цели")
		await process_frame
		await process_frame
		await _shot("pause_a" if delta_x < 0 else "pause_b")
	_check(hud.get_node("Info/%Target").visible, "Целевой уровень в HUD")
	var route := unit.destination_xz
	var distance := camera.distance
	var pixel := bar.get_global_rect().get_center()
	_click(pixel, MOUSE_BUTTON_RIGHT)
	_click(pixel, MOUSE_BUTTON_WHEEL_DOWN)
	_simulate(0)
	_check(unit.destination_xz == route and is_equal_approx(distance, camera.distance), "Ввод сквозь часы")
	_resume(1)
	_simulate(119)
	_check(unit.velocity.y > 0 and absf(unit.yaw_rate) > 0.01, "Начало поворота и подъёма")
	_key(KEY_2)
	_mode(2)
	_key(KEY_SPACE)
	_hold("Пауза во время разворота и подъёма")
	frozen = _state()
	_click(hud.get_node("%Lower").get_global_rect().get_center())
	_check(unit.target_level == 0 and unit.has_course and unit.destination_xz == route, "Независимая высота")
	_key(KEY_B)
	_check(not unit.has_course and unit.target_level == 0 and frozen == _state(), "Стоп без исполнения")
	_resume(2)
	_check(unit.braking and unit.velocity.y > 0, "Плавное торможение и реверс высоты")
	_simulate(90)
	_check(unit.velocity.y < 0, "Снижение")
	_tap("Pause")
	_hold("Пауза во время снижения")
	_tap("Normal")
	_mode(1)
	_simulate(600)
	_check(unit.velocity == Vector3.ZERO and unit.position_m.y == 0, "Завершение приказов")
	await process_frame
	await _shot("resumed")
	print("FAILED" if failed else "OK: active pause, orders, clock, HUD, camera, fixed steps")
	quit(1 if failed else 0)
