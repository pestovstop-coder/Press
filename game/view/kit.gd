extends RefCounted
## Модули в локальных метрах. Последняя стадия объединяет детали по типу сетки.
const STEEL := Color("414543")
const TAR := Color("242624")
const RUST := Color("904932")
const PAINT := Color("d18a37")
const CEMENT := Color("898477")
const LIGHT := Color("c2ba9e")
const WOOD := Color("654936")
const KHAKI := Color("958363")
const MOSS := Color("525746")
var batches := {}
var frame := Transform3D.IDENTITY
var rng := RandomNumberGenerator.new()
var lamps: Array[Vector3] = []
var count := 0

func at(point: Vector3, yaw := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP,yaw), point)

func part(pos: Vector3, size: Vector3, tint: Color, angles := Vector3.ZERO, shape := "box") -> void:
	if not batches.has(shape):
		batches[shape] = []
	var transform := Transform3D(Basis.from_euler(angles).scaled_local(size),pos)
	batches[shape].append([frame * transform,tint.srgb_to_linear()])
	count += 1

func tube(x: float, y: float, z: float, d: float, h: float, col: Color) -> void:
	part(Vector3(x,y,z), Vector3(d,h,d), col, Vector3.ZERO, "tube")

func wall() -> void:
	part(Vector3(0,0.28,0),Vector3(3.9,0.8,1.1),CEMENT)
	part(Vector3(0,1.1,0),Vector3(3.85,1.4,0.58),CEMENT.lightened(0.09))
	for x in [-1.6,1.6]:
		part(Vector3(x,0.95,0),Vector3(0.21,1.95,0.8),STEEL)
		part(Vector3(x,1.6,0),Vector3(0.23,0.31,0.83),PAINT)

func bags() -> void:
	for row in 3:
		for i in 5-row%2:
			var p := Vector3((i-2+0.5*(row%2))*0.79, 0.13+row*0.245, 0.04*row)
			part(p, Vector3(1,0.41,0.81), KHAKI.darkened(rng.randf()*0.22),
				Vector3(0,rng.randf_range(-0.15,0.15),0), "bag")

func obstacle() -> void:
	for angle in [-0.8,0.8]:
		part(Vector3(0,0.78,0),Vector3(0.21,2.7,0.2),STEEL,Vector3(0,0,angle))
	part(Vector3(0,0.78,0),Vector3(0.22,0.22,2.4),RUST)
	part(Vector3(0,0.8,0),Vector3(0.45,0.48,0.43),TAR)

func bunker() -> void:
	part(Vector3(0,0.5,0),Vector3(8.8,1.9,5.9),CEMENT)
	part(Vector3(0,1.82,0),Vector3(7.5,0.92,4.9),TAR)
	for x in [-3.6,-1.15,1.15,3.6]:
		part(Vector3(x,1.85,0),Vector3(0.7,1.3,5.8),CEMENT)
	part(Vector3(0,2.6,0),Vector3(9.4,0.88,6.6),CEMENT)
	part(Vector3(0,3.08,0),Vector3(8.9,0.14,6.1),MOSS)
	for x in [-4.25,4.25]:
		part(Vector3(x,1.1,0),Vector3(0.8,2.7,6.3),CEMENT.darkened(0.14))
	for i in 7:
		part(Vector3(-2.9+i*0.21,3.24,1.4),Vector3(0.14,0.17,1.1),STEEL)
	tube(2.4,3.27,-1,1.5,0.32,TAR)
	tube(2.4,3.45,-1,1.24,0.1,STEEL)
	part(Vector3(0,2.62,3.31),Vector3(3.4,0.29,0.03),PAINT)

	for x in [-4.12,4.12]:
		part(Vector3(x,3.2,0),Vector3(0.24,0.19,6.12),STEEL)
	for z in [-2.7,2.7]:
		part(Vector3(0,3.22,z),Vector3(8.7,0.21,0.18),STEEL)
	for i in 12:
		part(Vector3(-3.7+i*0.25,3.19,-1.7),Vector3(0.13,0.08,0.86),PAINT,Vector3(0,-0.48,0))

func crate() -> void:
	part(Vector3(0,0.52,0),Vector3(1.33,1.04,1.06),WOOD)
	for x in [-0.48,0.48]:
		part(Vector3(x,0.54,0),Vector3(0.13,1.1,1.12),STEEL)
	for z in [-0.45,0.45]:
		part(Vector3(0,1.06,z),Vector3(1.34,0.09,0.125),KHAKI)

func container(color: Color) -> void:
	part(Vector3(0,1.26,0),Vector3(6,2.52,2.5),color.darkened(0.18))
	for i in 17:
		part(Vector3(-2.8+0.35*i,2.54,0),Vector3(0.14,0.09,2.43),color)
		part(Vector3(-2.8+0.35*i,1.26,0),Vector3(0.18,2.46,2.6),color)
	for y in [0.1,2.5]:
		part(Vector3(0,y,0),Vector3(6.14,0.17,2.68),STEEL)
	for x in [-2.96,2.96]:
		for z in [-1.18,1.18]:
			part(Vector3(x,1.3,z),Vector3(0.2,2.62,0.21),STEEL)
	for z in [-0.6,0.6]:
		part(Vector3(3.05,1.3,z),Vector3(0.08,2.35,0.09),LIGHT)
	part(Vector3(-2,1.81,1.32),Vector3(1.05,0.36,0.04),LIGHT)

