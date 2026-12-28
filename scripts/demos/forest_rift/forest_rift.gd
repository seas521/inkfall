extends Node2D

const ART := "res://assets/art/forest_rift/"
const Pose = preload("res://scripts/actors/actor_pose_state.gd")
const Actor = preload("res://scripts/demos/c_zone_debug/hood_river_actor.gd")
const Film = preload("res://scripts/effects/film_look.gd")
const ACTOR_SIZE := .82
var windup_left := 0.0
var airborne_grab := false
const WALK := 285.0 * Pose.HOOD_RUN_SPEED_SCALE
const STANDING_ANGLE := -72.0
const BASE := Vector2(811, -208)
const STUMP_FOOT_LIMIT := BASE.x - 15.0
const STUMP_BRACE_TIME := .26
const STUMP_LOAD_TIME := .92
const STUMP_RECOVERY_TIME := .36
const STUMP_BREAK_ANGLE := STANDING_ANGLE + 10.0
const STUMP_FALL_TIME := 1.18
const SEAT := Vector2(799, -91)
const WALL := Vector2(900,-653)
const WALL_SCALE := Vector2(2.1,1.8)
const WOOD_SCALE := Vector2(.44,.29)
const TIMBER_BOW := 17.0
const TIMBER_TAPER := Vector2(1.31,.68)
const TIMBER_DECK := -12.0
const TIMBER_DRAW_ORIGIN := Vector2(-3,-48)
const TIMBER_DRAW_SIZE := Vector2(330,100)
const SEATED_ANGLE := -.045
const RADIUS := 41.0
const ROCK_SIZE := Vector2(85,86)
const ROCK_BRACE_TIME := .36
const ROCK_PRESS_TIME := 1.04
const ROCK_PUSH_SPEED := 72.0
enum Phase {UPRIGHT, TOPPLING, BRIDGE, ROLLING, FRACTURE, RETURN, COMPLETE}

const PLAYER_COLLISION_MASK := 83
const CHAPTER_FOREST_FLOOR_LAYER := 64
const LETHAL_FALL := 170.0
const FOREST_START_X := -410.0
const FIRST_VINE_LENGTH := 218.0
const ACTOR_EDGE_SOFTNESS := .7
var vine := preload("res://scripts/demos/forest_rift/canopy_vine.gd").new()
var high_vine := preload("res://scripts/demos/forest_rift/canopy_vine.gd").new()
var return_vine := preload("res://scripts/demos/forest_rift/canopy_vine.gd").new()
var swinging
var remnant_pivots:Array[Node2D]=[]
var remnant_speeds:=PackedFloat32Array([0.0,.035])
var level: Node2D:
	get: return self
var clock := 0.0
var fall_origin := 0.0
var was_grounded := false
var death_time := -1.0
var checkpoint := Vector2(-410,704)
var return_marker := Label.new()

func feet() -> Vector2:
	return player.position

func fail() -> void:
	if death_time>=0: return
	if is_instance_valid(shore_wood_frame):
		shore_wood_frame.release()
	windup_left = 0
	death_time = 0
	player.velocity = Vector2.ZERO
	swinging = null
	actor.rotation = 0
	actor.finish_rope_ladder()

var phase := Phase.UPRIGHT
var profiles: Dictionary
var encounter := preload("res://scripts/demos/forest_rift/silk_encounter.gd").new()
var soil := PackedVector2Array()
var ground := PackedVector2Array()
var wall_edge := PackedVector2Array()
var timber_edge := PackedVector2Array()
var player := CharacterBody2D.new()
var actor := Actor.new()
var pose := Pose.new()
var camera := Camera2D.new()
var chapter_shore := false
var shore_scale := 1.0
var shore_walk_speed := WALK
var shore_soil_start := -INF
var shore_grass_edge := PackedVector2Array()
var shore_grove_material: ShaderMaterial
var shore_wood_frame

func slide_player(gripping_frame: bool = false) -> void:
	player.velocity *= shore_scale
	if gripping_frame:
		shore_wood_frame.slide_gripping_player(player)
	else:
		player.move_and_slide()
	player.velocity /= shore_scale

func rock_velocity() -> Vector2:
	return rock.linear_velocity / shore_scale
var wood := Node2D.new()
var root_half := Node2D.new()
var lip_half := Node2D.new()
var rock := RigidBody2D.new()
var dust_travel := 0.0
var prior_stone_velocity := Vector2.ZERO
var stone_support_id := 0
var stone_outline := PackedVector2Array()
var rock_image: Sprite2D
var hud := Label.new()
var wind := AudioStreamPlayer.new()
var sound := AudioStreamPlayer.new()
var layers: Array[Dictionary] = []
var facing := 1.0
var age := 0.0
var chips: Array[Dictionary] = []
var effort := 0.0
var stump_grip_age := 0.0
var stump_recovery := 0.0
var stump_forward_lock := false
var stump_hand_reach := 17.0
var stem_split := ShaderMaterial.new()
var stem_tip := ShaderMaterial.new()
var bridge_fibers_torn := false
var loose_footholds: Array[StaticBody2D] = []
var forest_floor: StaticBody2D
var bridge_surfaces: Array[StaticBody2D] = []
var pushed := false
var rock_push_age := 0.0
var grace := 0.0
var drop_time := 0.0

func _ready() -> void:
	profiles = JSON.parse_string(FileAccess.get_file_as_string(ART+"profiles.json"))
	if not chapter_shore:
		get_viewport().use_hdr_2d = false
	ground = points("ground")
	var lip:=Vector2(encounter.LEFT,height_at(ground,encounter.LEFT))
	for point in ground:
		if point.x>=shore_soil_start and point.x<lip.x-32:
			soil.append(point)
	if chapter_shore:
		soil.insert(0,Vector2(shore_soil_start,height_at(ground,shore_soil_start)))
	# The last stretch follows the top of the undercut root, including its slender tip.
	for offset:Vector2 in [Vector2(-32,-7),Vector2(-22,-5),Vector2(-15,-4),
			Vector2(-8,-2),Vector2(-3,-1),Vector2(0,0),Vector2(4,5),
			Vector2(6,18),Vector2(11,31),Vector2(13,60),Vector2(25,96),Vector2(40,136)]:
		soil.append(lip+offset)
	soil.append(Vector2(encounter.LEFT+78,1750))
	# The shaft ends against the existing cliff collider; only its left lip is soil.
	soil.append(Vector2(1280,1755))
	build_forest()
	build_puzzle()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20,48)*ACTOR_SIZE
	attach_shape(player,shape,Vector2(0,-24)*ACTOR_SIZE)
	player.position = Vector2(FOREST_START_X,height_at(ground,FOREST_START_X))
	checkpoint=player.position
	fall_origin = player.position.y
	player.collision_layer = 4
	player.collision_mask = PLAYER_COLLISION_MASK
	player.floor_snap_length = 10
	player.floor_max_angle = deg_to_rad(50)
	add_child(player)
	add_child(actor)
	for group in ["rope_climb_up","rope_climb","rope_swing","rope_ladder","fall"]:
		actor.load_group(group)
	actor.z_index = 8
	camera.enabled = not chapter_shore
	add_child(camera)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2.ONE * 1.25
	camera.position = framing()
	actor.set_gameplay_focus(true)
	add_child(sound)
	wind.stream = preload("res://assets/audio/level01/ambience_wind.mp3")
	wind.volume_db = -19
	add_child(wind)
	wind.finished.connect(_repeat_wind)
	if not chapter_shore:
		if DisplayServer.get_name()!="headless": wind.play()
		Film.attach(self)
	var ui := CanvasLayer.new()
	ui.layer = 110
	add_child(ui)
	ui.add_child(hud)
	hud.position = Vector2(24,20)
	hud.modulate = Color(.84,.84,.84,.88)
	hud.add_theme_constant_override("outline_size",3)
	add_child(return_marker)
	return_marker.z_index = 12
	return_marker.add_theme_font_size_override("font_size",13)
	return_marker.add_theme_constant_override("outline_size",3)
	return_marker.modulate.a = .75
	return_marker.hide()
	add_child(encounter)
	encounter.configure(self)
	present(0)

