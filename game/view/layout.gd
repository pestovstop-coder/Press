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

func place(p: Vector2, angle := 0.0) -> void:
	kit.at(Vector3(p.x,field.height(p.x,p.y),p.y),angle)

func build(data: Field, density: float, grain: Texture2D) -> void:
	for child in get_children():
		child.free()
	lights.clear()
	field = data
	var contact := Contact.new()
	kit = Kit.new()
	kit.rng.seed = data.map_seed + 1
	for p: Vector2 in Field.POSTS:
		place(p)
		kit.position_module()
		contact.stamp(p,Vector2(3.0,2.0),2.3,0.0)
		contact.stamp(p+Vector2(0,-1.7),Vector2(3.1,0.28),1.25,0.9)
		for side in [-1,1]:
			contact.stamp(p+Vector2(side*2.83,0),Vector2(0.27,1.88),0.97,0.88)
		var lamp := OmniLight3D.new()
		lamp.position = kit.frame.origin+Vector3(-2.51,1.62,1.62)
		lamp.light_color = Color("ffa657")
		lamp.omni_range = 5.2
		add_child(lamp)
		lights.append(lamp)
	if density>0:
		_scatter(density,contact)
	contact_map = contact.bake()
	bulb = kit.upload(self,grain)
	layout_hash = hash(kit.batches)
	kit.batches.clear()

func _clear(p: Vector2, margin: float) -> bool:
	for post: Vector2 in field.POSTS:
		var offset := (p-post).abs()
		if offset.x<3.36+margin and offset.y<2.35+margin:
			return false
	return true

func _scatter(density: float,contact: Contact) -> void:
	var rng := kit.rng
	# Переключение повреждений сохраняет последовательность для гряд и обочин.
	for c: Vector4 in field.SCARS:
		for j in int(31*density):
			var a := rng.randfn(-c.w,0.85)
			var p := Vector2(c.x,c.y)+Vector2.from_angle(a)*c.z*rng.randf_range(0.92,1.45)
			if not _clear(p,0.5):
				continue
			var w := rng.randf_range(0.11,0.47)
			if not field.craters.has(c):
				continue
			place(p,a)
			kit.part(Vector3.ZERO,Vector3(w,w*0.54,w*0.68),Color("645346"),Vector3(0,0,0.31),"stone")
	for ledge: Vector4 in field.LEDGES:
		for i in int(ledge.z*0.63*density):
			var t := rng.randf_range(-0.74,0.74)
			var bend := sin(ledge.x*0.41)*0.46*t*ledge.z + 0.18*ledge.w*sin(t*5.0)
			var p := Vector2(ledge.x,ledge.y)+Vector2(t*ledge.z,-bend+rng.randfn(0,ledge.w*0.36))
			if field.roads(p)>0.0 or not _clear(p,3.8):
				continue
			place(p,rng.randf_range(0.12,0.55))
			var size := rng.randf_range(0.44,3.36)*(1.0-absf(t)*0.7)
			kit.part(Vector3.ZERO,Vector3(size*1.78,size*0.71,size),Color("565153"),Vector3(0.24,0,-0.19),"stone")
			contact.stamp(p,Vector2(size*0.41,size*0.28),size*0.61,0.74)
			for j in range(5):
				var s := size*rng.randf_range(0.1,0.46)
				var offset := Vector2(rng.randfn(0,1.23),rng.randfn(0,0.87))
				if not _clear(p+offset,s):
					continue
				place(p+offset,0.34)
				kit.part(Vector3.ZERO,Vector3(s*1.7,s,s*0.83),Color("5c5653"),Vector3(0.26,0,0.15),"stone")
		for i in int(4*density):
			var p := Vector2(ledge.x,ledge.y+ledge.w*0.56)+Vector2(rng.randfn(0,1.9),rng.randfn(0,0.75))
			if not _clear(p,1.3):
				continue
			place(p)
			kit.fronds(rng.randf_range(0.54,1.3))
	_banks(density)
	_verge(density)

func _banks(density: float) -> void:
	var rng := kit.rng
	# Рваные полосы по контуру низины, сухие островки на террасах.
	for i in int(3150*density):
		var x := rng.randf_range(-126,126)
		var p := Vector2(x,field.channel(x)+rng.randf_range(-10,10))
		if absf(p.y)>126 or field.roads(p)>0.21:
			continue
		var m := field.mask(p.x,p.y)
		var cover := field.noise.get_noise_2d(x*1.6,p.y*1.6)
		if m.g<0.24 or m.g>0.83 or m.r>0.57 or cover<0.04:
			continue
		var hue := Color("808056") if m.g>0.47 else Color("96815e")
		for j in 6:
			var q := p+Vector2(rng.randfn(0,0.61),rng.randfn(0,0.46))
			if not _clear(q,0.82):
				continue
			var angle := rng.randf()*TAU
			var s := rng.randf_range(0.44,1.14)
			var size := Vector3(s,s*rng.randf_range(0.6,1.35),s)
			var tint := hue.darkened(rng.randf()*0.43)
			if field.mask(q.x,q.y).b>0.15:
				continue
			place(q,angle)
			kit.part(Vector3.ZERO,size,tint,Vector3.ZERO,"sedge")
	for center in [Vector2(-24,1),Vector2(-7,15),Vector2(23,-5),Vector2(13,17),Vector2(-48,-34),Vector2(53,21)]:
		for j in int(96*density):
			var p: Vector2 = center+Vector2(rng.randfn(0,3.8),rng.randfn(0,1.32))
			if field.roads(p)>0.1 or not _clear(p,0.72):
				continue
			var angle := rng.randf()*TAU
			var size := Vector3.ONE*rng.randf_range(0.33,1.0)
			var tint := Color("8c7456").darkened(rng.randf()*0.48)
			if field.mask(p.x,p.y).b>0:
				continue
			place(p,angle)
			kit.part(Vector3.ZERO,size,tint,Vector3.ZERO,"sedge")

func _verge(density: float) -> void:
	var rng := kit.rng
	for z in [-95,-61,-28,-5,7,32,55,93]:
		var side := -1 if z%2 else 1
		var middle := rng.randf_range(3.9,4.7)
		for i in int(density*25):
			var y := rng.randfn(z,1.16)
			var p := Vector2(field.highway(y)+side*rng.randfn(middle,0.32),y)
			place(p,rng.randf()*TAU)
			if not _clear(p,0.41):
				continue
			var s := rng.randf_range(0.05,0.23)
			kit.part(Vector3.ZERO,Vector3(s*1.38,s*0.61,s),Kit.CEMENT,Vector3(0,0,0.2),"stone")
	# Старые дорожные маркеры. Несколько отсутствуют у разбитого съезда.
	for z in [-71,-54,-37,-20,-3,31,48,65,82]:
		var p := Vector2(field.highway(z)+4.12,z)
		if not _clear(p,0.21):
			continue
		place(p)
		kit.part(Vector3(0,0.36,0),Vector3(0.18,0.94,0.18),Kit.STEEL)
		kit.part(Vector3(0,0.73,0),Vector3(0.2,0.18,0.2),Kit.PAINT)
		kit.part(Vector3(0,0.56,0),Vector3(0.2,0.09,0.2),Kit.LIGHT)
