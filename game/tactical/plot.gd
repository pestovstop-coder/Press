extends Control
## Единственная опорная сетка Y = 0. Маршрут задаётся на высоте корабля.

const Fleet = preload("res://core/fleet_state.gd")
const CameraRig = preload("res://tactical/camera.gd")
const GRID = preload("res://tactical/grid.gdshader")
const ICE := Color("a6d9ee")
const AMBER := Color("f5bd74")
const MINT := Color("93e1d4")
const INK := Color("07101bda")


@onready var camera: CameraRig = $"../Camera"
@onready var current_grid := _grid(ICE)

var ship: Fleet.Ship
var hull: AABB
var body: Node3D
var fleet: Fleet
var hovered: Fleet.Ship
var preview_xz := Vector2.ZERO
var preview_forward := Vector2.ZERO


func _grid(color: Color) -> MeshInstance3D:
	var grid := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	grid.mesh = plane
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = GRID
	material.set_shader_parameter("tint", color)
	grid.material_override = material
	grid.visible = false
	add_child(grid)
	return grid


func select(item: Fleet.Ship, box: AABB, view: Node3D) -> void:
	ship = item
	body = view
	hull = box


func clear_selection() -> void:
	ship = null
	body = null
	queue_redraw()


func _process(_delta: float) -> void:
	if fleet == null:
		return
	var show_plane := ship != null
	for item in fleet.ships:
		if absf(item.position_m.y) > 0.01:
			show_plane = true
			break
	current_grid.visible = show_plane
	if show_plane:
		var cell := 20.0 * pow(2.0, floor(log(camera.distance / 100.0) / log(2.0)))
		current_grid.position = Vector3(camera.focus.x, 0, camera.focus.z)
		current_grid.scale = Vector3.ONE * camera.distance * 2.4
		current_grid.material_override.set_shader_parameter("step_m", cell)
	queue_redraw()


# Ограничение у ближней плоскости до проекции, в том числе когда
# камера опускается ниже нулевого уровня вслед за кораблём.
func _endpoint(start: Vector3, end: Vector3) -> Vector2:
	var eye := camera.global_position
	var forward := -camera.global_basis.z
	var depth := forward.dot(end - eye)
	if depth < camera.near:
		var initial := forward.dot(start - eye)
		if initial <= camera.near:
			return camera.unproject_position(start)
		end = start.lerp(end, (initial - camera.near) / (initial - depth))
	var origin := camera.unproject_position(start)
	var delta := camera.unproject_position(end) - origin
	return origin + delta.limit_length(size.length() * 2.0)


func _projection(item: Fleet.Ship) -> void:
	var pos := item.position_m
	if camera.is_position_behind(pos):
		return
	var active := item == ship
	var over := item == hovered
	var color := MINT if active else ICE
	color.a = 1.0 if active else (0.86 if over else 0.46)
	var center := camera.unproject_position(pos)
	if over and not active:
		draw_arc(center, 15, 0, TAU, 28, color, 1.2, true)
	if absf(pos.y) < 0.01:
		return
	var zero := Vector3(pos.x, 0, pos.z)
	var foot := _endpoint(pos, zero)
	var weight := 1.5 if active else 1.0
	if center.distance_to(foot) > 1.0:
		draw_line(center, foot, Color(INK, color.a * 0.75), weight + 1.8, true)
		draw_line(center, foot, color, weight, true)
	if camera.is_position_behind(zero) or not Rect2(Vector2.ZERO, size).has_point(foot):
		return
	# Круг на плоскости XZ читается в перспективе как эллипс.
	var radius := 11.0 if active else (9.0 if over else 6.0)
	var ring := PackedVector2Array()
	var meters := radius * 2.0 * tan(deg_to_rad(camera.fov * 0.5)) * camera.global_position.distance_to(zero) / size.y
	for i in 33:
		var angle := TAU * i / 32.0
		var point := zero + Vector3(cos(angle), 0, sin(angle)) * meters
		if camera.is_position_behind(point):
			return
		ring.append(camera.unproject_position(point))
	draw_polyline(ring, INK, weight + 1.8, true)
	draw_polyline(ring, color, weight, true)
	draw_circle(foot, 2.1, color)


