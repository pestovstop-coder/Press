extends WorldEnvironment
var sun := DirectionalLight3D.new()
var preset := 0
var fog := 1.0
var intensity := 1.0
var shadows := true

func _ready() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 247
	environment.fog_depth_end = 418
	environment.fog_sky_affect = 0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sun.directional_shadow_max_distance = 410
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur = 1.15
	sun.shadow_bias = 0.035
	add_child(sun)

func apply(layout: Node3D) -> void:
	var haze: Color = [Color("879399"),Color("ab7559"),Color("354155")][preset]
	environment.background_color = haze
	environment.fog_light_color = haze
	environment.fog_density = [0.27,0.43,0.26][preset] * fog
	environment.ambient_light_color = [Color("b7ccdb"),Color("c9a6ac"),Color("748ebb")][preset]
	environment.ambient_light_energy = [0.38,0.39,0.22][preset] * intensity
	sun.rotation_degrees = Vector3([-31,-16,-34][preset],-96,0)
	sun.light_color = [Color("ffefd9"),Color("ffab60"),Color("92b7ff")][preset]
	sun.light_energy = [1.27,2.05,0.42][preset]*intensity
	sun.shadow_enabled = shadows
	layout.bulb.emission_energy_multiplier = [0.0,1.4,4.0][preset]*intensity
	for light in layout.lights:
		light.visible = preset>0
		light.light_energy = [0.0,3.2,10.0][preset]*intensity
