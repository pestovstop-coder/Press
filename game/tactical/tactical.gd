extends Node3D

const FleetState = preload("res://core/fleet_state.gd")
const ShipRig = preload("res://tactical/ship_rig.gd")
const CameraRig = preload("res://tactical/camera.gd")

@export var rig: ShipRig
@export_range(0.0, 5.0, 0.5) var climb_pitch_deg := 3.0
@onready var camera: CameraRig = $Camera

var fleet: FleetState
var selected: FleetState.Ship
enum Gesture { NONE, ORDER, ORBIT }
const DRAG_DISTANCE := 6.0
const CLICK_MS := 350

var _gesture := Gesture.NONE
var _press := Vector2.ZERO
var _press_ms := 0
var _order_origin := Vector3.ZERO
var _dragging := false
var _pointer := Vector2.ZERO
var _boxes: Dictionary[StringName, AABB] = {}
var _views: Dictionary[StringName, Node3D] = {}


func show_fleet(state: FleetState) -> void:
	fleet = state
	$HUD.ship_requested.connect(_choose)
	$HUD.command_requested.connect(_command)
	$HUD.bind_fleet(fleet)
	$Plot.fleet = fleet
	for ship in fleet.ships:
		var body := Node3D.new()
		body.name = ship.id
		$Ships.add_child(body)
		_views[ship.id] = body
		var model := rig.visual.instantiate() as Node3D
		model.name = "Visual"
		body.add_child(model)
		var bounds := rig.selection_box(model)
		_boxes[ship.id] = bounds
		var reach := maxf(absf(bounds.position.z), absf(bounds.end.z))
		camera.clearance_m = maxf(camera.clearance_m, bounds.end.y + 3.0 + reach * sin(deg_to_rad(climb_pitch_deg)))
		camera.min_distance = maxf(camera.min_distance, camera.clearance_m * 1.2)
		camera.initial_distance = maxf(camera.initial_distance, bounds.size.length() * 1.22)
		camera.max_distance = maxf(camera.max_distance, camera.initial_distance)
	if not fleet.ships.is_empty():
		camera.set_anchor(fleet.ships[0].position_m)
	sync_poses()


func sync_poses() -> void:
	for ship in fleet.ships:
		var pitch := deg_to_rad(climb_pitch_deg) * ship.velocity.y / ship.profile.climb_speed
		var pose := Basis(ship.orientation) * Basis(Vector3.RIGHT, pitch)
		_views[ship.id].transform = Transform3D(pose, ship.position_m)
	if selected != null:
		camera.track(selected.position_m)
	elif not fleet.ships.is_empty():
		camera.track(fleet.ships[0].position_m)


func _pick(pixel: Vector2) -> FleetState.Ship:
	var eye := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var nearest := INF
	var result: FleetState.Ship
	for ship in fleet.ships:
		var inverse := _views[ship.id].global_transform.affine_inverse()
		var start := inverse * eye
		var hit: Variant = _boxes[ship.id].intersects_ray(start, inverse.basis * ray)
		if hit != null and start.distance_to(hit) < nearest:
			result = ship
			nearest = start.distance_to(hit)
	return result


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = event.position
	# Начинаем жест только за пределами HUD, но отпускание не теряем даже над UI.
	if _gesture == Gesture.NONE:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		var delta: Vector2 = event.position - _press
		if _gesture == Gesture.ORBIT:
			if _dragging or delta.length() >= DRAG_DISTANCE:
				camera.orbit(event.relative if _dragging else delta)
				_dragging = true
		else:
			$Plot.preview_forward = _drag_heading(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		if _gesture == Gesture.ORDER and not event.canceled:
			_confirm(event.position)
		_cancel_gesture()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _gesture != Gesture.NONE:
		_cancel_gesture()


func _cancel_gesture() -> void:
	_gesture = Gesture.NONE
	_dragging = false
	$Plot.preview_forward = Vector2.ZERO


func _process(_delta: float) -> void:
	if fleet == null:
		return
	var over := get_viewport().gui_get_hovered_control()
	var hovered: FleetState.Ship = $HUD.hovered_ship() if over else _pick(_pointer)
	$Plot.hovered = hovered
	$HUD.highlight(hovered)


func _select(pixel: Vector2) -> void:
	_choose(_pick(pixel))


func _choose(ship: FleetState.Ship, focus := false) -> void:
	_cancel_gesture()
	selected = ship
	$HUD.set_selected(ship)
	if ship == null:
		$Plot.clear_selection()
		return
	camera.track(ship.position_m)
	if focus:
		camera.focus_ship()
	$Plot.select(ship, _boxes[ship.id], _views[ship.id])


func _course_point(pixel: Vector2) -> Variant:
	# Высота корабля может быть ниже нулевой сетки.
	var plane := Plane(Vector3.UP, selected.position_m.y)
	var ray := camera.project_ray_normal(pixel)
	if ray.y >= -0.001:
		return null
	return plane.intersects_ray(camera.project_ray_origin(pixel), ray)


func _begin_gesture(event: InputEventMouseButton) -> void:
	_cancel_gesture()
	_press = event.position
	_press_ms = Time.get_ticks_msec()
	if event.alt_pressed:
		_gesture = Gesture.ORBIT
	elif selected != null:
		var point: Variant = _course_point(_press)
		if point != null:
			_gesture = Gesture.ORDER
			_order_origin = point
			$Plot.preview_xz = Vector2(point.x, point.z)


func _drag_heading(pixel: Vector2) -> Vector2:
	if pixel.distance_to(_press) < DRAG_DISTANCE:
		return Vector2.ZERO
	_dragging = true
	# Разность пересечений двух лучей с XZ без деления на высоту
	# второго луча. Направление определено даже при протягивании за горизонт.
	var a := camera.project_ray_normal(_press)
	var b := camera.project_ray_normal(pixel)
	var direction := a * b.y - b * a.y
	return Vector2(direction.x, direction.z).normalized()


func _confirm(pixel: Vector2) -> void:
	var facing := _drag_heading(pixel)
	if facing != Vector2.ZERO:
		selected.order_move(_order_origin, facing)
	elif not _dragging and Time.get_ticks_msec() - _press_ms <= CLICK_MS:
		var point: Variant = _course_point(pixel)
		if point != null:
			selected.order_move(point)


func _command(key: Key) -> void:
	if selected == null:
		return
	match key:
		KEY_Q:
			selected.order_level(-1)
		KEY_E:
			selected.order_level(1)
		KEY_B:
			_cancel_gesture()
			selected.order_stop()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_begin_gesture(event)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(event.position)
	elif selected != null and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode in [KEY_Q, KEY_E, KEY_B]:
		_command(event.physical_keycode)
	else:
		return
	get_viewport().set_input_as_handled()
