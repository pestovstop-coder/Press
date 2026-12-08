class_name StationOrbitCamera
extends Node3D

@export var focus_node: Node3D
@export var start_distance := 610.0
@export var min_distance := 24.0
@export var max_distance := 1050.0
@export var min_elevation_degrees := -78.0
@export var max_elevation_degrees := 84.0
@export var orbit_sensitivity := 0.004
@export var zoom_factor := 0.12
@export var pan_sensitivity := 0.0018
@export var max_pan_offset := 110.0

var distance := 610.0
var _yaw := deg_to_rad(32.0)
var _elevation := deg_to_rad(32.0)
var _orbit_drag := false
var _pan_drag := false
var _camera: Camera3D
var _focus_origin := Vector3.ZERO
var _station_body: StaticBody3D


func _ready() -> void:
	if focus_node:
		_focus_origin = focus_node.global_position
		global_position = _focus_origin
	distance = start_distance
	_camera = Camera3D.new()
	_camera.name = "OrbitCamera"
	_camera.fov = 38.0
	_camera.near = 0.1
	_camera.far = 2700.0
	add_child(_camera)
	var initial_horizontal := cos(_elevation) * distance
	var initial_offset := Vector3(
		sin(_yaw) * initial_horizontal, sin(_elevation) * distance, cos(_yaw) * initial_horizontal
	)
	_camera.global_position = global_position + initial_offset
	_build_station_collision()
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_HOME:
		reset_view()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_orbit_drag = event.pressed
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_pan_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance * (1.0 - zoom_factor))
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance * (1.0 + zoom_factor))
			_update_camera()
	elif event is InputEventMouseMotion:
		if _orbit_drag:
			_yaw = wrapf(_yaw - event.relative.x * orbit_sensitivity, -PI, PI)
			_elevation = clampf(
				_elevation + event.relative.y * orbit_sensitivity,
				deg_to_rad(min_elevation_degrees),
				deg_to_rad(max_elevation_degrees)
			)
			_update_camera()
		elif _pan_drag:
			_pan(event.relative)


func reset_view() -> void:
	distance = start_distance
	_yaw = deg_to_rad(32.0)
	_elevation = deg_to_rad(32.0)
	global_position = _focus_origin
	_update_camera()


func _pan(delta: Vector2) -> void:
	var right := _camera.global_transform.basis.x
	var up := _camera.global_transform.basis.y
	var scale := distance * pan_sensitivity
	var candidate := global_position - right * delta.x * scale + up * delta.y * scale
	var offset := candidate - _focus_origin
	if offset.length() > max_pan_offset:
		candidate = _focus_origin + offset.normalized() * max_pan_offset
	global_position = candidate
	_update_camera()


func _update_camera() -> void:
	if not is_instance_valid(_camera):
		return
	var horizontal := cos(_elevation) * distance
	var offset := Vector3(
		sin(_yaw) * horizontal, sin(_elevation) * distance, cos(_yaw) * horizontal
	)
	var desired := global_position + offset
	var allowed_distance := distance
	if is_instance_valid(_station_body):
		var query := PhysicsRayQueryParameters3D.create(_camera.global_position, desired)
		query.collide_with_areas = false
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			allowed_distance = maxf(min_distance, global_position.distance_to(hit.position) - 7.0)
			desired = global_position + offset.normalized() * allowed_distance
	_camera.global_position = desired
	_camera.look_at(global_position, Vector3.UP)


func _build_station_collision() -> void:
	if not focus_node:
		return
	var faces := PackedVector3Array()
	_collect_collision_faces(focus_node, focus_node.global_transform, faces)
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	_station_body = StaticBody3D.new()
	_station_body.name = "RuntimeViewCollision"
	_station_body.collision_layer = 1
	_station_body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	_station_body.add_child(collision)
	get_tree().current_scene.add_child(_station_body)
	_station_body.global_transform = focus_node.global_transform


func _collect_collision_faces(
	node: Node, station_transform: Transform3D, faces: PackedVector3Array
) -> void:
	if node is MeshInstance3D and node.mesh:
		var to_station: Transform3D = station_transform.affine_inverse() * node.global_transform
		for surface_index in node.mesh.get_surface_count():
			var arrays: Array = node.mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index_data: Variant = arrays[Mesh.ARRAY_INDEX]
			var indices := PackedInt32Array()
			if index_data is PackedInt32Array:
				indices = index_data
			if indices.is_empty():
				for index in range(0, vertices.size() - 2, 3):
					faces.append(to_station * vertices[index])
					faces.append(to_station * vertices[index + 1])
					faces.append(to_station * vertices[index + 2])
			else:
				for index in range(0, indices.size() - 2, 3):
					faces.append(to_station * vertices[indices[index]])
					faces.append(to_station * vertices[indices[index + 1]])
					faces.append(to_station * vertices[indices[index + 2]])
	for child in node.get_children():
		_collect_collision_faces(child, station_transform, faces)