func _repeat_wind() -> void:
	wind.play()

func points(key: String) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in profiles[key]:
		result.append(Vector2(p[0],p[1]))
	return result

func picture(parent: Node, file: String, at: Vector2, size: Vector2, depth: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + file)
	sprite.centered = false
	sprite.position = at
	sprite.scale = size / sprite.texture.get_size()
	sprite.z_index = depth
	parent.add_child(sprite)
	return sprite

func plane(file: String, at: Vector2, size: Vector2, depth: int, travel: Vector2) -> void:
	var sprite := picture(self,file,at,size,depth)
	layers.append({"sprite":sprite,"at":at,"travel":travel})

func height_at(edge: PackedVector2Array, x: float) -> float:
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var b := edge[i]
		if x >= minf(a.x,b.x) and x <= maxf(a.x,b.x) and a.x != b.x:
			return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))
	return INF

func attach_shape(body: CollisionObject2D, shape: Shape2D, offset: Vector2) -> CollisionShape2D:
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = offset
	body.add_child(collider)
	return collider

func surface(parent: Node2D, edge: PackedVector2Array, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 2 if one_way else 1
	parent.add_child(body)
	for i in range(1,edge.size()):
		var segment := SegmentShape2D.new()
		segment.a = edge[i-1]
		segment.b = edge[i]
		if segment.a.x > segment.b.x:
			var swap := segment.a
			segment.a = segment.b
			segment.b = swap
		var collider := attach_shape(body,segment,Vector2.ZERO)
		collider.one_way_collision = one_way
	return body

func paint_grove() -> void:
	var grove := Polygon2D.new()
	grove.texture = preload("res://assets/art/forest_rift/primeval-grove.jpg")
	var grove_ink := ShaderMaterial.new()
	grove_ink.shader = preload("res://scripts/demos/forest_rift/grove_floor_ink.gdshader")
	grove.material = grove_ink
	if chapter_shore:
		shore_grove_material = grove_ink
		grove_ink.set_shader_parameter("shore_overlap",true)
		grove_ink.set_shader_parameter("shore_air",preload("res://assets/art/fog_bay_static_v90/00-distant-atmosphere.png"))
	grove.z_index = -8 if chapter_shore else -30
	var vertices := PackedVector2Array()
	var terrain_uv := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	for p in ground:
		var i := vertices.size()
		for y: float in [-1500.0,1800.0]:
			vertices.append(Vector2(p.x,y))
			# Interpolate the actual local floor elevation across the painted grove.
			terrain_uv.append(Vector2(0,p.y))
		if i > 0:
			faces.append(PackedInt32Array([i-2,i,i+1,i-1]))
	grove.polygon = vertices
	grove.uv = terrain_uv
	grove.polygons = faces
	add_child(grove)
	layers.append({"sprite":grove,"at":Vector2.ZERO,"travel":Vector2(.88,.94)})

# The forest plate supplies the air and undergrowth behind the player.
# The soil painting begins at root contact and extends toward the camera.
func paint_forest_ground() -> void:
	var floor_art := Polygon2D.new()
	floor_art.texture = preload("res://assets/art/forest_rift/leaf-litter.jpg")
	floor_art.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	floor_art.z_index = 3
	if chapter_shore:
		var blend := ShaderMaterial.new()
		blend.shader = preload("res://scripts/demos/forest_rift/shore_soil.gdshader")
		floor_art.material = blend
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	# The walk line lies inside an opaque bed. Its far edge meanders behind
	# both shoes and root collars, independent of the collision segments.
	for segment in range(1,soil.size()):
		var left := soil[segment-1]
		var right := soil[segment]
		var steps := ceili((right.x-left.x)/18.0)
		for step in range(0 if segment==1 else 1,steps+1):
			var p := left.lerp(right,float(step)/steps)
			var margin := 8.0+1.8*sin(p.x*.051)+1.2*sin(p.x*.097)
			margin*=1.0-smoothstep(encounter.LEFT-30,encounter.LEFT,p.x)
			var i := vertices.size()
			for depth: float in [-margin,610.0]:
				var cutaway:=smoothstep(encounter.LEFT-80,encounter.LEFT-9,p.x)
				vertices.append(p+Vector2(-27*cutaway,depth+22*cutaway))
				uvs.append(Vector2((p.x+500.0)/1140.0,(depth+90.0)/310.0)*floor_art.texture.get_size())
			if i>0:
				faces.append(PackedInt32Array([i-2,i,i+1,i-1]))
	floor_art.polygon = vertices
	floor_art.uv = uvs
	floor_art.polygons = faces
	add_child(floor_art)

func plant_ground_grass() -> void:
	var shader := Shader.new()
	shader.code = preload("res://scripts/demos/c_zone_debug/river_art.gd").GRASS_SLICE_SHADER
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.set_shader_parameter("source_softness",0.9)
	for front: bool in [false,true]:
		var layer := Node2D.new()
		layer.z_index = 9 if front else 7
		layer.material = ink
		layer.draw.connect(draw_walking_grass.bind(layer,front))
		add_child(layer)

func draw_walking_grass(layer: Node2D, front: bool) -> void:
	const STRIP = preload("res://assets/art/c_zone_debug/forest/forest_grass_strip.jpg")
	var rng := RandomNumberGenerator.new()
	rng.seed = 98537 if front else 16213
	var grass_edge := soil
	var x := -798.0 if front else -785.0
	if chapter_shore:
		grass_edge=shore_grass_edge.duplicate()
		grass_edge.append_array(soil)
		x=grass_edge[0].x+(19.0 if front else 11.0)
	while x < encounter.LEFT-14:
		var width := rng.randf_range(33,49) if front else rng.randf_range(42,58)
		var height := rng.randf_range(18,35) if front else rng.randf_range(34,56)
		var variety := rng.randi_range(0,10)
		var mirrored := rng.randf()<0.5
		var offset_y := rng.randf_range(1,3) if front else rng.randf_range(-5,-2)
		var coverage := 1.0
		var height_scale := 1.0
		var spacing := 1.0
		if chapter_shore:
			var shore_x := to_global(Vector2(x,0.0)).x
			var density := smoothstep(1742.0 if front else 1730.0,1950.0,shore_x)
			width *= lerpf(.42,1.0,density)
			height_scale=lerpf(.16,1.0,density)
			spacing=lerpf(4.0,1.0,density)
			coverage=lerpf(.72,1.0,density)
			offset_y=lerpf(2.0,offset_y,density)
		var vertices := PackedVector2Array()
		var uv := PackedVector2Array()
		for row in 2:
			for col in 13:
				var t := float(col if row==0 else 12-col)/12.0
				var wx := x+width*(t-.5)
				var cave_clearance:=lerpf(.34,1.0,smoothstep(7,85,absf(wx-encounter.LEFT)))
				cave_clearance*=1.0-smoothstep(encounter.LEFT-22,encounter.LEFT+3,wx)
				var floor_height := height_at(grass_edge,maxf(grass_edge[0].x,wx))
				vertices.append(Vector2(wx,floor_height+offset_y+(3.0 if row==1 else -height*cave_clearance*height_scale)))
				uv.append(Vector2((variety+.02+.96*(1.0-t if mirrored else t))/11.0,
					(568.0 if row==1 else 419.0)/720.0))
		layer.draw_polygon(vertices,PackedColorArray([Color(1,1,1,coverage)]),uv,STRIP)
		x += width*rng.randf_range(.32,.44)*spacing

func build_forest() -> void:
	paint_grove()
	plane("near-leaves.png",Vector2(-860,265),Vector2(690,211),12,Vector2(1.12,1.12))
	paint_forest_ground()
	forest_floor = surface(self,soil,false)
	if chapter_shore:
		forest_floor.collision_layer = CHAPTER_FOREST_FLOOR_LAYER
	# Roots run beneath the registered ground edge; collars intersect the thick trunk.
	plant("fork-oak.png",485,1395,245,.93)
	rooted_tree("rift-grown-oak.png",Vector2(526,-688),Vector2(460.8,1253))
	plant_ground_grass()
	# The vine hangs in open air between the first two trees. Its host fork
	# is too high to step onto by climbing straight up the strand.
	plant("lean-oak.png",197,1470,245,.935)
	hang_forest_remnants()
	var host := bough(Vector2(195,78),111,52,"fork")
	hang_vine(vine,host,FIRST_VINE_LENGTH)
	# Swing right to the low stump, turn left to the longer fork, turn
	# right again and traverse the middle trunk to take the final gap.
	bough(Vector2(468,328),-103,42,"spur")
	bough(Vector2(201,259),146,49,"fork")
	var middle_spur := bough(Vector2(467,198),-102,44,"spur",false)
	var middle_fork := bough(Vector2(436,202),160,38,"fork",false)
	branch_crossing(middle_spur,middle_fork,Vector2(440,478))
	var high_host := bough(Vector2(446,-337),142,40,"fork")
	hang_vine(high_vine,high_host,470)
	var back := bough(Vector2(730,-86),-117,41,"spur",false)
	bough(Vector2(465,-154),117,48,"fork")
	bough(Vector2(723,-217),-111,38,"spur")
	bough(Vector2(694,-214),112,30)
	var seat := bough(Vector2(718,-97),114,47,"fork",false)
	branch_crossing(back,seat,Vector2(705,755))
	if not chapter_shore:
		surface(self,PackedVector2Array([Vector2(-800,350),Vector2(-800,1000)]),false)

func branch_crossing(spur: Sprite2D, fork: Sprite2D, trunk_span: Vector2) -> void:
	# Keep the exposed branch profiles. Inside the trunk their overlapping
	# ends would create a steep lip, so join the two walking surfaces there.
	var crossing := PackedVector2Array()
	var spur_profile := branch_edge(spur,"spur")
	spur_profile.reverse()
	for point in spur_profile:
		if point.x<=trunk_span.x: crossing.append(point)
	for point in branch_edge(fork,"fork"):
		if point.x>=trunk_span.y: crossing.append(point)
	surface(self,crossing,true)

func hang_forest_remnants() -> void:
	var branch:=bough(Vector2(206,327),-176,45,"bough",false)
	var edge:=branch_edge(branch,"bough")
	edge.reverse() # The branch points towards decreasing world x.
	for i in remnant_speeds.size():
		var x:float=[50.0,82.0][i]
		var pivot:=Node2D.new()
		pivot.position=Vector2(x,height_at(edge,x)+2)
		pivot.rotation=[.038,-.046][i]
		add_child(pivot)
		remnant_pivots.append(pivot)
		var drop:float=[101.0,70.0][i]
		var cord:=picture(pivot,"vine.png",Vector2(-6,-1),Vector2(12,drop+3),4)
		cord.modulate=Color(.22,.22,.22)
		var knot:=Node2D.new()
		knot.position=Vector2(0,drop)
		pivot.add_child(knot)
		var size:Vector2=[Vector2(15,56),Vector2(23,47)][i]
		var neck:float=[.47,.62][i]
		var relic:=picture(knot,"hanging-remnant-%d.png"%i,Vector2(-neck*size.x,-1),size,4)
		relic.modulate=Color(.34,.34,.34)

func sway_remnants(dt:float) -> void:
	for i in remnant_pivots.size():
		var pivot:=remnant_pivots[i]
		var knot:=pivot.get_child(1) as Node2D
		var t:=clock-i*.28
		var breeze:=.27*sin(t*1.57)+.12*sin(t*.79+1.15)
		var gravity:=570.0/knot.position.y
		remnant_speeds[i]+=(breeze-gravity*sin(pivot.rotation)-.79*remnant_speeds[i])*dt
		pivot.rotation+=remnant_speeds[i]*dt
		knot.rotation=lerp_angle(knot.rotation,-.30*pivot.rotation-.12*remnant_speeds[i],1-exp(-4*dt))

# The bearing section is measured on the alpha silhouette above the first
# daylight holes between roots. Place that cross section under the local soil.
func plant(file: String, x: float, height: float, width: float, bearing_row: float) -> void:
	var y := maxf(height_at(ground,x-width*.35),height_at(ground,x+width*.35))
	rooted_tree(file,Vector2(x-width*.5,y+10-height*bearing_row),Vector2(width,height))

func rooted_tree(file: String, origin: Vector2, size: Vector2) -> void:
	# The upper texture rows carry the playable forks. Only extend the lower shaft.
	var deepest := maxf(height_at(ground,origin.x),height_at(ground,origin.x+size.x))
	for point in ground:
		if point.x > origin.x and point.x < origin.x+size.x:
			deepest = maxf(deepest,point.y)
	var burial := maxf(0,deepest+24-(origin.y+.89*size.y))
	var tree := Polygon2D.new()
	tree.texture = load(ART+file)
	tree.position = origin
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for row: float in [0.0,.72,.89,1.0]:
		for side: float in [0.0,1.0]:
			vertices.append(Vector2(side*size.x,row*size.y+(burial if row>=.89 else 0.0)))
			uv.append(Vector2(side,row)*tree.texture.get_size())
	tree.polygon = vertices
	tree.uv = uv
	tree.polygons = [PackedInt32Array([0,1,3,2]),PackedInt32Array([2,3,5,4]),PackedInt32Array([4,5,7,6])]
	if file=="lean-oak.png":tree.name="SnareOak"
	add_child(tree)

func hang_vine(strand, host: Sprite2D, length: float, profile: String = "fork", anchor_fraction: float = .84) -> void:
	strand.route = self
	strand.rope_length = length
	var x := host.texture.get_width()*anchor_fraction
	var crest := height_at(points(profile),x)
	strand.landing = to_local(host.to_global(Vector2(x,crest)))
	strand.knot = strand.landing+Vector2(0,3)
	strand.minimum_grip = 8
	strand.grip = minf(174,length)
	strand.actor_size = ACTOR_SIZE
	strand.keep_grip_pose = true
	strand.swing_body_radius = 30
	strand.touch_response = Vector2(.10,0)
	strand.body_to_feet = Vector2.ZERO
	strand.z_index = 7
	add_child(strand)

func bough(at: Vector2, width: float, height: float, key: String = "bough", walkable: bool = true) -> Sprite2D:
	var image := picture(self,key+".png",at,Vector2(width,height),2)
	if walkable: surface(self,branch_edge(image,key),true)
	return image

func branch_edge(image:Sprite2D,key:String) -> PackedVector2Array:
	var edge := PackedVector2Array()
	var samples := points(key)
	for i in range(0,samples.size(),10):
		edge.append(to_local(image.to_global(samples[i])))
	return edge

func build_puzzle() -> void:
	var cliff := picture(self,"rift.png",WALL,Vector2(594,761)*WALL_SCALE,1)
	# The enlarged cliff shares the oak's near-black level and contact edge.
	var focus := ShaderMaterial.new()
	focus.shader = preload("res://scripts/demos/forest_rift/cliff_silhouette.gdshader")
	cliff.material = focus
	for p in points("rift"):
		wall_edge.append(cliff.position+p*WALL_SCALE)
	surface(self,wall_edge,false)
	add_child(wood)
	wood.position = BASE
	wood.rotation = deg_to_rad(STANDING_ANGLE)
	wood.z_index = 5
	wood.add_child(root_half)
	wood.add_child(lip_half)
	# The lower fork stays on the oak when the stem peels away from it.
	var collar := Node2D.new()
	collar.position = BASE
	collar.rotation = deg_to_rad(STANDING_ANGLE)
	collar.z_index = wood.z_index
	add_child(collar)
	var collar_ink := ShaderMaterial.new()
	var collar_bark := picture(collar,"timber-root.png",TIMBER_DRAW_ORIGIN-Vector2(16,0),TIMBER_DRAW_SIZE,0)
	configure_timber_ink(collar_ink)
	collar_ink.set_shader_parameter("fixed_collar",true)
	collar_bark.material = collar_ink
	# Both moving halves use the same curved grain and complementary masks.
	for part in [root_half,lip_half]:
		var file := "timber-root.png" if part == root_half else "timber-lip.png"
		var timber := picture(part,file,TIMBER_DRAW_ORIGIN,TIMBER_DRAW_SIZE,0)
		var grain := stem_split if part == root_half else stem_tip
		configure_timber_ink(grain)
		grain.set_shader_parameter("root_cut",part == root_half)
		timber.material = grain
	# The standing fork and moving stem share a single registered master silhouette.
	var catch_branch := bough(Vector2(716,42),140,54,"bough",false)
	hang_vine(return_vine,catch_branch,150,"bough",.94)
	var wood_support := surface(self,branch_edge(catch_branch,"bough"),true)
	wood_support.collision_layer = 8
	var lower_crossing := PackedVector2Array([Vector2(690,65)])
	for point in branch_edge(catch_branch,"bough"):
		if point.x>=760: lower_crossing.append(point)
	surface(self,lower_crossing,true).collision_layer = 16
	# The stone exits the broken bridge rolling left. The old buttress
	# catches it from below and turns it downhill toward the cliff-foot web.
	var buttress = bough(Vector2(722,209),236,54,"bough",false)
	buttress.rotation=.84
	var chute=surface(self,branch_edge(buttress,"bough"),false)
	chute.collision_layer=32
	var lip := picture(self,"rift-lip.png",Vector2(1002,-45),Vector2(184,61),2)
	surface(self,branch_edge(lip,"rift-lip"),false)
	var foot := picture(self,"rift-lip.png",Vector2(977,57),Vector2(202,78),1)
	foot.rotation = -.56
	surface(self,branch_edge(foot,"rift-lip"),false)
	bough(Vector2(729,62),-123,40,"spur")
	for p in points("timber"):
		timber_edge.append(timber_point(p))
	rock.freeze = true
	rock.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	rock.gravity_scale = shore_scale
	rock.mass = 24
	rock.contact_monitor = true
	rock.max_contacts_reported = 12
	rock.collision_layer = 1
	rock.collision_mask = 43 | CHAPTER_FOREST_FLOOR_LAYER
	rock.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	# Physics writes a unit-scale world transform when the body wakes.
	# Use that transform while frozen too, and bake the chapter's scale into its children.
	rock.scale = Vector2.ONE / shore_scale
	add_child(rock)
	rock.z_index = 0
	rock_image = picture(rock,"rolling-boulder.png",-ROCK_SIZE*.5,ROCK_SIZE,0)
	for point in points("rolling-boulder"):
		stone_outline.append(rock_image.position+point*rock_image.scale)
	# Extend the painted contour just beyond its physical contact patch.
	# The shelf face and the forest floor then occlude the lowest stone pixels.
	var painted_size := ROCK_SIZE + Vector2(7,7)
	rock_image.position = -painted_size*.5*shore_scale
	rock_image.scale = painted_size*shore_scale / rock_image.texture.get_size()
	var stone_shape := ConvexPolygonShape2D.new()
	stone_outline = Geometry2D.convex_hull(stone_outline)
	stone_outline.resize(stone_outline.size()-1)
	stone_shape.points = Transform2D(0.0, Vector2.ONE*shore_scale, 0.0, Vector2.ZERO) * stone_outline
	attach_shape(rock,stone_shape,Vector2.ZERO)
	var rest_x := WALL.x+295
	var lowest_center := -INF
	var shelf_rest_angle := 0.0
	for degrees in range(-22,23):
		rock.rotation = deg_to_rad(degrees)
		place_rock(rest_x)
		if rock.position.y > lowest_center:
			lowest_center = rock.position.y
			shelf_rest_angle = rock.rotation
	rock.rotation = shelf_rest_angle
	place_rock(rest_x)

func configure_timber_ink(material: ShaderMaterial) -> void:
	material.shader = preload("res://scripts/demos/forest_rift/stem_split.gdshader")
	material.set_shader_parameter("bow",TIMBER_BOW)
	material.set_shader_parameter("taper",TIMBER_TAPER)
	material.set_shader_parameter("deck_y",TIMBER_DECK)

func timber_point(source: Vector2) -> Vector2:
	var point := source*WOOD_SCALE-Vector2(3,26)
	var along := source.x/750.0
	# Most of the bow is in the underside, so the curved branch still forms a usable deck.
	var from_joint := smoothstep(.04,.29,along)
	var wave := sin(PI*along)*from_joint
	var thickness := lerpf(1.0,lerpf(TIMBER_TAPER.x,TIMBER_TAPER.y,along),from_joint) + TIMBER_BOW*wave/42.0
	point.y = TIMBER_DECK + (point.y - TIMBER_DECK)*thickness + 3.0*wave
	return point

func shelf_y(x: float) -> float:
	# Select the lower lip of the recess, never the ceiling above it.
	for i in range(wall_edge.size()-1,1,-1):
		var a := wall_edge[i]
		var b := wall_edge[i-1]
		if a.y < WALL.y+497 or a.y > WALL.y+565 or a.x == b.x: continue
		if x >= minf(a.x,b.x) and x <= maxf(a.x,b.x):
			return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))
	return INF

