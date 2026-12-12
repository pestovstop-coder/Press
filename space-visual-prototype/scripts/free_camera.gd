extends Camera3D

# Developer camera: orbit around target with mouse, zoom with wheel, limited pan.

@export var target: Node3D = null
@export var distance: float = 140.0
@export var min_distance: float = 50.0
@export var max_distance: float = 350.0
@export var pitch_limit: float = PI / 2.1

var yaw: float = 1.2   # roughly 68 degrees around Y
var pitch: float = 0.35 # roughly 20 degrees up
var panning: bool = false
var pan_start: Vector2 = Vector2.ZERO
var pan_offset: Vector3 = Vector3.ZERO

func _ready():
    if target == null:
        target = get_node_or_null("../Planet")
    if target == null:
        target = get_tree().get_root().get_node_or_null("Planet")
    update_transform()

func _input(event):
    # Orbit: left or middle mouse drag
    if event is InputEventMouseMotion:
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
            yaw -= event.relative.x * 0.005
            pitch -= event.relative.y * 0.005
            pitch = clamp(pitch, -pitch_limit + 0.05, pitch_limit - 0.05)
            update_transform()
        # Pan: right mouse drag (optional)
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
            panning = true
            # Approximate pan in world space based on camera orientation
            var right = global_transform.basis.z.cross(Vector3.UP).normalized()
            var up = global_transform.basis.y.normalized()
            pan_offset += (right * event.relative.x * 0.15 - up * event.relative.y * 0.15)
            update_transform()
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_MIDDLE:
            pass # handled above via motion; reset if needed
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            if not event.pressed:
                panning = false
        # Zoom: wheel
        elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
            distance = clamp(distance - 8.0, min_distance, max_distance)
            update_transform()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            distance = clamp(distance + 8.0, min_distance, max_distance)
            update_transform()

func update_transform():
    var look_point = Vector3.ZERO
    if target != null:
        look_point = target.global_position + pan_offset
    # Orbit around look_point
    var offset = Vector3(
        distance * cos(pitch) * sin(yaw),
        distance * sin(pitch),
        distance * cos(pitch) * cos(yaw)
    )
    global_position = look_point + offset
    look_at(look_point, Vector3.UP)
