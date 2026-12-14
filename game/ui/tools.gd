extends CanvasLayer
const AMBER := Color("efb967")
const INK := Color("171d20f7")
const SILVER := Color("ccd5d5")
var sector: Node3D
var panel := PanelContainer.new()
var toggle := Button.new()
var rows := VBoxContainer.new()
var stats := Label.new()
var controls := {}
var generate := Button.new()
var last_sample := Time.get_ticks_usec()
var frame_count := 0

func style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(9)
	box.set_corner_radius_all(3)
	return box

func build(scene: Node3D) -> void:
	sector = scene
	add_child(toggle)
	toggle.position = Vector2(18,16)
	toggle.custom_minimum_size = Vector2(332,42)
	toggle.add_theme_stylebox_override("normal",style(INK))
	toggle.add_theme_color_override("font_color",AMBER)
	toggle.pressed.connect(func(): expand(not panel.visible))
	add_child(panel)
	panel.mouse_force_pass_scroll_events = false
	toggle.mouse_force_pass_scroll_events = false
	panel.position = Vector2(18,64)
	panel.add_theme_stylebox_override("panel",style(INK))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	scroll.add_child(rows)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",6)
	stats.add_theme_font_size_override("font_size",14)
	stats.modulate = SILVER
	rows.add_child(stats)
	section("01    /    ПОВЕРХНОСТЬ")
	var seed_box := SpinBox.new()
	seed_box.max_value = 99999999
	seed_box.custom_minimum_size.x = 145
	seed_box.value = sector.settings.seed
	seed_box.value_changed.connect(func(v): change("seed",int(v)))
	row("Seed",seed_box)
	controls.seed = seed_box
	slider("relief","Перепады",0,6,0.05)
	slider("rough","Неровности",0,0.4,0.005)
	slider("count","Воронки",0,180,1)
	slider("density","Декор",0,3,0.1)
	generate.text = "Пересобрать карту"
	generate.pressed.connect(sector.regenerate)
	rows.add_child(generate)
	section("02    /    СРЕДА")
	var mode := OptionButton.new()
	for name_ in ["Пасмурный день","Пыльные сумерки","Ночь"]:
		mode.add_item(name_)
	mode.item_selected.connect(func(v): change("preset",v))
	row("Свет",mode)
	controls.preset = mode
	slider("detail","Масштаб",0.5,2,0.05)
	slider("normals","Нормали",0,2,0.05)
	slider("variation","Разброс",0,2,0.05)
	check("contact","Контактные тени")
	slider("fog","Туман",0,2,0.05)
	slider("light","Яркость",0,2,0.05)
	check("shadows","Тени")
	check("grid","Сетка 1 м")
	section("03    /    КАМЕРА")
	slider("speed","Скорость",5,100,1)
	slider("min","Ближний",8,40,1)
	slider("max","Дальний",60,380,5)
	var home := Button.new()
	home.text = "Вернуть камеру    /    Home"
	home.pressed.connect(sector.camera.reset_view)
	rows.add_child(home)
	var reset := Button.new()
	reset.text = "Сбросить все настройки"
	reset.pressed.connect(reset_all)
	rows.add_child(reset)
	get_viewport().size_changed.connect(resize)
	resize()
	expand(false)

func resize() -> void:
	panel.size = Vector2(332,minf(688,get_viewport().get_visible_rect().size.y-80))

func expand(open: bool) -> void:
	panel.visible = open
	toggle.text = "У12    /    ИНСТРУМЕНТЫ             " + ("−" if open else "+")

func section(title: String) -> void:
	var label := Label.new()
	label.text = title
	label.modulate = AMBER
	label.add_theme_font_size_override("font_size",14)
	rows.add_child(label)

func row(title: String, control: Control) -> HBoxContainer:
	var line := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.modulate = SILVER
	label.custom_minimum_size.x = 108
	line.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(control)
	rows.add_child(line)
	return line

func slider(key: String, title: String, low: float, high: float, step: float) -> void:
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.value = sector.settings[key]
	var value := Label.new()
	value.text = str(bar.value)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = 48
	row(title,bar).add_child(value)
	bar.value_changed.connect(func(v):
		value.text = str(v)
		change(key,int(v) if key=="count" else v))
	controls[key] = bar

func check(key: String, title: String) -> void:
	var button := CheckButton.new()
	button.button_pressed = sector.settings[key]
	button.toggled.connect(func(v): change(key,v))
	row(title,button)
	controls[key] = button

func change(key: String, value: Variant) -> void:
	sector.settings[key] = value
	if key not in ["seed","relief","rough","density","count"]:
		sector.apply_view()

func reset_all() -> void:
	for key in controls:
		var control: Control = controls[key]
		if control is Range:
			control.value = sector.DEFAULTS[key]
		elif control is OptionButton:
			control.select(sector.DEFAULTS[key])
		else:
			control.button_pressed = sector.DEFAULTS[key]
	sector.settings = sector.DEFAULTS.duplicate()
	sector.regenerate()
	sector.camera.reset_view()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var timer := (now-last_sample)/1000000.0
	frame_count += 1
	if timer < 0.4:
		return
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	stats.text = "v%s   •   %d × %d м   •   %s\n%d FPS    %.1f мс    %d вызовов\nОбъекты сцены (детали)    %d" % [
		ProjectSettings.get_setting("application/config/version"),sector.Field.HALF*2,sector.Field.HALF*2,
		RenderingServer.get_current_rendering_method(),Engine.get_frames_per_second(),
		1000.0*timer/frame_count,calls,sector.layout.kit.count]
	last_sample = now
	frame_count = 0