func place_rock(x: float) -> void:
	var center_y := INF
	for vertex in stone_outline:
		var offset := vertex.rotated(rock.rotation)
		var contact_x := x + offset.x
		var support_y := shelf_y(contact_x)
		center_y = minf(center_y,support_y-offset.y)
	if is_finite(center_y):
		rock.position = Vector2(x,center_y)

func install_bridge() -> void:
	# The stone bears on the same painted top that bends beneath it.
	for half in [root_half,lip_half]:
		var body := StaticBody2D.new()
		body.collision_layer = 2
		half.add_child(body)
		var top := PackedVector2Array()
		for point in timber_edge:
			if (half == root_half and point.x <= 160) or (half == lip_half and point.x >= 158):
				top.append(point)
		var hull := ConvexPolygonShape2D.new()
		top.append(top[-1]+Vector2.DOWN*15)
		top.append(top[0]+Vector2.DOWN*15)
		var convex := Geometry2D.convex_hull(top)
		convex.resize(convex.size()-1)
		hull.points = convex
		attach_shape(body,hull,Vector2.ZERO)
		bridge_surfaces.append(body)

# Uniform-density cross section of one broken piece in the original log frame.
func timber_centroid(hull: PackedVector2Array) -> Vector2:
	var moment := Vector2.ZERO
	var twice_area := 0.0
	for i in hull.size():
		var a := hull[i]
		var b := hull[(i+1)%hull.size()]
		var cross_area := a.cross(b)
		moment += (a+b)*cross_area
		twice_area += cross_area
	return moment/(3.0*twice_area)

