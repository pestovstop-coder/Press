extends Camera3D
## Локальная камера операции. Дистанция задаёт также скорость обзора плоскости XZ.

signal course_click(pixel: Vector2)

@export_range(0.1, 4.0, 0.05) var pan_speed := 0.65
@export_range(0.05, 0.6, 0.01) var sensitivity := 0.23
@export_range(10.0, 150.0) var initial_distance := 85.0
@export_range(20.0, 80.0) var min_distance := 42.0
@export_range(200.0, 3000.0) var max_distance := 1800.0
@export var initial_angles := Vector2(-119.0, 18.0)
# Запас над плоскостью с учётом размеров текущего корпуса.
@export var clearance_m := 12.0
@export var pan_limit_m := 2000.0

const MAX_PITCH := 82.0
const MIN_PITCH := 12.0
const ZOOM_STEP := 1.18

const DRAG_DISTANCE := 6.0
const CLICK_MS := 350

var _right_down := false
var _right_drag := false
var _press := Vector2.ZERO
var _press_ms := 0
var _follow := false
var anchor := Vector3.ZERO
var focus := Vector3.ZERO
var distance: float
var yaw: float
var pitch: float
var _target_focus := Vector3.ZERO
var _target_distance: float
var _target_yaw: float
var _target_pitch: float


func track(point: Vector3) -> void:
	anchor = point
	if _follow:
		_target_focus = point
	_target_focus.y = point.y
	focus.y = point.y


func set_anchor(point: Vector3) -> void:
	anchor = point
	reset_view()
	_follow = false
	focus = _target_focus
	distance = _target_distance
	yaw = _target_yaw
	pitch = _target_pitch
	_place()


func reset_view() -> void:
	focus_ship()
	_target_yaw = deg_to_rad(initial_angles.x)
	_target_pitch = deg_to_rad(initial_angles.y)


func focus_ship() -> void:
	_follow = true
	_target_focus = anchor
	_target_distance = clampf(initial_distance, min_distance, max_distance)


func _place() -> void:
	# Высота защищает от прохода сквозь корабль и при боковом панорамировании.
	var safe_pitch := asin(clampf(clearance_m / distance, 0.0, 1.0))
	pitch = clampf(pitch, maxf(safe_pitch, deg_to_rad(MIN_PITCH)), deg_to_rad(MAX_PITCH))
	basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	position = focus + basis.z * distance


func _pan(delta_xz: Vector2) -> void:
	if delta_xz.is_zero_approx():
		return
	_follow = false
	var turn := Basis(Vector3.UP, yaw)
	var offset := turn.x * delta_xz.x + turn.z * delta_xz.y
	_target_focus = anchor + (_target_focus + offset - anchor).limit_length(pan_limit_m)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_right_down = true
			_right_drag = false
			_press = event.position
			_press_ms = Time.get_ticks_msec()
		else:
			if _right_down and not _right_drag and event.position.distance_to(_press) < DRAG_DISTANCE \
					and Time.get_ticks_msec() - _press_ms <= CLICK_MS:
				course_click.emit(event.position)
			_right_down = false
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			var movement: Vector2 = event.relative
			if _right_down and not _right_drag:
				movement = event.position - _press
				if movement.length() < DRAG_DISTANCE:
					return
				_right_drag = true
			_target_yaw -= deg_to_rad(movement.x * sensitivity)
			_target_pitch = clampf(_target_pitch + deg_to_rad(movement.y * sensitivity),
				deg_to_rad(MIN_PITCH), deg_to_rad(MAX_PITCH))
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var meters: float = 2.0 * distance * tan(deg_to_rad(fov * 0.5)) / get_viewport().get_visible_rect().size.y
			_pan(-Vector2(event.relative.x, event.relative.y / maxf(sin(pitch), 0.28)) * meters)
		else:
			return
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			return
		var amount: float = event.factor if event.factor > 0 else 1.0
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			amount *= -1.0
		_target_distance = clampf(_target_distance * pow(ZOOM_STEP, amount), min_distance, max_distance)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F:
				focus_ship()
			KEY_HOME:
				reset_view()
			KEY_EQUAL, KEY_KP_ADD:
				pan_speed = minf(4.0, pan_speed * 1.25)
			KEY_MINUS, KEY_KP_SUBTRACT:
				pan_speed = maxf(0.1, pan_speed / 1.25)
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()


func _held(key: Key, arrow: Key) -> float:
	return float(Input.is_physical_key_pressed(key) or Input.is_physical_key_pressed(arrow))


func _process(delta: float) -> void:
	var move := Vector2(_held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT),
		_held(KEY_S, KEY_DOWN) - _held(KEY_W, KEY_UP))
	var boost := 3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	_pan(move.normalized() * distance * pan_speed * boost * delta)
	var weight := 1.0 - exp(-13.0 * delta)
	focus = focus.lerp(_target_focus, weight)
	distance = lerpf(distance, _target_distance, weight)
	yaw = lerp_angle(yaw, _target_yaw, weight)
	pitch = lerpf(pitch, _target_pitch, weight)
	_place()
