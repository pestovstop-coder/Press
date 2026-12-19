extends "res://tests/verify.gd"
## Численные проверки без сцены, затем ввод в реальную главную сцену.

const Fleet = preload("res://core/fleet_state.gd")
const Move = preload("res://core/movement.gd")
const Rig = preload("res://tactical/ship_rig.gd")
const DT := 1.0 / 60.0

var tactical: Node3D
var unit: Fleet.Ship


const SPACING := Fleet.DEFAULT_SPACING_M
const PROFILE = preload("res://assets/ships/rubezh_flight.tres")


func _advance(ship: Fleet.Ship, ticks: int) -> void:
	var p := ship.profile
	for i in ticks:
		var old := ship.velocity
		var point := ship.position_m
		Move.step(ship, SPACING, DT)
		var dv := ship.velocity - old
		if Vector2(dv.x, dv.z).length() > maxf(p.braking, p.acceleration) * DT + 0.0001 \
				or absf(dv.y) > p.climb_acceleration * DT + 0.0001 \
				or absf(ship.yaw_rate) > deg_to_rad(p.turn_deg_s) + 0.0001 \
				or point.distance_to(ship.position_m) > Vector2(p.max_speed, p.climb_speed).length() * DT + 0.003:
			_check(false, "Скачок скорости, позиции или курса")
			return


func _turn(angle: float) -> void:
	var ship := Fleet.Ship.new(&"Test", Vector3.ZERO, PROFILE)
	ship.order_move(Vector3.FORWARD * 1500.0)
	_advance(ship, 480)
	_check(is_equal_approx(ship.velocity.length(), PROFILE.max_speed), "Предел скорости")
	var target := ship.position_m + Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(angle)) * 700.0
	ship.order_move(target)
	var aligned := 0.0
	var peak_side := 0.0
	var ticks := 0
	while ship.has_course and ticks < 3600:
		_advance(ship, 1)
		ticks += 1
		var local := ship.orientation.inverse() * ship.velocity
		peak_side = maxf(peak_side, absf(local.x))
		if ticks == 60:
			_check(ship.velocity.z < -25.0 and ship.braking, "Инерция и гашение скорости")
		var nose := ship.orientation * Vector3.FORWARD
		if aligned == 0.0 and nose.angle_to(target - ship.position_m) < deg_to_rad(1):
			aligned = ticks * DT
	print("turn=", angle, " aligned_s=%.2f peak_side_m_s=%.2f arrival_s=%.2f" % [aligned, peak_side, ticks * DT])
	_check(aligned > 0.0 and peak_side < PROFILE.max_speed * 0.16, "Боковой снос")
	_check(not ship.has_course and ship.position_m.distance_to(target) < 0.004, "Прибытие после поворота")


func _motion() -> void:
	for angle in [45.0, -90.0, 180.0]:
		_turn(angle)
	for length in [0.1, 4.0, 1000.0]:
		var s := Fleet.Ship.new(&"Test", Vector3.ZERO, PROFILE)
		s.order_move(Vector3.FORWARD * length)
		var ticks := 0
		while s.has_course and ticks < 3000:
			_advance(s, 1)
			ticks += 1
		var point := s.position_m
		_advance(s, 120)
		print("distance=", length, " time=", ticks * DT, " final=", point)
		_check(not s.has_course and s.velocity == Vector3.ZERO and point == s.position_m
			and point.distance_to(Vector3.FORWARD * length) < 0.004, "Прибытие и удержание позиции")
	var ship := Fleet.Ship.new(&"Test", Vector3.ZERO, PROFILE)
	ship.order_move(Vector3.FORWARD * 900.0)
	_advance(ship, 480)
	var before := ship.position_m
	ship.order_stop()
	_advance(ship, 300)
	var path := before.distance_to(ship.position_m)
	print("stopping distance=", path)
	_check(ship.velocity.is_zero_approx() and absf(path - PROFILE.max_speed ** 2 / (2 * PROFILE.braking)) < 0.02,
		"Тормозной путь")
	var heading := ship.orientation
	for level in [1, 0, -1, 0]:
		ship.order_level(level - ship.level)
		_advance(ship, 720)
		_check(ship.level == level and ship.position_m.y == level * SPACING and ship.velocity.y == 0,
			"Переход на уровень %d" % level)
		_check(ship.orientation == heading, "Разворот при смене высоты")
	ship.order_level(1)
	_advance(ship, 200)
	ship.order_level(-1)
	_advance(ship, 1)
	_check(ship.velocity.y > 0.0, "Мгновенный реверс высоты")
	_advance(ship, 720)
	_check(ship.position_m.y == 0 and ship.velocity.y == 0, "Возврат по высоте")


