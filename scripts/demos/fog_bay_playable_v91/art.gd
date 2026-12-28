extends "res://scripts/demos/c_zone_debug/river_art.gd"
const GUST_LEAF_SCALE:=.65
var ripples:Array[Dictionary]=[]
var hull_activity:=0.
var rope_draw:Node2D
const TOW_LINKS:=18
const TOW_LINK_LENGTH:=2.8
const TOW_LOOSE_REACH:=22.
const TOW_STEP:=1./120.
var tow_nodes:Array[PackedVector2Array]=[]
var tow_previous:Array[PackedVector2Array]=[]
var tow_origin:=Vector2.ZERO
var tow_elapsed:=0.
func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bank_noise.seed=6317;bank_noise.frequency=.018
	crate_art=Node2D.new();crate_art.z_index=2;crate_art.draw.connect(_draw_crate);add_child(crate_art)
	raft_front=Node2D.new();raft_front.z_index=7;raft_front.draw.connect(_draw_raft_front);add_child(raft_front)
	var immersion:=ShaderMaterial.new();immersion.shader=preload("res://assets/shaders/fog_bay_static_v90/boat_immersion.gdshader")
	crate_art.material=immersion;raft_front.material=immersion
	fan_pickup=Fan.new();fan_pickup.z_index=3;add_child(fan_pickup)
	rope_draw=Node2D.new();rope_draw.z_index=8;rope_draw.material=immersion
	rope_draw.draw.connect(_draw_tow_ropes);add_child(rope_draw)
	surface=Node2D.new();surface.z_index=9;surface.draw.connect(_draw_contact);add_child(surface)
func sync(dt:float,_camera:float,_active:bool)->void:
	clock+=dt
	_update_tow_ropes(dt)
	for i in range(ripples.size()-1,-1,-1):
		ripples[i].age+=dt
		if ripples[i].age>1.3:ripples.remove_at(i)
	_update_gust_leaves(dt,GUST_LEAF_SCALE,level.WATER_Y)
	crate_art.position=level.crate.position+level.CRATE_SIZE*.5;crate_art.rotation=level.crate_tilt
	raft_front.transform=crate_art.transform
	crate_art.material.set_shader_parameter("water_y",water_line(level.crate.position.x+72.))
	fan_pickup.visible=not level.fan_owned
	fan_pickup.position=level.fan_rest_position();fan_pickup.scale=Vector2.ONE*level.FAN_SCALE;fan_pickup.rotation=1.5
	for node in [crate_art,raft_front,surface,rope_draw]:node.queue_redraw()
func water_line(x:float)->float:
	return level.WATER_Y+sin(x*.022+clock*1.2)*.75+sin(x*.051-clock*.8)*.35
func raft_waves(_x:float,_half:float,vx:float,press:float,tip:float,dt:float)->void:
	hull_activity=lerpf(hull_activity,clampf(absf(vx)*.008+absf(press)*.02+absf(tip),0.,1.),1.-exp(-dt*5.))
func emit_water_impact(x:float,impulse:float,spread:float,_rings:bool=true)->void:
	ripples.append({"x":x,"strength":clampf(impulse/220.,.2,1.),"spread":spread,"age":0.})
func emit_gust(origin:Vector2,direction:float)->void:
	_emit_gust_leaves(origin,direction,GUST_LEAF_SCALE)
