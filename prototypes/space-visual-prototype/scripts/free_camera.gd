extends Camera3D
## Камера осмотра стенда. Цель задаётся в сцене и следует за станцией.
@export var target: Node3D
@export_range(4.0, 40.0) var start_distance := 20.0
@export_range(2.0, 10.0) var min_distance := 3.5
@export_range(40.0, 50.0) var max_distance := 50.0
@export_range(0.0, 10.0) var pan_limit := 7.0

var distance: float
var yaw := 0.0
var pitch := 0.0
var pan := Vector3.ZERO

func _ready() -> void:
	reset_view()

func reset_view() -> void:
	pan = Vector3.ZERO
	distance = clampf(start_distance, min_distance, max_distance)
	yaw = 0.0
	pitch = 0.0
	update_view()

func update_view() -> void:
	var axes := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	global_transform = Transform3D(axes, target.global_position + pan + axes.z * distance)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R or event.keycode == KEY_HOME:
			reset_view()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance / 1.12)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance * 1.12)
	elif event is InputEventMouseMotion:
		var delta: Vector2 = event.relative
		if event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE):
			yaw = wrapf(yaw - delta.x * 0.005, -PI, PI)
			pitch = clampf(pitch - delta.y * 0.005, -1.55, 1.55)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			var scale_per_pixel := 2.0 * distance * tan(deg_to_rad(fov * 0.5)) / get_viewport().get_visible_rect().size.y
			var shift := global_basis.y * delta.y - global_basis.x * delta.x
			pan += shift * scale_per_pixel
		else:
			return
	else:
		return
	# При сильном приближении оставляем станцию в кадре.
	pan = pan.limit_length(minf(pan_limit, distance * 0.38))
	update_view()
