extends SceneTree
## Передайте пустой каталог снимков после --.
var sector := preload("res://sector.tscn").instantiate()
var folder: String
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	folder = OS.get_cmdline_user_args()[0]
	root.add_child(sector)
	print(RenderingServer.get_video_adapter_name(), " / ", RenderingServer.get_current_rendering_method())
	sector.tools.visible = false
	var noise: NoiseTexture2D = sector.ground.material_override.get_shader_parameter("grain")
	if not noise.get_image():
		await noise.changed
	await shot("day",Vector2(-7,-3),55)
	await shot("ground",Vector2(7,-3),15)
	await shot("impact",Vector2(-12,-19),15)
	await shot("post",Vector2(-13,2),23)
	await shot("map",Vector2.ZERO,145)
	await shot("maximum",Vector2.ZERO,380)
	await shot("siding",Vector2(-7,4),29)
	await shot("soil",Vector2(-8,-5),8)
	await shot("corner",Vector2(128,-128),380)
	await shot("dusk",Vector2(-7,-3),55,1)
	await shot("night",Vector2(-7,-3),55,2)
	sector.weather.fog = 0.0
	await shot("clear",Vector2(-7,-3),55)
	sector.weather.fog = sector.settings.fog
	sector.tools.visible = true
	sector.tools.expand(true)
	sector.tools.controls.preset.select(0)
	await shot("tools",Vector2(-15,-2),45)
	sector.tools.visible = false
	sector.settings.count = 0
	sector.regenerate()
	await shot("intact",Vector2(-7,-3),55)
	print("CAPTURE FAIL" if failed else "CAPTURE OK")
	quit(1 if failed else 0)

func shot(label: String, center: Vector2, width: float, preset := 0) -> void:
	sector.camera.focus = center
	sector.camera.far_size = 380
	sector.camera.near_size = 8
	sector.camera.size = width
	sector.camera.target_size = width
	sector.weather.preset = preset
	sector.weather.apply(sector.layout,sector.ground.material_override.get_shader_parameter("grain"))
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(folder.path_join(label+".png")) != OK:
		push_error(label)
		failed = true
	print(label, " ", image.get_size())
