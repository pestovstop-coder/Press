extends Node3D

const FleetState = preload("res://core/fleet_state.gd")
const ShipRig = preload("res://tactical/ship_rig.gd")
const CameraRig = preload("res://tactical/camera.gd")

@export var rig: ShipRig
@onready var camera: CameraRig = $Camera

var fleet: FleetState
var selected: FleetState.Ship
var _boxes: Dictionary[StringName, AABB] = {}
var _views: Dictionary[StringName, Node3D] = {}


func show_fleet(state: FleetState) -> void:
	fleet = state
	camera.course_click.connect(_course)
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
		camera.clearance_m = maxf(camera.clearance_m, bounds.end.y + 3.0)
		camera.min_distance = maxf(camera.min_distance, camera.clearance_m * 1.2)
		camera.initial_distance = maxf(camera.initial_distance, bounds.size.length() * 1.22)
		camera.max_distance = maxf(camera.max_distance, camera.initial_distance)
	if not fleet.ships.is_empty():
		camera.set_anchor(fleet.ships[0].position_m)
	sync_poses()


func sync_poses() -> void:
	for ship in fleet.ships:
		_views[ship.id].transform = Transform3D(Basis(ship.orientation), ship.position_m)
	if selected != null:
		camera.track(selected.position_m)
	elif not fleet.ships.is_empty():
		camera.track(fleet.ships[0].position_m)


func _select(pixel: Vector2) -> void:
	var eye := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var nearest := INF
	selected = null
	for ship in fleet.ships:
		var inverse := _views[ship.id].global_transform.affine_inverse()
		var start := inverse * eye
		var hit: Variant = _boxes[ship.id].intersects_ray(start, inverse.basis * ray)
		if hit != null and start.distance_to(hit) < nearest:
			selected = ship
			nearest = start.distance_to(hit)
	if selected == null:
		$Plot.clear_selection()
	else:
		camera.track(selected.position_m)
		$Plot.select(selected, _boxes[selected.id], rig.callsign, fleet.level_spacing_m)


func _course(pixel: Vector2) -> void:
	if selected == null:
		return
	# На снижении при близком зуме исходная сетка может быть над камерой.
	var height := selected.level * fleet.level_spacing_m
	if camera.global_position.y - height <= camera.near:
		height = minf(selected.target_level * fleet.level_spacing_m, selected.position_m.y)
	var plane := Plane(Vector3.UP, height)
	var ray := camera.project_ray_normal(pixel)
	if ray.y >= -0.001:
		return
	var point: Variant = plane.intersects_ray(camera.project_ray_origin(pixel), ray)
	if point != null:
		selected.order_move(point)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(event.position)
	elif selected != null and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q:
				selected.order_level(-1)
			KEY_E:
				selected.order_level(1)
			KEY_B:
				selected.order_stop()
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()