func _altitude(rect: Rect2) -> void:
	var text := "УР. %s" % ("+1" if ship.level > 0 else str(ship.level))
	var target := ship.target_level * fleet.level_spacing_m
	var changing := ship.level != ship.target_level or absf(target - ship.position_m.y) > 0.01
	if changing:
		text += "   →   %.0f м" % target
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14
	var at := rect.position - Vector2(0, 27)
	if at.y < 3 or at.x < 0 or at.x + width > size.x:
		return
	draw_rect(Rect2(at, Vector2(width, 22)), INK)
	draw_string(font, at + Vector2(7, 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER if changing else MINT)


func _brackets() -> Rect2:
	var rect := Rect2(camera.unproject_position(ship.position_m), Vector2.ZERO)
	for i in 8:
		var corner := body.global_transform * hull.get_endpoint(i)
		if not camera.is_position_behind(corner):
			rect = rect.expand(camera.unproject_position(corner))
	rect = rect.grow(8)
	var arm := clampf(rect.size.x * 0.09, 6.0, 15.0)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var p := rect.get_center() + rect.size * Vector2(x, y) * 0.5
			var shape := PackedVector2Array([p - Vector2(x * arm, 0), p, p - Vector2(0, y * arm)])
			draw_polyline(shape, INK, 3.0, true)
			draw_polyline(shape, MINT, 1.15, true)
	return rect


# Начинаем линию за рамкой корпуса. Внутри рамки остаётся только модель.
func _outside(rect: Rect2, origin: Vector2, dir: Vector2) -> Vector2:
	var edge := rect.get_center() + rect.size * dir.sign() * 0.5
	var tx := (edge.x - origin.x) / dir.x if absf(dir.x) > 0.0001 else INF
	var ty := (edge.y - origin.y) / dir.y if absf(dir.y) > 0.0001 else INF
	return origin + dir * (minf(tx, ty) + 5.0)


# Проецируем направление в точке назначения, длину задаём в единицах HUD.
func _arrow(point: Vector3, goal: Vector2, facing: Vector2, color: Color) -> void:
	var ahead := point + Vector3(facing.x, 0, facing.y)
	var axis := goal.direction_to(camera.unproject_position(ahead))
	var side := axis.orthogonal()
	var tip := goal + axis * 55.0
	var base := tip - axis * 12.0
	var head := PackedVector2Array([base + side * 6.0, tip, base - side * 6.0])
	draw_line(goal + axis * 9.0, tip, INK, 5.0, true)
	draw_polyline(head, INK, 5.0, true)
	draw_line(goal + axis * 9.0, tip, color, 2.0, true)
	draw_polyline(head, color, 2.5, true)


func _route(rect: Rect2) -> void:
	var preview := preview_forward != Vector2.ZERO
	if not preview and not ship.has_course:
		return
	var dest := preview_xz if preview else ship.destination_xz
	var facing := preview_forward if preview else ship.final_forward_xz
	var point := Vector3(dest.x, ship.position_m.y, dest.y)
	var origin := camera.unproject_position(ship.position_m)
	var goal := _endpoint(ship.position_m, point)
	var outside := not rect.grow(12).has_point(goal)
	if outside:
		var dir := origin.direction_to(goal)
		var a := _outside(rect, origin, dir)
		var b := goal - dir * 9.0
		draw_line(a, b, INK, 3.0, true)
		draw_line(a, b, AMBER, 1.45, true)
	if camera.is_position_behind(point) or not Rect2(Vector2.ZERO, size).has_point(goal):
		return
	if outside or facing != Vector2.ZERO:
		var color := MINT if preview else AMBER
		draw_arc(goal, 7, 0, TAU, 24, color, 1.5, true)
		draw_circle(goal, 1.8, color)
		if facing != Vector2.ZERO:
			_arrow(point, goal, facing, color)


func _draw() -> void:
	if fleet == null:
		return
	for item in fleet.ships:
		if item != ship:
			_projection(item)
	if ship != null and not camera.is_position_behind(ship.position_m):
		_projection(ship)
		var rect := _brackets()
		_route(rect)
		_altitude(rect)
