extends MeshInstance3D

const Field = preload("res://world/field.gd")
const N = Field.N
const STEP = Field.STEP

func build(field: Field) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	points.resize(N*N)
	normals.resize(N*N)
	indices.resize(6*(N-1)*(N-1))
	var h := field.heights
	var k := 0
	for z in N:
		for x in N:
			var i := z*N+x
			points[i] = Vector3(x*STEP-Field.HALF,h[i],z*STEP-Field.HALF)
			normals[i] = Vector3(h[i-1]-h[i+1] if x>0 and x<N-1 else 0,
				2*STEP, h[i-N]-h[i+N] if z>0 and z<N-1 else 0).normalized()
			if x < N-1 and z < N-1:
				indices[k] = i
				indices[k+1] = i+1
				indices[k+2] = i+N
				indices[k+3] = i+1
				indices[k+4] = i+N+1
				indices[k+5] = i+N
				k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = field.masks
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	if not material_override:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://view/soil.gdshader")
		mat.set_shader_parameter("mineral",preload("res://assets/mineral.png"))
		var noise := FastNoiseLite.new()
		noise.frequency = 0.045
		var tex := NoiseTexture2D.new()
		tex.noise = noise
		tex.seamless = true
		mat.set_shader_parameter("grain", tex)
		material_override = mat