func break_bridge() -> void:
	for support in bridge_surfaces:
		support.collision_layer = 0
		support.queue_free()
	bridge_surfaces.clear()
	for half in [root_half,lip_half]:
		var cliff_side: bool = half == lip_half
		var sprite:Sprite2D = half.get_child(0)
		var key := "timber-root" if half==root_half else "timber-lip"
		var fragment := RigidBody2D.new()
		fragment.gravity_scale = shore_scale
		fragment.mass = 6.0
		fragment.physics_material_override = PhysicsMaterial.new()
		fragment.physics_material_override.friction = .35
		fragment.collision_layer = 8
		# The cliff-side piece falls behind the smaller walking branches. It
		# still collides with the rock face and the actual forest floor.
		fragment.collision_mask = (1 if cliff_side else 11) | CHAPTER_FOREST_FLOOR_LAYER
		fragment.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
		fragment.z_index = 1 if cliff_side else wood.z_index
		add_child(fragment)
		var shape := ConvexPolygonShape2D.new()
		var hull := PackedVector2Array()
		for point in points(key):
			hull.append(timber_point(point))
		hull = Geometry2D.convex_hull(hull)
		hull.resize(hull.size()-1)
		var center := timber_centroid(hull)
		fragment.global_transform = Transform2D(half.global_rotation, half.to_global(center))
		for i in hull.size():
			hull[i] = (hull[i] - center) * shore_scale
		shape.points = hull
		attach_shape(fragment,shape,Vector2.ZERO)
		sprite.reparent(fragment)
		# The stone strikes leftward. Turn the cliff-side piece down and carry
		# it onto the forest floor on the near side of the shaft.
		fragment.angular_velocity = 3.25 if cliff_side else 2.05
		fragment.linear_velocity = (Vector2(-330,125) if cliff_side else Vector2(-166,94))*shore_scale
		# The intact bridge already took the hit. While the ends shear away,
		# do not let the same pair catch the stone again across the open break.
		rock.add_collision_exception_with(fragment)
		# Characters land on the timber's upper contour and can pass behind
		# an upright offcut, as they do behind the tree it came from.
		var top := PackedVector2Array()
		for point in timber_edge:
			if (half==root_half and point.x<=160) or (half==lip_half and point.x>=158):
				top.append((point-center)*shore_scale)
		var foothold := surface(fragment,top,true)
		foothold.collision_layer = 16
		foothold.collision_mask = 0
		loose_footholds.append(foothold)

