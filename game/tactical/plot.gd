extends Control
## Две глубинные сетки и тонкие экранные обозначения по проекциям мировых точек.

const Fleet = preload("res://core/fleet_state.gd")
const CameraRig = preload("res://tactical/camera.gd")
const GRID = preload("res://tactical/grid.gdshader")
const ICE := Color("a6d9ee")
const AMBER := Color("f5bd74")
const FLOW := Color("72dfcc")
const INK := Color("07101bda")
const WHITE := Color("e4edf4")

@onready var camera: CameraRig = $"../Camera"
@onready var current_grid := _grid(ICE)
@onready var target_grid := _grid(AMBER)

var ship: Fleet.Ship
var hull: AABB
var spacing: float
var callsign: String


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


func select(item: Fleet.Ship, box: AABB, caption: String, height: float) -> void:
	ship = item
	hull = box
	callsign = caption if not caption.is_empty() else str(item.id)
	spacing = height


func clear_selection() -> void:
	ship = null
	current_grid.hide()
	target_grid.hide()
	queue_redraw()


func _place_grid(grid: MeshInstance3D, level: int) -> void:
	var cell := 10.0 * pow(2.0, floor(log(camera.distance / 70.0) / log(2.0)))
	grid.position = Vector3(camera.focus.x, level * spacing, camera.focus.z)
	grid.scale = Vector3.ONE * camera.distance * 2.8
	grid.material_override.set_shader_parameter("step_m", cell)
	grid.show()


func _process(_delta: float) -> void:
	if ship == null:
		return
	_place_grid(current_grid, ship.level)
	target_grid.visible = ship.target_level != ship.level
	if target_grid.visible:
		_place_grid(target_grid, ship.target_level)
	queue_redraw()


func _label(at: Vector2, text: String, color: Color, pixels: int = 14) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _level(n: int) -> String:
	return "+1" if n > 0 else str(n)


func _readout() -> void:
	var status := "СТОЯНКА"
	if ship.braking:
		status = "ТОРМОЖЕНИЕ"
	elif ship.has_course:
		status = "РАЗГОН" if ship.local_acceleration.length() > 0.1 else "МАРШ"
	elif absf(ship.velocity.y) > 0.001:
		status = "НАБОР ВЫСОТЫ" if ship.velocity.y > 0 else "СНИЖЕНИЕ"
	var p := Vector2(26, size.y - 102)
	draw_rect(Rect2(p, Vector2(344, 78)), INK)
	draw_rect(Rect2(p, Vector2(3, 78)), ICE)
	_label(p + Vector2(17, 24), callsign, WHITE, 16)
	_label(p + Vector2(154, 23), status, ICE, 13)
	draw_line(p + Vector2(17, 36), p + Vector2(326, 36), Color("63809580"), 1)
	_label(p + Vector2(17, 61), "%.1f м/с" % ship.velocity.length(), FLOW, 17)
	_label(p + Vector2(154, 60), "УРОВЕНЬ", Color("9bafc4"), 12)
	_label(p + Vector2(235, 61), _level(ship.level) + "   →   " + _level(ship.target_level),
		AMBER if ship.level != ship.target_level else WHITE, 16)


func _brackets() -> void:
	var center := camera.unproject_position(ship.position_m)
	var rect := Rect2(center, Vector2.ZERO)
	for i in 8:
		var corner := ship.position_m + ship.orientation * hull.get_endpoint(i)
		if not camera.is_position_behind(corner):
			rect = rect.expand(camera.unproject_position(corner))
	rect = rect.grow(10)
	var arm := clampf(rect.size.x * 0.12, 7.0, 20.0)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var p := rect.get_center() + rect.size * Vector2(x, y) * 0.5
			var shape := PackedVector2Array([p - Vector2(x * arm, 0), p, p - Vector2(0, y * arm)])
			draw_polyline(shape, INK, 3.5, true)
			draw_polyline(shape, ICE, 1.6, true)


func _stroke(a: Vector2, b: Vector2, color: Color) -> void:
	draw_line(a, b, INK, 4.0, true)
	draw_line(a, b, color, 1.8, true)


# Отсекаем отрезок у камеры до проекции. Особенно важно для вертикального
# пунктира, иначе возле плоскости глаза число штрихов не ограничено.
func _project_from(start: Vector3, end: Vector3) -> Vector2:
	var eye := camera.global_position
	var forward := -camera.global_basis.z
	var depth := forward.dot(end - eye)
	if depth < camera.near:
		var z := forward.dot(start - eye)
		if z <= camera.near:
			return camera.unproject_position(start)
		end = start.lerp(end, (z - camera.near) / (z - depth))
	var origin := camera.unproject_position(start)
	var delta := camera.unproject_position(end) - origin
	return origin + delta.limit_length(size.length() * 2.0)


func _route() -> void:
	var start := ship.position_m
	var end := start
	if ship.has_course:
		end.x = ship.destination_xz.x
		end.z = ship.destination_xz.y
	end.y = ship.target_level * spacing
	var pixel := _project_from(start, end)
	var foot_point := Vector3(end.x, ship.level * spacing, end.z)
	var visible_end := not camera.is_position_behind(end) and Rect2(Vector2.ZERO, size).has_point(pixel)
	if ship.level != ship.target_level:
		var foot := _project_from(start, foot_point)
		if visible_end:
			draw_dashed_line(pixel, _project_from(end, foot_point), AMBER, 1.6, 6.0)
		elif not camera.is_position_behind(foot_point):
			draw_dashed_line(foot, _project_from(foot_point, end), AMBER, 1.6, 6.0)
		if not camera.is_position_behind(foot_point):
			draw_arc(foot, 5, 0, TAU, 20, ICE, 1.5, true)
	var origin := camera.unproject_position(start)
	var dir := origin.direction_to(pixel)
	if origin.distance_to(pixel) > 14.0 and ship.has_course:
		_stroke(origin, pixel - dir * 11.0, AMBER)
	if not visible_end or (not ship.has_course and ship.level == ship.target_level):
		return
	var diamond := PackedVector2Array()
	for i in 5:
		diamond.append(pixel + Vector2.UP.rotated(i * PI / 2.0) * 10.0)
	draw_polyline(diamond, INK, 5.0, true)
	draw_polyline(diamond, AMBER, 2.1, true)
	draw_circle(pixel, 2.3, AMBER)
	var distance := "%.0f м" % start.distance_to(end)
	var tag := pixel + Vector2(-37, -41 if pixel.y > 44 else 16)
	tag.x = clampf(tag.x, 3.0, size.x - 77.0)
	draw_rect(Rect2(tag, Vector2(74, 24)), INK)
	_label(tag + Vector2(8, 17), distance, AMBER)


func _velocity() -> void:
	if ship.velocity.length() < 0.05:
		return
	var a := camera.unproject_position(ship.position_m)
	var tip := ship.position_m + ship.velocity * 1.5
	var b := _project_from(ship.position_m, tip)
	var dir := a.direction_to(b)
	if dir.is_zero_approx():
		return
	# Смещение на экране сохраняет обе линии при совпадении направлений.
	var offset := dir.orthogonal() * 5.0
	a += offset
	b = a + dir * clampf(a.distance_to(b + offset), 17.0, 235.0)
	_stroke(a, b, FLOW)
	for angle in [-0.5, 0.5]:
		_stroke(b, b - dir.rotated(angle) * 10.0, FLOW)


func _draw() -> void:
	if ship == null:
		return
	if not camera.is_position_behind(ship.position_m):
		_brackets()
		_route()
		_velocity()
	_readout()
