extends RefCounted
## План низины. X, Z в метрах. Высоты и маски описывают только игровой квадрат.
const HALF := 128
const ZONE := 64
const STEP := 1.0
const N := 257
const POSTS := [Vector2(-13,2),Vector2(26,-15),Vector2(-43,25)]
# x, z, радиус и угол разрыва. Для каждого отведён отдельный участок сетки.
const SCARS := [Vector4(-12,-19,4.2,0.64), Vector4(18,9,3.3,1.81),
	Vector4(-58,11,2.4,3.12), Vector4(41,-53,3.7,2.27)]
# Выходы сланца на изломах склонов. Z и W вектора — длина и ширина.
const LEDGES := [Vector4(-34,-8,17,6), Vector4(-21,-32,23,7),
	Vector4(19,23,19,6), Vector4(37,-34,27,9), Vector4(-59,36,32,8),
	Vector4(79,64,43,17),Vector4(-75,-74,49,12),Vector4(89,-90,39,12)]
var heights := PackedFloat32Array()
# R — обнажённый сланец, G — пойма, B — повреждение, A — выбросы.
var masks := PackedColorArray()
var craters: Array[Vector4] = []
var map_seed: int
var relief: float
var roughness: float
var noise := FastNoiseLite.new()

static func highway(z: float) -> float:
	return 6.0 - 0.18*z + 8.0*sin(0.042*z+2.7)

static func track(x: float) -> float:
	return 8.0 + 0.08*x - 2.7*sin(x*0.095)

static func channel(x: float) -> float:
	return -14.0 - 0.32*x + 4.5*sin(0.071*x)

static func roads(p: Vector2) -> float:
	var main := 1.0-smoothstep(3.6,7.2,absf(p.x-highway(p.y)))
	var dirt := 1.0-smoothstep(2.2,5.1,absf(p.y-track(p.x)))
	return maxf(main,dirt*(1.0-smoothstep(3,8,p.x)))

func generate(key: int, amplitude: float, rough: float, count: int) -> void:
	map_seed = key
	relief = amplitude
	roughness = rough
	noise.seed = key
	noise.frequency = 0.12
	noise.fractal_octaves = 3
	craters.assign(SCARS.slice(0,count))
	heights.resize(N*N)
	masks.resize(N*N)
	for row in N:
		for col in N:
			var p := Vector2(col-HALF,row-HALF)
			var sample := sample_at(p)
			var i := row*N+col
			heights[i] = sample.x
			masks[i] = Color(sample.y,sample.z,0,0)
	for scar in craters:
		var center := Vector2(scar.x,scar.y)
		var radius := ceili(scar.z*2.0)
		for dz in range(-radius,radius+1):
			for dx in range(-radius,radius+1):
				var i := (int(center.y)+dz+HALF)*N+int(center.x)+dx+HALF
				var scar_data := damage(Vector2(dx,dz),scar)
				heights[i] += scar_data.x
				masks[i].b = scar_data.y
				masks[i].a = scar_data.z

## Одна непрерывная поверхность для сектора и дальнего плана.
func sample_at(p: Vector2) -> Vector3:
	var x := p.x
	var z := p.y
	# На редкой сетке фона оставляем только длинные волны.
	var far := smoothstep(128,168,maxf(absf(x),absf(z)))
	var broad := lerpf(noise.get_noise_2d(x*0.23,z*0.23),noise.get_noise_2d(x*0.033,z*0.033),far)
	var grit := noise.get_noise_2d(x,z)*(1.0-far)
	var bank := absf(z-channel(x)+broad*2.0)
	var marsh := (1.0-smoothstep(0.9,10.0+5.0*sin(x*0.089)+grit*2.7,bank))
	marsh *= 0.79+0.21*sin(0.15*x+1.4)
	var plain := 0.2*sin(x*0.044+z*0.02) + 0.13*cos(z*0.06)
	var north := smoothstep(32,99,-z-0.37*x+6*broad)
	var south := smoothstep(48,117,z-0.16*x+9*broad)
	var datum := plain + north*4.4 + south*2.65
	var bluff := smoothstep(-0.09,0.67,broad+0.18*sin(0.026*x+0.035*z))*far
	datum += bluff*3.1
	var h := datum - marsh*0.66
	var stone := bluff*0.32
	for ledge: Vector4 in LEDGES:
		var delta := p-Vector2(ledge.x,ledge.y)
		if absf(delta.x)>ledge.z*1.3 or absf(delta.y)>ledge.w*2.6:
			continue
		var tangential := delta.x/ledge.z
		var bend := sin(ledge.x*0.41)*0.46*delta.x + 0.18*ledge.w*sin(tangential*5.0)
		var d := Vector2(tangential,(delta.y+bend)/ledge.w).length()
		var shelf := 1.0-smoothstep(0.12,1.18,d+grit*0.32+broad*0.21)
		h += shelf*(1.38+0.61*grit+0.6*broad)
		stone = maxf(stone,shelf)
	var grade := roads(p)
	var pad := 0.0
	for point: Vector2 in POSTS:
		pad = maxf(pad,1.0-smoothstep(3.8,8.0,p.distance_to(point)))
	h += broad*(0.14+0.31*(north+south))
	h = lerpf(h,datum,grade*0.93)
	h = (h*relief+roughness*grit*(1.0-grade))*(1.0-pad)
	return Vector3(h,stone*(1.0-grade),marsh*(1.0-grade))

## Сдвинутое дно, обрывистая губа с одной стороны, пологий шлейф с другой.
func damage(delta: Vector2, scar: Vector4) -> Vector3:
	var v := delta.rotated(scar.w)/scar.z
	v.y *= 1.21
	var a := v.angle()
	var n := noise.get_noise_2d(delta.x*5,delta.y*5)
	var d := v.length()*(1.0+0.12*sin(3*a)+0.085*cos(7*a+scar.w)+n*0.16)
	var center := 1.0-smoothstep(0.23,0.97,d+0.09*v.x)
	var lip := (1.0-smoothstep(0.0,0.31,absf(d-0.94)))*clampf(0.5+0.39*v.x+0.22*sin(5*a)+n,0,1)
	var spray := (1.0-smoothstep(0.8,1.65,v.length()))*smoothstep(0.64,1.0,d)
	spray *= clampf(0.37+0.3*sin(13*a)+0.23*cos(23*a)+n,0,1)
	var lift := scar.z*(-0.15*center+0.085*lip+0.064*spray)
	return Vector3(lift+0.16*n*center,clampf(center+lip*0.34,0,1),minf(1,lip+spray))

func height(x: float, z: float) -> float:
	var u := clampf((x+HALF)/STEP,0,N-1)
	var v := clampf((z+HALF)/STEP,0,N-1)
	var col := mini(int(u),N-2)
	var row := mini(int(v),N-2)
	var i := row*N+col
	return lerpf(lerpf(heights[i],heights[i+1],u-col),
		lerpf(heights[i+N],heights[i+N+1],u-col),v-row)

func mask(x: float,z: float) -> Color:
	return masks[clampi(roundi(z)+HALF,0,N-1)*N+clampi(roundi(x)+HALF,0,N-1)]
