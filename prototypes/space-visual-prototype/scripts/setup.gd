extends Node3D
## Начальные позы хранятся в сцене. В будущем часы симуляции смогут передавать
## сюда готовый снимок на заданное игровое время, независимо от частоты кадров.
const DevCamera = preload("res://scripts/free_camera.gd")
@onready var planet: MeshInstance3D = $Planet
@onready var station: MeshInstance3D = $Station
@onready var sun: DirectionalLight3D = $Sun
@onready var camera: DevCamera = $DevCamera

func _ready() -> void:
	# Свет идёт вдоль -Z. Шейдеру нужно направление от поверхности к источнику.
	for mesh: MeshInstance3D in [planet, $Planet/Limb]:
		var material := mesh.get_active_material(0) as ShaderMaterial
		material.set_shader_parameter("to_sun", sun.global_basis.z.normalized())

## До приведения к Vector3 поставщик вычитает общий опорный центр в высокой
## точности. Локальные координаты сцены остаются малыми даже вдали от звезды.
func apply_snapshot(planet_pose: Transform3D, station_pose: Transform3D) -> void:
	planet.transform = planet_pose
	station.transform = station_pose
	camera.update_view()
