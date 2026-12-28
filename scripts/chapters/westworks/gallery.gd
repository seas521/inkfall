extends Node2D
const DARK=Color.BLACK
const IRON=Color.BLACK
const LAMP=preload("res://assets/art/descent/mine-v10/lamp.png")
const STONE=preload("res://assets/art/descent/mine-v12/ballast.png")
const PULLEY=preload("res://assets/art/descent/mine-shaft-v1/pulley.png")
const GEAR=preload("res://assets/art/descent/mine-relay-v2/cast-winding-machine.png")
const TUFT=preload("res://assets/art/polyfork/forest-v1/scorched-grass-no-soil-v1.png")
const SOD=preload("res://assets/art/forest_rift/bank-sod.png")
const ROOT=preload("res://assets/art/forest_rift/understory-deadfall.png")
var game
const Plates=preload("res://scripts/chapters/westworks/foundry.gd")
var rng:=RandomNumberGenerator.new()
var field:=SubViewport.new()
var air:=ShaderMaterial.new()
var wall:=ColorRect.new()
var well_light:=ColorRect.new()
var sky:=TextureRect.new()
var mist:=TextureRect.new()
var fissures:=Node2D.new()
var tunnels:=Node2D.new()
var distance_layer:=Node2D.new()
var middle:=Node2D.new()
const Bays=preload("res://scripts/chapters/westworks/rear_bays.gd")
var rear:=Node2D.new()
var dust:=Node2D.new()
var fixtures:=Node2D.new()
var bank:=Node2D.new()
var track:=Node2D.new()
var embankment:=Node2D.new()
var drift:=Node2D.new()
var flashes:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var mechanics:=Node2D.new()
var front:=Node2D.new()
var n:Node2D
var halo:=GradientTexture2D.new()
var silhouettes:Dictionary={}
var iris:=ColorRect.new()
var lamps:=[Vector3(1140,226,207),Vector3(1600,1290,116),Vector3(-424,902,442),Vector3(-1810,2050,187),Vector3(-2590,763,154)]
# Apertures set behind breaks in the crown, the guides, and the west truss.
var lights:=[Vector4(120,32,.69,.86),Vector4(2410,237,-.41,.46),Vector4(1570,658,.35,.65),Vector4(1110,1040,.47,.76),Vector4(514,1030,-.48,.63),Vector4(-176,1080,-.61,.64),Vector4(-1620,939,.57,.92),Vector4(-2300,641,-.64,.56),Vector4(-2490,2012,.49,.12),Vector4(-2980,1270,.21,.62)]
var bulbs:=PackedVector2Array()

func _ready()->void:
	air.shader=preload("res://scripts/chapters/westworks/air.gdshader")
	air.set_shader_parameter("seam",float(game.integrated))
	# Backlight and veil share one low-frequency field. Only the fog is
	# sampled at reduced resolution. Geometry stays at the native resolution.
	visibility_changed.connect(_sync_field)
	_sync_field()
	field.disable_3d=true
	field.use_hdr_2d=true
	field.world_2d=World2D.new()
	field.size=Vector2i(get_viewport_rect().size*.375)
	add_child(field)
	var light:=ColorRect.new()
	light.size=field.size
	light.material=air
	field.add_child(light)
	for plane in [sky,mist]:
		plane.texture=field.get_texture()
		plane.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		plane.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		plane.material=ShaderMaterial.new()
		plane.material.shader=preload("res://scripts/chapters/westworks/air_plane.gdshader")
	sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0,.06,.25,.58,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.8),Color(1,1,1,.32),Color(1,1,1,.09),Color(1,1,1,0)])
	halo.gradient=g
	halo.width=256
	halo.height=256
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1,.5)
	mist.material.set_shader_parameter("mist",true)
	mist.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for layer in [fissures,distance_layer,tunnels,middle,rear,mist,dust,fixtures,mechanics,front]:add_child(layer)
	scenery()
	# Keep the mill feed and its receiving head readable through separate
	# openings. The hoist occupies an open shaft, with no crossing footbridge.
	pit_layer(distance_layer,6,.41,far_view,[
		Vector4(78,760,966,517)
	],Vector4(32,0,0,0))
	pit_layer(middle,3,.45,mine,[
		Vector4(-2780,936,-1710,704)
	],Vector4(28,0,0,0))
	pit_layer(rear,3,.68,rear_view,[],Vector4.ZERO)
	dust.draw.connect(slide_dust)
	well_light.material=ShaderMaterial.new()
	well_light.material.shader=preload("res://scripts/chapters/westworks/well_light.gdshader")
	well_light.mouse_filter=Control.MOUSE_FILTER_IGNORE
	well_light.z_index=9
	add_child(well_light)
	air.set_shader_parameter("openings",PackedVector4Array(lights))
	well_light.material.set_shader_parameter("air_field",field.get_texture())
	wall.position=Vector2(-4380,2190)
	wall.size=Vector2(710,680)
	wall.mouse_filter=Control.MOUSE_FILTER_IGNORE
	wall.material=ShaderMaterial.new()
	wall.material.shader=preload("res://scripts/chapters/westworks/cistern.gdshader")
	fixtures.add_child(wall)
	game.drive.halo=halo
	add_child(game.drive)
	fixtures.draw.connect(fixed)
	for section in [bank,embankment,track,drift]:fixtures.add_child(section)
	bank.draw.connect(draw_bank)
	embankment.draw.connect(draw_embankment)
	track.draw.connect(draw_track)
	drift.draw.connect(draw_drift)
	mechanics.draw.connect(moving)
	pit_layer(front,4,1.,close,[],Vector4.ZERO)
	front.z_index=10
	rng.seed=8328
	iris.material=ShaderMaterial.new()
	iris.material.shader=preload("res://scripts/chapters/westworks/aperture.gdshader")
	iris.mouse_filter=Control.MOUSE_FILTER_IGNORE
	iris.z_index=14
	var capture:=BackBufferCopy.new()
	capture.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	capture.z_index=13
	add_child(capture)
	add_child(iris)
	var resolve:=BackBufferCopy.new()
	resolve.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	resolve.z_index=15
	add_child(resolve)
	present()

func recess(layer:Node2D,source:Texture2D,rect:Rect2,gain:float,threshold:float,flip:=false)->void:
	var rock_face:=Sprite2D.new()
	# Reduce each source once. Do not project the surface detail onto the playable view.
	if not silhouettes.has(source):
		var mask:=source.get_image()
		if mask.is_compressed():mask.decompress()
		mask.convert(Image.FORMAT_L8)
		mask.resize(88,50,Image.INTERPOLATE_LANCZOS)
		silhouettes[source]=ImageTexture.create_from_image(mask)
	rock_face.texture=silhouettes[source]
	rock_face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	rock_face.position=rect.get_center()
	rock_face.scale=rect.size/rock_face.texture.get_size()
	rock_face.flip_h=flip
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://scripts/chapters/westworks/strata.gdshader")
	ink.set_shader_parameter("low",threshold*.16)
	ink.set_shader_parameter("high",threshold)
	ink.set_shader_parameter("extinction",gain*.62)
	ink.set_shader_parameter("haze",.046 if layer==fissures else .018)
	rock_face.material=ink
	layer.add_child(rock_face)

func scenery()->void:
	var chasm:=preload("res://assets/art/descent/04-scree-chute-v2.png")
	var roots:=preload("res://assets/art/descent/02-wet-recess-v2.png")
	var vault:=preload("res://assets/art/descent/05-bat-cavern-v2.png")
	var adit:=preload("res://assets/art/descent/mine-pair-v1/depth.png")
	var rim:=preload("res://assets/art/descent/post-bridge/root-cliff-depth-v1.png")
	recess(fissures,rim,Rect2(-566,-196,1710,938),.75,.59)
	recess(fissures,chasm,Rect2(288,-117,1700,1230),.82,.62,true)
	recess(fissures,vault,Rect2(-2140,312,2260,1400),.79,.53)
	recess(fissures,roots,Rect2(-2090,1250,1860,1310),.82,.57,true)
	recess(tunnels,roots,Rect2(-416,-162,1600,980),.57,.51)
	recess(tunnels,adit,Rect2(181,767,2010,1110),.56,.20)
	recess(tunnels,chasm,Rect2(-2300,685,1750,1120),.57,.53)
	recess(tunnels,vault,Rect2(-3010,1430,2170,1500),.74,.64,true)

