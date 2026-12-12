extends SceneTree
## Однократная генерация сферических полей. В готовой сцене генератор не запускается.
## R — высота, G — облачность, B — турбулентность для пыли и вариаций поверхности.
const WIDTH := 3072
const HEIGHT := WIDTH / 2

func field(seed_value: int, frequency: float, octaves: int, gain: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = gain
	noise.fractal_lacunarity = 2.07
	return noise

func _initialize() -> void:
	var land := field(103, 2.4, 9, 0.59)
	var ridges := field(900, 12.0, 7, 0.55)
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var weather := field(24, 6.0, 8, 0.59)
	var turbulence := field(127, 3.8, 9, 0.61)
	var warp := field(342, 4.5, 6, 0.49)
	var map := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGB8)
	for y in HEIGHT:
		var lat := PI * (0.5 - (y + 0.5) / HEIGHT)
		var c := cos(lat)
		for x in WIDTH:
			var lon := TAU * ((x + 0.5) / WIDTH - 0.5)
			var p := Vector3(c * sin(lon), sin(lat), c * cos(lon))
			var w := Vector3(warp.get_noise_3dv(p), warp.get_noise_3dv(p + Vector3.UP),
				warp.get_noise_3dv(p - Vector3.RIGHT))
			var q := p + w * 0.12
			var h := 0.47 + 0.88 * land.get_noise_3dv(q) + 0.13 * ridges.get_noise_3dv(q)
			var dust := 0.5 + turbulence.get_noise_3dv(q)
			# Вихри и сдвиг воздушных масс по широте.
			var cloud_p := p + w * 0.24
			var angle := sin(cloud_p.y * 8.0) * 0.23 + 0.6 * cloud_p.y
			cloud_p = cloud_p.rotated(Vector3.UP, angle)
			cloud_p.y *= 1.65
			var cloud := 0.47 + weather.get_noise_3dv(cloud_p) + 0.18 * (dust - 0.5)
			map.set_pixel(x, y, Color(h, cloud, dust).clamp())
	var error := map.save_png("res://assets/fields.png")
	print("fields.png: ", error_string(error))
	quit(error)
