extends Node3D
## Стенд У12. Параметры инспектора задают начальное состояние при запуске.
const DevCamera = preload("res://scripts/free_camera.gd")
const TURN_SECONDS := 480.0
# Векторы от наблюдателя в масштабе дальнего окружения. F3 воспроизводит
# разность позиций планеты и стартовой камеры в TASK 004.
const VIEWS := [Vector3(-29, -45, -56), Vector3(-41, 5, -145), Vector3(-32, -8, -210)]

@export var gas_material: ShaderMaterial
@export_enum("F1 — ближняя", "F2 — средняя", "F3 — дальняя") var composition := 1
@export_group("Планета")
@export var gas_giant := true
@export_enum("A — холодный", "B — песочный", "C — смешанный") var palette := 2
@export_range(0, 2, 0.01) var atmosphere_brightness := 0.87
@export_range(4, 28, 1) var band_count := 13
@export_range(0, 1.6, 0.01) var band_contrast := 1.0
@export_range(0, 1.5, 0.01) var vortex_strength := 1.0
@export var rings_enabled := true
@export_range(-70, 70, 0.5, "degrees") var tilt_degrees := 24.0
@export_range(0, 2, 0.01) var sun_brightness := 1.0
@export var high_quality := true
@export_group("Визуальное время")
@export_range(0, 10, 0.05) var speed := 1.0
@export var paused := false
@export_range(0, 480, 0.1, "or_greater") var start_seconds := 0.0

@onready var planet: MeshInstance3D = $DistantSpace/Planet
@onready var station: MeshInstance3D = $Station
@onready var sun: DirectionalLight3D = $Sun
@onready var camera: DevCamera = $DevCamera
@onready var rings: MeshInstance3D = $DistantSpace/Planet/Rings
@onready var earth := planet.mesh.surface_get_material(0) as ShaderMaterial
@onready var sky := $WorldEnvironment.environment.sky.sky_material as ShaderMaterial
@onready var limb := $DistantSpace/Planet/Limb.material_override as ShaderMaterial
@onready var base_energy := sun.light_energy
var visual_seconds := 0.0

func _ready() -> void:
	planet.position = VIEWS[composition]
	rings.mesh = _make_rings()
	rings.scale = Vector3.ONE * (planet.mesh as SphereMesh).radius
	set_visual_time(start_seconds)
	apply_settings()

# Плоская лента с отверстием. Непрозрачная сфера скрывает дальнюю часть по глубине.
func _make_rings() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 257:
		var angle := TAU * i / 256.0
		var point := Vector3(cos(angle), 0.0, sin(angle))
		surface.add_vertex(point * 1.10)
		surface.add_vertex(point * 1.80)
	return surface.commit()

func apply_settings() -> void:
	var direction := sun.global_basis.z.normalized()
	sun.light_energy = base_energy * sun_brightness
	planet.material_override = gas_material if gas_giant else null
	var tilt := deg_to_rad(tilt_degrees)
	rings.rotation.x = tilt
	rings.visible = gas_giant and rings_enabled
	var belts := rings.material_override as ShaderMaterial
	for material: ShaderMaterial in [sky, gas_material, earth, belts]:
		material.set_shader_parameter("to_sun", direction)
		material.set_shader_parameter("sunlight", sun_brightness)
	limb.set_shader_parameter("to_sun", direction)
	limb.set_shader_parameter("brightness", sun_brightness * atmosphere_brightness)
	earth.set_shader_parameter("haze_scale", atmosphere_brightness)
	gas_material.set_shader_parameter("tilt", tilt)
	gas_material.set_shader_parameter("rings", rings.visible)
	gas_material.set_shader_parameter("palette", palette)
	gas_material.set_shader_parameter("atmosphere", atmosphere_brightness)
	gas_material.set_shader_parameter("band_count", float(band_count))
	gas_material.set_shader_parameter("contrast", band_contrast)
	gas_material.set_shader_parameter("vortex_strength", vortex_strength)
	gas_material.set_shader_parameter("detailed", high_quality)
	belts.set_shader_parameter("detailed", high_quality)
	sky.set_shader_parameter("faint_stars", high_quality)
	$DistantSpace/Planet/Limb.visible = high_quality and atmosphere_brightness > 0.0

func set_visual_time(seconds: float) -> void:
	visual_seconds = seconds
	gas_material.set_shader_parameter("phase", fposmod(seconds, TURN_SECONDS) / TURN_SECONDS)

func _process(delta: float) -> void:
	if gas_giant and not paused and speed > 0.0:
		set_visual_time(visual_seconds + delta * speed)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1, KEY_F2, KEY_F3:
			composition = event.physical_keycode - KEY_F1
			planet.position = VIEWS[composition]
			return
		KEY_1, KEY_2, KEY_3:
			palette = event.physical_keycode - KEY_1
			gas_giant = true
		KEY_P:
			gas_giant = not gas_giant
		KEY_G:
			rings_enabled = not rings_enabled
		KEY_Q:
			high_quality = not high_quality
		KEY_SPACE:
			paused = not paused
			return
		KEY_T:
			paused = true
			set_visual_time(start_seconds)
			return
		_:
			return
	apply_settings()

## Планета задаётся относительно наблюдателя в DistantSpace, станция — в локальных метрах.
func apply_snapshot(planet_pose: Transform3D, station_pose: Transform3D) -> void:
	planet.transform = planet_pose
	station.transform = station_pose
	camera.update_view()
