extends Node3D

const STATION_SCENE := preload(
	"res://assets/3d/placeholders/Stations/station_border_u12_placeholder.glb"
)
const ARRIVAL_SCENE := preload("res://scenes/ships/test_ship.tscn")

var arrival_ship: ArrivalDemo
var status_label: Label


func _ready() -> void:
	_build_environment()
	var focus := Node3D.new()
	focus.name = "StationGeometricCenter"
	focus.position.y = 15.625
	add_child(focus)
	var station := STATION_SCENE.instantiate() as Node3D
	station.name = "StationU12"
	station.position.y = -15.625
	focus.add_child(station)
	_add_starfield()
	var camera_rig := StationOrbitCamera.new()
	camera_rig.name = "StationOrbitCamera"
	camera_rig.focus_node = focus
	add_child(camera_rig)
	arrival_ship = ARRIVAL_SCENE.instantiate() as ArrivalDemo
	arrival_ship.name = "ArrivalDemonstrationShip"
	arrival_ship.visible = false
	arrival_ship.completed.connect(_on_arrival_completed)
	add_child(arrival_ship)
	_create_hud()


func _build_environment() -> void:
	var environment_node := WorldEnvironment.new()
	environment_node.name = "DeepSpaceEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.003, 0.006, 0.016)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.58, 0.64, 0.74)
	environment.ambient_light_energy = 0.52
	environment_node.environment = environment
	add_child(environment_node)
	var key := DirectionalLight3D.new()
	key.name = "StationKeyLight"
	key.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	key.light_color = Color(0.88, 0.93, 1.0)
	key.light_energy = 1.35
	key.shadow_enabled = true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.name = "StationFillLight"
	fill.rotation_degrees = Vector3(28.0, 142.0, 0.0)
	fill.light_color = Color(0.55, 0.68, 0.82)
	fill.light_energy = 0.42
	add_child(fill)


func _add_starfield() -> void:
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.8
	star_mesh.height = 1.6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	star_mesh.material = material
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	stars.mesh = star_mesh
	stars.instance_count = 420
	var random := RandomNumberGenerator.new()
	random.seed = 120412
	for index in stars.instance_count:
		var direction := (
			Vector3(
				random.randf_range(-1.0, 1.0),
				random.randf_range(-1.0, 1.0),
				random.randf_range(-1.0, 1.0)
			)
			. normalized()
		)
		var radius := random.randf_range(1260.0, 1480.0)
		var size := random.randf_range(0.65, 1.8)
		var brightness := random.randf_range(0.3, 1.0)
		var transform := Transform3D(Basis.from_scale(Vector3.ONE * size), direction * radius)
		stars.set_instance_transform(index, transform)
		stars.set_instance_color(index, Color(0.82, 0.89, 1.0) * brightness)
	var field := MultiMeshInstance3D.new()
	field.name = "WorldSpaceStars"
	field.multimesh = stars
	add_child(field)


func _create_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "OverviewHUD"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(24.0, 20.0)
	panel.custom_minimum_size = Vector2(440.0, 0.0)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var title := Label.new()
	title.text = "У12  /  ОБЗОР СТАНЦИИ"
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)
	var arrival := Button.new()
	arrival.text = "Показать прибытие корабля"
	arrival.pressed.connect(_play_arrival)
	column.add_child(arrival)
	var help := Label.new()
	help.text = (
		"ПКМ + движение — орбита  •  СКМ + движение — панорама\n"
		+ "Колесо — масштаб  •  Home — начальный ракурс"
	)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)
	status_label = Label.new()
	status_label.text = "Корабль появится на маршруте и уйдёт к причалу."
	column.add_child(status_label)


func _play_arrival() -> void:
	var start := Vector3(0.0, 42.0, 470.0)
	var dock := Vector3(0.0, -2.0, 112.0)
	arrival_ship.play(start, dock)
	status_label.text = "Демонстрационный заход к причалу • завершится у станции"


func _on_arrival_completed() -> void:
	status_label.text = "Демонстрационный заход завершён у причала"
