extends SceneTree
## Один сценарий для headless и реального окна. Пути снимков передаются после --.

const CameraRig = preload("res://tactical/camera.gd")
const ShipPath := "Tactical/Ships/Rubezh"
var game: Node
var camera: CameraRig
var output := ""
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _check_model(model: Node3D) -> void:
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var bounds: AABB
	var triangles := 0
	var vertices := 0
	for part: MeshInstance3D in meshes:
		var mesh := part.mesh
		var box := part.global_transform * part.get_aabb()
		bounds = bounds.merge(box)
		for surface in mesh.get_surface_count():
			vertices += mesh.surface_get_array_len(surface)
			triangles += mesh.surface_get_array_index_len(surface) / 3
	print("Rubezh_002 meshes=", meshes.size(), " vertices=", vertices, " triangles=", triangles, " bounds=", bounds)
	_check(meshes.size() == 74 and triangles == 394706, "Состав Rubezh_002")
	_check(bounds.position.distance_to(Vector3(-9, -6, -32.265)) < 0.002
		and bounds.size.distance_to(Vector3(18, 13.42, 67.199)) < 0.002, "Масштаб и оси сборки")
	_check(model.find_children("*", "AnimationPlayer", true, false).is_empty(), "Демонстрационные клипы")
	var yaw := model.get_node_or_null("Socket_FWD/T01_Base/T01_Yaw") as Node3D
	_check(yaw != null and yaw.global_basis.y.dot(Vector3.UP) > 0.999
		and yaw.global_position.distance_to(Vector3(0, 4.105, -16.741)) < 0.002
		and yaw.has_node("T01_Elevation/T01_Barrel") and yaw.has_node("T01_Optics/T01_Visor"),
		"Носовая установка и оптика")
	for side in ["L", "R"]:
		for i in range(1, 5):
			var suffix := "%s%d" % [side, i]
			var lid := model.get_node_or_null("Bay/Cover_" + suffix) as Node3D
			var cell := model.get_node_or_null("Bay/Cell_" + suffix) as Node3D
			var dx := -1.183 if side == "L" else 1.183
			_check(lid != null and cell != null and lid.global_basis.x.dot(Vector3.BACK) > 0.999
				and absf(lid.global_position.x - cell.global_position.x - dx) < 0.002
				and absf(lid.global_position.z - cell.global_position.z) < 0.005, "Петля " + suffix)
	_check_engines(model)


func _check_engines(model: Node3D) -> void:
	var axes := {
		"Bow": Vector3.FORWARD, "TopFore": Vector3.UP, "TopAft": Vector3.UP,
		"BottomFore": Vector3.DOWN, "BottomAft": Vector3.DOWN,
		"SideFore": Vector3.RIGHT, "SideAft": Vector3.RIGHT,
	}
	var expected := {"Engine_1": Vector3.BACK, "Engine_2": Vector3.BACK}
	for zone: String in axes:
		for side in ["L", "R"]:
			var block := "RCS_%s_%s" % [zone, side]
			var direction: Vector3 = axes[zone]
			if side == "L" and direction == Vector3.RIGHT:
				direction = Vector3.LEFT
			for i in [1, 2]:
				expected["%s/%s_%d" % [block, block, i]] = direction
	for mount in game.get_node("Tactical").rig.mounts:
		if mount.kind == 3:
			_check(mount.path == ^"Socket_FWD", "Кольцо")
			continue
		var path := str(mount.path)
		var nozzle := model.get_node_or_null(mount.path) as MeshInstance3D
		var fx := model.get_node_or_null(mount.effect_path) as Node3D
		if nozzle == null or fx == null or not expected.has(path):
			_check(false, "Крепление " + path)
			continue
		var main := path.begins_with("Engine")
		var rim := 2.880085 if main else nozzle.get_aabb().end.y
		_check(mount.kind == (1 if main else 2) and fx.get_parent() == nozzle
			and fx.position.distance_to(Vector3.UP * rim) < 0.001
			and fx.global_basis.y.dot(expected[path]) > 0.95
			and (nozzle.global_basis * mount.thrust_axis).dot(fx.global_basis.y) < -0.999,
			"Срез и направление " + path)
		expected.erase(path)
	_check(expected.is_empty(), "Пропущенные сопла " + str(expected))


func _key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(mask: int, relative: Vector2) -> void:
	var center := root.get_visible_rect().size * 0.5
	var button := InputEventMouseButton.new()
	if mask == MOUSE_BUTTON_MASK_RIGHT:
		button.button_index = MOUSE_BUTTON_RIGHT
		button.alt_pressed = true
		button.position = center
		button.pressed = true
		root.push_input(button, true)
	var event := InputEventMouseMotion.new()
	event.alt_pressed = mask == MOUSE_BUTTON_MASK_RIGHT
	event.position = center + relative
	event.relative = relative
	event.button_mask = mask
	root.push_input(event, true)
	if mask == MOUSE_BUTTON_MASK_RIGHT:
		button.position = event.position
		button.alt_pressed = false
		button.pressed = false
		root.push_input(button, true)


