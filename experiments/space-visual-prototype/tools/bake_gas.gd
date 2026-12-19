extends SceneTree
## Независимое поле течений. Углы переводим на сферу до расчёта шума,
## чтобы долгота замыкалась, а полюса сходились в одну точку.
const WIDTH := 3072
const HEIGHT := WIDTH / 2

func field(key: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = key
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = 0.54
	noise.fractal_lacunarity = 2.13
	return noise

func _initialize() -> void:
	var wind := field(781, 4.1, 3)
	var eddy := field(40, 10.0, 3)
	var high := field(905, 18.0, 6)
	var image := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGB8)
	for y in HEIGHT:
		var lat := PI * (0.5 - (y + 0.5) / HEIGHT)
		for x in WIDTH:
			var lon := TAU * ((x + 0.5) / WIDTH - 0.5)
			var p := Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon))
			var tangential := Vector3(p.z, 0, -p.x)
			var north := p.cross(tangential)
			# Последовательно вытягиваем и заворачиваем облачные волокна.
			var q := p * Vector3(1, 2.1, 1)
			var flow := wind.get_noise_3dv(q)
			q += tangential * (flow * 0.17) + north * (wind.get_noise_3dv(q + Vector3.UP) * 0.08)
			for i in 3:
				var turn := eddy.get_noise_3dv(q)
				var lift := eddy.get_noise_3dv(q + Vector3.RIGHT)
				q += (tangential * turn + north * lift * 0.65) * 0.046
			var turbulence := eddy.get_noise_3dv(q)
			var cirrus := high.get_noise_3dv(q * Vector3(0.65, 1.8, 0.65))
			var shift := flow * 0.47 + turbulence * 0.31 + cirrus * 0.14
			image.set_pixel(x, y, Color(0.5 + shift, 0.5 + cirrus, 0.5 + turbulence * 0.8).clamp())
	var error := image.save_png("res://assets/gas.png")
	print("gas.png: ", error_string(error))
	quit(error)
