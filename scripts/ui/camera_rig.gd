extends Node3D
class_name CameraRig

@export var min_distance := 22.0
@export var max_distance := 68.0
@export var zoom_step := 4.0
@export var pan_speed := 0.035
var distance := 42.0
var _dragging := false
var _camera: Camera3D

func _ready() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = distance
	_camera.position = Vector3(0, 36, 40)
	_camera.look_at(Vector3.ZERO, Vector3.UP)
	add_child(_camera)
	# The parent rig position is assigned by the controller before it enters the tree.
	# Zoom only changes orthographic size, so the viewing direction remains stable.

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance - zoom_step)
			_camera.size = distance
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance + zoom_step)
			_camera.size = distance
	elif event is InputEventMouseMotion and _dragging:
		var scale_factor := distance / 900.0
		position.x -= event.relative.x * pan_speed * scale_factor
		position.z -= event.relative.y * pan_speed * scale_factor
		position.x = clampf(position.x, -22.0, 22.0)
		position.z = clampf(position.z, -22.0, 22.0)
