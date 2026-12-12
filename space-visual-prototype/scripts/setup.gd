extends Node3D

# Sync directional light rotation with planet shader sun_direction uniform.
# Not an orbit simulation — just visual alignment for the prototype.

@onready var sun: DirectionalLight3D = get_parent().get_node_or_null("Sun")
@onready var planet: MeshInstance3D = get_parent().get_node_or_null("Planet")

func _ready():
    if sun == null or planet == null:
        push_warning("SpacePrototype setup: Sun or Planet missing.")
        return
    sun.look_at(planet.global_position, Vector3.UP)
    # After look_at, light travels toward planet along -local Z.
    # Direction FROM planet TO sun is local +Z.
    var sun_dir = sun.global_transform.basis.z.normalized()
    for i in range(planet.get_surface_override_material_count()):
        var mat = planet.get_surface_override_material(i)
        if mat != null and mat is ShaderMaterial:
            mat.set_shader_parameter("sun_direction", sun_dir)
