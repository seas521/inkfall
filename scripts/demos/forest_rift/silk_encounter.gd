extends Node2D

const LEFT := 866.0

var route
var web := preload("res://scripts/demos/forest_rift/silk_span.gd").new()

var pins:=PackedInt32Array()
var bond_origins:=PackedVector2Array()
var peeling:=PackedByteArray()
var strengths:=PackedFloat32Array()
var ankles:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
var silhouette_marks:={}
# Three height bands on the animated silhouette, each with two painted edges.
var garment:=PackedVector2Array()
var garment_ids:=[-1,-1]
var garment_sides:=[0,0]
var garment_origins:=[Vector2.ZERO,Vector2.ZERO]
var garment_grip:=[0.0,0.0]
var garment_peeling:=[false,false]
var garment_pull:=Vector2.ZERO
var gather:=0.0
var horizontal_speed:=0.0
var caught := false
var elapsed := 0.0

var lift := 0.0
var lift_speed := 0.0
var torn := false
var impact_hold := 0.0
var previous_stone := Vector2.ZERO

func floor_y(x:float) -> float:
	return route.height_at(route.ground,x)

func web_y(x:float) -> float:
	return web.support_y(x)

func wall_x_at(y:float) -> float:
	var edge:PackedVector2Array=route.wall_edge
	for i in range(1,edge.size()):
		var a:=edge[i-1]
		var b:=edge[i]
		if a.y!=b.y and y>=minf(a.y,b.y) and y<=maxf(a.y,b.y):
			return lerpf(a.x,b.x,inverse_lerp(a.y,b.y,y))
	return edge[-1].x

# Points on the painted exposed root, in the source plate's 512-wide layout.
func root_point(uv:Vector2) -> Vector2:
	return Vector2(LEFT,floor_y(LEFT))+(uv-Vector2(131,105))*Vector2(.98,.83)

func configure(level) -> void:
	route=level
	var lip:=Vector2(LEFT,route.height_at(route.soil,LEFT))
	# Use the old plate only as a silhouette mask for the shadow behind the shaft.
	var recess:=Sprite2D.new()
	recess.texture=preload("res://assets/art/forest_rift/silk-shaft.png")
	recess.centered=false
	recess.z_index=-1
	var span:=wall_x_at(lip.y)-LEFT
	var size:=Vector2(span*1.75,480)
	recess.scale=size/recess.texture.get_size()
	recess.position=lip-Vector2(span*.39,59)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://scripts/demos/forest_rift/shaft_mouth.gdshader")
	recess.material=ink
	add_child(recess)
	add_child(web)
	var root:=Sprite2D.new()
	root.texture=recess.texture
	root.centered=false
	root.region_enabled=true
	var source_scale:=root.texture.get_width()/512.0
	root.region_rect=Rect2(Vector2(25,56)*source_scale,Vector2(125,101)*source_scale)
	root.scale=Vector2(.98,.83)/source_scale
	root.position=root_point(Vector2(25,56))
	root.z_index=2
	var root_ink:=ShaderMaterial.new()
	root_ink.shader=preload("res://scripts/demos/forest_rift/root_bank.gdshader")
	root.material=root_ink
	add_child(root)
	web.configure(lip,wall_x_at,root_point)
	previous_stone=route.rock.position

# Cache opaque boot and garment edges from the displayed animation frame.
func update_silhouette() -> void:
	var sprite:Sprite2D=route.actor.sprite
	var frame:=sprite.texture
	if frame==null:return
	if not silhouette_marks.has(frame):
		var pixels:=frame.get_image()
		if pixels.is_compressed():pixels.decompress()
		var marks:=PackedVector2Array()
		var dims:=pixels.get_size()
		for side in 2:
			var sum:=Vector2.ZERO
			var count:=0
			for y in range(dims.y-1,roundi(dims.y*.68),-2):
				for x in range(side*dims.x/2,(side+1)*dims.x/2,2):
					if pixels.get_pixel(x,y).a>.65:
						sum+=Vector2(x,y)
						count+=1
				if count>=3:break
			marks.append(sum/maxi(1,count) if count>0 else Vector2(dims.x*.5,dims.y*.96))
		for height in [.26,.49,.70]:
			var y:=clampi(roundi(dims.y*height),0,dims.y-1)
			var left:=0
			while left<dims.x and pixels.get_pixel(left,y).a<.65:left+=1
			var right:=dims.x-1
			while right>left and pixels.get_pixel(right,y).a<.65:right-=1
			marks.append(Vector2(mini(left+2,right),y))
			marks.append(Vector2(maxi(right-2,left),y))
		silhouette_marks[frame]=marks
	var pair:PackedVector2Array=silhouette_marks[frame]
	for side in 2:
		ankles[side]=route.to_local(sprite.to_global(pair[side]))+Vector2.UP*2.5

	garment.resize(6)
	for i in garment.size():
		garment[i]=route.to_local(sprite.to_global(pair[i+2]))

