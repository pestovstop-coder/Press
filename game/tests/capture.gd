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
	await shot("map",Vector2.ZERO,290)
	await shot("fort",Vector2(-12,2),23)
	await shot("ground",Vector2(7,-3),15)
	await shot("impact",Vector2(-12,-19),15)
	await shot("trenches",Vector2(-17,-15),31)
	await shot("day",Vector2(-7,-3),55)
	await shot("dusk",Vector2(-7,-3),55,1)
	await shot("night",Vector2(-7,-3),55,2)
	await shot("sector",Vector2(-19,-6),37)
	await shot("ridge",Vector2(-30,-14),32)
	sector.weather.fog = 0.0
	await shot("clear",Vector2(-7,-3),55)
	sector.weather.fog = sector.settings.fog
	sector.tools.visible = true
	sector.tools.expand(true)
	sector.tools.controls.preset.select(0)
	await shot("tools",Vector2(-15,-2),45)
	print("CAPTURE FAIL" if failed else "CAPTURE OK")
	quit(1 if failed else 0)

func shot(label: String, center: Vector2, width: float, preset := 0) -> void:
	sector.camera.focus = center
	sector.camera.far_size = 380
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
