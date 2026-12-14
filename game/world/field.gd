extends RefCounted
## Статическое поле высот. Координаты плана (x, z) заданы в метрах.
const HALF := 128
const ZONE := 64
const STEP := 1.0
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
const OUTCROPS := [Vector2(-35,-19),Vector2(20,-25),Vector2(27,30),Vector2(-63,7),
	Vector2(-76,70),Vector2(43,-81),Vector2(-45,-89),Vector2(83,-38),Vector2(-2,95)]
const POSTS := [Vector2(-13,2),Vector2(29,3),Vector2(-44,29)]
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
			var p := Vector2(x,z)
			var shelf := smoothstep(0.18,0.55,noise.get_noise_2d(x*1.72,z*1.72))
			var h := relief * (noise.get_noise_2d(x,z)*0.72 + shelf*(0.6+edge*2.7))
			var level := maxf(road,dirt)*0.68
			for post: Vector2 in POSTS:
				var d := (p-post).abs() - Vector2(6.5,4.5)
				level = maxf(level,1.0-smoothstep(0.0,4.0,maxf(d.x,d.y)))
			h += grit * roughness
			heights[i] = h * (1.0-level)
			masks[i] = Color(maxf(road, dirt * 0.68), 0, 0)
	for center in OUTCROPS:
		_raise_shelf(center,relief,noise)
	for line in LINES:
		for j in range(1, line.size()):
			_cut(line[j-1], line[j])
	# Первые следы фиксируют композицию. Остальные образуют группы на пустошах.
	var anchors := [Vector3(-12,-19,4.1),Vector3(-19,-22,1.8),Vector3(32,-29,3.3),
		Vector3(-48,5,2.4),Vector3(8,28,2.8)]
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
			c = Vector3(p.x, p.y, rng.randf_range(1.45, 3.9))
		craters.append(c)
		_impact(c, rng.randf() * TAU, rng.randf_range(0.23,0.39))

func _cell(m: float) -> int:
	return clampi(roundi((m + HALF) / STEP), 0, N - 1)

func _raise_shelf(center: Vector2, relief: float, noise: FastNoiseLite) -> void:
	for row in range(_cell(center.y-7),_cell(center.y+7)+1):
		for col in range(_cell(center.x-12),_cell(center.x+12)+1):
			var p := Vector2(col,row)*STEP-Vector2.ONE*HALF
			var d := ((p-center)/Vector2(11,6)).length()
			var ridge := noise.get_noise_2d(p.x*19,p.y*19)
			heights[row*N+col] += relief*(1.0-smoothstep(0,1,d))*(1.28+ridge*0.82)

func _cut(a: Vector2, b: Vector2) -> void:
	for row in range(_cell(minf(a.y,b.y)-3), _cell(maxf(a.y,b.y)+3)+1):
		for col in range(_cell(minf(a.x,b.x)-3), _cell(maxf(a.x,b.x)+3)+1):
			var p := Vector2(col,row) * STEP - Vector2.ONE * HALF
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
			var i := row * N + col
			var depth := 1.0 - smoothstep(0.65, 1.65, d)
			var bank := 0.52 * (1.0 - smoothstep(0, 0.95, absf(d-1.8)))
			var old := masks[i].g
			var weight := depth - bank / 1.65
			if (depth > 0 and weight > old) or (old <= 0 and weight < old):
				heights[i] -= (weight - old) * 1.65
				masks[i].g = weight

func _impact(c: Vector3, phase: float, depth: float) -> void:
	var r := c.z * 2.2
	for row in range(_cell(c.y-r), _cell(c.y+r)+1):
		for col in range(_cell(c.x-r), _cell(c.x+r)+1):
			var delta := Vector2(col,row) * STEP - Vector2.ONE * HALF - Vector2(c.x,c.y)
			var a := delta.angle() + phase
			var d := delta.length()/c.z
			var irregular := 1.0 + 0.17*sin(2*a) + 0.11*cos(5*a+phase) + 0.075*sin(9*a)
			var u := d * irregular
			var cavity := 1.0 - smoothstep(0.16,1.02,u)
			var lip := (1.0-smoothstep(0.0,0.48,absf(u-1.04))) * maxf(0,0.26+0.46*sin(a)+0.33*sin(6*a))
			var spray := (1.0-smoothstep(0.65,1.85,d))*pow(maxf(0.0,cos(11*a)),4)
			var i := row * N + col
			var old := masks[i].b
			heights[i] += (1.0-old)*c.z*(0.25*lip+0.13*spray-depth*cavity)
			masks[i].b = maxf(old,clampf(cavity + 0.93*lip + 0.54*spray,0,1))

func height(x: float, z: float) -> float:
	var u := clampf((x+HALF)/STEP, 0, N-1)
	var v := clampf((z+HALF)/STEP, 0, N-1)
	var i := mini(int(v),N-2) * N + mini(int(u),N-2)
	var t := u - i % N
	return lerpf(lerpf(heights[i], heights[i+1], t),
		lerpf(heights[i+N], heights[i+N+1], t), v - floori(float(i)/N))

func mask(x: float, z: float) -> Color:
	return masks[_cell(z)*N + _cell(x)]
