extends Node3D
const Kit = preload("res://view/kit.gd")
const Field = preload("res://world/field.gd")
var kit: Kit
var layout_hash: int
var field: Field
var bulb: StandardMaterial3D
var lights: Array[OmniLight3D] = []

func place(x: float, z: float, angle := 0.0) -> void:
	kit.at(Vector3(x,field.height(x,z),z),angle)

func build(data: Field, density: float, grain: Texture2D) -> void:
	for child in get_children():
		child.free()
	lights.clear()
	field = data
	kit = Kit.new()
	kit.rng.seed = data.map_seed + 1
	for p in [Vector2(-13,2),Vector2(29,3),Vector2(-44,29)]:
		place(p.x,p.y)
		kit.bunker()
		var stencil := Label3D.new()
		stencil.text = "У 12"
		stencil.font_size = 96
		stencil.pixel_size = 0.013
		stencil.outline_size = 0
		stencil.modulate = Color("c2ba94")
		stencil.rotation.x = -PI/2
		stencil.position = kit.frame.origin + Vector3(0,3.17,0.67)
		add_child(stencil)
	for p in [Vector2(-23,4),Vector2(36,7),Vector2(-56,35)]:
		place(p.x,p.y)
		kit.tower()
	place(-7,6)
	kit.mast()
	for p in [Vector2(-20,8),Vector2(-4,-0.5),Vector2(23,5),Vector2(51,29)]:
		for i in 3:
			place(p.x+(i%2)*1.5,p.y+floori(i/2.0)*1.25,0.04*i)
			kit.crate()
	place(-17,9)
	kit.generator()
	place(35,34)
	kit.refinery()
	place(-91,71,0.2)
	kit.refinery()
	for p in [Vector2(-54,-42),Vector2(39,-45),Vector2(72,-23),Vector2(-72,6)]:
		place(p.x,p.y,0.26)
		kit.ruins()
	for p in [Vector2(-2,3),Vector2(-2,6),Vector2(31,12),Vector2(49,33),Vector2(49,37),Vector2(-37,27)]:
		place(p.x,p.y)
		kit.container(Kit.RUST if p.y>5 else Kit.MOSS)
	for center in [Vector2(-11,11),Vector2(42,17),Vector2(44,46),Vector2(-54,24)]:
		for i in 4:
			place(center.x+i*4-6,center.y)
			kit.wall()
	for p in [Vector2(-19,-1),Vector2(4,4),Vector2(-33,23),Vector2(25,9),Vector2(44,27),Vector2(-5,41)]:
		place(p.x,p.y,0.4)
		kit.floodlight()
		var lamp := OmniLight3D.new()
		lamp.position = kit.lamps.back()
		lamp.light_color = Color("ffc47a")
		lamp.omni_range = 16
		lamp.omni_attenuation = 0.7
		add_child(lamp)
		lights.append(lamp)
	for line in Field.LINES:
		for i in range(1,line.size()):
			_dress_line(line[i-1],line[i])
	for x in range(-54,54,4):
		if abs(x-6) > 6 and kit.rng.randf()>0.23:
			var z := -15.0 + 1.4*sin(x*0.15)
			if field.mask(x,z).b < 0.2:
				place(x,z,kit.rng.randf())
				kit.obstacle()
	_scatter(density)
	bulb = kit.upload(self,grain)
	layout_hash = hash(kit.batches)
	kit.batches.clear()

func _dress_line(a: Vector2, b: Vector2) -> void:
	var dir := (b-a).normalized()
	var normal := dir.orthogonal()
	var yaw := -dir.angle()
	for i in int(a.distance_to(b)):
		var p := a + dir * (i+0.5)
		if field.mask(p.x,p.y).b > 0.15:
			continue
		place(p.x,p.y,yaw)
		kit.part(Vector3(0,0.08,0),Vector3(0.94,0.16,1.32),Kit.WOOD)
		for side in [-1,1]:
			kit.part(Vector3(0,0.74,side*0.89),Vector3(1,1.52,0.11),Kit.WOOD.darkened(0.21))
			kit.part(Vector3(0,0.83,side*0.8),Vector3(0.13,1.85,0.14),Kit.STEEL)
		if i%4==2 and i+2 <= a.distance_to(b) and kit.rng.randf()>0.31:
			p += normal * 1.85
			place(p.x,p.y,yaw)
			kit.bags()

func _scatter(density: float) -> void:
	var rng := kit.rng
	for c in field.craters:
		for j in int(14*density):
			var p := Vector2(c.x,c.y) + Vector2.from_angle(rng.randf()*TAU)*c.z*rng.randf_range(0.87,1.36)
			place(p.x,p.y,rng.randf()*TAU)
			kit.part(Vector3.ZERO,Vector3(0.62,0.36,0.37),Kit.TAR,Vector3(0,0,rng.randf()),"stone")
	for i in int(115*density):
		var center := Vector2(rng.randf_range(-119,119),rng.randf_range(-119,119))
		var burnt := i%3==0
		for j in 17:
			var p := center+Vector2(rng.randfn(0,3.3),rng.randfn(0,2.1))
			var m := field.mask(p.x,p.y)
			if m.r>0.1 or m.g>0 or (absf(p.x)<52 and p.y>-12 and p.y<49):
				continue
			place(p.x,p.y,rng.randf()*TAU)
			var s := rng.randf_range(0.18,1.26)
			if burnt:
				kit.part(Vector3(0,s*0.55,0),Vector3(0.13,s*1.6,0.14),Kit.TAR,Vector3(0,0,0.24))
				kit.part(Vector3(-0.4*s,s,0),Vector3(0.1,s,0.1),Kit.WOOD,Vector3(0,0,0.87))
			elif j%4==0:
				kit.part(Vector3.ZERO,Vector3(s,0.22,s*0.34),Kit.RUST,Vector3(0,0,0.37))
			else:
				kit.part(Vector3.ZERO,Vector3(s*1.6,s,s),Kit.CEMENT.darkened(rng.randf_range(0.2,0.6)),Vector3(s,0,0.43),"stone")
