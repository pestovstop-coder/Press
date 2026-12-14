extends Node3D
const Contact = preload("res://view/contact.gd")
const Kit = preload("res://view/kit.gd")
const Field = preload("res://world/field.gd")
var kit: Kit
var layout_hash: int
var field: Field
var bulb: StandardMaterial3D
var contact_map: ImageTexture
var lights: Array[OmniLight3D] = []

func place(x: float, z: float, angle := 0.0) -> void:
	kit.at(Vector3(x,field.height(x,z),z),angle)

func build(data: Field, density: float, grain: Texture2D) -> void:
	for child in get_children():
		child.free()
	lights.clear()
	field = data
	var contact := Contact.new()
	kit = Kit.new()
	kit.rng.seed = data.map_seed + 1
	for p in Field.POSTS:
		place(p.x,p.y)
		kit.bunker()
		contact.stamp(p,Vector2(4.61,3.21),2.16,0.96)
		_add_light(kit.frame.origin+Vector3(-3.9,2.22,3.7),5.4)
		_add_light(kit.frame.origin+Vector3(3.9,2.22,3.7),5.4)
		var stencil := Label3D.new()
		stencil.text = "У 12"
		stencil.font_size = 96
		stencil.pixel_size = 0.013
		stencil.outline_size = 0
		stencil.modulate = Color("c2ba94")
		stencil.rotation.x = -PI/2
		stencil.position = kit.frame.origin + Vector3(0,3.15,0.67)
		add_child(stencil)
	for p in [Vector2(-20,5),Vector2(-6,1),Vector2(23,5),Vector2(-49,34)]:
		for i in 3:
			place(p.x+(i%2)*1.5,p.y+floori(i/2.0)*1.25,0.04*i)
			kit.crate()
			contact.stamp(Vector2(kit.frame.origin.x,kit.frame.origin.z),Vector2(0.65,0.53),0.97,0.94)
	for p in [Vector2(-19,-1),Vector2(4,4),Vector2(-33,23),Vector2(25,9),Vector2(44,27),Vector2(-5,41)]:
		place(p.x,p.y,0.4)
		kit.floodlight()
		contact.stamp(p,Vector2.ONE*0.19,1.27,0.9)
		_add_light(kit.lamps.back(),11)
	contact_map = contact.bake()
	for line in Field.LINES:
		for i in range(1,line.size()):
			_dress_line(line[i-1],line[i])
	_scatter(density)
	bulb = kit.upload(self,grain)
	layout_hash = hash(kit.batches)
	kit.batches.clear()

