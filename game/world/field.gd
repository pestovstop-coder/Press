extends RefCounted
## Статическое поле высот. Координаты плана (x, z) заданы в метрах.
const HALF := 128
const ZONE := 64
const STEP := 0.5
const N := int(2 * HALF / STEP) + 1
const LINES := [
	[Vector2(-58,-10), Vector2(-40,-10), Vector2(-36,-6), Vector2(-24,-6),
	Vector2(-20,-10), Vector2(-9,-10), Vector2(-5,-6), Vector2(3,-6)],
	[Vector2(-32,-6), Vector2(-32,2), Vector2(-28,6), Vector2(-28,15)],
	[Vector2(20,-6), Vector2(30,-6), Vector2(36,-12), Vector2(53,-12)],
	[Vector2(-69,-50), Vector2(-49,-50), Vector2(-43,-44), Vector2(-25,-44)],
	[Vector2(12,-54), Vector2(27,-54), Vector2(32,-49), Vector2(55,-49)],
	[Vector2(-47,39), Vector2(-26,39), Vector2(-20,45), Vector2(10,45)]
]
var heights := PackedFloat32Array()
# Красный — дорожное полотно, зелёный — окоп, синий — след удара.
var masks := PackedColorArray()
var craters: Array[Vector3] = []
var map_seed: int

static func highway(z: float) -> float:
	return 10.0 + 0.18 * z + 4.0 * sin(z * 0.047)

static func track(x: float) -> float:
	return 17.0 + 0.12 * x + 3.0 * sin(x * 0.08)

func generate(key: int, relief: float, roughness: float, count: int) -> void:
	map_seed = key
	heights.resize(N * N)
	masks.resize(N * N)
	craters.clear()
	var noise := FastNoiseLite.new()
	noise.seed = key
	noise.frequency = 0.013
	noise.fractal_octaves = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	for row in N:
		var z := row * STEP - HALF
		var axis := highway(z)
		for col in N:
			var x := col * STEP - HALF
			var i := row * N + col
			var grit := noise.get_noise_2d(x * 21, z * 21)
			var road := 1.0 - smoothstep(3.2, 4.8, absf(x - axis) + grit * 0.5)
			var dirt := 1.0 - smoothstep(2.2, 3.6, absf(z - track(x)) + grit)
			var edge := smoothstep(55, 125, maxf(absf(x), absf(z)))
			var h := relief * (noise.get_noise_2d(x,z) * (1.0 + 2.8 * edge) + edge * 0.55)
			# Выровненная промышленная площадка и центр гарнизона.
			var yard := 1.0 - smoothstep(0, 9, maxf(absf(x-43)-18, absf(z-35)-10))
			var base := 1.0 - smoothstep(0, 12, maxf(absf(x+13)-18, absf(z-4)-10))
			h *= 1.0 - maxf(yard, base) * 0.96
			h += grit * roughness * (1.0 - maxf(road, dirt) * 0.85)
			heights[i] = h
			masks[i] = Color(maxf(road, dirt * 0.68), 0, 0)
	for line in LINES:
		for j in range(1, line.size()):
			_cut(line[j-1], line[j])
	# Первые следы фиксируют композицию. Остальные образуют группы на пустошах.
	var anchors := [Vector3(-12,-19,5.5), Vector3(-23,-24,3.8), Vector3(3,-30,6.6),
		Vector3(26,-19,4.2), Vector3(-45,-31,7), Vector3(-43,6,3)]
	for j in count:
		var c: Vector3
		if j < anchors.size():
			c = anchors[j]
		else:
			var cluster: Vector2 = [Vector2(-60,-65), Vector2(41,-43), Vector2(-8,-30),
				Vector2(82,22), Vector2(-76,44), Vector2(16,-94)][j % 6]
			var p := cluster + Vector2(rng.randfn(0,19), rng.randfn(0,17))
			p = p.clamp(Vector2(-117,-117), Vector2(117,117))
			if absf(p.x) < 65 and p.y > -17 and p.y < 55:
				p.y = -31 - absf(p.y)
			c = Vector3(p.x, p.y, rng.randf_range(1.6, 6.2))
		craters.append(c)
		_impact(c, rng.randf() * TAU)

func _cell(m: float) -> int:
	return clampi(roundi((m + HALF) / STEP), 0, N - 1)

func _cut(a: Vector2, b: Vector2) -> void:
	for row in range(_cell(minf(a.y,b.y)-3), _cell(maxf(a.y,b.y)+3)+1):
		for col in range(_cell(minf(a.x,b.x)-3), _cell(maxf(a.x,b.x)+3)+1):
			var p := Vector2(col,row) * STEP - Vector2.ONE * HALF
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
			var i := row * N + col
			var depth := 1.0 - smoothstep(0.65, 1.65, d)
			var bank := 0.38 * (1.0 - smoothstep(0, 0.95, absf(d-1.8)))
			var old := masks[i].g
			var weight := depth - bank / 1.65
			if (depth > 0 and weight > old) or (old <= 0 and weight < old):
				heights[i] -= (weight - old) * 1.65
				masks[i].g = weight

func _impact(c: Vector3, phase: float) -> void:
	var r := c.z * 1.55
	for row in range(_cell(c.y-r), _cell(c.y+r)+1):
		for col in range(_cell(c.x-r), _cell(c.x+r)+1):
			var delta := Vector2(col,row) * STEP - Vector2.ONE * HALF - Vector2(c.x,c.y)
			var d := delta.length() / c.z * (1.0 + 0.06 * sin(7 * delta.angle() + phase))
			var i := row * N + col
			var bowl := 1.0 - smoothstep(0.14, 1.0, d)
			var rim := 1.0 - smoothstep(0, 0.38, absf(d-1.0))
			var influence := 1.0 - masks[i].b
			heights[i] += influence * c.z * (0.15 * rim - 0.39 * bowl)
			masks[i].b = maxf(masks[i].b, bowl + rim * 0.48)

func height(x: float, z: float) -> float:
	var u := clampf((x+HALF)/STEP, 0, N-1)
	var v := clampf((z+HALF)/STEP, 0, N-1)
	var i := mini(int(v),N-2) * N + mini(int(u),N-2)
	var t := u - i % N
	return lerpf(lerpf(heights[i], heights[i+1], t),
		lerpf(heights[i+N], heights[i+N+1], t), v - floori(float(i)/N))

func mask(x: float, z: float) -> Color:
	return masks[_cell(z)*N + _cell(x)]
