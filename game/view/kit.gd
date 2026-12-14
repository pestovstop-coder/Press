extends RefCounted
## Модули в локальных метрах. Последняя стадия объединяет детали по типу сетки.
const STEEL := Color("39393b")
const TAR := Color("242624")
const RUST := Color("904932")
const PAINT := Color("b28143")
const CEMENT := Color("666365")
const LIGHT := Color("c2ba9e")
const WOOD := Color("493d36")
const KHAKI := Color("655b4c")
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

func bags() -> void:
	for row in 3:
		for i in 5-row%2:
			var p := Vector3((i-2+0.5*(row%2))*0.79, 0.13+row*0.245, 0.04*row)
			part(p, Vector3(1,0.41,0.81), KHAKI.darkened(rng.randf()*0.22),
				Vector3(0,rng.randf_range(-0.15,0.15),0), "bag")

func bunker() -> void:
	# Единый силуэт для всех трёх точек. Фаска на свесе, утопленные панели.
	var plate := Color("55585b")
	part(Vector3(0,0.22,0),Vector3(9.25,1.08,6.42),TAR)
	part(Vector3(0,1.48,0),Vector3(8.64,2.4,5.84),STEEL)
	part(Vector3(0,2.62,0),Vector3(8.9,0.6,6.02),TAR)
	for i in 6:
		var x := (i-2.5)*1.44
		part(Vector3(x,2.99,0),Vector3(1.405,0.27,5.68),plate.lightened(0.016*(i%3)))
		for side in [-1,1]:
			part(Vector3(x,1.31,side*2.99),Vector3(1.38,1.43,0.24),plate)
			part(Vector3(x,2.26,side*2.99),Vector3(1.36,0.36,0.18),TAR)
			part(Vector3(x,2.78,side*3.0),Vector3(1.4,0.38,0.59),CEMENT,Vector3(0.66*side,0,0))
			for dx in [-0.52,0.52]:
				tube(x+dx,3.14,side*2.46,0.11,0.07,STEEL)
	for x in [-4.25,-2.83,0.0,2.83,4.25]:
		for side in [-1,1]:
			part(Vector3(x,1.36,side*3.11),Vector3(0.26,2.84,0.44),STEEL,Vector3(-0.09*side,0,0))
			part(Vector3(x,0.47,side*3.25),Vector3(0.39,0.84,0.54),TAR)
			part(Vector3(x,2.63,side*3.25),Vector3(0.24,0.17,0.16),PAINT)
	for x in [-4.41,4.41]:
		for z in [-2.04,0,2.04]:
			part(Vector3(x,1.52,z),Vector3(0.61,2.79,1.9),plate)
			part(Vector3(x,2.87,z),Vector3(0.52,0.35,1.9),CEMENT,Vector3(0,0,-signf(x)*0.69))
			part(Vector3(x*1.07,1.6,z),Vector3(0.06,1.43,1.55),STEEL)
	for i in 10:
		part(Vector3(-3.74+0.16*i,3.22,-1.34),Vector3(0.1,0.17,1.84),TAR)
	for i in 3:
		tube(2.84,3.19+i*0.13,-1.03,1.84-i*0.25,0.15,STEEL if i!=1 else TAR)
	for z in [-2.59,2.59]:
		part(Vector3(0,3.22,z),Vector3(8.6,0.14,0.15),STEEL)
	for i in 7:
		part(Vector3(-3.65+0.21*i,3.14,1.95),Vector3(0.11,0.025,0.65),PAINT,Vector3(0,-0.46,0))
	for x in [-3.94,3.94]:
		tube(x,4.21,-2.23,0.09,2.58,STEEL)
		tube(x,3.49,-2.23,0.24,0.73,TAR)
		part(Vector3(x,2.32,3.21),Vector3(0.58,0.11,0.11),LIGHT,Vector3.ZERO,"bulb")

func crate() -> void:
	part(Vector3(0,0.52,0),Vector3(1.33,1.04,1.06),WOOD)
	for x in [-0.48,0.48]:
		part(Vector3(x,0.54,0),Vector3(0.13,1.1,1.12),STEEL)
	for z in [-0.45,0.45]:
		part(Vector3(0,1.06,z),Vector3(1.34,0.09,0.125),KHAKI)