func _add_light(p: Vector3, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = Color("ffa65b")
	lamp.omni_range = radius
	lamp.omni_attenuation = 0.94
	add_child(lamp)
	lights.append(lamp)

func _dress_line(a: Vector2, b: Vector2) -> void:
	var dir := (b-a).normalized()
	var normal := dir.orthogonal()
	var yaw := -dir.angle()
	for i in int(a.distance_to(b)):
		var p := a + dir * (i+0.5)
		if field.mask(p.x,p.y).b > 0.15:
			continue
		place(p.x,p.y,yaw)
		kit.part(Vector3(0,0.04,0),Vector3(1.02,0.46,1.37),Kit.WOOD)
		for side in [-1,1]:
			for y in [0.46,0.98,1.51]:
				kit.part(Vector3(0,y,side*0.82),Vector3(1.08,0.5,0.2),Kit.WOOD)
			kit.part(Vector3(0,1.04,side*0.69),Vector3(0.13,2.14,0.17),Kit.STEEL)
			kit.part(Vector3(0,1.83,side*0.81),Vector3(1.01,0.13,0.29),Kit.STEEL)
		if i==5 and absf(dir.x)>0.9:
			kit.part(Vector3(0,2.14,-0.75),Vector3(0.13,0.76,0.13),Kit.STEEL)
			_add_light(kit.frame * Vector3(0,2.7,-0.58),3.7)
			kit.part(Vector3(0,2.56,-0.75),Vector3(0.2,0.21,0.2),Kit.LIGHT,Vector3.ZERO,"bulb")
		if i%4==2 and i+2 <= a.distance_to(b) and kit.rng.randf()>0.48:
			p += normal * 1.94
			place(p.x,p.y,yaw)
			kit.bags()

func _rock(p: Vector2, width: float, color: Color) -> void:
	var rng := kit.rng
	place(p.x,p.y,rng.randf()*TAU)
	var size := Vector3(width,width*rng.randf_range(0.43,0.96),width*0.72)
	kit.part(Vector3.ZERO,size,color,Vector3(rng.randf(),0,0.32),"stone")

func _scatter(density: float) -> void:
	var rng := kit.rng
	var stone := Color("534b46")
	for c in field.craters:
		var azimuth := rng.randf()*TAU
		# Ограничиваем число камней при нагрузочных настройках.
		var budget := minf(1.0,36.0/field.craters.size())
		for j in int(c.z*29*density*budget):
			var angle := azimuth+rng.randfn(0,1.76)
			var radius := c.z*rng.randf_range(0.64,1.54)
			var p := Vector2(c.x,c.y) + Vector2.from_angle(angle)*radius
			var size: float = 0.10+pow(rng.randf(),3)*0.64
			_rock(p,size,stone.lightened(rng.randf_range(0.0,0.20)))
	for line in Field.LINES:
		for i in range(1,line.size()):
			var a: Vector2 = line[i-1]
			var b: Vector2 = line[i]
			for j in int(4*a.distance_to(b)*density):
				var p := a.lerp(b,rng.randf())+(b-a).normalized().orthogonal()*rng.randf_range(2,3.4)
				_rock(p,rng.randf_range(0.18,0.72),stone)
	# Осыпь вдоль технологической дороги и разбитые обочины.
	for i in int(130*density):
		var z := rng.randf_range(-120,120)
		var x := field.highway(z)+rng.randf_range(3.6,5.4)*signf(rng.randf_range(-1,1))
		for j in 9:
			var p := Vector2(x+rng.randfn(0,0.37),z+rng.randfn(0,0.9))
			_rock(p,rng.randf_range(0.09,0.41),stone.darkened(rng.randf()*0.43))
	for center: Vector2 in field.OUTCROPS:
		for j in int(67*density):
			var p := center + Vector2(rng.randfn(0,2.6),rng.randfn(0,1.35))
			_rock(p,rng.randf_range(0.23,2.52),stone.darkened(rng.randf()*0.66))
		for j in int(6*density):
			var p := center + Vector2(rng.randfn(0,1.6),rng.randfn(0,0.67))
			place(p.x,p.y,rng.randf()*TAU)
			kit.fronds(rng.randf_range(0.5,1.64))
	for i in int(88*density):
		var center := Vector2(rng.randf_range(-120,120),rng.randf_range(-120,120))
		var burnt := i%4==0
		for j in 17:
			var p := center+Vector2(rng.randfn(0,2.6),rng.randfn(0,1.5))
			var m := field.mask(p.x,p.y)
			if m.r>0.1 or m.g>0 or (absf(p.x)<52 and p.y>-12 and p.y<49):
				continue
			place(p.x,p.y,rng.randf()*TAU)
			var s := rng.randf_range(0.18,0.96)
			if burnt:
				kit.part(Vector3(0,s*0.55,0),Vector3(0.08,s*1.6,0.09),Kit.TAR,Vector3(0,0,0.24))
				kit.part(Vector3(-0.4*s,s,0),Vector3(0.07,s,0.07),Kit.WOOD,Vector3(0,0,0.87))
			elif j%4==0:
				kit.part(Vector3.ZERO,Vector3(s,0.22,s*0.34),Kit.RUST.darkened(0.33),Vector3(0,0,0.37))
			else:
				_rock(p,s,stone.darkened(rng.randf()*0.5))