func garment_contacts(dt:float) -> void:
	garment_pull=web.follow_hem(garment[4],garment[5],dt)
	for band in garment_ids.size():
		var id:int=garment_ids[band]
		if id<0:
			var nearest:=3.5*3.5
			for side in 2:
				var point:=garment[band*2+side]
				for n in web.nodes.size():
					if web.pinned[n] or pins.has(n) or garment_ids.has(n) or web.foothold.has(n):continue
					var dist:=point.distance_squared_to(web.nodes[n])
					if dist<nearest:
						nearest=dist
						id=n
						garment_sides[band]=side
			if id<0:continue
			garment_ids[band]=id
			garment_origins[band]=web.nodes[id]
			garment_peeling[band]=false
		var target:=garment[band*2+garment_sides[band]]
		var drag:Vector2=target-garment_origins[band]
		if drag.length()>20.0+band*3:garment_peeling[band]=true
		garment_grip[band]=move_toward(garment_grip[band],0.0 if garment_peeling[band] else 1.0,dt*(4.0 if garment_peeling[band] else 9.0))
		if garment_grip[band]<=0:
			garment_ids[band]=-1
			continue
		garment_pull+=drag.normalized()*maxf(0,drag.length()-3)*garment_grip[band]
		web.contact_ids.append(id)
		web.contact_targets.append(target)
		web.contact_grip.append(garment_grip[band])

func pin_thread(i:int) -> void:
	var foot:=ankles[i%2]
	pins[i]=web.contact_near(foot,pins[1-i],garment_ids)
	bond_origins[i]=web.nodes[pins[i]]
	peeling[i]=0
	strengths[i]=0

func begin_contact() -> void:
	caught=true
	elapsed=0
	lift=0
	lift_speed=0
	gather=0
	horizontal_speed=route.player.velocity.x*.6
	update_silhouette()
	pins.resize(2)
	pins.fill(-1)
	bond_origins.resize(2)
	peeling.resize(2)
	strengths.resize(2)
	for i in pins.size():pin_thread(i)
	route.windup_left=0
	route.airborne_grab=false
	web.press(route.feet().x,clampf(route.player.velocity.y*.55+35,35,480))

func release_contact() -> void:
	caught=false
	pins.clear()
	web.contact_ids.clear()
	web.release_hem()
	garment_ids.fill(-1)
	garment_grip.fill(0.0)
	garment_pull=Vector2.ZERO
	web.load_weight=0
	route.fall_origin=route.feet().y

func thread_pull(dt:float) -> Vector2:
	var pull:=Vector2.ZERO
	for i in pins.size():
		var delta:=ankles[i]-bond_origins[i]
		var stretch:=maxf(0,delta.length()-(5+3*i))
		if gather<=0 and stretch>12+i*6 and (lift<1 or i==0):
			peeling[i]=1
		if peeling[i]:
			strengths[i]=maxf(0,strengths[i]-dt*3.6)
			if strengths[i]<=0 and lift<2:pin_thread(i)
		else:
			strengths[i]=minf(1,strengths[i]+dt*7)
		pull+=delta.normalized()*stretch*strengths[i]
	return pull

