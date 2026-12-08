extends RefCounted
class_name GridState

var grid_size: Vector2i
var cell_size: float
var occupied: Dictionary = {}
var placements: Dictionary = {}
var _next_id := 1

func _init(size: Vector2i = Vector2i(12, 8), cell_world_size: float = 2.0) -> void:
	grid_size = size
	cell_size = cell_world_size

func contains_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < grid_size.x and cell.y < grid_size.y

func world_to_cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / cell_size), floori(point.z / cell_size))

func cell_center(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * cell_size, 0.0, (cell.y + 0.5) * cell_size)

func world_center() -> Vector3:
	return Vector3(grid_size.x * cell_size * 0.5, 0.0, grid_size.y * cell_size * 0.5)

func can_place(origin: Vector2i, footprint: Vector2i) -> bool:
	if footprint.x <= 0 or footprint.y <= 0 or origin.x < 0 or origin.y < 0:
		return false
	if origin.x + footprint.x > grid_size.x or origin.y + footprint.y > grid_size.y:
		return false
	for y in range(origin.y, origin.y + footprint.y):
		for x in range(origin.x, origin.x + footprint.x):
			if occupied.has(Vector2i(x, y)):
				return false
	return true

func place(origin: Vector2i, footprint: Vector2i, module_key: String) -> int:
	if not can_place(origin, footprint):
		return -1
	var placement_id := _next_id
	_next_id += 1
	var record := {"id": placement_id, "origin": origin, "size": footprint, "module_key": module_key}
	placements[placement_id] = record
	for y in range(origin.y, origin.y + footprint.y):
		for x in range(origin.x, origin.x + footprint.x):
			occupied[Vector2i(x, y)] = placement_id
	return placement_id

func remove_at(cell: Vector2i) -> Dictionary:
	if not occupied.has(cell):
		return {}
	var placement_id: int = occupied[cell]
	if not placements.has(placement_id):
		occupied.erase(cell)
		return {}
	var record: Dictionary = placements[placement_id]
	for y in range(record.origin.y, record.origin.y + record.size.y):
		for x in range(record.origin.x, record.origin.x + record.size.x):
			occupied.erase(Vector2i(x, y))
	placements.erase(placement_id)
	return record
