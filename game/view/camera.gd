extends Camera3D
const Field = preload("res://world/field.gd")
const TILT := 50.0
const YAW := 0.48
var speed := 32.0
var near_size := 15.0
var far_size := 145.0
var target_size := 55.0
var focus := Vector2.ZERO
var dragging := false

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	rotation = Vector3(-deg_to_rad(TILT),YAW,0)
	reset_view()

func reset_view() -> void:
	focus = Vector2(-7,-3)
	target_size = clampf(55,near_size,far_size)
	size = target_size
	update_pose()

func update_pose() -> void:
	# Весь кадр, включая углы на широком экране, должен помещаться на фоне.
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x/maxf(viewport_size.y,1.0)
	var limit := 2.0*(preload("res://view/ground.gd").OUTER-Field.HALF-24)/Vector2(aspect,1.0/sin(deg_to_rad(TILT))).length()
	size = minf(size,limit)
	target_size = minf(target_size,limit)
	focus = focus.clamp(Vector2.ONE * -Field.HALF,Vector2.ONE * Field.HALF)
	var span := minf(279,40 + size * 0.54)
	near = 280 - span
	far = 280 + span
	position = Vector3(focus.x,0,focus.y) + basis.z * 280

func _process(delta: float) -> void:
	var horizontal := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var vertical := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if not get_viewport().gui_get_focus_owner() is LineEdit:
		focus += Vector2(horizontal,vertical).normalized().rotated(-YAW)*speed*delta
	target_size = clampf(target_size,near_size,far_size)
	size = lerpf(size,target_size,1.0-exp(-12.0*delta))
	update_pose()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_MIDDLE:
		dragging = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode==KEY_HOME:
		reset_view()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_MIDDLE: dragging = true
			MOUSE_BUTTON_WHEEL_UP: target_size = maxf(near_size,target_size/1.15)
			MOUSE_BUTTON_WHEEL_DOWN: target_size = minf(far_size,target_size*1.15)
	if event is InputEventMouseMotion and dragging:
		var offset := Vector2(event.relative.x,event.relative.y/sin(deg_to_rad(TILT)))
		focus -= offset.rotated(-YAW)*size/get_viewport().get_visible_rect().size.y
		update_pose()