func lamp_point(a:Vector3)->Vector2:
	var angle:=sin(game.clock*1.21+a.x)*.035
	return Vector2(a.x,a.y)+Vector2(-sin(angle),cos(angle))*a.z

# Render the light field on the very first frame of the handover.
func _sync_field()->void:
	field.render_target_update_mode=SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func present()->void:
	var focus:Vector2=game.view
	var z:float=game.magnification
	sky.size=get_viewport_rect().size/z+Vector2(8,8)
	sky.position=focus-sky.size*.5
	mist.size=sky.size
	mist.position=sky.position
	var margin:=Vector2(12.,12.)/z
	iris.position=sky.position-margin
	iris.size=sky.size+2.*margin
	var point:Vector2=(game.feet-focus)/sky.size
	iris.material.set_shader_parameter("focus",Vector2(.5,.5)+point*.28)
	iris.material.set_shader_parameter("amount",smoothstep(.05,1.2,game.clock))
	bulbs.clear()
	for a:Vector3 in lamps:bulbs.append(lamp_point(a)+Vector2(0,35))
	air.set_shader_parameter("car_y",710.-game.cage_height)
	air.set_shader_parameter("lamps",bulbs)
	air.set_shader_parameter("centre",focus)
	air.set_shader_parameter("span",sky.size)
	well_light.position=sky.position
	well_light.size=sky.size
	well_light.visible=sky.position.y+sky.size.y>2170. and sky.position.x< -1800.
	well_light.material.set_shader_parameter("origin",sky.position)
	well_light.material.set_shader_parameter("span",sky.size)
	var mid:float=game.drive.ramp+game.drive.LENGTH*.5
	air.set_shader_parameter("ramp_center",Vector2(mid,game.drive.runway(mid)))
	air.set_shader_parameter("hatch",smoothstep(1.84,2.64,game.trial))
	air.set_shader_parameter("wind_travel",game.drive.wind_travel)
	if sky.position.x<game.drive.BANK and sky.position.y+sky.size.y>2190.:
		var fill:float=game.drive.depth/game.drive.DEPTH
		wall.material.set_shader_parameter("fill",fill)
		wall.material.set_shader_parameter("clock",game.clock)
	air.set_shader_parameter("walker",game.feet)
	air.set_shader_parameter("weight_pos",game.drive.magnet)
	air.set_shader_parameter("blade_pos",game.drive.ball)
	var strikes:Array=game.drive.strikes
	for j in 3:
		var pulse:=Vector3.ZERO
		if j<strikes.size():
			pulse=strikes[-1-j]
			pulse.z=exp(-13.*(game.drive.elapsed-pulse.z))
		flashes[j]=pulse
	air.set_shader_parameter("strikes",flashes)
	air.set_shader_parameter("rotor_phase",Vector2(game.drive.phase,game.drive.speed))
	air.set_shader_parameter("clock",game.clock)
	fissures.position=focus*Vector2(.48,.22)
	tunnels.position=focus*Vector2(.205,.097)
	distance_layer.position=focus*Vector2(.31,.13)
	middle.position=focus*Vector2(.135,.063)
	rear.position=focus*Vector2(.074,.039)
	front.position=-focus*.10
	front.get_child(0).material.set_shader_parameter("feet",game.feet-front.position)
	var emitting:bool=game.impact_age>=0. and game.impact_age<game.SLIDE_TIME+1.25 and game.entering
	if emitting or dust.visible!=emitting:
		dust.visible=emitting
		dust.queue_redraw()
	game.drive.visible=sky.position.y+sky.size.y>1640. and sky.position.x< -1040.
	# All moving assemblies in the upper mill end above the intake.
	mechanics.visible=sky.position.y<2130.
	if mechanics.visible:mechanics.queue_redraw()

func line(x:float,y:float,u:float,v:float,w:float=3.,ink:Color=DARK)->void:
	n.draw_line(Vector2(x,y),Vector2(u,v),ink,w,true)

func bar(x:float,y:float,w:float,h:float,ink:Color=DARK)->void:
	n.draw_rect(Rect2(x,y,w,h),ink)

func stamp(tex:Texture2D,x:float,y:float,w:float,h:float,ink:Color=DARK)->void:
	n.draw_texture_rect(tex,Rect2(x,y,w,h),false,ink)

func glow(x:float,y:float,w:float,h:float,a:float)->void:
	stamp(halo,x-w*.5,y-h*.5,w,h,Color(1,1,1,a))

func cord(a:Vector2,b:Vector2,sag:float,width:float,ink:Color=DARK)->void:
	var pts:=PackedVector2Array()
	for i in 33:
		var t:=i/32.
		pts.append(a.lerp(b,t)+Vector2(0,4*t*(1.-t)*sag))
	n.draw_polyline(pts,ink,width,true)

func beam(x:float,y:float,h:float,w:float,ink:Color)->void:
	var extent:=minf(h,330.)
	stamp(Plates.pier,x-w*3.26,y-10.,w*6.52,extent+20.,Color.WHITE)
	if h>extent:bar(x-w*.46,y+extent-28.,w*.92,h-extent+30.,ink)

func seat(x:float,y:float,d:float,ink:Color)->void:
	var outline:=PackedVector2Array()
	for p:Vector2 in [Vector2(0,0),Vector2(37,0),Vector2(36,5),Vector2(23,7),Vector2(12,16),Vector2(7,28),Vector2(0,28)]:
		outline.append(Vector2(x+p.x*d,y+p.y))
	n.draw_colored_polygon(outline,ink)
	bar(x-4,y+23,9,4,ink)

func span(x:float,y:float,length:float,h:float,ink:Color)->void:
	var count:=ceili(length/637.)
	var step:=length/count
	for i in count:
		var start:=x+i*step
		if i%3==1 or step<245.:
			bar(start,y,step+1,h*.67,ink)
			stamp(Plates.carriage,start+step*.12,y+h*.58,step*.57,h*.84,ink)
		else:
			stamp(Plates.span,start-6,y-h*.14,step+12,h*1.43,Color.WHITE)
	if y>1620 and y<1800:return
	for i in range(4*count+1):
		var u:=x+i*step*.25
		line(u,y,u,y-44,4,ink)
	line(x,y-43,x+length,y-43,3,ink)

# Rasterize the two planes once. Opaque silhouettes merge at their joints
# before atmospheric attenuation, avoiding dark seams wherever members overlap.
func pit_layer(layer:Node2D, reduction:int, opacity:float, painter:Callable, ramps:Array[Vector4], widths:Vector4)->void:
	var buffer:=SubViewport.new()
	buffer.disable_3d=true
	buffer.world_2d=World2D.new()
	buffer.transparent_bg=true
	buffer.size=Vector2i(7800,4200)/reduction
	buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(buffer)
	var plane:=Node2D.new()
	plane.scale=Vector2.ONE/reduction
	plane.position=Vector2(4200,600)/reduction
	buffer.add_child(plane)
	var supports:Array[Vector3]=[]
	for ramp in ramps:
		var count:=ceili(Vector2(ramp.x,ramp.y).distance_to(Vector2(ramp.z,ramp.w))/395.)
		for j in count:
			var p:=Vector2(ramp.x,ramp.y).lerp(Vector2(ramp.z,ramp.w),(j+.5)/count)
			supports.append(Vector3(p.x,p.y,(ramp.w-ramp.y)/(ramp.z-ramp.x)))
	plane.draw.connect(func():
		painter.call(plane)
		for post in supports:trestle(Vector2(post.x,post.y),post.z)
	)
	var image:=Sprite2D.new()
	image.centered=false
	image.position=Vector2(-4200,-600)
	image.texture=buffer.get_texture()
	image.scale=Vector2.ONE*reduction
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var mat:=ShaderMaterial.new()
	if layer==front:
		mat.shader=preload("res://scripts/chapters/westworks/near_iron.gdshader")
		image.material=mat
		layer.add_child(image)
		return
	mat.shader=preload("res://scripts/chapters/westworks/pit_depth.gdshader")
	mat.set_shader_parameter("density",opacity)
	mat.set_shader_parameter("intake_wall",layer==rear)
	mat.set_shader_parameter("rail_bank",layer==middle)
	mat.set_shader_parameter("widths",widths)
	var spans:=PackedVector4Array(ramps)
	spans.resize(4)
	mat.set_shader_parameter("ramps",spans)
	mat.set_shader_parameter("blur_radius",6.8 if reduction>3 else 3.4)
	mat.set_shader_parameter("softness",1.3 if reduction>3 else .86)
	mat.set_shader_parameter("origin",.132)
	image.material=mat
	layer.add_child(image)

