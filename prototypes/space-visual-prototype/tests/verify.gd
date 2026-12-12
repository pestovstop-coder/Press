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
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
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
	var planet := scene.get_node("Planet") as MeshInstance3D
	check(camera.current and camera.target == station, "Отсутствует цель камеры")
	check(planet.get_active_material(0) is ShaderMaterial, "Нет материала планеты")
	check(planet.get_active_material(0).get_shader_parameter("fields") is Texture2D, "Нет карты")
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
	if graphical:
		for frame in 60:
			await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		var count := 0
		while Time.get_ticks_usec() - start < 4000000:
			await RenderingServer.frame_post_draw
			count += 1
		var seconds := (Time.get_ticks_usec() - start) / 1000000.0
		print("%d frames, %.3f s, %.1f FPS" % [count, seconds, count / seconds])
		print("Draw calls: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("FAIL" if failed else "OK")
	quit(1 if failed else 0)
