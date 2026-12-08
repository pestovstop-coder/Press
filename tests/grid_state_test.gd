extends SceneTree

const GRID_SCRIPT = preload("res://scripts/core/grid_state.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var grid: GridState = GRID_SCRIPT.new(Vector2i(12, 8), 2.0)
	_check(grid.grid_size == Vector2i(12, 8), "construct grid dimensions")
	_check(is_equal_approx(grid.cell_size, 2.0), "construct cell size")

	var small_id := grid.place(Vector2i(0, 0), Vector2i(2, 2), "small")
	_check(small_id > 0, "place 2x2 module")
	_check(grid.occupied.size() == 4, "2x2 occupies four cells")
	var large_id := grid.place(Vector2i(3, 0), Vector2i(3, 2), "large")
	_check(large_id > 0, "place 3x2 module")
	_check(grid.occupied.size() == 10, "3x2 occupies six more cells")

	var edge_grid: GridState = GRID_SCRIPT.new(Vector2i(12, 8), 2.0)
	_check(edge_grid.place(Vector2i(0, 0), Vector2i(2, 2), "nw") > 0, "place at west/north boundary")
	_check(edge_grid.place(Vector2i(9, 0), Vector2i(3, 2), "ne") > 0, "place 3x2 at east/north boundary")
	_check(edge_grid.place(Vector2i(0, 6), Vector2i(2, 2), "sw") > 0, "place at west/south boundary")
	_check(edge_grid.place(Vector2i(9, 6), Vector2i(3, 2), "se") > 0, "place 3x2 at east/south boundary")
	_check(grid.can_place(Vector2i(10, 6), Vector2i(2, 2)), "2x2 fits east/south boundary")
	_check(grid.can_place(Vector2i(0, 0), Vector2i(2, 2)) == false, "reject overlap")
	_check(not grid.can_place(Vector2i(11, 0), Vector2i(2, 2)), "reject east overflow")
	_check(not grid.can_place(Vector2i(0, 7), Vector2i(2, 2)), "reject south overflow")
	_check(not grid.can_place(Vector2i(-1, 0), Vector2i(2, 2)), "reject negative origin")

	var removed := grid.remove_at(Vector2i(1, 1))
	_check(not removed.is_empty() and removed.id == small_id, "remove via interior cell")
	_check(grid.placements.size() == 1, "placement record removed")
	_check(grid.occupied.size() == 6, "all four occupied cells freed")
	_check(not grid.occupied.has(Vector2i(0, 0)) and not grid.occupied.has(Vector2i(1, 0)) and not grid.occupied.has(Vector2i(0, 1)) and not grid.occupied.has(Vector2i(1, 1)), "every footprint cell freed")
	_check(grid.place(Vector2i(0, 0), Vector2i(2, 2), "again") > 0, "re-place after removal")
	_check(grid.place(Vector2i(5, 5), Vector2i(0, 2), "invalid") == -1, "reject zero footprint")
	_check(grid.place(Vector2i(5, 5), Vector2i(-1, 2), "invalid") == -1, "reject negative footprint")
	_check(grid.placements.size() == 2 and grid.occupied.size() == 10, "invalid placements leave state unchanged")

	if failures == 0:
		print("GridState tests passed (all assertions).")
		quit(0)
	else:
		push_error("GridState tests failed: %d assertion(s)" % failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)