func _draw_contact()->void:
	for ripple in ripples:
		var t:float=ripple.age
		var alpha:float=(1.-t/1.3)*.25
		for side in [-1.,1.]:
			var pos:Vector2=Vector2(ripple.x+side*(8.+t*35.),level.WATER_Y)
			surface.draw_line(pos-Vector2(8,0),pos+Vector2(8,0),Color(.8,.8,.8,alpha),1.4,true)
			if t<.6:
				var drop:Vector2=pos+Vector2(side*t*14.,-55.*t+100.*t*t)
				surface.draw_circle(drop,1.1,Color(.8,.8,.8,alpha))
	_draw_gust_leaves(surface)
	if not level.floating:return
	var x:float=level.crate.position.x+72.
	var speed:float=absf(level.crate.velocity.x)
	# White displaced water hugs the two stems, not a rectangular strip under the hull.
	for side in [-1.,1.]:
		var bow:float=x+side*66.
		for k in 5:
			var length:float=9.+k*4.+hull_activity*14.
			surface.draw_set_transform(Vector2(bow+side*length*.5,water_line(bow)+k*.4),0.,Vector2(length,1.1+k*.5))
			surface.draw_circle(Vector2.ZERO,1.,Color(.94,.94,.94,(.09+hull_activity*.15)*(1.-k*.13)),true,-1,true)
		surface.draw_set_transform(Vector2.ZERO)
		if hull_activity>.12:
			var crest:=PackedVector2Array([Vector2(bow,water_line(bow)+1.)])
			for j in 19:
				var t:float=j/18.
				var h:float=sin(t*PI)*(3.+hull_activity*8.)*(.65+.35*sin(t*28.+clock*5.)*sin(t*28.+clock*5.))
				crest.append(Vector2(bow+side*t*(24.+hull_activity*26.),water_line(bow)-h))
			crest.append(Vector2(bow+side*(24.+hull_activity*26.),water_line(bow)+1.))
			surface.draw_colored_polygon(crest,Color(.96,.96,.96,hull_activity*.43))
			for j in 11:
				var phase:float=fposmod(clock*(.7+hull_activity)+j*.173,1.)
				var offset:float=phase*(18.+hull_activity*23.)
				var height:float=sin(phase*PI)*(3.+hull_activity*9.)
				var point:=Vector2(bow+side*offset,water_line(bow)-height)
				surface.draw_circle(point,1.4*(1.-phase)+.4,Color(.93,.93,.93,(1.-phase)*hull_activity*.65),true,-1,true)
	var contact:=PackedVector2Array()
	for i in 35:
		var px:float=x-66.+i*132./34.
		contact.append(Vector2(px,water_line(px)+.3+sin(px*.28+clock*1.8)*.3))
	surface.draw_polyline(contact,Color(.8,.8,.8,.15),.9,true)

const CONCEPT_BOAT=preload("res://assets/art/fog_bay_playable_v91/concept-boat.png")
func _draw_crate()->void:
	crate_art.draw_set_transform(-level.CRATE_SIZE*.5)
	crate_art.draw_texture_rect_region(CONCEPT_BOAT,Rect2(-37.5,-84.25,221.75,81.25),Rect2(0,0,1774,650),Color(.48,.48,.48,1.))
	crate_art.draw_texture_rect_region(CONCEPT_BOAT,Rect2(-37.5,-3.,221.75,41.5),Rect2(0,650,1774,237),Color(.48,.48,.48,1.))
	# Continuous rigging keeps the fine mast stays readable after minification.
	crate_art.draw_line(Vector2(104,-59),Vector2(89,-3),Color(.04,.04,.04),.65,true)
	crate_art.draw_line(Vector2(104,-59),Vector2(120,-5),Color(.04,.04,.04),.65,true)
func _draw_raft_front()->void:
	raft_front.draw_set_transform(-level.CRATE_SIZE*.5)
	# Only the near hull occludes the feet; mast and stays remain behind the actor.
	raft_front.draw_texture_rect_region(CONCEPT_BOAT,Rect2(-37.5,-3.,221.75,41.5),Rect2(0,650,1774,237),Color(.48,.48,.48,1.))
func _draw_tow_ropes()->void:
	if tow_nodes.is_empty():return
	for side in [-1.,1.]:
		var points:=_tow_rope_points(side)
		rope_draw.draw_polyline(points,Color(.045,.045,.045),1.7,true)
		rope_draw.draw_circle(points[0],2.,Color(.02,.02,.02))

func _tow_rope_points(side:float)->PackedVector2Array:
	var anchor:=_tow_anchor(side)
	var held:bool=level.dragging and not level.pushing and side==level.grip_side
	if not held:
		return tow_nodes[0 if side<0. else 1]
	var end:Vector2=level.actor.grip_hand_world()
	var points:=PackedVector2Array()
	for i in 25:
		var t:=i/24.
		var point:=anchor.lerp(end,t)
		point.y+=sin(t*PI)*1.4
		points.append(point)
	return points

func _tow_anchor(side:float)->Vector2:
	return level.crate.position+Vector2(72,16)+Vector2(side*76.,-24.).rotated(level.crate_tilt)

func reset_tow_ropes()->void:
	tow_nodes.clear();tow_previous.clear();tow_elapsed=0.

