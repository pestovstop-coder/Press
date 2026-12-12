extends SceneTree
## Запуск через --script res://tests/verify.gd, после -- можно передать каталог снимков.
const SCENE := preload("res://scenes/space_prototype.tscn")
var failed := false
var scene := SCENE.instantiate()
var camera := scene.get_node("DevCamera") as Camera3D
var graphical := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func drag(buttons: int, relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.button_mask = buttons
	motion.relative = relative
	root.push_input(motion)

func zoom(button: MouseButton) -> void:
	var wheel := InputEventMouseButton.new()
	wheel.button_index = button
	wheel.pressed = true
	root.push_input(wheel)

func reset() -> void:
	press(KEY_R)

func press(code: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key)

func capture(label: String) -> void:
	if not graphical or OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := OS.get_cmdline_user_args()[0].path_join(label + ".png")
	check(image.save_png(path) == OK, "Снимок " + path)

func run() -> void:
	root.add_child(scene)
	await process_frame
	var initial := camera.global_transform
	var station := scene.get_node("Station") as MeshInstance3D
	var planet := scene.get_node("DistantSpace/Planet") as MeshInstance3D
	check(scene.composition == 1, "Стартовая композиция F2")
	check(camera.current and camera.target == station, "Отсутствует цель камеры")
	check(planet.get_active_material(0) is ShaderMaterial, "Нет материала планеты")
	check(scene.gas_material.get_shader_parameter("flows") is Texture2D, "Нет карты атмосферы")
	if graphical:
		print(RenderingServer.get_video_adapter_name(), " / ", RenderingServer.get_current_rendering_method(), " / ", root.size)
		for frame in 30:
			await process_frame
	await capture("start")
	drag(MOUSE_BUTTON_MASK_LEFT, Vector2(-48, 34))
	check(not initial.is_equal_approx(camera.global_transform), "Вращение")
	check(camera.global_basis.z.dot(camera.global_position.normalized()) > 0.999, "Центр вращения")
	for i in 9:
		zoom(MOUSE_BUTTON_WHEEL_DOWN)
	await capture("orbit")
	drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(140, -60))
	check(camera.pan.length() > 0.01, "Панорама")
	for i in 60:
		zoom(MOUSE_BUTTON_WHEEL_UP)
	check(is_equal_approx(camera.distance, camera.min_distance), "Ближний предел")
	for i in 100:
		zoom(MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(camera.distance, camera.max_distance), "Дальний предел")
	drag(MOUSE_BUTTON_MASK_MIDDLE, Vector2(4000, 900))
	check(camera.global_transform.is_finite(), "Вращение у полюса")
	await capture("stars")
	reset()
	check(initial.is_equal_approx(camera.global_transform), "Сброс камеры")
	var shifted := station.transform.translated(Vector3(15, 0, 0))
	var original := station.transform
	scene.apply_snapshot(planet.transform, shifted)
	check(camera.position.is_equal_approx(initial.origin + Vector3(15, 0, 0)), "Сдвиг станции")
	scene.apply_snapshot(planet.transform, original)
	await capture("reset")
	await verify_compositions()
	await verify_environment()
	print("FAIL" if failed else "OK")
	quit(1 if failed else 0)