func arcade(x:float,y:float,width:float,rise:float,foot:float)->void:
	var rim:=PackedVector2Array()
	for j in 51:
		var a:=PI*j/50.
		var wear:=sin(a*29.+x)*4.+cos(a*73.)*3.
		rim.append(Vector2(x+width*.5*(1.-cos(a)),y-sin(a)*(rise+wear)))
	rim.append(Vector2(x+width,y-rise-96))
	rim.append(Vector2(x,y-rise-96))
	n.draw_colored_polygon(rim,DARK)
	for post:float in [x,x+width]:
		bar(post-39,y-28,78,foot-y+29)
		bar(post-57,y-33,114,35)
		bar(post-49,y,98,23)
		bar(post-65,foot-68,130,78)
		for j in 6:
			var h:=rng.randf_range(6,65)
			var u:=post+rng.randf_range(-65,65)
			line(u,foot-11,u+12,foot-h,17)

func trestle(p:Vector2,grade:float)->void:
	bar(p.x-15,p.y,30,668)
	bar(p.x-29,p.y,58,25)
	for side in [-1.,1.]:
		var dx:float=side*94.
		line(p.x,p.y+108,p.x+dx,p.y+grade*dx,16)

func far_view(plane:Node2D)->void:
	n=plane
	rng.seed=116
	# Recess behind the winch. The back wall breaks only at the ladder well.
	rock([Vector2(438,1200),Vector2(650,1210),Vector2(755,1140),
		Vector2(921,1164),Vector2(1010,1080),Vector2(1124,1045),
		Vector2(1157,964),Vector2(1555,968),Vector2(1710,1150),
		Vector2(2090,1212)],-564,12)
	# Upper tunnels are partly buried behind the descending bank.
	arcade(342,473,666,330,895)
	arcade(1008,473,494,330,895)
	# The old incline terminates inside the stone receiving head.
	bar(924,385,119,441)
	bar(906,466,158,61)
	for k in 3:
		bar(1220+54*k,170,14,660)
	cord(Vector2(1052,320),Vector2(1420,286),196,9)
	cord(Vector2(1560,580),Vector2(1953,520),275,11)
	cord(Vector2(1560,580),Vector2(1953,520),304,6)

func rear_view(plane:Node2D)->void:
	Bays.paint(self,plane)

func mine(plane:Node2D)->void:
	n=plane
	rng.seed=14630
	# The return belt drops into a receiving hopper by the cage.
	# An excavated return shaft behind the cage. Its battered lip overlaps
	# the far arch and the cable duct disappears into the same abutment.
	rock([Vector2(1120,136),Vector2(1286,355),Vector2(1388,382),Vector2(1456,344),Vector2(1531,409),Vector2(1610,392),Vector2(1765,208),Vector2(1940,243),Vector2(2070,126),Vector2(2490,68)],-660,18)
	rock([Vector2(1120,574),Vector2(1270,579),Vector2(1370,500),Vector2(1432,534),Vector2(1510,692),Vector2(1590,734),Vector2(1670,865),Vector2(1815,773),Vector2(1882,830),Vector2(2020,801),Vector2(2080,580),Vector2(2130,517),Vector2(2210,390),Vector2(2380,249),Vector2(2490,621)],410,14)
	for u in [1696,1744]:
		bar(u,161,17,676)
		bar(u-5,566,27,37)
		line(u,457,u-107,310,14)
		bar(u-6,408,32,14)
	bar(1613,404,163,19)
	cord(Vector2(1633,413),Vector2(1815,222),86,7)
	cord(Vector2(1761,418),Vector2(2120,107),211,6)
	cord(Vector2(1760,416),Vector2(2120,108),235,3)
	# Broken stone cheeks at the vent mouth, with exposed ladder irons.
	rock([Vector2(1830,245),Vector2(1876,338),Vector2(1920,348),Vector2(1974,445),Vector2(1991,436),Vector2(2005,374),Vector2(2068,254),Vector2(2114,169)],-350,10)
	for k in 5:
		line(2076+k*4,437+19*k,2128+4*k,429+19*k,6)
	line(2075,421,2098,533,10)
	line(2126,390,2151,531,12)
	for u in [1295,1339,1411,1562,1598,1890]:
		root(u,231,240,9,DARK)
	# Receiving pocket beneath the west landing. An enclosed gravity chute
	# feeds the bottom of the incline, in the same parallax plane as its belt.
	rock([Vector2(-2420,1020),Vector2(-2030,1170),Vector2(-1830,1410),Vector2(-1670,1465),Vector2(-1485,1490),Vector2(-1340,1570),Vector2(-1280,1710)],910,14)
	bar(-1852,1097,68,349)
	stamp(Plates.span,-1985,1078,502,64)
	n.draw_colored_polygon(PackedVector2Array([Vector2(-1820,1111),Vector2(-1507,1111),
		Vector2(-1514,1184),Vector2(-1618,1281),Vector2(-1648,1465),Vector2(-1707,1479),
		Vector2(-1697,1287),Vector2(-1792,1231)]),DARK)
	line(-1699,1293,-1611,1282,15)
	bar(-1752,1462,155,46)
	cord(Vector2(-1518,1120),Vector2(-1650,1364),55,5)
	# The inclined conveyor empties into a lined bin over the stamp mill.
	n.draw_colored_polygon(PackedVector2Array([Vector2(315,1130),Vector2(598,1121),Vector2(595,1210),Vector2(461,1328),Vector2(387,1328),Vector2(322,1212)]),DARK)
	line(300,1128,611,1119,18)
	bar(379,1321,94,32)
	for pier in [318,585]:
		bar(pier,1123,19,619)
		line(pier,1438,431,1343,15)
	line(427,1342,654,1590,42)
	line(403,1356,631,1604,6)
	bar(618,1576,83,138)
	n.draw_colored_polygon(PackedVector2Array([Vector2(1520,1411),Vector2(1920,1404),Vector2(1790,1587),Vector2(1640,1587)]),DARK)
	bar(1628,1580,171,96)
	for x:float in [1517,1917]:
		bar(x-18,1374,36,651)
		cord(Vector2(x,1380),Vector2(x+390,745),176,8)
	for x:float in [-1990,-1850,412]:
		bar(x-12,80,24,1069.)
		for j in 4:bar(x-19,140+j*270,38,15)
	for i in 22:
		var x:=rng.randf_range(-280,1160)
		root(x,35,rng.randf_range(180,444),rng.randf_range(7,40),DARK)
	# A slumped bank at the foot of the distant incline. Its open cut
	# leaves the old trestle visible through the gap between rockfalls.
	rock([Vector2(-470,360),Vector2(15,257),Vector2(161,347),Vector2(295,468),Vector2(434,483),Vector2(518,551),Vector2(631,593),Vector2(698,645),Vector2(798,728),Vector2(861,747),Vector2(908,683),Vector2(1005,661),Vector2(1068,608),Vector2(1159,571),Vector2(1440,683)],600,14)
	line(888,717,1014,673,15)
	line(926,705,1017,689,10)
	line(947,705,939,654,10)
	line(1003,682,1009,625,13)
	stamp(ROOT,966,601,158,78)
	rock([Vector2(-2430,1790),Vector2(-1560,1702),Vector2(-400,1583),Vector2(15,1510),Vector2(577,1635),Vector2(1580,1667),Vector2(2210,1450)],381,23)

