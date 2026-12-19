extends Node3D
## Дальний фон получает только перенос камеры. Дистанция до сферы в единицах
## рендера. Направление и видимый угол позже можно вычислить из орбитальных данных.

const DISPLAY_DISTANCE := 16000.0

@export var planet_direction := Vector3(1.043, -0.19, 0.16)
@export_range(2.0, 30.0) var angular_radius_deg := 16.4
@export_range(-65.0, 65.0) var tilt_deg := 19.0
@export var star_direction := Vector3(-0.26, 0.84, 0.62)

@onready var planet: MeshInstance3D = $Distant/Planet
@onready var rings: MeshInstance3D = $Distant/Planet/Rings
@onready var sun: DirectionalLight3D = $Sun


func _ready() -> void:
	var direction := star_direction.normalized()
	sun.basis = Basis.looking_at(-direction)
	var sky: ShaderMaterial = $WorldEnvironment.environment.sky.sky_material
	var globe := planet.material_override as ShaderMaterial
	for material: ShaderMaterial in [sky, globe, rings.material_override, $Distant/Planet/Limb.material_override]:
		material.set_shader_parameter("to_sun", direction)
	globe.set_shader_parameter("tilt", deg_to_rad(tilt_deg))
	rings.mesh = _ring_mesh()
	rings.rotation.x = deg_to_rad(tilt_deg)
	set_planet_view(planet_direction, angular_radius_deg)


func set_planet_view(direction: Vector3, degrees: float) -> void:
	var sight := direction.normalized()
	planet.position = sight * DISPLAY_DISTANCE
	var axes := Basis.looking_at(sight).rotated(-sight, deg_to_rad(-17.0))
	planet.basis = axes.scaled(Vector3.ONE * DISPLAY_DISTANCE * sin(deg_to_rad(degrees)))


# Узкая полоса вокруг сферы. Непрозрачная планета закрывает дальние участки.
func _ring_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 257:
		var angle := TAU * i / 256.0
		var point := Vector3(cos(angle), 0.0, sin(angle))
		surface.add_vertex(point * 1.10)
		surface.add_vertex(point * 1.80)
	return surface.commit()
