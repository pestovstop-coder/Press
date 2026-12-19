extends Control
## Одна плоскость приказа XZ на высоте корабля и экранные проекции.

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

var ship: Fleet.Ship
var hull: AABB
var body: Node3D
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


func select(item: Fleet.Ship, box: AABB, caption: String, height: float, view: Node3D) -> void:
	ship = item
	body = view
	hull = box
	callsign = caption if not caption.is_empty() else str(item.id)
	spacing = height


func clear_selection() -> void:
	ship = null
	current_grid.hide()
	queue_redraw()


func _process(_delta: float) -> void:
	if ship == null:
		return
	var cell := 20.0 * pow(2.0, floor(log(camera.distance / 100.0) / log(2.0)))
	current_grid.position = Vector3(camera.focus.x, ship.position_m.y, camera.focus.z)
	current_grid.scale = Vector3.ONE * camera.distance * 2.4
	current_grid.material_override.set_shader_parameter("step_m", cell)
	current_grid.show()
	queue_redraw()


func _label(at: Vector2, text: String, color: Color, pixels: int = 14) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _level(n: int) -> String:
	return "+1" if n > 0 else str(n)


func _readout() -> void:
	var status := "СТОЯНКА"
	if ship.braking:
		status = "ТОРМОЖЕНИЕ"
	elif absf(ship.yaw_rate) > 0.01:
		status = "РАЗВОРОТ"
	elif ship.has_course and ship.velocity.is_zero_approx():
		status = "ПРИКАЗ"
	elif ship.has_course:
		status = "РАЗГОН" if ship.local_acceleration.z < -0.1 else "МАРШ"
	elif absf(ship.velocity.y) > 0.001:
		status = "НАБОР ВЫСОТЫ" if ship.velocity.y > 0 else "СНИЖЕНИЕ"
	var p := Vector2(26, size.y - 94)
	draw_rect(Rect2(p, Vector2(352, 68)), INK)
	draw_rect(Rect2(p, Vector2(2, 68)), ICE)
	_label(p + Vector2(16, 25), callsign, WHITE, 16)
	_label(p + Vector2(155, 24), status, ICE, 13)
	_label(p + Vector2(16, 53), "%.1f м/с" % ship.velocity.length(), FLOW, 16)
	var height := "Ур. %s    %.0f м" % [_level(ship.level), roundf(ship.position_m.y)]
	var changing := absf(ship.position_m.y - ship.target_level * spacing) > 0.01 or ship.level != ship.target_level
	if changing:
		height = "%.0f м   →   %.0f м   (%s)" % [
			roundf(ship.position_m.y), ship.target_level * spacing, _level(ship.target_level)]
	_label(p + Vector2(155, 52), height, AMBER if changing else WHITE, 14)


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
			draw_polyline(shape, ICE, 1.15, true)
	return rect


# Начинаем линию за рамкой корпуса. Внутри рамки остаётся только модель.
func _outside(rect: Rect2, origin: Vector2, dir: Vector2) -> Vector2:
	var edge := rect.get_center() + rect.size * dir.sign() * 0.5
	var tx := (edge.x - origin.x) / dir.x if absf(dir.x) > 0.0001 else INF
	var ty := (edge.y - origin.y) / dir.y if absf(dir.y) > 0.0001 else INF
	return origin + dir * (minf(tx, ty) + 5.0)


func _route(rect: Rect2) -> void:
	var point := ship.position_m
	var origin := camera.unproject_position(point)
	if ship.has_course:
		point.x = ship.destination_xz.x
		point.z = ship.destination_xz.y
	# Ограничиваем проекцию приказа в сторону камеры у ближней плоскости.
	var depth := -camera.global_basis.z.dot(point - camera.global_position)
	var clipped := depth <= camera.near
	if clipped:
		var start_depth := -camera.global_basis.z.dot(ship.position_m - camera.global_position)
		if start_depth <= camera.near:
			return
		point = ship.position_m.lerp(point, (start_depth - camera.near) / (start_depth - depth))
	var foot := camera.unproject_position(point)
	if ship.has_course and not rect.grow(12).has_point(foot):
		var dir := origin.direction_to(foot)
		var a := _outside(rect, origin, dir)
		var b := origin + (foot - origin).limit_length(size.length() * 2.0) - dir * 9.0
		draw_line(a, b, INK, 3.0, true)
		draw_line(a, b, AMBER, 1.45, true)
		if clipped or not Rect2(Vector2.ZERO, size).has_point(foot):
			return
		draw_arc(foot, 7, 0, TAU, 24, AMBER, 1.5, true)
		draw_circle(foot, 1.8, AMBER)
	# Вертикаль только при различимой проекции. При сильном приближении
	# или взгляде сверху высота остаётся в сводке, без длинного пунктира.
	point.y = ship.target_level * spacing
	if clipped or absf(point.y - ship.position_m.y) < 0.01 or camera.is_position_behind(point):
		return
	var top := camera.unproject_position(point)
	if not Rect2(Vector2.ZERO, size).grow(-12).has_point(top) or rect.grow(12).has_point(top):
		return
	var dir := foot.direction_to(top)
	var base := foot + dir * 11.0
	if rect.grow(12).has_point(foot):
		dir = origin.direction_to(top)
		base = _outside(rect, origin, dir)
	elif Rect2(base, top - base).abs().grow(1.0).intersects(rect):
		return
	if (top - base).dot(dir) < 24.0:
		return
	draw_dashed_line(base, top - dir * 9.0, ICE, 1.1, 5.0)
	var diamond := PackedVector2Array()
	for i in 5:
		diamond.append(top + Vector2.UP.rotated(i * PI / 2.0) * 7.0)
	draw_polyline(diamond, ICE, 1.5, true)


func _draw() -> void:
	if ship == null:
		return
	if not camera.is_position_behind(ship.position_m):
		var rect := _brackets()
		_route(rect)
	_readout()