func creak() -> void:
	if DisplayServer.get_name()=="headless": return
	sound.stream = preload("res://assets/audio/level01/tree_creak_03.mp3")
	sound.volume_db = -9
	sound.play()

func shed_wood(origin: Vector2, count: int, strength: float) -> void:
	for i in count:
		var chip := Sprite2D.new()
		chip.texture = preload("res://assets/art/forest_rift/splinter.png")
		chip.scale = Vector2(.08+.025*(i%5),.16+.03*(i%3))
		chip.position = origin+Vector2((i%3)*2,-(i%4)*2)
		chip.rotation = i*1.7
		chip.z_index = 8
		add_child(chip)
		var v := Vector2(sin(i*2.4)*82,-42-(i%4)*21)*strength
		chips.append({"sprite":chip,"velocity":v,"spin":sin(i*1.7)*8,"age":0.0})

func stone_dust(dt: float) -> void:
	if rock.freeze or rock.sleeping:
		stone_support_id = 0
		prior_stone_velocity = Vector2.ZERO
		dust_travel = 0.0
		return
	var state := PhysicsServer2D.body_get_direct_state(rock.get_rid())
	var support_id := 0
	if state != null:
		for i in state.get_contact_count():
			var spot := to_local(state.get_contact_collider_position(i))
			if spot.y < rock.position.y + RADIUS*.35:
				continue
			support_id = state.get_contact_collider_id(i)
			var on_earth := state.get_contact_collider_object(i) == forest_floor
			var impact := maxf(0.0,prior_stone_velocity.dot(rock.position.direction_to(spot)))
			var speed := absf(rock_velocity().x)
			dust_travel += speed*dt
			var hit := support_id != stone_support_id and impact > 120.0
			if hit or (speed > 12.0 and dust_travel >= (12.0 if on_earth else 21.0)):
				var span := clampf(22.0+impact*.11,24.0,75.0) if hit else (29.0 if on_earth else 18.0)
				release_dust(spot,span,rock_velocity().x,on_earth or hit)
				dust_travel = 0.0
			break
	stone_support_id = support_id
	prior_stone_velocity = rock_velocity()