func floodlight() -> void:
	tube(0,2.4,0,0.13,4.8,STEEL)
	tube(0,0.31,0,0.52,0.88,TAR)
	for x in [-0.17,0.17]:
		tube(x,2.39,0,0.07,4.86,STEEL)
	for i in 10:
		part(Vector3(0,0.44*i+0.52,0),Vector3(0.39,0.063,0.13),STEEL)
	part(Vector3(0,4.87,0),Vector3(1.38,0.92,0.41),STEEL,Vector3(0.27,0,0))
	for x in [-0.41,0,0.41]:
		for y in [-0.18,0.18]:
			part(Vector3(x,4.82+y*0.96,0.24+y*0.27),Vector3(0.31,0.27,0.07),LIGHT,Vector3(0.27,0,0),"bulb")
	lamps.append(frame * Vector3(0,4.1,0.9))

func fronds(scale: float) -> void:
	for i in 9:
		var angle := rng.randf()*TAU
		var up := Vector3.UP.rotated(Vector3.FORWARD,rng.randf_range(0.1,1.08)).rotated(Vector3.UP,angle)
		var height := scale*rng.randf_range(0.55,1.52)
		var tint := Color("91372c").darkened(rng.randf()*0.53)
		part(up*height*0.42,Vector3(0.29*scale,height,0.14*scale),tint,
			Quaternion(Vector3.UP,up).get_euler(),"frond")

func upload(parent: Node3D, grain: Texture2D) -> StandardMaterial3D:
	var material := ShaderMaterial.new()
	material.shader = preload("res://view/patina.gdshader")
	material.set_shader_parameter("grain",grain)
	var slate := ShaderMaterial.new()
	slate.shader = preload("res://view/slate.gdshader")
	slate.set_shader_parameter("stone",preload("res://assets/rock023_alb_ht.png"))
	slate.set_shader_parameter("bump",preload("res://assets/rock023_nrm_rgh.png"))
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = LIGHT
	bulb.emission_enabled = true
	bulb.emission = Color("ffce83")
	for shape in batches:
		var clump: ArrayMesh
		var mesh: PrimitiveMesh
		match shape:
			"frond":
				mesh = CylinderMesh.new()
				mesh.top_radius = 0.0
				mesh.radial_segments = 5
				mesh.height = 1.0
				mesh.rings = 1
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
		if shape=="sedge":
			clump = _sedge_mesh()
			var sedge := ShaderMaterial.new()
			sedge.shader = preload("res://view/sedge.gdshader")
			clump.surface_set_material(0,sedge)
		else:
			mesh.material = bulb if shape=="bulb" else (slate if shape=="stone" else material)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = clump if clump else mesh
		mm.instance_count = batches[shape].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[shape][i][0])
			mm.set_instance_color(i,batches[shape][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		parent.add_child(node)
	return bulb

## Одна открытая с тыла П-образная секция. Высота панелей 1,1 м.
func position_module() -> void:
	for i in 10:
		var side := 0 if i<4 else (-1 if i<7 else 1)
		var p := Vector3((i-1.5)*1.48,0,-1.7) if side==0 else Vector3(2.83*side,0,((i-4)%3-1)*1.26+0.12)
		var rot := Vector3(0,0 if side==0 else PI/2,0)
		var width := 1.46 if side==0 else 1.24
		part(p+Vector3.UP*0.44,Vector3(width,1.16,0.48),CEMENT,rot)
		part(p+Vector3.UP*1.04,Vector3(width,0.14,0.58),STEEL,rot)
		part(p+Vector3.UP*0.13,Vector3(width,0.42,0.71),TAR,rot)
		for dx in [-0.48,0.48]:
			var foot := p+Vector3(width*dx,0.52,0).rotated(Vector3.UP,rot.y)
			part(foot,Vector3(0.13,1.23,0.61),STEEL,rot)
			part(foot+Vector3.UP*0.37,Vector3(0.14,0.17,0.64),PAINT,rot)
	tube(-2.83,1.2,1.7,0.17,0.78,STEEL)
	part(Vector3(-2.83,1.62,1.7),Vector3(0.24,0.18,0.24),LIGHT,Vector3.ZERO,"bulb")

## Сложенная веером куртина. Один и тот же меш повторяется с разным разворотом.
func _sedge_mesh() -> ArrayMesh:
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = 49
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 23:
		var azimuth := i*2.39996
		var axis := Vector3(cos(azimuth),0,sin(azimuth))
		var base := axis*local_rng.randf_range(0.01,0.36)-Vector3.UP*0.08
		var tip := axis*local_rng.randf_range(0.16,0.64)+Vector3.UP*local_rng.randf_range(0.24,0.82)
		var width := axis.cross(Vector3.UP)*local_rng.randf_range(0.021,0.064)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(base-width)
		st.set_uv(Vector2.DOWN)
		st.add_vertex(tip)
		st.set_uv(Vector2.RIGHT)
		st.add_vertex(base+width)
	st.generate_normals()
	return st.commit()
