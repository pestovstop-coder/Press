extends Node3D
const Field = preload("res://world/field.gd")
const Ground = preload("res://view/ground.gd")
const Layout = preload("res://view/layout.gd")
const Camera = preload("res://view/camera.gd")
const Weather = preload("res://view/weather.gd")
const Tools = preload("res://ui/tools.gd")
const DEFAULTS := {"seed":12001,"relief":1.65,"rough":0.095,"count":12,"density":1.0,
	"preset":0,"fog":1.0,"light":1.0,"shadows":true,"grid":false,
	"detail":1.0,"normals":1.0,"variation":1.0,"contact":true,"speed":32,"min":15,"max":145}
var settings := DEFAULTS.duplicate()
var field := Field.new()
var ground := Ground.new()
var layout := Layout.new()
var camera := Camera.new()
var weather := Weather.new()
var tools := Tools.new()

func _ready() -> void:
	for node in [ground,layout,camera,weather,tools]:
		add_child(node)
	regenerate()
	tools.build(self)

func regenerate() -> void:
	field.generate(settings.seed,settings.relief,settings.rough,settings.count)
	ground.build(field)
	layout.build(field,settings.density,ground.material_override.get_shader_parameter("grain"))
	apply_view()

func apply_view() -> void:
	ground.material_override.set_shader_parameter("zone",float(Field.ZONE))
	ground.material_override.set_shader_parameter("map_size",float(Field.HALF*2))
	ground.material_override.set_shader_parameter("grid",settings.grid)
	for key in ["detail","normals","variation"]:
		ground.material_override.set_shader_parameter(key,settings[key])
	ground.material_override.set_shader_parameter("footprints",layout.contact_map)
	ground.material_override.set_shader_parameter("contact",settings.contact)
	weather.contact = settings.contact
	weather.preset = settings.preset
	weather.fog = settings.fog
	weather.intensity = settings.light
	weather.shadows = settings.shadows
	weather.apply(layout,ground.material_override.get_shader_parameter("grain"))
	camera.speed = settings.speed
	camera.near_size = settings.min
	camera.far_size = settings.max
