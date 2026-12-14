extends SceneTree

const Sector = preload("res://sector.gd")
var sector: Sector = preload("res://sector.tscn").instantiate()
var failed := false
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error(label)

func mouse(point: Vector2, button: MouseButton, down := true) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = down
	root.push_input(event,true)

func run() -> void:
	root.add_child(sector)
	await process_frame
	var field := sector.field
	var bounds := sector.ground.mesh.get_aabb()
	check(bounds.size.x==256 and bounds.size.z==256 and bounds.position.x==-128,"Размер поля")
	check(field.height(-15,-10)<field.height(-15,-12)-1.0,"Углубление окопа")
	check(field.height(-12,-19)<field.height(-12,-13)-0.6,"Чаша воронки")
	check(is_finite(field.height(128,128)),"Граничная высота")
	var mesh := sector.ground.mesh
	check(field.STEP == 1.0 and field.heights.size()==257*257,"Базовая сетка 1 м")
	check(mesh.surface_get_array_index_len(0)==131072*3,"Число треугольников")
	check(field.craters.size()==12 and field.POSTS.size()==3,"Количество воронок и точек")
	var open_cells := 0
	for m in field.masks:
		if m.g<=0 and m.b<0.05:
			open_cells += 1
	check(open_cells>0.9*field.masks.size(),"Доля поверхности за пределами траншей и повреждений")
	print("Open cells: ",open_cells," / ",field.masks.size())
	var heights := field.heights.duplicate()
	var objects := sector.layout.kit.count
	var original := sector.layout.layout_hash
	var tools := sector.tools
	var cam := sector.camera
	check(cam.projection==Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(cam.rotation_degrees.x,-50),"Наклон и проекция")
	cam.focus = Vector2(999,-222)
	cam.update_pose()
	check(cam.focus==Vector2(128,-128),"Границы")
	cam.reset_view()
	for code in [KEY_W,KEY_UP,KEY_A,KEY_LEFT,KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		var previous := cam.focus
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		cam._process(0.1)
		check(is_equal_approx(previous.distance_to(cam.focus),cam.speed*0.1),"Клавиша %d" % code)
		key = key.duplicate()
		key.pressed = false
		Input.parse_input_event(key)
		Input.flush_buffered_events()
	cam.reset_view()
	var outside := Vector2(730,400)
	for i in 30:
		mouse(outside,MOUSE_BUTTON_WHEEL_UP)
	check(cam.target_size==15,"Ближний предел")
	cam._process(0.02)
	check(cam.size>15 and cam.size<55,"Плавный зум")
	for i in 50:
		mouse(outside,MOUSE_BUTTON_WHEEL_DOWN)
	check(cam.target_size==145,"Дальний предел")
	var start := cam.focus
	mouse(outside,MOUSE_BUTTON_MIDDLE)
	var motion := InputEventMouseMotion.new()
	motion.position = outside+Vector2(20,0)
	motion.relative = Vector2(20,0)
	root.push_input(motion,true)
	mouse(outside,MOUSE_BUTTON_MIDDLE,false)
	check(cam.focus!=start and not cam.dragging,"Перетаскивание")
	cam.reset_view()
	mouse(Vector2(50,34),MOUSE_BUTTON_LEFT)
	mouse(Vector2(50,34),MOUSE_BUTTON_LEFT,false)
	await process_frame
	check(tools.panel.visible,"Открытие панели мышью")
	mouse(Vector2(55,120),MOUSE_BUTTON_WHEEL_UP)
	check(cam.target_size==55,"Прокрутка внутри панели")
	mouse(outside,MOUSE_BUTTON_WHEEL_UP)
	check(cam.target_size<55,"Прокрутка вне панели")
	var mat := sector.ground.material_override as ShaderMaterial
	check(not mat.get_shader_parameter("grid"),"Сетка при старте")
	for key in ["detail","normals","variation"]:
		tools.controls[key].value = 0.65
		check(is_equal_approx(mat.get_shader_parameter(key),0.65),key)
	tools.controls.contact.button_pressed = false
	check(not sector.weather.contact,"Отключение контактных теней")
	tools.controls.grid.button_pressed = true
	tools.controls.shadows.button_pressed = false
	tools.controls.preset.item_selected.emit(2)
	tools.controls.speed.value = 67
	tools.controls.fog.value = 0.5
	tools.controls.light.value = 0.7
	check(sector.ground.material_override.get_shader_parameter("grid"),"Сетка")
	check(not sector.weather.sun.shadow_enabled and sector.layout.lights[0].visible,"Ночной свет и тени")
	check(cam.speed==67 and is_equal_approx(sector.weather.fog,0.5) and is_equal_approx(sector.weather.intensity,0.7),"Параметры")
	tools.controls.seed.value += 1
	tools.generate.pressed.emit()
	check(original!=sector.layout.layout_hash and heights!=field.heights,"Другой seed")
	tools.controls.count.value = 0
	tools.controls.density.value = 0
	tools.controls.rough.value = 0
	tools.controls.relief.value = 0
	tools.generate.pressed.emit()
	check(field.craters.is_empty() and field.height(-12,-19)==0,"Нулевой рельеф и отсутствие воронок")
	tools.controls.count.value = 180
	tools.controls.density.value = 3
	tools.generate.pressed.emit()
	check(field.craters.size()==180 and sector.layout.kit.count>objects,"Максимальная плотность")
	print("Details: ",objects," / stress: ",sector.layout.kit.count)
	tools.reset_all()
	check(sector.settings==sector.DEFAULTS and cam.size==55,"Сброс")
	check(field.heights==heights and sector.layout.kit.count==objects,"Воспроизводимость")
	check(original==sector.layout.layout_hash,"Положение декора")
	print("FAIL" if failed else "OK", " / ",checks)
	quit(1 if failed else 0)
