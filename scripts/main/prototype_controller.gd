extends Node3D

const GRID_SIZE := Vector2i(12, 8)
const CELL_SIZE := 2.0
const MODULE_DATA = preload("res://data/modules/test_modules.gd")
const STATION_SCENE = preload("res://scenes/station/station.tscn")
const SHIP_SCENE = preload("res://scenes/ships/test_ship.tscn")
const CAMERA_SCRIPT = preload("res://scripts/ui/camera_rig.gd")
const GRID_SCRIPT = preload("res://scripts/core/grid_state.gd")

var grid: GridState
var station: StationView
var camera_rig: CameraRig
var ship: ArrivalDemo
var selected_module := "module_small"
var status_label: Label
var state_label: Label
var remove_button: Button
var mode := "place"
var panel: Control

func _ready() -> void:
	grid = GRID_SCRIPT.new(GRID_SIZE, CELL_SIZE)
	station = STATION_SCENE.instantiate()
	station.configure(grid)
	add_child(station)
	camera_rig = Node3D.new()
	camera_rig.set_script(CAMERA_SCRIPT)
	camera_rig.position = grid.world_center()
	add_child(camera_rig)
	ship = SHIP_SCENE.instantiate()
	ship.visible = false
	add_child(ship)
	_create_ui()
	_update_status("Выбран: %s" % MODULE_DATA.DEFINITIONS[selected_module].name)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _mouse_over_ui(): return
		var hit := _get_grid_hit()
		if hit.is_empty(): return
		var cell: Vector2i = grid.world_to_cell(station.to_local(hit.position))
		if mode == "remove":
			var removed := grid.remove_at(cell)
			if not removed.is_empty():
				station.remove_module(removed.id)
				_update_status("Модуль %d удалён" % removed.id)
		else:
			var definition: Dictionary = MODULE_DATA.DEFINITIONS[selected_module]
			var placement_id: int = grid.place(cell, definition.size, selected_module)
			if placement_id >= 0:
				var record: Dictionary = grid.placements[placement_id]
				station.add_module(record, definition)
				_update_status("Размещено: %s" % definition.name)
			else:
				_update_status("Недоступно: граница площадки или пересечение")
		_update_preview()
	elif event is InputEventMouseMotion:
		_update_preview()

func _process(_delta: float) -> void:
	_update_preview()

func _get_grid_hit() -> Dictionary:
	var camera: Camera3D = camera_rig.get_node("Camera3D")
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	var normal: Vector3 = station.global_transform.basis.y
	var plane := Plane(normal, normal.dot(station.global_position))
	var hit: Variant = plane.intersects_ray(origin, direction)
	if hit == null:
		return {}
	var local_hit: Vector3 = station.to_local(hit)
	var cell := grid.world_to_cell(local_hit)
	if not grid.contains_cell(cell):
		return {}
	return {"position": hit, "local_position": local_hit, "cell": cell}

func _update_preview() -> void:
	if mode == "remove":
		station.hide_preview()
		return
	var hit := _get_grid_hit()
	if hit.is_empty():
		station.hide_preview()
		return
	var cell: Vector2i = hit.cell
	var size: Vector2i = MODULE_DATA.DEFINITIONS[selected_module].size
	station.show_preview(cell, size, grid.can_place(cell, size))

func _create_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	panel = PanelContainer.new()
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(400, 260)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var title := Label.new()
	title.text = "У12 | ТЕХНИЧЕСКИЙ ПРОТОТИП"
	title.add_theme_font_size_override("font_size", 21)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Станция — сетка %d×%d" % [grid.grid_size.x, grid.grid_size.y]
	column.add_child(subtitle)
	_add_button(column, "Функциональный отсек 2×2", func(): _select_module("module_small"))
	_add_button(column, "Сервисный модуль 3×2", func(): _select_module("module_large"))
	remove_button = _add_button(column, "Режим удаления: ВЫКЛ", _toggle_remove)
	_add_button(column, "Показать прибытие корабля", _start_arrival)
	state_label = Label.new()
	column.add_child(state_label)
	var help := Label.new()
	help.text = "ЛКМ — разместить / удалить • Колесо — масштаб\nСредняя кнопка мыши + движение — панорама"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)
	status_label = Label.new()
	status_label.text = "Готово"
	column.add_child(status_label)

func _add_button(parent: VBoxContainer, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _select_module(key: String) -> void:
	selected_module = key
	mode = "place"
	_update_mode_ui()
	_update_status("Выбран: %s" % MODULE_DATA.DEFINITIONS[key].name)
	_update_preview()

func _toggle_remove() -> void:
	mode = "place" if mode == "remove" else "remove"
	_update_mode_ui()
	_update_preview()

func _update_mode_ui() -> void:
	var removing := mode == "remove"
	if is_instance_valid(remove_button):
		remove_button.text = "Режим удаления: ВКЛ" if removing else "Режим удаления: ВЫКЛ"
	if is_instance_valid(state_label):
		state_label.text = "Режим: %s" % ("удаление" if removing else "размещение")

func _start_arrival() -> void:
	var dock := Vector3(grid.grid_size.x * grid.cell_size * 0.5, 1.2, grid.grid_size.y * grid.cell_size + 2.4)
	var start := dock + Vector3(0, 7, 30)
	ship.play(start, dock)
	_update_status("Корабль следует к доку")

func _update_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
	_update_mode_ui()

func _mouse_over_ui() -> bool:
	var mouse := get_viewport().get_mouse_position()
	if is_instance_valid(panel) and panel.get_global_rect().has_point(mouse):
		return true
	return get_viewport().gui_get_hovered_control() != null
