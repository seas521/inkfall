extends MeshInstance2D
## Paired vertices prevent self-intersections as the wings close or open.
func _init(shader: Shader, layer: int) -> void:
	z_index = layer
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material = mat
	mesh = ArrayMesh.new()

func param(key: StringName, value: Variant) -> void:
	material.set_shader_parameter(key,value)

func strip(a: PackedVector2Array,b: PackedVector2Array, travel := PackedFloat32Array()) -> void:
	mesh.clear_surfaces()
	if a.size()<2:
		return
	var vertices := PackedVector2Array()
	var coords := PackedVector2Array()
	for i in a.size():
		var u := float(i)/(a.size()-1) if travel.is_empty() else travel[i]
		vertices.append(a[i])
		vertices.append(b[i])
		coords.append(Vector2(u,0))
		coords.append(Vector2(u,1))
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = vertices
	buffers[Mesh.ARRAY_TEX_UV] = coords
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,buffers)

