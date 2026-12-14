extends WorldEnvironment
var sun := DirectionalLight3D.new()
var preset := 0
var fog := 1.0
var intensity := 1.0
var shadows := true
var contact := true
var drift := MeshInstance3D.new()
var dust := ShaderMaterial.new()

func _ready() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 238
	environment.fog_depth_end = 418
	environment.fog_sky_affect = 0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.37
	environment.glow_hdr_threshold = 1.15
	sun.directional_shadow_max_distance = 410
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur = 1.35
	sun.shadow_bias = 0.035
	add_child(sun)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*preload("res://world/field.gd").HALF*2
	dust.shader = preload("res://view/drift.gdshader")
	drift.mesh = plane
	drift.position.y = 3.6
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift.material_override = dust
	add_child(drift)

func apply(layout: Node3D, grain: Texture2D) -> void:
	environment.ssao_enabled = contact and RenderingServer.get_current_rendering_method()=="forward_plus"
	environment.ssao_radius = 1.25
	environment.ssao_intensity = 4.2
	environment.ssao_light_affect = 0.48
	var haze: Color = [Color("777781"),Color("987770"),Color("354155")][preset]
	drift.visible = fog>0 and intensity>0
	dust.set_shader_parameter("strength",[0.18,0.27,0.1][preset]*fog*intensity)
	dust.set_shader_parameter("tint",haze)
	dust.set_shader_parameter("grain",grain)
	environment.background_color = haze
	environment.fog_light_color = haze
	environment.fog_density = [0.104,0.25,0.26][preset] * fog
	environment.ambient_light_color = [Color("b3c4e0"),Color("c9a6ac"),Color("748ebb")][preset]
	environment.ambient_light_energy = [0.389,0.37,0.24][preset] * intensity
	sun.rotation_degrees = Vector3([-31,-16,-34][preset],-113,0)
	sun.light_color = [Color("ffebdc"),Color("ffc18c"),Color("92b7ff")][preset]
	sun.light_energy = [1.4,1.19,0.48][preset]*intensity
	sun.shadow_enabled = shadows
	layout.bulb.emission_energy_multiplier = [5.8,6.6,4.0][preset]*intensity
	for light in layout.lights:
		light.visible = true
		light.light_energy = [2.6,7.3,9.0][preset]*intensity
		if light.omni_range < 4:
			light.light_energy *= 0.41
