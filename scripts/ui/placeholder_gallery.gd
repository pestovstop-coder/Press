extends Node3D

@export var initial_view_size := 250.0
@export var min_view_size := 155.0
@export var max_view_size := 540.0
@export var zoom_step := 20.0
@export var orbit_sensitivity := 0.006

var _view_size := 250.0
var _yaw := 0.12
var _elevation := deg_to_rad(34.0)
var _dragging := false

@onready var target: Node3D = $CameraTarget
@onready var camera: Camera3D = $CameraTarget/Camera3D

func _ready() -> void:
	_view_size = initial_view_size
	_build_gallery_environment()
	_build_ground()
	_update_camera()
	_build_help_label()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_view_size = maxf(min_view_size, _view_size - zoom_step)
			_update_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_view_size = minf(max_view_size, _view_size + zoom_step)
			_update_camera()
	elif event is InputEventMouseMotion and _dragging:
		_yaw -= event.relative.x * orbit_sensitivity
		_elevation = clampf(_elevation + event.relative.y * orbit_sensitivity,
			deg_to_rad(12.0), deg_to_rad(78.0))
		_update_camera()

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = _view_size
	var distance := 460.0
	var horizontal := cos(_elevation) * distance
	var offset := Vector3(sin(_yaw) * horizontal, sin(_elevation) * distance, cos(_yaw) * horizontal)
	camera.global_position = target.global_position + offset
	camera.look_at(target.global_position, Vector3.UP)

func _build_gallery_environment() -> void:
	var light := DirectionalLight3D.new()
	light.name = "NeutralKeyLight"
	light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	light.light_energy = 1.25
	light.shadow_enabled = true
	add_child(light)
	var fill := OmniLight3D.new()
	fill.name = "SoftFillLight"
	fill.position = Vector3(-80.0, 90.0, 100.0)
	fill.light_color = Color(0.66, 0.76, 0.84)
	fill.light_energy = 0.8
	fill.omni_range = 500.0
	add_child(fill)
	var world := WorldEnvironment.new()
	world.name = "GalleryEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055, 0.075, 0.095)
	sky_material.sky_horizon_color = Color(0.22, 0.25, 0.27)
	sky_material.ground_bottom_color = Color(0.10, 0.12, 0.14)
	sky_material.ground_horizon_color = Color(0.25, 0.27, 0.28)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.45
	world.environment = environment
	add_child(world)

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "NeutralScaleStage"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(600.0, 1.0, 320.0)
	ground.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.22, 0.25, 0.27)
	material.roughness = 0.92
	ground.material_override = material
	ground.position = Vector3(20.0, -12.5, 0.0)
	add_child(ground)

	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(0.34, 0.39, 0.41)
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for x in range(-240, 281, 20):
		var line_start := Vector3(float(x), -11.98, -155.0)
		var line_end := Vector3(float(x), -11.98, 155.0)
		_add_ground_line(line_start, line_end, line_material)
	for z in range(-140, 161, 20):
		var line_start_z := Vector3(-280.0, -11.98, float(z))
		var line_end_z := Vector3(320.0, -11.98, float(z))
		_add_ground_line(line_start_z, line_end_z, line_material)

func _add_ground_line(from: Vector3, to: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	mesh.surface_add_vertex(from)
	mesh.surface_add_vertex(to)
	mesh.surface_end()
	node.mesh = mesh
	add_child(node)

func _build_help_label() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GalleryHUD"
	add_child(layer)
	var label := Label.new()
	label.position = Vector2(24.0, 20.0)
	label.text = "PLACEHOLDER MODELS  |  LMB drag: orbit  |  Wheel: zoom\n" \
		+ "Scale in meters • Cargo ship / Patrol ship / U12 border station"
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.92))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