func generator() -> void:
	part(Vector3(0,0.18,0),Vector3(3.6,0.4,2.1),TAR)
	part(Vector3(0,0.99,0),Vector3(3.2,1.45,1.85),PAINT)
	for i in 8:
		part(Vector3(-1.3+i*0.18,1,0),Vector3(0.1,0.96,1.91),STEEL)
	tube(1.2,2,0.5,0.28,1.5,TAR)
	part(Vector3(0,1.8,0),Vector3(3.4,0.18,2),STEEL)

func tower() -> void:
	for x in [-1.45,1.45]:
		for z in [-1.45,1.45]:
			part(Vector3(x,3.9,z),Vector3(0.26,8.4,0.26),STEEL)
		for a in [-0.43,0.43]:
			part(Vector3(x,3.5,0),Vector3(0.18,7.5,0.18),RUST,Vector3(a,0,0))
	part(Vector3(0,7,0),Vector3(4.5,0.4,4.5),TAR)
	part(Vector3(0,7.78,0),Vector3(3.82,1.2,3.82),MOSS)
	part(Vector3(0,8.85,0),Vector3(3.68,0.96,3.68),TAR)
	part(Vector3(0,9.45,0),Vector3(4.56,0.28,4.56),RUST)
	for i in 12:
		part(Vector3(i*0.37-2,9.62,0),Vector3(0.12,0.09,4.49),RUST.darkened(0.35))
	for x in [-1.76,1.76]:
		for z in [-1.76,1.76]:
			part(Vector3(x,8.85,z),Vector3(0.24,1.12,0.24),STEEL)
	for i in 15:
		part(Vector3(0,i*0.46,1.5),Vector3(0.84,0.08,0.12),CEMENT)
	for x in [-0.4,0.4]:
		part(Vector3(x,3.5,1.5),Vector3(0.08,7,0.12),STEEL)

func mast() -> void:
	for i in 4:
		tube(0,1.8+3.6*i,0,0.54-i*0.1,3.6,STEEL if i%2==0 else RUST)
		part(Vector3(0,3.5+3.6*i,0),Vector3(3.2-i*0.58,0.16,0.16),LIGHT)
	for x in [-1.25,1.25]:
		tube(x,11.3,0,0.12,3,STEEL)
	tube(0,14.55,0,0.24,0.3,PAINT)

func floodlight() -> void:
	tube(0,3,0,0.19,6,STEEL)
	tube(0,0.42,0,0.55,1.1,PAINT)
	part(Vector3(0,6,0),Vector3(1.8,1.04,0.44),STEEL,Vector3(0.5,0,0))
	for x in [-0.43,0.43]:
		part(Vector3(x,5.87,0.24),Vector3(0.71,0.82,0.08),LIGHT,Vector3(0.5,0,0),"bulb")
	lamps.append(frame * Vector3(0,5.55,0.64))

func refinery() -> void:
	part(Vector3(0,0.15,0),Vector3(17,0.68,13),CEMENT)
	for x in [-4,3]:
		tube(x,4,0,6,8,STEEL)
		for y in [0.6,3.2,6.8,8.1]:
			tube(x,y,0,6.23,0.38,RUST if y<7 else CEMENT)
		tube(x,8.4,0,1.8,0.48,TAR)
		tube(x,3.8,3.4,0.56,7.6,PAINT)
	for i in 8:
		tube(6.5,1.4+i*2.8,-4.6,2.25-i*0.11,2.8,RUST if i%2 else CEMENT)
	tube(6.5,22.43,-4.6,1.36,0.09,TAR)
	for y in [2,3]:
		part(Vector3(0,y,4.1),Vector3(0.54,16,0.54),RUST,Vector3(0,0,PI/2),"tube")

func ruins() -> void:
	for i in 6:
		var h := rng.randf_range(1.2,5.1)
		part(Vector3(i*2-5,h/2-0.4,0),Vector3(0.44,h,0.54),STEEL,Vector3(0,0,rng.randf_range(-0.35,0.35)))
	part(Vector3(0,1.1,1.1),Vector3(9,0.26,3.8),RUST,Vector3(0.56,0,0.23))

func upload(parent: Node3D, grain: Texture2D) -> StandardMaterial3D:
	var material := ShaderMaterial.new()
	material.shader = preload("res://view/patina.gdshader")
	material.set_shader_parameter("grain",grain)
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = LIGHT
	bulb.emission_enabled = true
	bulb.emission = Color("ffce83")
	for shape in batches:
		var mesh: PrimitiveMesh
		match shape:
			"tube":
				mesh = CylinderMesh.new()
				mesh.radial_segments = 16
				mesh.height = 1.0
				mesh.rings = 1
			"bag", "stone":
				mesh = SphereMesh.new()
				mesh.height = 1.0
				mesh.radial_segments = 8 if shape=="bag" else 5
				mesh.rings = 4 if shape=="bag" else 2
			_:
				mesh = BoxMesh.new()
		mesh.material = bulb if shape=="bulb" else material
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = batches[shape].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[shape][i][0])
			mm.set_instance_color(i,batches[shape][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		parent.add_child(node)
	return bulb