func root(x:float,y:float,h:float,w:float,ink:Color)->void:
	var p:=Vector2(x,y)
	var a:=rng.randf_range(-.62,.62)
	for j in 13:
		var q:=p+Vector2(sin(a),cos(a))*h/13.
		var r:=w*(1.-j/13.)
		n.draw_line(p,q,ink,r,true)
		n.draw_circle(p,r*.52,ink)
		if j==4 or j==8:
			var side:=rng.randf_range(-.85,.85)
			cord(p,p+Vector2(side*h*.28,h*.23),-h*.04,maxf(.8,r*.21),ink)
		a=clampf(a+rng.randf_range(-.38,.38),-.9,.9)
		p=q

# Rock edges are subdivided along the cut. The walkable root uses the exact support function.
func rock(points:Array,thickness:float,rough:float,ink:Color=DARK,underside:Array=[])->void:
	var shape:=PackedVector2Array()
	for i in range(1,points.size()):
		var a:Vector2=points[i-1]
		var b:Vector2=points[i]
		var steps:=maxi(1,ceili(absf(b.x-a.x)/5.))
		for j in steps:
			var p:=a.lerp(b,j/float(steps))
			p.y+=rough*(sin(p.x*.033)+.4*sin(p.x*.114)+rng.randf_range(-.27,.27))
			shape.append(p)
	shape.append(points[-1])
	shape.append(points[-1]+Vector2(0,thickness))
	shape.append_array(PackedVector2Array(underside))
	shape.append(points[0]+Vector2(0,thickness))
	n.draw_colored_polygon(shape,ink)

# Channel irons take the ladder load into the deck and the lower landing.
# Keep the throat open behind the climber, even at the intermediate floor.
func ladder(x:float,y:float,h:float)->void:
	stamp(Plates.hatch,x-75,y-45,150,105)
	var sections:=ceili(h/180.)
	# Clip the last flight to preserve the same 18px pitch as shaft_climb.
	var length:=180.
	for i in sections:
		var dy:=length*i
		var run:=minf(length,h-dy)
		n.draw_texture_rect_region(Plates.ladder,Rect2(x-24,y+dy,48,run),Rect2(0,0,96,2*run),DARK)
	# The landing supports the rails. The intermediate ties sit behind the rungs.
	bar(x-78,y+12,13,h-12)
	for j in range(1,sections):
		line(x-73,y+j*length,x-17,y+j*length,8)
		line(x-73,y+j*length+40,x-36,y+j*length,5)
	bar(x-22,y+h-11,44,13)

# Waste ore accumulates against uprights and in the lee of sleepers.
# The shallow edge crosses the sole by a few pixels. Larger spoil stays behind it.
func spoil(left:float,right:float,level:float,seed_value:int)->void:
	var r:=RandomNumberGenerator.new()
	r.seed=seed_value
	var x:=left
	while x<right:
		var y:float=game.slope(x) if level<0. else level
		var worn:=clampf(.45+.32*sin(x*.033)+.4*sin(x*.008),0.,1.)
		var width:=r.randf_range(3,14)
		var h:=r.randf_range(.4,3.2)*(.45+worn)
		n.draw_colored_polygon(PackedVector2Array([Vector2(x-1,y+2),Vector2(x,y-h*.63),Vector2(x+width*.6,y-h),Vector2(x+width,y+1),Vector2(x+width,y+5),Vector2(x-1,y+5)]),DARK)
		x+=width+r.randf_range(-1,4)
	for i in int((right-left)/89):
		var cx:=r.randf_range(left+22,right-22)
		if level==1690 and (cx>265 and cx<691 or absf(cx+1300)<84 or absf(cx+1510)<88 or absf(cx-1790)<60):continue
		var scale_factor:=r.randf_range(.4,1.27)
		for j in r.randi_range(5,17):
			var u:=cx+r.randfn(0,18)
			if u<left or u>right:continue
			var base:float=game.slope(u) if level<0. else level
			var w:=r.randf_range(3,17)*scale_factor
			var height:=w*r.randf_range(.26,.94)
			var p:=Vector2(u,base)
			n.draw_colored_polygon(PackedVector2Array([p+Vector2(-w,4),p+Vector2(-w*.57,-height*.76),p+Vector2(w*r.randf_range(-.33,.43),-height),p+Vector2(w,-height*.14),p+Vector2(w,5)]),DARK)

# Seat small patches against the walking tangent. Cover the roots of
# each clump with the next piece of turf, leaving bare runs of shale.
func bank_litter()->void:
	var r:=RandomNumberGenerator.new()
	r.seed=1103
	for cluster:Vector2 in [Vector2(-56,100),Vector2(115,160),Vector2(366,68),Vector2(484,119),Vector2(711,151),Vector2(912,67),Vector2(1058,186),Vector2(1382,96),Vector2(1580,90)]:
		var u:=cluster.x
		while u<cluster.x+cluster.y:
			var base:float=game.slope(u)
			var tilt:=atan2(game.slope(u+10.)-game.slope(u-10.),20.)
			var tuft:=1.-smoothstep(0.,cluster.y*.45,absf(u-cluster.x-cluster.y*.32))
			var size:=r.randf_range(.018,.051)+tuft*.036
			var flip:float=-1. if r.randf()<.5 else 1.
			n.draw_set_transform(Vector2(u,base+3),tilt*.53+r.randf_range(-.33,.18),Vector2(size*flip*r.randf_range(.8,1.6),size))
			stamp(TUFT,-269,-425,512,512)
			u+=r.randf_range(6.,25.)
		var mid:=cluster.x+cluster.y*.5
		var angle:=atan2(game.slope(mid+34.)-game.slope(mid-34.),68.)
		n.draw_set_transform(Vector2(mid,game.slope(mid)+3.),angle)
		stamp(SOD,-cluster.y*.65,-12,cluster.y*1.3,16)
	n.draw_set_transform(Vector2.ZERO)
	# Broken root ridges follow the grade, with the high end buried in shale.
	for patch:Vector3 in [Vector3(318,83,.26),Vector3(754,107,.31),Vector3(1024,59,.39)]:
		var angle:=atan2(game.slope(patch.x+22)-game.slope(patch.x-22),44.)
		n.draw_set_transform(Vector2(patch.x,game.slope(patch.x)+5.),angle)
		stamp(ROOT,-patch.y*.5,-patch.y*patch.z,patch.y,patch.y*patch.z)
	n.draw_set_transform(Vector2.ZERO)

func fixed()->void:
	n=fixtures
	# Light spilling from the lower drift behind the broken ballast.
	for p in [Vector2(884,654),Vector2(336,1662),Vector2(-257,1646),Vector2(1413,1666),Vector2(-2050,2604)]:
		glow(p.x,p.y,527,225,.21)
	rng.seed=342

	for x in [-1115,-460,153,916,2060]:
		# The shoring catches discarded lagging and angular shale.
		var side:=1. if x<0 else -1.
		var toe:=Vector2(x,1690)
		var pile:=PackedVector2Array()
		for p:Vector2 in [Vector2(-36,3),Vector2(-24,-8),Vector2(-15,-9),Vector2(-4,-28),Vector2(15,-32),Vector2(19,-23),Vector2(28,-24),Vector2(36,-15),Vector2(54,-12),Vector2(58,-6),Vector2(77,-8),Vector2(88,4)]:
			pile.append(toe+Vector2(p.x*side,p.y))
		n.draw_colored_polygon(pile,DARK)
		line(x+side*28,1674,x+side*69,1665,5)
		line(x+side*62,1666,x+side*79,1664,2)
		cord(toe+Vector2(side*38,-9),toe+Vector2(side*96,0),-14,2)


