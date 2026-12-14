extends MeshInstance3D
const Field = preload("res://world/field.gd")
const N = Field.N
const OUTER := 640
const PATCH := 9
const SUB := 4
var skirt := MeshInstance3D.new()
var points := PackedVector3Array()
var normals := PackedVector3Array()
var masks := PackedColorArray()
var indices := PackedInt32Array()

func build(field: Field) -> void:
	if not material_override:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://view/soil.gdshader")
		mat.set_shader_parameter("mineral",preload("res://assets/mineral.png"))
		mat.set_shader_parameter("meadow",preload("res://assets/ground037_alb_ht.png"))
		mat.set_shader_parameter("meadow_n",preload("res://assets/ground037_nrm_rgh.png"))
		mat.set_shader_parameter("strata",preload("res://assets/rock023_alb_ht.png"))
		mat.set_shader_parameter("strata_n",preload("res://assets/rock023_nrm_rgh.png"))
		mat.set_shader_parameter("loam",preload("res://assets/Ground048_1K-JPG_Color.jpg"))
		mat.set_shader_parameter("powder",preload("res://assets/Ground054_1K-JPG_Color.jpg"))
		mat.set_shader_parameter("pavement",preload("res://assets/Concrete020_1K-JPG_Color.jpg"))
		var tex := NoiseTexture2D.new()
		tex.noise = FastNoiseLite.new()
		tex.seamless = true
		mat.set_shader_parameter("grain",tex)
		material_override = mat
		add_child(skirt)
		skirt.material_override = mat
	var h := field.heights
	for z in N:
		for x in N:
			var i := z*N+x
			points.append(Vector3(x-Field.HALF,h[i],z-Field.HALF))
			normals.append(Vector3(h[i-1]-h[i+1] if x>0 and x<N-1 else 0,
				2,h[i-N]-h[i+N] if z>0 and z<N-1 else 0).normalized())
			masks.append(field.masks[i])
			if x<N-1 and z<N-1 and not _in_patch(x-Field.HALF,z-Field.HALF,field):
				_quad(i,i+1,i+N,i+N+1)
	for scar in field.craters:
		_patch(field,scar)
	var boundary := [points,masks,normals]
	mesh = _finish()
	_background(field,boundary)

func _quad(a: int,b: int,c: int,d: int) -> void:
	indices.append_array(PackedInt32Array([a,b,c,b,d,c]))

func _in_patch(x: int,z: int,field: Field) -> bool:
	for scar in field.craters:
		if absf(x+0.5-scar.x)<PATCH and absf(z+0.5-scar.y)<PATCH:
			return true
	return false

func _patch(field: Field, scar: Vector4) -> void:
	var start := points.size()
	var width := PATCH*2*SUB+1
	for z in width:
		for x in width:
			var local := Vector2(x,z)/SUB-Vector2.ONE*PATCH
			var p := Vector2(scar.x,scar.y)+local
			var i := start+z*width+x
			var edge := maxf(absf(local.x),absf(local.y))
			var sample := field.sample_at(p)
			var hit := field.damage(local,scar)
			var h := sample.x+hit.x
			if edge>PATCH-1:
				h = lerpf(h,field.height(p.x,p.y),edge-PATCH+1)
			points.append(Vector3(p.x,h,p.y))
			masks.append(Color(sample.y,sample.z,hit.y,hit.z))
			normals.append(Vector3.UP)
			if x<width-1 and z<width-1:
				_quad(i,i+1,i+width,i+width+1)
	for z in width:
		for x in width:
			var i := start+z*width+x
			if x==0 or z==0 or x==width-1 or z==width-1:
				var p := points[i]
				var base := (roundi(p.z)+Field.HALF)*N+roundi(p.x)+Field.HALF
				normals[i] = normals[base]
				masks[i] = masks[base]
			else:
				normals[i] = Vector3(points[i-1].y-points[i+1].y,2.0/SUB,
					points[i-width].y-points[i+width].y).normalized()

## Четыре расходящиеся полосы с общим внутренним контуром и растущим шагом.
func _background(field: Field, boundary: Array) -> void:
	for side in 4:
		var axis := Vector2.RIGHT.rotated(side*PI/2).round()
		var out := axis.orthogonal()
		_edge_row(boundary,axis,out)
		var start := points.size()
		var depth := 1
		while depth<=OUTER-Field.HALF:
			var r := Field.HALF+depth
			for j in N:
				var p := axis*(j-Field.HALF)*r/Field.HALF+out*r
				var i := points.size()
				var s := field.sample_at(p)
				points.append(Vector3(p.x,s.x,p.y))
				masks.append(Color(s.y,s.z,0,0))
				normals.append(Vector3.UP)
				if j>0:
					_quad(i-N-1,i-1,i-N,i)
			depth += 1 if depth<8 else (4 if depth<32 else 16)
		for i in range(start,points.size()-N):
			if i%N>0 and i%N<N-1:
				normals[i] = (points[i+1]-points[i-1]).cross(points[i+N]-points[i-N]).normalized()
	skirt.mesh = _finish()

func _edge_row(data: Array,axis: Vector2,out: Vector2) -> void:
	for j in N:
		var p := axis*(j-Field.HALF)+out*Field.HALF
		var i := (int(p.y)+Field.HALF)*N+int(p.x)+Field.HALF
		points.append(data[0][i])
		masks.append(data[1][i])
		normals.append(data[2][i])

func _finish() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = masks
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	points = PackedVector3Array()
	normals = PackedVector3Array()
	masks = PackedColorArray()
	indices = PackedInt32Array()
	return surface
