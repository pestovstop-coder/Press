class_name OrbitSystem

# Isolated interface for future deterministic orbital transforms.
# Not a full N-body or physics simulation; only a parameter-based position calculator.
# Actual orbit data should live in OrbitData resources, not hard-coded in scene nodes.

# Example parameters dictionary for a circular orbit in XZ plane:
# {
#   "radius": float,
#   "speed": float (radians per second),
#   "phase": float (initial angle, radians),
#   "inclination": float (radians),
#   "elevation": float (Y offset above plane)
# }

static func get_transform(params: Dictionary, time: float) -> Transform3D:
    # Placeholder: simple circular orbit. Replace with analytical formulation when needed.
    if not params.has("radius") or not params.has("speed"):
        return Transform3D()
    var r = float(params.get("radius", 100.0))
    var s = float(params.get("speed", 0.0))
    var phase = float(params.get("phase", 0.0))
    var angle = phase + s * time
    var x = r * cos(angle)
    var z = r * sin(angle)
    var y = float(params.get("elevation", 0.0))
    var t = Transform3D()
    t.origin = Vector3(x, y, z)
    # Simple orientation facing travel direction (approximate)
    t.basis = Basis(Vector3(-sin(angle), 0.0, cos(angle)), Vector3.UP, Vector3(0.0, 1.0, 0.0)).orthonormalized()
    return t

static func get_position(params: Dictionary, time: float) -> Vector3:
    return get_transform(params, time).origin