func release_dust(spot: Vector2, span: float, motion: float, heavy: bool) -> void:
	var puff := Sprite2D.new()
	puff.texture = preload("res://assets/art/descent/mine-cart-escape-v1/mineral-dust.png")
	puff.z_index = 7
	puff.position = spot
	puff.offset.y = -puff.texture.get_height()*.40
	puff.flip_h = motion < 0
	puff.scale = Vector2(span*.65,span*.25)/puff.texture.get_size()
	puff.modulate = Color(.68,.68,.68,0.0)
	add_child(puff)
	var life := .58 if heavy else .32
	var drift := Vector2(-clampf(motion*.05,-16,16),-span*.20)
	var fade := puff.create_tween().set_parallel(true)
	fade.tween_property(puff,"position",spot+drift,life)
	fade.tween_property(puff,"scale",Vector2(span,span*.48)/puff.texture.get_size(),life)
	fade.tween_property(puff,"modulate:a",.62 if heavy else .34,.055)
	fade.tween_property(puff,"modulate:a",0.0,life-.055).set_delay(.055)
	fade.chain().tween_callback(puff.queue_free)

func tick_chips(dt: float) -> void:
	for i in range(chips.size()-1,-1,-1):
		var c := chips[i]
		c.age += dt
		c.velocity.y += 680*dt
		c.sprite.position += c.velocity*dt
		c.sprite.rotation += c.spin*dt
		c.sprite.modulate.a = 1-smoothstep(.42,.83,c.age)
		if c.age>.83:
			c.sprite.queue_free()
			chips.remove_at(i)

func bend_lip(angle: float) -> void:
	var support := Vector2(300,0)
	lip_half.rotation = angle
	lip_half.position = support-support.rotated(angle)

func at_stump_edge() -> bool:
	return absf(player.position.y - BASE.y) < 17.0 and absf(player.position.x - BASE.x) < 37.0

func stump_reach() -> float:
	var hand_y := player.position.y - Actor.GRIP_HAND_HEIGHT * Actor.DISPLAY_SCALE * Pose.HOOD_VISUAL_SCALE * ACTOR_SIZE
	for i in range(1, timber_edge.size()):
		var a := wood.position + timber_edge[i - 1].rotated(wood.rotation)
		var b := wood.position + timber_edge[i].rotated(wood.rotation)
		if b.y <= hand_y and hand_y <= a.y:
			return clampf(lerpf(a.x, b.x, inverse_lerp(a.y, b.y, hand_y)) - player.position.x, 9.0, 31.0)
	return 17.0

func load_stump(dt: float, direction: float, pressing: bool, jump_requested: bool) -> float:
	if direction <= 0.0 or jump_requested:
		stump_forward_lock = false
	if direction < 0.0 or jump_requested or not player.is_on_floor():
		stump_recovery = 0.0
	else:
		stump_recovery = maxf(0.0, stump_recovery - dt)
	var bracing := phase == Phase.UPRIGHT and at_stump_edge() and player.position.x >= BASE.x - 24.0 \
		and direction > 0.0 and pressing and not jump_requested
	if not bracing:
		if stump_grip_age > 0.0 and direction >= 0.0 and player.is_on_floor() and not jump_requested:
			stump_recovery = STUMP_RECOVERY_TIME
		stump_grip_age = 0.0
		return direction
	stump_recovery = 0.0
	stump_grip_age += dt
	stump_hand_reach = stump_reach()
	if stump_grip_age <= STUMP_BRACE_TIME:
		return 0.0
	var previous := effort
	effort = minf(effort + dt, STUMP_LOAD_TIME)
	var load := effort / STUMP_LOAD_TIME
	var strain := smoothstep(.16, 1.0, load)
	wood.rotation = deg_to_rad(lerpf(STANDING_ANGLE, STUMP_BREAK_ANGLE, pow(load, 3.0)))
	stem_split.set_shader_parameter("strain", strain)
	stem_split.set_shader_parameter("flex", strain)
	stem_tip.set_shader_parameter("flex", strain)
	if previous < .20 and effort >= .20: creak()
	if previous < .62 and effort >= .62:
		shed_wood(BASE, 3, .43)
		release_dust(BASE, 36, -50, false)
	if effort >= STUMP_LOAD_TIME:
		phase = Phase.TOPPLING
		age = 0.0
		stump_grip_age = 0.0
		stump_recovery = STUMP_RECOVERY_TIME
		stump_forward_lock = true
		shed_wood(BASE, 9, .88)
		release_dust(BASE, 83, -100, true)
		creak()
		return 0.0
	return 14.0 / WALK

func push_rock(dt: float, direction: float, pressing: bool) -> float:
	var feet := player.position
	pushed = phase == Phase.BRIDGE and pressing and direction < 0.0 \
		and feet.x > rock.position.x and feet.x-rock.position.x < RADIUS+20 \
		and absf(feet.y-rock.position.y-RADIUS)<27
	if not pushed:
		if rock_push_age > 0.0:
			rock.linear_damp = 0.0
		rock_push_age = 0.0
		return direction
	rock_push_age += dt
	if rock_push_age <= ROCK_BRACE_TIME:
		return 0.0
	rock.freeze = false
	rock.linear_damp = 2.55
	var pressure := smoothstep(ROCK_BRACE_TIME, ROCK_PRESS_TIME, rock_push_age)
	var rolling_speed := -rock_velocity().x
	var target_speed := lerpf(19.0, ROCK_PUSH_SPEED, pressure)
	var push_force := clampf((target_speed-rolling_speed)*4.2,0.0,250.0)*rock.mass
	rock.apply_force(Vector2(-push_force,0)*shore_scale,Vector2(0,-RADIUS*.25)*shore_scale)
	return -clampf(rolling_speed+8.0, 9.0, ROCK_PUSH_SPEED+8.0)/WALK

