extends Node3D
class_name StationView

@export var platform_margin := 1.0
var grid_state: GridState
var cell_size: float:
	get: return grid_state.cell_size
var grid_size: Vector2i:
	get: return grid_state.grid_size
var modules_root: Node3D
var preview: MeshInstance3D
var preview_material: StandardMaterial3D

func configure(state: GridState) -> void:
	grid_state = state

func _ready() -> void:
	assert(grid_state != null, "StationView requires GridState before entering the scene tree")
	_build_platform()
	_build_grid()
	_build_dock()
	modules_root = Node3D.new()
	modules_root.name = "PlacedModules"
	add_child(modules_root)
	preview = MeshInstance3D.new()
	preview.name = "PlacementPreview"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(cell_size, 0.12, cell_size)
	preview.mesh = mesh
	preview_material = StandardMaterial3D.new()
	preview_material.albedo_color = Color(0.25, 0.85, 0.55, 0.42)
	preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview.material_override = preview_material
	preview.visible = false
	add_child(preview)

func world_center() -> Vector3:
	return grid_state.world_center()

func cell_to_world(cell: Vector2i) -> Vector3:
	return grid_state.cell_center(cell)

func world_to_cell(point: Vector3) -> Vector2i:
	return grid_state.world_to_cell(point)

func show_preview(cell: Vector2i, footprint: Vector2i, valid: bool) -> void:
	if not is_instance_valid(preview):
		return
	preview.visible = true
	var mesh := preview.mesh as BoxMesh
	mesh.size = Vector3(cell_size * footprint.x, 0.12, cell_size * footprint.y)
	preview.position = Vector3((cell.x + footprint.x * 0.5) * cell_size, 0.22, (cell.y + footprint.y * 0.5) * cell_size)
	preview.scale = Vector3.ONE
	preview_material.albedo_color = Color(0.2, 0.85, 0.48, 0.45) if valid else Color(0.95, 0.2, 0.2, 0.45)

func hide_preview() -> void:
	if is_instance_valid(preview): preview.visible = false

func add_module(record: Dictionary, definition: Dictionary) -> void:
	var node := MeshInstance3D.new()
	node.name = "Module_%d" % record.id
	var mesh := BoxMesh.new()
	mesh.size = Vector3(record.size.x * cell_size * 0.88, 0.9, record.size.y * cell_size * 0.88)
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = definition.color
	material.roughness = 0.82
	node.material_override = material
	node.position = Vector3((record.origin.x + record.size.x * 0.5) * cell_size, 0.62, (record.origin.y + record.size.y * 0.5) * cell_size)
	modules_root.add_child(node)

func remove_module(placement_id: int) -> void:
	var node := modules_root.get_node_or_null("Module_%d" % placement_id)
	if node: node.queue_free()

func _build_platform() -> void:
	var base := MeshInstance3D.new()
	base.name = "StationPlatform"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(grid_size.x * cell_size + platform_margin * 2, 0.5, grid_size.y * cell_size + platform_margin * 2)
	base.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.19, 0.23, 0.27)
	mat.roughness = 0.9
	base.material_override = mat
	base.position = Vector3(grid_size.x * cell_size * 0.5, -0.3, grid_size.y * cell_size * 0.5)
	add_child(base)
	_add_box("BoundaryNorth", Vector3(grid_size.x * cell_size + 0.2, 0.25, 0.18), Vector3(grid_size.x * cell_size * 0.5, 0.08, -0.12), Color(0.25, 0.75, 0.83))
	_add_box("BoundarySouth", Vector3(grid_size.x * cell_size + 0.2, 0.25, 0.18), Vector3(grid_size.x * cell_size * 0.5, 0.08, grid_size.y * cell_size + 0.12), Color(0.25, 0.75, 0.83))
	_add_box("BoundaryWest", Vector3(0.18, 0.25, grid_size.y * cell_size), Vector3(-0.12, 0.08, grid_size.y * cell_size * 0.5), Color(0.25, 0.75, 0.83))
	_add_box("BoundaryEast", Vector3(0.18, 0.25, grid_size.y * cell_size), Vector3(grid_size.x * cell_size + 0.12, 0.08, grid_size.y * cell_size * 0.5), Color(0.25, 0.75, 0.83))

func _build_grid() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.49, 0.55, 0.7)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for x in range(grid_size.x + 1):
		_add_line(Vector3(x * cell_size, 0.0, 0), Vector3(x * cell_size, 0.0, grid_size.y * cell_size), mat)
	for z in range(grid_size.y + 1):
		_add_line(Vector3(0, 0.0, z * cell_size), Vector3(grid_size.x * cell_size, 0.0, z * cell_size), mat)

func _add_line(from: Vector3, to: Vector3, material: Material) -> void:
	var line := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	mesh.surface_add_vertex(from)
	mesh.surface_add_vertex(to)
	mesh.surface_end()
	line.mesh = mesh
	add_child(line)

func _build_dock() -> void:
	var dock := _add_box("Dock", Vector3(5.0, 0.5, 2.2), Vector3(grid_size.x * cell_size * 0.5, 0.2, grid_size.y * cell_size + 1.8), Color(0.72, 0.57, 0.26))
	var mark := _add_box("DockMarking", Vector3(0.14, 0.08, 1.8), Vector3(grid_size.x * cell_size * 0.5, 0.5, grid_size.y * cell_size + 1.8), Color(0.94, 0.84, 0.48))

func _add_box(node_name: String, dimensions: Vector3, at: Vector3, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	node.material_override = material
	node.position = at
	add_child(node)
	return node