# Separate canvas bounds allow Godot to reject whole storeys.
func draw_bank()->void:
	n=bank
	spoil(-400,1660,-1,612)
	spoil(1818,2120,710,141)
	var land:=PackedVector2Array()
	for x in range(-1600,1691,5):
		var y:float=game.slope(x)
		land.append(Vector2(x,y))
	land.append(Vector2(1690,774))
	for x in range(1689,-1601,-9):
		land.append(Vector2(x,910+sin(x*.009)*40+sin(x*.045)*8+minf(0,(1600-x)*.8)))
	n.draw_colored_polygon(land,DARK)
	stamp(ROOT,1284,616,252,126)
	bank_litter()
	rng.seed=9217
	for i in 97:
		var x:=rng.randf_range(-1460,1590)
		root(x,852,rng.randf_range(70,337),rng.randf_range(1,10),DARK)
	rock([Vector2(-900,230),Vector2(-160,218),Vector2(-88,144),Vector2(-74,74)],-74,10)
	rock([Vector2(100,68),Vector2(207,133),Vector2(490,121),Vector2(749,246),Vector2(1078,310),Vector2(1650,128),Vector2(2030,91)],-94,15)
	for i in 66:
		var x:=rng.randf_range(150,1380)
		root(x,84+maxf(0,1.-absf(x-1050)/530)*137,rng.randf_range(41,181),rng.randf_range(1,12),DARK)
	# Cable channel under the landing and its broken access panel.
	bar(1846,733,263,25)
	bar(2130,730,307,33)
	line(2012,753,2063,766,8)
	cord(Vector2(1912,748),Vector2(2047,758),51,5)
	cord(Vector2(1902,748),Vector2(2047,758),76,2)
	for xx in [1851,1973,2067,2172,2316,2392]:
		bar(xx,731,9,38)
	# Cage, two guide rails, inspection throat and countershaft.
	for x in [2122,2426]:
		bar(x,32,11,807)
		line(x+16,32,x+16,836,3)
		for j in 5:
			var y:=125+j*147
			bar(x-5,y,26,8)
			bar(x-2,y-12,20,5)
			if j%2==0:line(x-8,y-23,x+23,y+12,4)
		bar(x-11,676,37,42)
		seat(x+8,719,-1,DARK)
		seat(x+8,719,1,DARK)
	cord(Vector2(2122,275),Vector2(2122,641),68,3)
	cord(Vector2(2426,433),Vector2(2493,158),85,4)
	bar(2085,158,410,33)
	line(2124,301,2230,170,19)
	line(2435,290,2338,170,21)
	# The landing is cut into the bank. Broken shale hangs under the sill.
	n.draw_colored_polygon(PackedVector2Array([
		Vector2(1640,717),Vector2(1727,710),Vector2(1740,739),Vector2(1733,765),
		Vector2(1716,772),Vector2(1721,788),Vector2(1708,814),Vector2(1710,827),
		Vector2(1690,849),Vector2(1664,871),Vector2(1640,865)]),DARK)
	rock([Vector2(1610,709),Vector2(1669,707),Vector2(1708,710),Vector2(1750,711)],21,3)
	for u in [1696,1703,1716,1721]:
		root(u,761,70+sin(u)*39,5,DARK)
	bar(1660,710,106,24)
	bar(1814,710,800,24)
	bar(1810,730,50,22)
	line(1826,719,1859,772,10)
	# Three surviving pockets under the deck, with a failed hanger on the east side.
	line(1820,748,2500,748,13)
	for u in [1848,2008,2128,2429]:
		bar(u-7,743,14,90)
		line(u,816,u+68,747,9)
		line(u,760,u+25,747,11)
	line(1845,825,2139,826,11)
	line(2129,828,2257,781,12)
	line(2316,806,2430,825,12)
	cord(Vector2(2204,755),Vector2(2400,750),122,4)
	cord(Vector2(2205,754),Vector2(2395,750),103,2)
	rock([Vector2(2450,710),Vector2(2590,610),Vector2(2670,400),Vector2(2780,180),Vector2(3600,145)],1530,21)

func draw_embankment()->void:
	n=embankment
	rng.seed=9132
	rock([Vector2(-1320,1930),Vector2(-825,1820),Vector2(-350,1836),Vector2(390,2010),Vector2(711,1900),Vector2(2320,1990)],1700,24)

func draw_track()->void:
	n=track
	rng.seed=9217
	spoil(-2047,2240,1690,568)
	spoil(-2826,game.BRIDGE_END-8,game.HIGH,762)
	ladder(game.HATCH,710,980)
	# Suspended storeys and the west trestle.
	for x in [916,2060]:
		for j in [-9,9]:line(x+j,782,x+j,1690,6)
		beam(x,1282,406,31,DARK)
		bar(x-22,1232,44,50)
	bar(888,1264,886,31)
	bar(1806,1264,292,31)
	line(1636,1275,1716,1353,13)
	line(1716,1353,1716,1274,12)
	line(1854,1353,1931,1275,11)
	line(1854,1353,1854,1274,12)
	for x in [916,2060]:
		line(x,1462,x+(1 if x<1000 else -1)*182,1280,19)
	span(884,1708,1340,85,DARK)
	span(game.FALL_EDGE,1698,900-game.FALL_EDGE,57,IRON)
	bar(game.FALL_EDGE,1690,2270-game.FALL_EDGE,10)
	bar(884,1698,1340,12)
	for x in [-1115,-460,153,916,2060]:
		for side in [-1.,1.]:
			seat(x,1689,side,DARK)
			bar(x+side*16-4,1658,9,34)
			for k in 3:
				n.draw_circle(Vector2(x+side*21,1662+k*11),3,DARK)
		cord(Vector2(x-13,1590),Vector2(x+16,1602),41,3)
		line(x+16,1602,x+23,1660,3)
	for x in [-724,1100]:
		cord(Vector2(x,1707),Vector2(x+241,1702),rng.randf_range(48,117),6)
		cord(Vector2(x+22,1710),Vector2(x+241,1704),rng.randf_range(61,135),2)
	for x in [-1940,-1160,-685,-201,478,860,1970]:
		beam(x,1752 if x>900 else 1725,364,52 if x==478 else 41,IRON)
	var anchors:=[-1115,-460,153,279]
	for i in anchors.size()-1:
		beam(anchors[i],924,764,33,DARK)
		cord(Vector2(anchors[i],968),Vector2(anchors[i+1],964),rng.randf_range(220,390),4)
	# Hoist cabinet and upper gallery.
	bar(-1760,943,666,29)
	for x in [-1745,-1136]:line(x,959,x,1095,17)
	line(-1734,1080,-1610,960,16)
	line(-1131,1072,-1227,963,16)
	bar(-1259,971,116,93)
	for x in [-1254,-1154]:
		bar(x,994,6,696)
		bar(x-5,1668,16,24)
		line(x+3,1659,x+22,1688,5)
	bar(-2830,game.HIGH,game.BRIDGE_END+2830,23)
	span(-2800,game.HIGH+26,game.BRIDGE_END+2794,46,IRON)
	stamp(Plates.carriage,-2067,1185,328,119)
	# Anvil shoes sit across both truss chords, flush with the walking line.
	for x:float in game.PRESSES:
		bar(x-57,1690,114,14)
		bar(x-44,1700,88,42)
		bar(x-53,1740,106,16)
		for side in [-1.,1.]:
			line(x+side*34,1723,x+side*75,1755,11)
			bar(x+side*48-4,1694,8,26)
	# Remnants of a broken conduit run terminate on the old rail hangers.
	for x in [-460,153]:
		var y:=1414. if x==153 else 1463.
		bar(x-32,y-8,70,13)
		bar(x-29,y+10,60,6)
		cord(Vector2(x-24,y),Vector2(x+19,y+13),118,4)
		cord(Vector2(x-13,y),Vector2(x+19,y+13),94,2)
		line(x+18,y+32,x+33,y+137,5)
		line(x+33,y+137,x+54,y+171,4)
		for k in 5:
			line(x+54,y+171,x+56+sin(k*15.)*13,y+182+cos(k)*11,1.4)
	cord(Vector2(-460,1463),Vector2(153,1414),115,4)
	cord(Vector2(-460,1466),Vector2(153,1414),144,2)
	# Vertical tie rods carry the rail bridge into the stone ceiling.
	for x in [-1115,-460,153]:
		bar(x-26,892,52,42)
		bar(x-22,1654,44,14)
		for side in [-1,1]:
			line(x,1548,x+side*108,1690,12)
			bar(x-21,1242,42,8)
	# The latch and the west bearing remain under tension until ore is discharged.
	for x in [1004,1960]:
		pulley(x,1310,39,.35)
		bar(x-9,1260,18,62)
		line(x-37,1310,x-37,1668,4)
		line(x+37,1310,x+37,1668,4)
		bar(x-51,1664,102,26)
		for j in 11:
			bar(x-41,1329+29*j,8,10)
	for j in 4:
		cord(Vector2(-455,929),Vector2(153,917),215+j*7,1.5)

