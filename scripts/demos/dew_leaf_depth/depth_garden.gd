extends Node2D
## Orthographic pass in world pixels. The active character, hood contact,
## glowing rim, stems and the spill sheets keep the original 2D animation.
const Water := preload("depth_water.gd")
const Basin := preload("basin.gd")
const Garden := preload("../dew_leaf/garden.gd")
const WIDTH := 161
const SIZE := Vector2i(1000,600)
const CENTER := Vector2(1120,500)
const VIEW_SINE := .34
var target := SubViewport.new()
var surfaces: Array[ShaderMaterial] = []
var fields: Array[ImageTexture] = []
var pixels := PackedFloat32Array()
var spore_materials: Array[ShaderMaterial] = []
var body := AnimatableBody3D.new()
var collision := CollisionShape3D.new()
@onready var garden: Garden = get_parent()

func _ready() -> void:
	z_index = -6
	for line in garden.waterlines:
		line.material.shader = preload("submerged.gdshader")
	for j in garden.falls.size():
		var fall := garden.falls[j]
		fall.material.shader = preload("spring.gdshader") if j==0 else preload("cascade.gdshader")
		fall.param("seed",float(j))
	target.size = SIZE*3/2
	target.transparent_bg = true
	target.own_world_3d = true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(target)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SIZE.y
	camera.far = 2200
	camera.rotation.x = -asin(VIEW_SINE)
	camera.position = Vector3(CENTER.x,-CENTER.y/cos(camera.rotation.x),0)+camera.basis.z*1000
	target.add_child(camera)
	var composite := Sprite2D.new()
	composite.texture = target.get_texture()
	composite.position = CENTER
	composite.scale = Vector2.ONE*(2./3.)
	composite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(composite)
	body.sync_to_physics = false
	body.add_child(collision)
	target.add_child(body)
	pixels.resize(WIDTH*(Basin.NZ+1)*4)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2,2)
	mesh.subdivide_width = 191
	mesh.subdivide_depth = 39
	for k in 2:
		garden.pools[k].hide()
		garden.backs[k].hide()
		var tex := ImageTexture.create_from_image(Image.create_empty(WIDTH,Basin.NZ+1,false,Image.FORMAT_RGBAF))
		fields.append(tex)
		for wet in [false,true]:
			var surface := MeshInstance3D.new()
			surface.mesh = mesh
			surface.custom_aabb = AABB(Vector3(620,-1000,-100),Vector3(1000,1000,200))
			var mat := ShaderMaterial.new()
			mat.shader = preload("cup.gdshader") if wet else preload("leaf.gdshader")
			mat.render_priority = 1 if wet else 0
			mat.set_shader_parameter("field",tex)
			mat.set_shader_parameter("lower",k==1)
			surface.material_override = mat
			surfaces.append(mat)
			target.add_child(surface)
		garden.waterlines[k].param("field",tex)
		garden.waterlines[k].param("lower",k==1)
		_batch_spores(k,tex)
	garden.spores.clear()
	_process(0)

# Static quads, one draw per blade. Sample its deformed back edge on
# the GPU instead of walking the splines and tessellating 1350 dots.
func _batch_spores(k: int, field: ImageTexture) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("spores.gdshader")
	mat.set_shader_parameter("field",field)
	mat.set_shader_parameter("lower",k==1)
	spore_materials.append(mat)
	var mesh := ArrayMesh.new()
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	# Project the bright rim onto a strip once. The water samples this
	# light field through moving ripples, with no extra per-spore draws.
	var rim := Image.create_empty(1024,1,false,Image.FORMAT_R8)
	for i in garden.spores.size():
		if (i<390)!=(k==1):
			continue
		var s := garden.spores[i]
		var u := (s.x-686.)/839. if k==0 else (s.x-1014.)/596.
		var px := clampi(roundi(u*1023),0,1023)
		var energy := minf(1.,s.z*.37+s.y*.036)
		rim.set_pixel(px,0,Color(maxf(rim.get_pixel(px,0).r,energy),0,0))
		var n := vertices.size()
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			vertices.append(Vector2(s.x,550))
			uv.append(corner)
			colors.append(Color(s.y/72,s.z/2,s.w/TAU))
		indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
	surfaces[k*2+1].set_shader_parameter("rim",ImageTexture.create_from_image(rim))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb = AABB(Vector3(680,120,-1),Vector3(940,780,2))
	var node := MeshInstance2D.new()
	node.mesh = mesh
	node.material = mat
	node.z_index = 6
	add_child(node)

var last_water: Water
var last_time := -1.0

func _process(_dt: float) -> void:
	var w := garden.water as Water
	if last_water==w and last_time==w.clock:
		return
	last_water = w
	last_time = w.clock
	if collision.shape!=w.sphere:
		collision.shape = w.sphere
	body.position = Vector3(w.fruit_center_3d.x,-w.fruit_center_3d.y/sqrt(1-VIEW_SINE**2),0)
	body.rotation.z = -garden.blade.rotation
	for k in 2:
		var b := w.upper if k==0 else w.small
		for i in WIDTH:
			var x := lerpf(686,1525,i/160.) if k==0 else lerpf(1014,1610,i/160.)
			pixels[i*4] = garden.blade.top(x,k==1)
			pixels[i*4+1] = garden.blade.back(x,k==1)
		for j in Basin.NZ:
			for i in Basin.NX:
				var id := i+j*Basin.NX
				var offset := ((j+1)*WIDTH+i)*4
				pixels[offset] = b.surface_depth[id]
				pixels[offset+1] = b.drift[id].x
				pixels[offset+2] = b.drift[id].y
				pixels[offset+3] = b.projected(id)
		fields[k].update(Image.create_from_data(WIDTH,Basin.NZ+1,false,Image.FORMAT_RGBAF,pixels.to_byte_array()))
		spore_materials[k].set_shader_parameter("clock",w.clock)
		var mat := surfaces[k*2+1]
		mat.set_shader_parameter("clock",w.clock)
		mat.set_shader_parameter("fruit",w.leaf.fruit if k==0 else -100.)
		mat.set_shader_parameter("boot",w.feet.x if absf(w.feet.y-garden.blade.top(w.feet.x,k==1))<9 else -100.)
		mat.set_shader_parameter("motion",Vector2(w.leaf.rolling,w.foot_speed))
		mat.set_shader_parameter("impacts",Vector4(w.impacts[k*2].x,w.strength[k*2],w.impacts[3].x,w.strength[3] if k==1 else 0.))