func _physics_process(dt: float) -> void:
	sway_remnants(dt)
	var bridge_was_broken := phase == Phase.FRACTURE
	if encounter.tick(dt):
		clock+=dt
		return
	if bridge_was_broken and phase == Phase.RETURN:
		for foothold in loose_footholds:
			rock.remove_collision_exception_with(foothold.get_parent())
	tick_chips(dt)
	stone_dust(dt)
	for foothold in loose_footholds:
		var fragment_center := to_local(foothold.global_position)
		# At the foot of the trees the debris lies behind the walking strip.
		# Keep its real ground collision, without turning it into a ledge across the path.
		var near_floor := fragment_center.x < encounter.LEFT \
			and height_at(soil,fragment_center.x)-fragment_center.y < 96.0
		foothold.collision_layer = 16 if not near_floor and cos(foothold.global_rotation)>.72 else 0
	drop_time = maxf(drop_time-dt,0)
	if player.is_on_floor(): airborne_grab = false
	if swinging == null:
		player.set_collision_mask_value(2,drop_time<=0)
		player.set_collision_mask_value(5,drop_time<=0)
	var direction := Input.get_axis("move_left","move_right")
	if direction != 0: facing = signf(direction)
	var feet := player.position
	var pressing := death_time<0 and player.is_on_floor() and Input.is_action_pressed("interact")
	var jump_requested := Input.is_action_just_pressed("jump")
	direction = load_stump(dt, direction, pressing, jump_requested)
	direction = push_rock(dt, direction, pressing)
	if phase==Phase.BRIDGE and not rock.freeze and rock.position.x <= WALL.x+213:
		phase = Phase.ROLLING
	if phase == Phase.TOPPLING:
		age += dt
		var t := clampf(age/STUMP_FALL_TIME,0,1)
		var flex := 1.0-smoothstep(.0,.24,t)
		stem_split.set_shader_parameter("flex",flex)
		stem_tip.set_shader_parameter("flex",flex)
		wood.rotation = lerp_angle(deg_to_rad(STUMP_BREAK_ANGLE),SEATED_ANGLE,t*(.56+.44*t))
		wood.position = BASE.lerp(SEAT,pow(maxf(0,(t-.42)/.58),2))
		if t >= 1:
			phase = Phase.BRIDGE
			install_bridge()
			shed_wood(to_local(wood.to_global(Vector2(299,4))),5,.52)
	elif phase == Phase.ROLLING:
		var load_amount := 1-smoothstep(148,265,rock.position.x-SEAT.x)
		root_half.rotation = .065*load_amount
		bend_lip(-.068*load_amount)
		if load_amount > .27 and not bridge_fibers_torn:
			bridge_fibers_torn = true
			var underside := to_local(root_half.to_global(Vector2(158,18)))
			shed_wood(underside,4,.55)
			release_dust(underside,45,-90,true)
		if rock.position.x < SEAT.x+180:
			phase = Phase.FRACTURE
			age = 0
			break_bridge()
			var tear := to_local(root_half.to_global(Vector2(158,12)))
			shed_wood(tear,15,1.25)
			release_dust(tear,100,130,true)
			creak()
	elif phase == Phase.FRACTURE:
		age += dt
	elif phase == Phase.RETURN and player.is_on_floor() and feet.x<610 and feet.y >= height_at(ground,feet.x)-5:
		phase = Phase.COMPLETE
	clock += dt
	if death_time>=0:
		death_time += dt
		pose.apply({"feet":player.position,"visual_scale":Pose.HOOD_VISUAL_SCALE*ACTOR_SIZE,"action":Pose.ACTION_FALL_IMPACT,"action_progress":minf(1,death_time/.72),"facing":facing,"grounded":true})
		actor.sync_pose(dt,pose)
		hud.text = "坠落　·　返回最近落脚处"
		if death_time>=1.15:
			if phase>=Phase.ROLLING: checkpoint = Vector2(WALL.x+254,shelf_y(WALL.x+254)-2)
			elif phase>=Phase.BRIDGE: checkpoint = BASE+Vector2(-18,-4)
			player.position = checkpoint
			player.collision_mask = PLAYER_COLLISION_MASK
			player.velocity = Vector2.ZERO
			slide_player()
			fall_origin = player.position.y
			death_time = -1
			drop_time = 0
			grace = 0
			if not chapter_shore:
				camera.position = framing()
		return
	# Only the strand the player actually caught owns the body and pose.
	for strand in [vine,high_vine,return_vine]:
		if swinging != null and swinging != strand: continue
		if strand.tick(dt): swinging = strand
		elif swinging == strand: swinging = null
	if death_time>=0: return
	if swinging != null:
		present(dt)
		return
	player.velocity.x = move_toward(player.velocity.x,direction*lerpf(shore_walk_speed,WALK,smoothstep(FOREST_START_X,-120,feet.x)),1200*dt)
	if (phase <= Phase.TOPPLING or stump_forward_lock) and player.is_on_floor() and at_stump_edge():
		player.velocity.x = minf(player.velocity.x, maxf(0.0, (STUMP_FOOT_LIMIT - feet.x) / dt))
		if stump_recovery > 0.0:
			player.velocity.x = minf(player.velocity.x, 0.0)
	var gripping_frame := false
	if is_instance_valid(shore_wood_frame):
		gripping_frame = shore_wood_frame.begin_motion(to_global(feet), player.is_on_floor(), direction, dt)
		if gripping_frame:
			facing = shore_wood_frame.facing
			player.velocity.x = shore_wood_frame.speed / shore_scale
	if player.is_on_floor():
		player.velocity.y = 0
	else:
		player.velocity.y = minf(1400,player.velocity.y+2500*dt)
	grace = .08 if player.is_on_floor() else maxf(grace-dt,0)
	if windup_left>0:
		windup_left = maxf(0,windup_left-dt)
		if grace<=0 or pushed or stump_grip_age > 0.0: windup_left = 0
		elif windup_left==0:
			airborne_grab = true
			player.velocity.y = -jump_speed()
	elif jump_requested and grace>0 and not pushed:
		if Input.is_action_pressed("climb_down") and player.is_on_floor():
			drop_time = .22
			player.set_collision_mask_value(2,false)
			player.set_collision_mask_value(5,false)
			player.velocity.y = 85
		elif player.is_on_floor():
			windup_left = Pose.HOOD_JUMP_WINDUP
		else:
			airborne_grab = true
			player.velocity.y = -jump_speed()
		grace = 0
	if player.is_on_floor(): fall_origin = player.position.y
	fall_origin = minf(fall_origin,player.position.y)
	player.velocity -= encounter.garment_pull.limit_length(45)*24*dt
	slide_player(gripping_frame)
	if gripping_frame:
		shore_wood_frame.follow(to_global(player.position))
	if player.is_on_floor():
		if player.position.y-fall_origin>LETHAL_FALL:
			fail()
			return
		fall_origin = player.position.y
		if phase==Phase.UPRIGHT and player.position.y<375 and player.position.y<checkpoint.y-35:
			checkpoint = player.position
	present(dt)