func draw_drift()->void:
	n=drift
	# Continuous underside of the service floor over both cisterns.
	bar(-4500,2175,850,39)
	bar(-4380,2211,715,9)
	cord(Vector2(-4209,2214),Vector2(-3925,2215),41,3)
	for x in [-4340,-4086,-3709]:
		bar(x-21,2217,42,12)
		line(x-3,2214,x+44,2214,6)
	# A return pipe penetrates the high water mark; the same shaft continues
	# below the surface, where the water pass refracts and occludes it.
	line(-4290,2206,-4290,2790,14)
	for y in [2237,2351,2550,2758]:
		bar(-4302,y,24,6)
		bar(-4354,y+1,62,4)
		bar(-4380,y-1,28,7)
	bar(-4301,2783,22,10)
	bar(-4550,2190,170,850)
	bar(-4120,2190,60,814)
	bar(-3670,2618,57,380)
	bar(-4510,2870,910,870)
	for x in [-4380,-4120,-4060]:
		bar(x-9,2185,20,20)
	bar(-4132,2224,85,18)
	bar(-4125,2242,70,9)
	bar(-3684,2616,84,23)
	line(-3665,2714,-3572,2643,17)
	line(-4120,2743,-4138,2869,14)
	bar(-4131,2802,79,20)
	glow(-3966,2802,372,229,.24)
	glow(-2460,2840,640,420,.41)
	glow(-2258,2830,430,355,.30)
	glow(-3020,2710,392,362,.32)
	glow(-2164,2942,330,172,.59)
	rng.seed=4120
	spoil(-2910,-2640,2780,320)
	# The chute returns into the west wall behind the rider. Leave open air
	# down the right side of its lip, all the way to the receiving deck.
	n.draw_colored_polygon(PackedVector2Array([Vector2(-2938,1130),Vector2(-2826,1130),
		Vector2(-2828,1154),Vector2(-2864,1163),Vector2(-2995,1809),
		Vector2(-3017,1814),Vector2(-3028,1823),Vector2(-3048,1819),
		Vector2(-3032,1716),Vector2(-2934,1216)]),DARK)
	line(-2920,1152,-3044,1770,8)
	for joint in [Vector2(-2946,1320),Vector2(-3011,1648)]:
		line(joint.x-232,joint.y,joint.x+12,joint.y,15)
		line(joint.x-232,joint.y+108,joint.x-26,joint.y,10)
		bar(joint.x-42,joint.y-13,57,23)
	cord(Vector2(-2976,1326),Vector2(-3126,1349),63,4)
	bar(-3160,1890,620,32)
	for i in range(1,game.FLIGHTS.size()):
		var path:Array=game.FLIGHTS[i]
		ladder(path[0],path[1],path[2]-path[1])
	span(-3080,2200,552,30,DARK)
	for x in [-2950]:
		seat(x,2224,-1,DARK)
		cord(Vector2(x,2220),Vector2(x+238,2220),49,3)
	line(-3670,2641,-3500,2641,27)
	line(-3500,2641,-3060,2803,27)
	bar(-3064,2794,424,26)
	bar(-2925,2780,285,22)
	for x in [-3540,-3310,-3060,-2800]:
		var y:float=game.drive.track(x)+22.
		beam(x,y,530,26,DARK)
		line(x,y+99,x+76,y+31,11)
		line(x,y+87,x-69,y-17,10)
	cord(Vector2(-3490,2650),Vector2(-3092,2798),135,5)
	rock([Vector2(-3615,2940),Vector2(-2880,2870),Vector2(-2600,2870)],1150,1.)
	# A clear shaft under the two insulated contact shoes.
	bar(-2620,3007,300,1050)
	for side in [-1.,1.]:
		var x:float=-2490.+side*111.
		line(x,2880,x+side*10.,3009,13.)
		line(x,2961,x-side*26.,2910,10.)
	glow(-2490,2920,390,275,.36)
	bar(-2380,2870,55,180)
	rock([Vector2(-2054,2870),Vector2(-700,2870)],1400,2)
	bar(-2334,3043,288,1210)
	for x in [-1540]:
		beam(x,2068,802,28,DARK)

	span(-2045,2015,505,79,DARK)
	bar(-1448,2074,59,580)
	stamp(GEAR,-1380,2497,286,139)
	stamp(GEAR,1330,1330,258,132,IRON)
	bar(1314,1454,284,11)
	for x in [1320,1585]:
		bar(x,1287,8,171)
		line(x,1361,x+(53 if x==1320 else -51),1455,9)
	line(1410,1377,955,1258,5)
	line(1480,1377,2060,1260,5)
	for x in [-1740,-1620,-850,-813,230,243,1090,1790,1810]:
		root(x,1701,rng.randf_range(42,167),rng.randf_range(1,5),DARK)
	for x in [-2780,-1990,-1650]:
		line(x,724,x,1130,4)
		line(x,721,x-6,1131,2)
	rock([Vector2(-3900,680),Vector2(-3000,828),Vector2(-2820,763),Vector2(-2350,845),Vector2(-1830,794),Vector2(-1620,876),Vector2(-1390,855)],-1350,16)
	# The chute drops in front of the cut. Keep the rock outside both landings.
	n.draw_colored_polygon(PackedVector2Array([Vector2(-3820,651),Vector2(-3090,694),
		Vector2(-3016,882),Vector2(-3032,957),Vector2(-3005,1039),Vector2(-3012,1128),
		Vector2(-3050,1190),Vector2(-3046,1242),Vector2(-3109,1316),Vector2(-3127,1425),
		Vector2(-3116,1447),Vector2(-3133,1537),Vector2(-3211,1655),Vector2(-3193,1740),
		Vector2(-3199,1771),Vector2(-3171,1867),Vector2(-3146,1892),Vector2(-3178,1920),
		Vector2(-3223,1937),Vector2(-3249,2021),Vector2(-3266,2043),Vector2(-3257,2071),
		Vector2(-3294,2164),Vector2(-3304,2220),Vector2(-3820,2190)]),DARK)
	beam(-2906,1901,304,42,DARK)
	line(-2906,2020,-2799,1914,11)
	line(-2906,2011,-3006,1914,9)
	seat(-2549,1914,-1,DARK)
	# The ribs frame the shaft and anchor the two suspension pins.
	for x in [-1724,-1140]:
		bar(x,759,16,195)
		bar(x-8,911,32,15)
	for x in [-3070,-2810,-2440,-1810]:
		cord(Vector2(x,789),Vector2(x+170,806),96,4)
		root(x,790,rng.randf_range(117,278),7,DARK)
	for i in 39:
		var x:=rng.randf_range(-3070,-1170)
		if absf(x-game.drive.INLET)<140. or x< -2330.:continue
		var y:=2870.
		stamp(STONE,x,y-6,39,11)

func pulley(x:float,y:float,r:float,a:float)->void:
	n.draw_set_transform(Vector2(x,y),a)
	stamp(PULLEY,-r,-r,2*r,2*r)
	n.draw_set_transform(Vector2.ZERO)
	n.draw_circle(Vector2(x,y),r*.14,DARK)