func stick(dt:float) -> void:
	elapsed+=dt
	var axis:=Input.get_axis("move_left","move_right")
	var player=route.player
	var old:Vector2=player.position
	var pull:=thread_pull(dt)+garment_pull*.8
	var pace:=lerpf(.69,.49,smoothstep(0,40,old.x-LEFT))
	horizontal_speed=move_toward(horizontal_speed,axis*route.WALK*pace,dt*430)
	horizontal_speed-=clampf(pull.x*15,-315,315)*dt
	var wall:=minf(wall_x_at(old.y),wall_x_at(old.y-36))
	player.position.x=minf(wall-11,old.x+horizontal_speed*dt)
	if player.position.x<LEFT-2:
		player.position.y=route.height_at(route.soil,player.position.x)-lift
		player.velocity=Vector2(horizontal_speed,-lift_speed)
		release_contact()
		return
	web.load_position=player.position.x
	if Input.is_action_just_pressed("jump") and lift<=0 and gather==0:
		gather=.17
		# Pressing down to launch seats both boots into fresh mesh.
		for i in pins.size():
			pin_thread(i)
			strengths[i]=.65
	var windup:=-1.0
	if gather>0:
		gather=maxf(0,gather-dt)
		windup=1.0-gather/.17
		if gather==0:
			lift_speed=146
			web.press(player.position.x,26)
	web.load_weight=8*(1-clampf(lift/18,0,1))+maxf(0,windup)*3
	# Slack gives the ankles room to rise. Once taut the strands lift the web
	# and pull down on the same feet. Damp the descent into the loaded surface.
	lift_speed-=dt*(355+maxf(0,-pull.y)*21)
	if lift_speed<0:lift_speed*=exp(-dt*(2+4*(1-smoothstep(0,9,lift))))
	lift=maxf(0,lift+lift_speed*dt)
	if lift==0:lift_speed=0
	player.position.y=web_y(player.position.x)-lift
	player.velocity=(player.position-old)/dt
	if axis!=0:route.facing=signf(axis)
	route.pose.apply({"feet":player.position,"velocity":Vector2(horizontal_speed,-lift_speed),"grounded":lift<=0,"jump_windup":windup,"facing":route.facing,"visual_scale":route.Pose.HOOD_VISUAL_SCALE*route.ACTOR_SIZE})
	route.actor.sync_pose(dt,route.pose)
	update_silhouette()
	web.contact_ids=pins.duplicate()
	web.contact_targets=ankles.duplicate()
	web.contact_grip=strengths.duplicate()
	garment_contacts(dt)
	route.update_camera(dt)
	route.hud.text=""

func tick(dt:float) -> bool:
	impact_hold=maxf(0,impact_hold-dt)
	web.tick(dt)
	var feet:Vector2=route.feet()
	if not torn and route.phase==route.Phase.FRACTURE:
		var stone:Vector2 = route.rock.position
		var over_web:bool = stone.x+route.RADIUS>LEFT and stone.x-route.RADIUS<wall_x_at(floor_y(LEFT))
		var depth:float = stone.y+route.RADIUS-web_y(stone.x)
		if over_web and depth>=0:
			if web.load_weight==0:web.press(stone.x,minf(380,route.rock_velocity().y*.56))
			web.load_position=stone.x
			web.load_weight=clampf(depth,0,21)
		if over_web and depth>=18 and previous_stone.y<stone.y:
			torn = true
			impact_hold=1.25
			route.phase = route.Phase.RETURN
			web.tear(stone.x,route.rock_velocity().y)
			route.release_dust(Vector2(stone.x,web_y(stone.x)),67,route.rock_velocity().x,true)
		previous_stone = stone
	if route.death_time>=0:
		release_contact()
		return false
	if caught and torn:
		release_contact()
		route.player.velocity.y=maxf(0,route.player.velocity.y)
	if caught:
		stick(dt)
		return true
	if not torn and route.swinging==null and feet.x>LEFT+2 and feet.x<wall_x_at(feet.y)-2 and feet.y>=web_y(feet.x)-1:
		begin_contact()
		stick(dt)
		return true
	# An airborne character can brush the upper web before their boots land.
	web.contact_ids.clear()
	web.contact_targets.clear()
	web.contact_grip.clear()
	if not torn and feet.x>LEFT-12 and feet.x<wall_x_at(feet.y)+20 and absf(feet.y-floor_y(LEFT))<110 and route.swinging==null:
		update_silhouette()
		if not garment.is_empty():garment_contacts(dt)
	else:
		web.release_hem()
		garment_ids.fill(-1)
		garment_grip.fill(0.0)
		garment_pull=Vector2.ZERO
	if torn and feet.x>=LEFT and feet.x<=wall_x_at(feet.y) and feet.y>floor_y(LEFT)+100:
		route.hud.text="已进入蛛洞　·　本段结束　·　R 重来"
		route.return_marker.hide()
		route.set_physics_process(false)
		return true
	return false