func jump_speed() -> float:
	var palm := feet()+Vector2(-3,-48)
	for strand in [vine,high_vine,return_vine]:
		var end:Vector2 = strand._sample_fiber(strand.rope_length)
		var gap:float = palm.y-end.y
		if absf(palm.x-end.x)<23 and gap>=-8 and gap<80:
			# Ballistic rise just clears the lowest load-bearing grip.
			return sqrt(2.0*2500.0*clampf(gap+7,16,80))
	return 660.0

func framing() -> Vector2:
	if phase==Phase.FRACTURE: return Vector2(rock.position.x,clampf(rock.position.y+90,-80,510))
	if encounter.impact_hold>0: return Vector2((encounter.LEFT+encounter.wall_x_at(encounter.floor_y(encounter.LEFT)))*.5,495)
	return walk_camera_target(player.position)

func walk_camera_target(feet_position: Vector2) -> Vector2:
	var lead := -70.0 if phase==Phase.RETURN else 55.0
	var horizontal := clampf(feet_position.x+lead,-340,1015)
	var vertical := clampf(feet_position.y-85,-315,570)
	if chapter_shore and feet_position.x<-120:
		# Keep the approach free of the standalone spawn framing clamps.
		var approach := 1.0-smoothstep(-420.0,-120.0,feet_position.x)
		horizontal=lerpf(horizontal,feet_position.x+lead,approach)
		vertical=lerpf(vertical,feet_position.y-85,approach)
	return Vector2(horizontal,vertical)

func update_camera(dt: float) -> void:
	if not chapter_shore:
		camera.position = camera.position.lerp(framing(),1-exp(-dt*4))
	for layer in layers:
		layer.sprite.position = layer.at+(camera.position-Vector2(300,430))*(Vector2.ONE-layer.travel)
	return_marker.hide()

func present(dt: float) -> void:
	update_camera(dt)
	if swinging != null:
		swinging.present(dt)
		hud.text = "W / S 攀藤　 A / D 摆荡　 空格 松手"
		return
	pose.apply({"feet":player.position,"velocity":player.velocity,"grounded":player.is_on_floor(),"jump_windup":1.0-windup_left/Pose.HOOD_JUMP_WINDUP if windup_left>0 else -1.0,"facing":facing,"action": &"push" if pushed else Pose.ACTION_NONE,"visual_scale":Pose.HOOD_VISUAL_SCALE*ACTOR_SIZE})
	actor.contact_reach = clampf(absf(rock.position.x-player.position.x)-RADIUS,8,24) if phase==Phase.BRIDGE else 15
	actor.contact_sink = 4.0
	actor.rope_allowed = false
	if pushed:
		if rock_push_age < ROCK_BRACE_TIME+.22 or absf(rock_velocity().x)<12.0:
			pose.action = &"brace_push"
			pose.action_progress = .76*smoothstep(0.0,ROCK_BRACE_TIME,rock_push_age)
		else:
			actor.grip_distance += absf(player.get_position_delta().x)/shore_scale
	if stump_grip_age > 0.0 or stump_recovery > 0.0:
		if stump_recovery > 0.0:
			pose.action = &"grip_release"
			pose.action_progress = 1.0 - stump_recovery / STUMP_RECOVERY_TIME
		else:
			pose.action = &"brace_push"
			pose.action_progress = stump_grip_age / STUMP_BRACE_TIME * .25 \
				if stump_grip_age < STUMP_BRACE_TIME else .25 + .75 * effort / STUMP_LOAD_TIME
		actor.contact_reach = stump_hand_reach
		actor.contact_sink = 1.0
	var drag_ground := Callable()
	if is_instance_valid(shore_wood_frame):
		shore_wood_frame.apply_grip(actor, pose, shore_scale)
		drag_ground = shore_wood_frame.drag_ground()
	actor.sync_pose(dt,pose)
	actor.apply_surface_contact(dt,player,player.is_on_floor(),ACTOR_SIZE*shore_scale,drag_ground)
	# The actor helper samples support in world units and applies a local offset.
	if shore_scale!=1.0:
		actor.position.y += actor.support_offset*(1.0/shore_scale-1.0)
	hud.text = ""
	if player.position.x < 20: hud.text = "A / D 移动　空格 跳跃　R 重来"
	if phase==Phase.UPRIGHT and player.position.distance_to(high_vine.last_rope_tip)<115: hud.text = "跳抓上层藤蔓　·　W 攀高，向右摆入树冠"
	if phase == Phase.UPRIGHT and player.position.distance_to(BASE)<62: hud.text = "按住 F + D 推倒断桩"
	if phase == Phase.BRIDGE and stump_forward_lock and at_stump_edge(): hud.text = "松开 D，再向前下到木桥"
	if phase == Phase.BRIDGE and player.position.distance_to(rock.position)<85: hud.text = "从石头右侧按住 F + A 推动"
	if encounter.impact_hold>0:
		hud.text="蛛网已破"
		return
	if phase == Phase.RETURN:
		var at := player.position
		if at.x>950:
			guide(Vector2(995,-28),"↙  下层岩台","从岩台左端跳向对面的短藤，抓住后向上爬回树枝")
		elif at.x>670 and at.y<100:
			guide(Vector2(625,69),"←  左枝","跳回树身下层粗枝，向左穿过树杈靠近上层藤")
		elif at.y<165:
			guide(high_vine._sample_fiber(clampf(at.y-high_vine.knot.y-35,15,high_vine.rope_length)),"↓  上层藤","向左跳抓上层藤，按 S 下滑到中层枝")
		elif at.y<390:
			guide(vine._sample_fiber(clampf(at.y-vine.knot.y-35,15,vine.rope_length)),"↓  岸坡藤","沿中层枝向左下，抓岸坡藤下到林地")
		else: hud.text = "向左返回岸坡"
	if phase == Phase.COMPLETE: hud.text = "" if chapter_shore else "已返回林地　·　R 重新开始"


func guide(target:Vector2,caption:String,instruction:String) -> void:
	return_marker.position = target+Vector2(-16,-30)
	return_marker.text = caption
	return_marker.show()
	hud.text = instruction

func _unhandled_key_input(event: InputEvent) -> void:
	if chapter_shore:return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_meta(&"inkfall_debug_return",20)
		get_tree().change_scene_to_file("res://scenes/main.tscn")

func _exit_tree() -> void:
	wind.stop()
	sound.stop()