func pendant(x:float,y:float,length:float)->void:
	var p:=lamp_point(Vector3(x,y,length))
	line(x,y,p.x,p.y,3)
	glow(p.x,p.y+106,388,432,.25)
	glow(p.x,p.y+35,144,132,.66)
	n.draw_circle(p+Vector2(0,34),8,Color.WHITE)
	stamp(LAMP,p.x-29,p.y-3,58,40)

func cradle(y:float)->void:
	stamp(Plates.skip,2113,y-195,334,258,Color.WHITE)

func ballast(y:float)->void:
	stamp(Plates.ballast,1933,y-6,94,114,Color.WHITE)

# Deterministic contact trail in world space. Each puff stays at the patch
# that shed it, even while the camera and the body continue downhill.
func slide_dust()->void:
	n=dust
	var age:float=game.impact_age
	if age<0. or age>game.SLIDE_TIME+1.25:return
	for i in 56:
		var hit:=i<16
		var born:float=0. if hit else (i-16)*game.SLIDE_TIME/40.
		var t:=age-born
		var seed_angle:=i*2.39996
		var life:=.92+.28*sin(seed_angle*3.)
		if t<0. or t>=life:continue
		var u:=t/life
		var energy:float=1.-born/game.SLIDE_TIME
		var x:float=game.slide_x(born)+sin(seed_angle)*16.
		var y:float=game.slope(x)-3.
		var drift:float=(-44.+34.*cos(seed_angle))*energy
		if hit:drift=sin(seed_angle)*107.
		var p:=Vector2(x,y)+Vector2(drift,-(54.+32.*cos(5.*seed_angle))*energy)*(1.-exp(-t*2.1))
		var r:float=(31.+u*113.)*(.8+.24*sin(seed_angle*7.))*energy
		var alpha:float=(1.-u)*(1.-u)*energy
		stamp(halo,p.x-r,p.y-r*.58,r*2.,r*1.16,Color(.82,.82,.82,alpha*.26))
		var grit:=Vector2(x,y)+Vector2(drift*1.6,-65.-45.*sin(seed_angle))*t+Vector2.DOWN*290.*t*t
		if grit.y<game.slope(grit.x):
			n.draw_circle(grit,1.+.65*sin(seed_angle*4.),Color(.015,.015,.015,.84*alpha),true,-1.,true)

func moving()->void:
	n=mechanics
	# Omit the remote machinery when the shot is entirely inside the root shaft.
	if sky.position.x+sky.size.x<770. and sky.position.y+sky.size.y<850.:
		return
	var y:float=710-game.cage_height
	glow(-1256,1663,374,173,.29)
	glow(2250,652,209,164,.107)
	# The short arm and lid share a hinge. The weight takes up slack
	# on the return stroke, then the pawl catches the open hatch.
	var opening:=smoothstep(1.84,2.64,game.trial)
	var hinge:=Vector2(1815,710)
	var end:=hinge+Vector2.from_angle(PI+opening*1.86)*52.
	var eye:=hinge+Vector2.from_angle(-2.12+opening*1.86)*29.
	n.draw_line(hinge,end,DARK,8,true)
	n.draw_line(hinge,eye,DARK,6,true)
	n.draw_line(eye,hinge.lerp(end,.3),DARK,3,true)
	n.draw_circle(hinge,8,DARK)
	bar(1811,706,23,10)
	hawser(eye,Vector2(1980,624+game.cage_height),5.+game.cage_height*.36+opening*5.)
	# Only the central hoisting rope carries the car.
	cradle(y)
	line(2280,y-179,2280,198,6)
	line(2250,168,2010,168,5)
	line(1980,198,1980,534+game.cage_height,5)
	pulley(2250,198,32,game.cage_height/30.)
	pulley(2010,198,32,game.cage_height/30.)
	ballast(523+game.cage_height)

	var tip:Vector2=game.lever_tip
	var pivot:=Vector2(2280,y-3)
	stamp(Plates.brake,pivot.x-26,pivot.y-19,52,48,Color.WHITE)
	handle(pivot,tip,1.)
	for a:Vector3 in lamps:pendant(a.x,a.y,a.z)
	glow(1080,605,573,332,.24)
	glow(1774,746,200,267,.062)
	glow(-1260,1101,410,403,.21)
	glow(-1520,1620,398,202,.17)
	var table:float=game.table_y()
	var iron:float=1060+game.LENGTH*game.travel
	n.draw_set_transform(Vector2.ZERO)
	var weight_x:float=-1200.+game.weight_sway
	stamp(preload("res://assets/art/descent/mine-shaft-v1/counterweight.png"),weight_x-59,iron-78,116,98)
	line(weight_x,iron-70,-1200,1000,4)
	line(-1230,970,-1480,970,4)
	line(-1510,1000,-1510,table-96,5)
	for x in [-1230,-1480]:pulley(x,1000,33,-iron/30.)
	for side in [-1.,1.]:
		var u:float=game.TABLE+side*65.
		hawser(Vector2(u,table-5),Vector2(game.TABLE,table-96),1.)
	stamp(Plates.platform,game.TABLE-82,table-16,164,50,Color.WHITE)
	line(-1320,1664,-1270,1080,2)
	bar(-1277,1076,10,14)
	line(-1258,1068,-1144,1068,9)
	bar(-1274,1076,54-46*maxf(game.arm,game.travel),9)
	if game.lift==game.Lift.LATCH:
		var r:float=1.-game.latch/game.RUN_UP
		line(-1256,1088,-1220-34*r,1088+33*r,8)
		for j in 9:
			var f:=fposmod(r*1.6+j*.17,1.)
			n.draw_circle(Vector2(-1240+sin(j*13.)*17,1088+138*f*f),1.65,Color(.04,.04,.04,1.-f))
	ratchet()
	stamps()
	stamp(GEAR,-2480,886,180,89,IRON)
	bar(-2494,969,205,9)
	for x in [-2491,-2304]:line(x,763,x,975,6)

func close(plane:Node2D)->void:
	n=plane
	# Out-of-focus roots projecting from the lip above the descent.
	rng.seed=1674
	rock([Vector2(273,84),Vector2(427,109),Vector2(493,80),Vector2(577,84),Vector2(704,0)],-219,12)
	for u in [388,397,418,428,435,469,517,521,624]:
		root(u,48,rng.randf_range(106,233),rng.randf_range(5,22),DARK)
	# Close service pipes run below the walkways, in front of the lower shaft.
	for p in [Vector2(1520,874),Vector2(-390,2010)]:
		cord(p-Vector2(740,177),p,149,46)
		cord(p-Vector2(744,148),p+Vector2(9,48),180,13)
		line(p.x-33,p.y-34,p.x+20,p.y+96,42)
		line(p.x-62,p.y-26,p.x+2,p.y-47,18)
		line(p.x+11,p.y+93,p.x+307,p.y+144,45)
	cord(Vector2(1630,49),Vector2(2250,200),295,19)
	cord(Vector2(1634,63),Vector2(2250,200),306,6)
	cord(Vector2(1718,22),Vector2(2430,302),322,7)
	line(2563,21,2882,928,78)
	line(2527,18,2835,934,19)
	line(2582,213,2701,171,57)
	line(2671,462,2792,415,38)
	cord(Vector2(2654,187),Vector2(2450,24),383,14)
	cord(Vector2(1700,1050),Vector2(2170,1539),214,17)
	cord(Vector2(-1565,1070),Vector2(-490,1450),312,12)
	cord(Vector2(-1580,1060),Vector2(-490,1450),340,6)
	rng.seed=520
	for p in [Vector2(661,1000),Vector2(1490,2160)]:
		stamp(ROOT,p.x-340,p.y-179,645,350,Color(.004,.004,.004))
		for i in 16:root(p.x+rng.randf_range(-160,160),p.y,297,12,DARK)
	# A nearer pair of return pipes frames the west edge of the well.
	line(-3628,2514,-3628,3260,66)
	line(-3579,2523,-3579,3280,13)
	bar(-3679,2854,122,23)
	cord(Vector2(-3633,2552),Vector2(-3166,2408),131,14)
	# Near cables cross the shaft faster than the back wall, clearing the machinery.
	for p in [Vector2(-1230,1080),Vector2(834,1375),Vector2(2230,1280),Vector2(2350,146)]:
		cord(p-Vector2(450,193),p,192,14)
		cord(p-Vector2(455,174),p,216,6)
	# Broken hanging service conduit, in front of the roof truss.
	for x in [365,1240,-616,-1400]:
		var y:=1380. if x>0 else 1240.
		cord(Vector2(x-310,y-137),Vector2(x+180,y-112),172,11)
		cord(Vector2(x-310,y-125),Vector2(x+180,y-113),190,3)
		for k in 3:
			var u:float=x-55+k*6
			line(u,y+39,u-3,y+74,3)
		cord(Vector2(x-48,y+68),Vector2(x+67,y-19),65,3)
	for x in [-1830]:
		cord(Vector2(x-500,990),Vector2(x+300,904),217,16)
		cord(Vector2(x-480,990),Vector2(x+300,904),250,5)