func _loose_tow_point(point:Vector2,side:float,progress:float)->Vector2:
	var center:Vector2=level.crate.position+Vector2(72,16)
	var local:Vector2=(point-center).rotated(-level.crate_tilt)
	var reach:=TOW_LOOSE_REACH
	if side>0.:
		reach=minf(reach,maxf(2.,level.RIGHT_PROFILE[0].x-3.-_tow_anchor(side).x))
	# Keep a short exposed line outside the stem as the water draws it back.
	var clearance:=2.*smoothstep(0.,.2,progress)
	local.x=side*clampf(local.x*side,76.+clearance,76.+reach)
	point=center+local.rotated(level.crate_tilt)
	point.y=minf(point.y,level.boat_ground_y(point.x)-.6)
	return point

func _update_tow_ropes(dt:float)->void:
	if tow_nodes.is_empty() or level.crate.position.distance_to(tow_origin)>160.:
		reset_tow_ropes()
		for side in [-1.,1.]:
			var nodes:=PackedVector2Array()
			var anchor:=_tow_anchor(side)
			for i in TOW_LINKS+1:
				var point:=anchor+Vector2(side*.28,.96)*i*TOW_LINK_LENGTH
				point=_loose_tow_point(point,side,i/float(TOW_LINKS))
				nodes.append(point)
			nodes[0]=anchor
			tow_nodes.append(nodes);tow_previous.append(nodes.duplicate())
	tow_origin=level.crate.position
	tow_elapsed+=minf(dt,.05)
	while tow_elapsed>=TOW_STEP:
		tow_elapsed-=TOW_STEP
		for index in 2:
			var side:float=-1. if index==0 else 1.
			var anchor:=_tow_anchor(side)
			var nodes:=tow_nodes[index]
			var previous:=tow_previous[index]
			if level.dragging and not level.pushing and side==level.grip_side:
				# Release begins at the palm, with the same shape as the held line.
				var hand:Vector2=level.actor.grip_hand_world()
				for i in TOW_LINKS+1:
					var t:=i/float(TOW_LINKS)
					nodes[i]=anchor.lerp(hand,t)+Vector2(0.,sin(t*PI)*1.4)
					previous[i]=nodes[i]
				tow_nodes[index]=nodes;tow_previous[index]=previous
				continue
			for i in range(1,TOW_LINKS+1):
				var position:=nodes[i]
				var depth:=position.y-water_line(position.x)
				var wet:=smoothstep(-1.,5.,depth)
				# Water damps world-space movement, so both free ends trail the hull.
				var velocity:Vector2=(position-previous[i])*exp(-lerpf(1.8,8.,wet)*TOW_STEP)
				previous[i]=position
				var weight:=360.-maxf(depth,0.)*30.*wet
				nodes[i]+=velocity+Vector2(0.,weight)*TOW_STEP*TOW_STEP
			for iteration in 18:
				nodes[0]=anchor
				for i in TOW_LINKS:
					var delta:Vector2=nodes[i+1]-nodes[i]
					var correction:=delta*(1.-TOW_LINK_LENGTH/maxf(delta.length(),.001))
					if i==0:nodes[i+1]-=correction
					else:nodes[i]+=correction*.5;nodes[i+1]-=correction*.5
				for i in range(1,TOW_LINKS+1):
					nodes[i]=_loose_tow_point(nodes[i],side,i/float(TOW_LINKS))
			nodes[0]=anchor
			tow_nodes[index]=nodes;tow_previous[index]=previous

var hull_rows:Dictionary={}
var hull_image:Image
func hull_edge_at(hand_world:Vector2,side:float)->Vector2:
	# Query the current concept hull's real alpha contour at palm height.
	# Its curved bow/stern is wider than the rectangular buoyancy collision.
	var p:Vector2=crate_art.to_local(hand_world)+level.CRATE_SIZE*.5
	if p.y< -6. or p.y>35.:return Vector2(INF,INF)
	if hull_image==null:
		hull_image=CONCEPT_BOAT.get_image()
		if hull_image.is_compressed():hull_image.decompress()
	var row:int=roundi((p.y+84.25)/81.25*650.) if p.y< -3. else roundi(650.+(p.y+3.)/41.5*237.)
	row=clampi(row,0,hull_image.get_height()-1)
	if not hull_rows.has(row):
		var limits:=Vector2(INF,-INF)
		for x in range(0,hull_image.get_width(),2):
			if hull_image.get_pixel(x,row).a>.6:
				limits.x=minf(limits.x,x);limits.y=maxf(limits.y,x)
		hull_rows[row]=limits
	var limits:Vector2=hull_rows[row]
	if not limits.is_finite():return Vector2(INF,INF)
	p.x=-37.5+(limits.x if side<0. else limits.y)/1774.*221.75
	return crate_art.to_global(p-level.CRATE_SIZE*.5)