func verify_compositions() -> void:
	var station_pose: Transform3D = scene.station.transform
	var original_size: Vector3 = scene.station.mesh.size
	var previous := INF
	for index in 3:
		var label := "F%d" % (index + 1)
		press(KEY_F1 + index)
		await process_frame
		check(scene.composition == index, label)
		check(scene.station.transform == station_pose and scene.station.mesh.size == original_size, "Станция")
		var offset: Vector3 = scene.planet.global_position - camera.global_position
		var radius: float = scene.planet.mesh.radius * scene.planet.global_basis.x.length()
		var diameter := rad_to_deg(2.0 * asin(radius / offset.length()))
		print(label, " diameter: ", diameter)
		check(diameter < previous, "Порядок угловых диаметров")
		previous = diameter
		check(offset.length() + radius * 1.8 < camera.far, "Дальняя плоскость")
		check(offset.length() - radius * 1.06 > camera.max_distance + camera.pan_limit, "Глубина планеты")
		if index == 0:
			check(diameter > camera.fov, "Горизонт F1")
		if index == 2:
			check((offset / 5.0).is_equal_approx(Vector3(-32, -8, -210)), "Композиция TASK 004")
		if graphical:
			await measure(label)
		press(KEY_T)
		await capture(label)
		for button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			for i in 60:
				zoom(button)
			await process_frame
			var actual: Vector3 = scene.planet.global_position - camera.global_position
			check(actual.is_equal_approx(offset), "Масштаб при зуме")
			await capture(label + ("-min" if button == MOUSE_BUTTON_WHEEL_UP else "-max"))
		drag(MOUSE_BUTTON_MASK_RIGHT, Vector2(90, -20))
		drag(MOUSE_BUTTON_MASK_LEFT, Vector2(-32, 18))
		await process_frame
		var rotated: Vector3 = scene.planet.global_position - camera.global_position
		check(rotated.is_equal_approx(offset), "Ориентация фона при панорамировании и вращении")
		if index == 0 and graphical:
			# В F1 кольца за границей стартового кадра. Наводимся на ближний пояс.
			var axis: Vector3 = scene.rings.global_basis.y.normalized()
			var toward_ring := (offset - offset.slide(axis).normalized() * radius * 1.41).normalized()
			camera.yaw = atan2(-toward_ring.x, -toward_ring.z)
			camera.pitch = asin(toward_ring.y)
			camera.update_view()
			await capture("F1-rings")
		reset()
		press(KEY_SPACE)
	press(KEY_F2)

func measure(label: String) -> void:
	for frame in 60:
		await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var count := 0
	while Time.get_ticks_usec() - start < 4000000:
		await RenderingServer.frame_post_draw
		count += 1
	var seconds := (Time.get_ticks_usec() - start) / 1000000.0
	print("%s: %d frames, %.3f s, %.1f FPS" % [label, count, seconds, count / seconds])
	print("Draw calls: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func verify_environment() -> void:
	press(KEY_T)
	var sun_dir: Vector3 = scene.sun.global_basis.z.normalized()
	for mat: ShaderMaterial in [scene.gas_material, scene.sky, scene.limb, scene.earth, scene.rings.material_override]:
		check(mat.get_shader_parameter("to_sun").is_equal_approx(sun_dir), "Направление света")
	for index in 3:
		press(KEY_1 + index)
		check(scene.gas_material.get_shader_parameter("palette") == index, "Палитра")
		await capture(["cold", "sand", "mixed"][index])
	var t: float = scene.visual_seconds
	await process_frame
	check(scene.visual_seconds == t, "Пауза")
	press(KEY_SPACE)
	await process_frame
	await process_frame
	check(scene.visual_seconds > t, "Визуальное время")
	press(KEY_SPACE)
	scene.set_visual_time(24.0)
	check(is_equal_approx(scene.gas_material.get_shader_parameter("phase"), 0.05), "Фаза")
	await capture("motion")
	press(KEY_T)
	check(scene.paused and scene.visual_seconds == scene.start_seconds, "Возврат к заданному времени")
	await capture("fixed")
	press(KEY_G)
	check(not scene.rings.visible and not scene.gas_material.get_shader_parameter("rings"), "Кольца")
	await capture("bare")
	press(KEY_G)
	var original_tilt: float = scene.tilt_degrees
	scene.tilt_degrees = -6.0
	scene.apply_settings()
	drag(MOUSE_BUTTON_MASK_LEFT, Vector2(-60, 33))
	await capture("reverse")
	reset()
	scene.tilt_degrees = original_tilt
	press(KEY_Q)
	check(not scene.gas_material.get_shader_parameter("detailed"), "Экономичный режим")
	await capture("low")
	press(KEY_Q)
	press(KEY_P)
	check(scene.planet.get_active_material(0) == scene.earth and not scene.rings.visible, "Переход к Земле")
	await capture("earth")
	press(KEY_P)
	check(scene.planet.get_active_material(0) == scene.gas_material and scene.rings.visible, "Возврат к гиганту")
	camera.yaw = atan2(-sun_dir.x, -sun_dir.z) + 0.28
	camera.pitch = asin(sun_dir.y) - 0.15
	camera.update_view()
	await capture("sun")
	reset()