# A few loose strands break off between the seized ends. Their positions
# are material coordinates on the rope, including during take-up.
func hawser(a:Vector2,b:Vector2,sag:float)->void:
	cord(a,b,sag,3.7)
	for end:Vector2 in [a,b]:
		n.draw_arc(end,5,0,TAU,16,DARK,3,true)
	for k in [1,2,3,9,15,16,23,28,29]:
		var t:float=k/30.
		var p:=a.lerp(b,t)+Vector2(0,4*t*(1.-t)*sag)
		var tangent:=(b-a+Vector2(0,4.*sag*(1.-2.*t))).normalized()
		var across:=tangent.orthogonal()
		if k<4 or k>26:
			n.draw_line(p-across*4.,p+across*4.+tangent*2.,DARK,2.,true)
		else:
			var bend:=p+tangent*4.+across*(4.*sin(k))
			n.draw_polyline(PackedVector2Array([p,bend,bend+Vector2(3,5+sin(k)*4)]),DARK,1.1,true)

func flywheel(center:Vector2,tex:Texture2D,angle:float)->void:
	n.draw_set_transform(center,angle)
	var d:=float(tex.get_width())*.5
	stamp(tex,-d*.5,-d*.5,d,d)
	n.draw_set_transform(Vector2.ZERO)

func handle(pivot:Vector2,hand:Vector2,side:float)->void:
	var delta:=hand-pivot
	var reach:=delta.length()
	# A crank and connecting rod convert the hand stroke to a sliding brake shoe.
	var crank:=pivot+delta.normalized().rotated(.82*side)*15.
	var rail_y:=pivot.y-4.
	var shoe:=Vector2(crank.x+side*sqrt(38.*38.-pow(crank.y-rail_y,2.)),rail_y)
	n.draw_line(crank,shoe,DARK,3.,true)
	n.draw_line(pivot,crank,DARK,5.,true)
	n.draw_circle(crank,3.4,DARK)
	bar(shoe.x-5,rail_y-3,10,8)
	if side>0.:
		bar(pivot.x+21,rail_y+2,51,5)
	n.draw_set_transform(pivot,delta.angle()+PI*.5,Vector2(side,1.))
	# Fit the shank between the fixed journal and the recorded palm.
	if side>0.:
		var scale_y:=maxf(1.,reach-8.)/28.
		stamp(Plates.lever,-13,-33.*scale_y,26,44.*scale_y,Color.WHITE)
		stamp(Plates.grip,-19,-reach-16.,38,32,Color.WHITE)
	else:
		var scale_y:=maxf(1.,reach-2.)/30.
		stamp(Plates.ratchet_arm,-13,-33.*scale_y,26,44.*scale_y,Color.WHITE)
		stamp(Plates.crossbar,-14,-reach-8.,28,16,Color.WHITE)
	n.draw_set_transform(Vector2.ZERO)

func filings(origin:Vector2,t:float)->void:
	if t<0 or t>.36:return
	glow(origin.x,origin.y,85,61,.52*(1.-t/.36))
	for j in 15:
		var age:=t-.034*(1.+sin(j*63.))
		var life:=.19+.13*cos(j*17.)
		if age<0. or age>life:continue
		var speed:=Vector2(-95.+sin(j*37.)*141.,-124.+cos(j*13.)*108.)
		var p:=origin+speed*age+Vector2(0,550*age*age)
		var ink:=Color(1.,.94,.79,1.-age/life)
		n.draw_line(p,p-(speed+Vector2(0,1100*age))*.024,ink,1.6,true)

func ratchet()->void:
	var pivot:=Vector2(-1288,1683)
	var drive:=Vector2(-1350,1667)
	var pinion:=Vector2(-1320,1678)
	glow(-1308,1631,296,211,.35)
	bar(-1374,1683,100,9)
	line(-1369,1687,-1350,1666,8)
	line(-1350,1666,-1335,1690,6)
	line(-1320,1678,-1288,1683,6)
	line(-1350,1667,-1320,1664,4)
	bar(-1296,1677,15,13)
	var step:float=game.arm
	var angle:float=TAU*(step*.25+game.travel*3.)
	flywheel(drive,Plates.crank,angle)
	flywheel(pinion,Plates.pinion,-angle*1.6+.26)
	stamp(Plates.guard,-1381,1654,105,37)
	handle(pivot,game.crank_tip,-1.)
	var pawl:=Vector2(-1371,1673-20*step)
	n.draw_line(Vector2(-1379,1687),pawl,DARK,5,true)
	n.draw_line(pawl,pawl+Vector2(10,3),DARK,4,true)
	filings(Vector2(-1331,1664),game.gear_time)

func stamps()->void:
	# Enclosed drive. Each ram travels behind the lip of a common casting.
	const CASE_TOP:=1368.
	# The bed is recessed into the ceiling, with a solid back behind the slide ways.
	bar(259,870,438,CASE_TOP+96.-870.)
	line(274,CASE_TOP+34,159,1227,18)
	line(683,CASE_TOP+29,916,1221,17)
	cord(Vector2(661,CASE_TOP+56),Vector2(915,1224),121,4)
	for i in game.PRESSES.size():
		var x:float=game.PRESSES[i]
		var t:float=game.press_phase(i)
		var y:float=game.press_bottom(i)
		# The stock telescopes inside the housing. The striking shoe stays rigid.
		bar(x-31,CASE_TOP+83,62,y-56-(CASE_TOP+83))
		stamp(Plates.ram,x-47,y-71,94,76,Color.WHITE)
		impact_sparks(x,t,i)
	stamp(Plates.housing,256,CASE_TOP,444,142)
	stamp(Plates.sleeve,252,CASE_TOP+7,452,180,Color.WHITE)

func impact_sparks(x:float,t:float,index:int)->void:
	if t>.32:return
	# A fixed launch per chip keeps its trajectory continuous between frames.
	var strike:=floori(game.clock/game.CYCLE+index*.52/game.CYCLE)
	for side in [-1.,1.]:
		var edge:=Vector2(x+side*39.,game.RAIL-3.)
		if t<.11:glow(edge.x,edge.y,95,53,.84*pow(1.-t/.11,2.))
		for j in 12:
			var seed_value:float=j*41.3+side*17.+index*8.6+strike*3.73
			var age:float=t-.013*(1.+sin(seed_value))
			var life:=.20+.09*cos(seed_value*5.)
			if age<0. or age>=life:continue
			var launch:=Vector2(side*(219.+121.*cos(seed_value)),-168.+106.*sin(seed_value*7.))
			var point:=edge+launch*age+Vector2(0,680.*age*age)
			if point.y>game.RAIL:continue
			var trail:Vector2=(launch+Vector2(0,1360.*age))*minf(age,.026)
			var fade:=1.-age/life
			n.draw_line(point-trail,point,Color(1.,.95,.84,fade),1.65,true)
			if j%3==0:glow(point.x,point.y,13,10,.6*fade)