func _button(pixel: Vector2, index: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.position = pixel
	event.pressed = pressed
	root.push_input(event, true)


func _click(pixel: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	_button(pixel, index, true)
	_button(pixel, index, false)


func _orbit(delta: Vector2) -> void:
	var center := root.get_visible_rect().size / 2.0
	_button(center, MOUSE_BUTTON_RIGHT, true)
	var event := InputEventMouseMotion.new()
	event.relative = delta
	event.position = center + delta
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event, true)
	_button(event.position, MOUSE_BUTTON_RIGHT, false)


func _simulate(ticks: int) -> void:
	for i in ticks:
		game._physics_process(DT)
	camera._process(1.0)


func _replacement() -> void:
	var replacement := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(18, 30, 104)
	replacement.mesh = box
	var alternate := Rig.new()
	alternate.visual = PackedScene.new()
	_check(alternate.visual.pack(replacement) == OK, "Упаковка корпуса")
	replacement.free()
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.get_node("Tactical").rig = alternate
	root.add_child(game)
	camera = game.get_node("Tactical/Camera")
	_click(camera.unproject_position(Vector3.ZERO))
	_click(camera.unproject_position(Vector3(20, 0, 0)), MOUSE_BUTTON_RIGHT)
	_simulate(900)
	var alt: Fleet.Ship = game.fleet.ships[0]
	_check(not alt.has_course and alt.position_m.distance_to(Vector3(20, 0, 0)) < 0.01
		and camera.clearance_m >= 18, "Подмена модели и габариты")


func _run() -> void:
	_motion()
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		output = OS.get_cmdline_user_args()[0]
		print("GPU ", RenderingServer.get_video_adapter_name(), " vsync=", DisplayServer.window_get_vsync_mode())
	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	tactical = game.get_node("Tactical")
	camera = tactical.get_node("Camera")
	unit = game.fleet.ships[0]
	var model := game.get_node(ShipPath + "/Visual")
	for mount in tactical.rig.mounts:
		_check(model.has_node(mount.path), str(mount.path))
		if not mount.effect_path.is_empty():
			_check(model.has_node(mount.effect_path), str(mount.effect_path))
	_click(camera.unproject_position(unit.position_m))
	_check(tactical.selected == unit, "Выбор")
	_click(Vector2(50, 50))
	_click(Vector2(210, 510), MOUSE_BUTTON_RIGHT)
	_check(tactical.selected == null and not unit.has_course, "Снятие выбора")
	_click(camera.unproject_position(unit.position_m))
	_wheel(-2)
	_simulate(0)
	await process_frame
	await _shot("01_selection")
	_key(KEY_F)
	await process_frame
	_wheel(-11)
	_orbit(Vector2(-125, 45))
	_simulate(0)
	_check(not unit.has_course, "ПКМ-вращение вызвало приказ")
	var point := Vector3(0, 0, -140)
	_click(camera.unproject_position(point), MOUSE_BUTTON_RIGHT)
	_check(unit.has_course and unit.destination_xz.distance_to(Vector2(0, -140)) < 0.001, "Луч приказа")
	_key(KEY_E)
	await process_frame
	var plot := tactical.get_node("Plot")
	for gap in [120, 135, 150]:
		plot.spacing = gap
		await process_frame
		await _shot("height_%d" % gap)
	plot.spacing = game.level_spacing_m
	_simulate(200)
	await process_frame
	await process_frame
	_check(unit.velocity.y > 0 and unit.velocity.z < 0 and plot.current_grid.visible
		and is_equal_approx(plot.current_grid.position.y, unit.position_m.y), "Совместный ход")
	_check(is_zero_approx(unit.orientation.get_euler().x) and tactical.get_node("Ships/Rubezh").basis.z.y < 0,
		"Наклон должен затрагивать только отображение")
	await _shot("02_ascent")
	var old_dir := unit.velocity
	var target := Vector3(30, unit.position_m.y, 88)
	_click(camera.unproject_position(target), MOUSE_BUTTON_RIGHT)
	_check(unit.destination_xz.distance_to(Vector2(30, 88)) < 0.001 and unit.target_level == 1
		and old_dir == unit.velocity, "Повторный приказ")
	_simulate(45)
	await process_frame
	await _shot("03_retarget")
	_key(KEY_Q)
	await process_frame
	_simulate(15)
	_check(unit.target_level == 0 and unit.has_course, "Изменение высоты с маршрутом")
	_key(KEY_B)
	await process_frame
	_simulate(1)
	_check(not unit.has_course and unit.braking and unit.velocity.y != 0, "Независимое торможение")
	_simulate(800)
	await process_frame
	await process_frame
	_check(unit.velocity == Vector3.ZERO and unit.position_m.y == 0.0 and is_zero_approx(plot.current_grid.position.y),
		"Остановка и завершение перехода")
	_key(KEY_F)
	await process_frame
	_simulate(0)
	_check(camera.focus.distance_to(unit.position_m) < 0.01, "Фокус на выбранном корабле")
	_wheel(-8)
	_orbit(Vector2(70, 240))
	_simulate(0)
	_click(camera.unproject_position(unit.position_m + Vector3(90, 0, -94)), MOUSE_BUTTON_RIGHT)
	_simulate(175)
	await process_frame
	await _shot("04_course")
	if not output.is_empty():
		unit.order_move(unit.position_m + Vector3(500, 0, -500))
		_simulate(600)
		unit.order_level(-1)
		game.set_physics_process(true)
		await _sample("moving")
		_check(unit.position_m.y < -40 and unit.velocity.length() > 30, "Ход в реальном времени")
	# Камера на минимальной дистанции ниже исходной сетки во время снижения.
	game.set_physics_process(false)
	unit.order_stop()
	_simulate(800)
	unit.order_level(1)
	_simulate(800)
	_key(KEY_F)
	await process_frame
	_wheel(30)
	_orbit(Vector2(0, -600))
	unit.order_level(-1)
	_simulate(210)
	_check(camera.global_position.y < unit.level * game.level_spacing_m, "Высота камеры на снижении")
	var low_target := Vector3(unit.position_m.x + 5.0, unit.position_m.y,
		unit.position_m.z - 10.0)
	_click(camera.unproject_position(low_target), MOUSE_BUTTON_RIGHT)
	_check(unit.has_course and unit.destination_xz.distance_to(Vector2(low_target.x, low_target.z)) < 0.01,
		"Новый приказ на снижении")
	await process_frame
	await _shot("05_close")
	game.free()
	_replacement()
	print("FAILED" if failed else "OK: inertial flight, levels, input, camera, rig swap")
	quit(1 if failed else 0)