func _wheel(amount: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_UP if amount > 0 else MOUSE_BUTTON_WHEEL_DOWN
	event.factor = abs(amount)
	event.pressed = true
	root.push_input(event, true)


func _settle() -> void:
	if DisplayServer.get_name() == "headless":
		camera._process(1.5)
	else:
		await create_timer(1.0).timeout
	await process_frame
	_check(camera.position.y >= camera.clearance_m - 0.01, "Камера ниже безопасной высоты")
	_check(absf(camera.focus.y) < 0.001, "Смещение вне плоскости операции")


func _shot(tag: String) -> void:
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(output.path_join(tag + ".png")) == OK, "Сохранение " + tag)


func _sample(tag: String) -> void:
	if output.is_empty():
		return
	for i in 90:
		await process_frame
	var times := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < 6000000:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var ms := (last - start) / 1000.0 / times.size()
	print("%s %s frames=%d fps=%.1f mean=%.3f ms p95=%.3f ms draw_calls=%d" % [
		tag, root.size, times.size(), 1000.0 / ms, ms, times[int(0.95 * times.size())],
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _run() -> void:
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		output = OS.get_cmdline_user_args()[0]
		print("GPU ", RenderingServer.get_video_adapter_name(), " vsync=", DisplayServer.window_get_vsync_mode())
	game = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	camera = game.get_node("Tactical/Camera")
	var ship := game.get_node(ShipPath) as Node3D
	var planet := game.get_node("Tactical/Space/Distant/Planet") as MeshInstance3D
	var sun := game.get_node("Tactical/Space/Sun") as DirectionalLight3D
	var sight := planet.global_position - camera.global_position
	var initial := camera.transform
	var pose := ship.transform
	_check_model(ship.get_node("Visual"))
	_check(sun.global_basis.z.is_equal_approx(planet.material_override.get_shader_parameter("to_sun")),
		"Свет планеты и звезды расходится")
	await _sample("start")
	await _shot("01_orbit")
	_key(KEY_D)
	await create_timer(0.15).timeout
	_key(KEY_D, false)
	_check(camera.focus.length() > 0.5, "Перемещение клавиатурой")
	var speed := camera.pan_speed
	_key(KEY_EQUAL)
	await process_frame
	_check(camera.pan_speed > speed, "Настройка скорости")
	_key(KEY_MINUS)
	await process_frame
	_check(is_equal_approx(speed, camera.pan_speed), "Возврат скорости")
	var previous := camera.focus
	_drag(MOUSE_BUTTON_MASK_MIDDLE, Vector2(220, -110))
	await _settle()
	_check(camera.focus.distance_to(previous) > 5.0, "Панорама мышью")
	_key(KEY_F)
	_wheel(1)
	_drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(104, 26))
	await _settle()
	_check(camera.focus.length() < 0.01 and camera.distance < camera.initial_distance, "Фокус и зум")
	print("Orbit yaw=", rad_to_deg(camera.yaw), " pitch=", rad_to_deg(camera.pitch), " distance=", camera.distance)
	_check(camera.basis.z.dot(Basis.from_euler(Vector3(deg_to_rad(-24.0), deg_to_rad(-143.0), 0)).z) > 0.999, "Поворот камеры")
	await _shot("02_bow")
	_drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(-448, 4))
	_wheel(-1)
	await _settle()
	await _shot("03_engines")
	_wheel(40)
	_drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(0, -700))
	await _settle()
	_check(absf(camera.distance - camera.min_distance) < 0.01, "Минимум дистанции")
	_wheel(-40)
	_drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(0, 700))
	await _settle()
	_check(absf(camera.distance - camera.max_distance) < 0.05, "Максимум дистанции")
	_check(camera.pitch <= deg_to_rad(82.01), "Предел наклона")
	_check((planet.global_position - camera.global_position).distance_to(sight) < 0.01, "Параллакс фона")
	_key(KEY_HOME)
	await _settle()
	_check(camera.position.distance_to(initial.origin) < 0.05
		and camera.basis.z.dot(initial.basis.z) > 0.9999, "Возврат в исходный ракурс")
	_drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(-255, 202))
	_wheel(-5)
	await _settle()
	await _shot("04_tactical")
	await _sample("overview")
	_check(ship.transform == pose and game.fleet.ships[0].position_m == Vector3.ZERO, "Сдвиг корабля")
	print("FAILED" if failed else "OK: Rubezh_002, camera, environment, state")
	quit(1 if failed else 0)
