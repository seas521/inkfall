extends Node2D
## One world, in chapter-one pixels. The standalone entry and the forest use this same scene.
const Actor = preload("res://scripts/demos/c_zone_debug/hood_river_actor.gd")
const Pose = preload("res://scripts/actors/actor_pose_state.gd")
const Gallery = preload("res://scripts/chapters/westworks/gallery.gd")
const Film = preload("res://scripts/effects/film_look.gd")
const RAIL = 1690.0
const WIND = 2618.0
const HIGH = 1130.0
const CAGE = 2280.0
const HATCH = 1790.0
const WHEEL = -1300.0
const CRANK = WHEEL+34
const TABLE = -1510.0
const BRIDGE_END := TABLE - 90.0
# At the upper stop the two steel lips are less than one shoe apart.
const DOCK_SEAM := TABLE - 81.0
const CLEARANCE := 44.
const LENGTH := RAIL-HIGH-CLEARANCE
const PRESSES := [348.,478.,608.]
const CYCLE := 3.0
const RUN_UP := 1.95
const RISE_TIME := 2.18
const SEAT_LIFT := 12.0 / LENGTH
const CRANK_REACH := 19.
var arm:=0.
var gear_time:=1.
var gripping:=0.
var crank_tip:=Vector2(CRANK-31.62,RAIL-34.27)
var retry_x:=0.
var press_entry:=0.
var crushed:=false
const HANDLE = CAGE-22
const FALL_EDGE = -2050.0
const STAIR = -2540.0
enum Floor { ROOT, TRACK, HOIST, BRIDGE, FORK, DUCT, SAND, POWER, MOTOR }
enum Lift { LOCKED, LATCH, RISING, TOP, RETURNING }
# Keep the last airborne drawing across the forest boundary, including
# standing jumps and simply stepping off the edge.
class DescentActor extends Actor:
	var incoming: StringName
	var incoming_frame := 0
	func _action_frame() -> Dictionary:
		if pose.action == &"shaft_fall":
			var t:float=pose.action_progress
			if t<.19 and incoming!=&"":
				return {"clip":incoming,"frame":incoming_frame}
			return {"clip":&"fall_air","frame":lerpf(36.,54.,smoothstep(.18,1.,t))}
		return super._action_frame()

var actor := DescentActor.new()
var pose := Pose.new()
var camera := Camera2D.new()
var gallery := Gallery.new()
var feet := Vector2.ZERO
var velocity := Vector2(0,290)
var facing := 1.0
var grounded := false
var floor_id := Floor.ROOT
var ladder := 0
var gait:=preload("res://scripts/chapters/westworks/shaft_climb.gd").new()
var reaching:=0.
var lever_tip:=Vector2(HANDLE+31.62,710.-34.27)
var hand_on_lever:=false
var trial := -1.0
var cage_height := 0.0
var lift := Lift.LOCKED
var travel := 0.0
var rope_kick := 0.
var rope_rate := 0.
var weight_sway := 0.
var sway_rate := 0.
var latch := 0.0
var effort := false
var clock := 0.0
var windup := 0.0
var drop := 0.0
var integrated := false
var view := Vector2(46,100)
var magnification := 1.12
var high_reached := false
var down_chute := false
var drive:=preload("res://scripts/chapters/westworks/wind_drive.gd").new()
var wind_visit := false
var fall_time := 0.0
var slide_distance := 0.0
var entering := true
var impact_age := -1.
var fall_start := 0.
var entry_zoom := 1.12
var slide_origin := 0.
var elapsed := 0.0
var previous_focus := Vector2.ZERO
var takeoff_y := 0.
var lead := 0.
var framing_event := false
const SLIDE_TIME := 1.82
const RECOVERY := .96

func begin_descent(source:Node2D)->void:
	actor.incoming=source.current_clip if actor.has_clip(source.current_clip) else &""
	actor.incoming_frame=source.current_frame_index
	fall_start=feet.y
	entry_zoom=magnification
	previous_focus=feet
	takeoff_y=feet.y
	grounded=false

func slide_x(t:float)->float:
	var u:=clampf(t/SLIDE_TIME,0.,1.)
	return slide_origin+slide_distance*u*(2.-u)

func slide(dt:float)->void:
	impact_age+=dt
	var old_x:=feet.x
	feet.x=slide_x(impact_age)
	feet.y=slope(feet.x)
	velocity.x=(feet.x-old_x)/dt
	if impact_age>=SLIDE_TIME+RECOVERY:
		entering=false
		framing_event=false
		slide_distance=0.
		velocity=Vector2.ZERO

static func slope(x:float)->float:
	var u := smoothstep(-235.,1120.,x)
	return 252.+458.*u+(sin(x*.013)*7.+sin(x*.027)*2.)*(1.-smoothstep(970.,1210.,x))

func table_y()->float:
	return RAIL-CLEARANCE-LENGTH*travel

func _ready()->void:
	if not integrated:
		Film.attach(self)
		add_child(camera)
		camera.process_callback=Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.make_current()
	else:
		camera.free()
		set_physics_process(false)
	add_child(gait)
	gallery.game=self
	add_child(gallery)
	add_child(actor)
	actor.z_index=8
	actor.load_group("back_ladder")
	actor.load_group("grip")
	actor.load_group("fall")
	update_view(0.)

func _unhandled_key_input(e:InputEvent)->void:
	if integrated or not e.is_pressed() or e.is_echo():return
	if e.keycode==KEY_ESCAPE:
		get_tree().set_meta(&"inkfall_debug_return",22)
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	elif e.keycode==KEY_R:
		get_tree().reload_current_scene()

func press_phase(index:int)->float:
	return fposmod(clock+index*.52,CYCLE)

func press_bottom(index:int)->float:
	var t:=press_phase(index)
	var rise:=smoothstep(1.05,1.88,t)
	var drop_distance:=clampf((t-2.60)/.40,0.,1.)
	return RAIL-151.*(rise-drop_distance*drop_distance)+7.*smoothstep(2.30,2.60,t)*(1.-drop_distance)

# Apply the strike only at presentation, never to the follow integrator.
func impact_view()->Vector2:
	if impact_age>=0. and impact_age<.26:
		return view+Vector2.DOWN*5.*sin(impact_age*TAU/.26)*pow(1.-impact_age/.26,2.)
	if drive.visible and drive.strike_time<.23:
		var d:=feet.distance_to(drive.strike_pos)
		var t:=drive.strike_time
		var gain:=drive.strike_force*(1.-smoothstep(240.,645.,d))*pow(1.-t/.23,2.)
		return view+Vector2(.17*sin(t*74.),sin(64.*t))*gain
	for i in PRESSES.size():
		var t:=press_phase(i)
		if t>=.19:continue
		var distance:=feet.distance_to(Vector2(PRESSES[i],RAIL))
		var force:=(1.-smoothstep(65.,370.,distance))*pow(1.-t/.19,2.)
		return view+Vector2(.58*sin(65.*t),3.7*sin(81.*t))*force
	return view

func check_press(previous:Vector2)->void:
	for i in PRESSES.size():
		var x:float=PRESSES[i]
		if absf(feet.x-x)>=50.:continue
		if absf(previous.x-x)>=50.:press_entry=signf(previous.x-x)
		if feet.y-60.>=press_bottom(i):continue
		if absf(previous.x-x)>=50.:
			feet.x=x+signf(previous.x-x)*50.
			velocity.x=0.
		else:
			crushed=true
			# Restart in the pocket the player entered from, never under a neighbour.
			var neighbour:=i+int(press_entry)
			retry_x=(x+PRESSES[neighbour])*.5 if neighbour>=0 and neighbour<PRESSES.size() and press_entry!=0 else x+press_entry*130.
			velocity=Vector2.ZERO
			windup=0.
			fall_time=.48

func drive_ratchet(dt:float,use:bool)->void:
	gear_time+=dt
	if not (use and floor_id==Floor.TRACK and absf(feet.x-CRANK)<CRANK_REACH):
		gripping=0.
		return
	effort=true
	facing=-1.
	feet.x=move_toward(feet.x,CRANK,dt*115.)
	if feet.x!=CRANK:return
	gripping=minf(.34,gripping+dt)
	if gripping<.34:return
	var direction:=Input.get_axis("move_left","move_right")
	# Facing left: drawing the grip to the right winds the drum.
	var previous:=arm
	arm=clampf(arm+direction*dt*1.9,0.,1.)
	if arm==previous:return
	# Reversing takes the drive out of gear. The brake holds the drum
	# between detents, leaving just the manual cable stroke active.
	lift=Lift.LOCKED
	if arm==1.:
		gear_time=0.
		if elapsed>=1.:
			lift=Lift.TOP
		else:
			lift=Lift.LATCH
			latch=RUN_UP
	elif arm==0.:
		gear_time=0.
		if elapsed>0.:lift=Lift.RETURNING

# One signed cable displacement drives both bodies and the standing surface.
# Ratchet shock excites the rope, while pulley runout follows distance paid out.
func update_rope(dt:float,previous:float)->void:
	var stroke:=elapsed-previous
	var direction:=signf(stroke)
	if stroke!=0.:
		if previous==0. or previous==1.:
			rope_rate+=direction*128.
			sway_rate+=direction*45.
		if elapsed==1. or elapsed==0.:
			rope_rate+=direction*155.
			sway_rate-=direction*54.
	var load:=sin(PI*elapsed)*minf(1.,absf(stroke)*RISE_TIME/dt)
	var paid:=(LENGTH-12.)*smoothstep(0.,1.,elapsed)
	var runout:=load*(1.55*sin(paid/15.)+.68*sin(paid/6.4))
	rope_rate+=dt*(1024.*(runout-rope_kick)-15.*rope_rate)
	rope_kick+=dt*rope_rate
	sway_rate+=dt*(117.*(load*2.1*sin(paid/26.)-weight_sway)-7.*sway_rate)
	weight_sway+=dt*sway_rate
	if stroke==0. and absf(rope_kick)+absf(rope_rate)<.01:
		rope_kick=0.
		rope_rate=0.
	travel=SEAT_LIFT*arm+(paid+rope_kick)/LENGTH

func update_machine(dt:float)->void:
	var use := fall_time<=0 and Input.is_action_pressed("interact") and grounded and ladder==0 and not down_chute
	effort=false
	if trial<0:
		if use and floor_id==Floor.ROOT and absf(feet.x-HANDLE)<=14. and slide_distance<=0.:
			effort=true
			facing=1.
			feet.x=move_toward(feet.x,HANDLE,dt*87.)
			if feet.x==HANDLE:
				reaching=minf(.34,reaching+dt)
				if reaching>=.34 and hand_on_lever:trial=0.
		else:
			reaching=0.
			hand_on_lever=false
	if trial>=0:
		trial+=dt
		cage_height=76.*(smoothstep(.42,1.66,trial)-smoothstep(1.72,2.62,trial))
		if trial<2.68:
			effort=true
			feet.y=710.-cage_height
	drive_ratchet(dt,use)
	drive.tick(dt,self,use)
	var previous_stroke:=elapsed
	match lift:
		Lift.LATCH:
			latch=maxf(0.,latch-dt)
			if latch<=0:lift=Lift.RISING
		Lift.RISING:
			elapsed=minf(1.,elapsed+dt/RISE_TIME)
			if elapsed>=1.:lift=Lift.TOP
		Lift.RETURNING:
			elapsed=maxf(0.,elapsed-dt*.31)
			if elapsed==0.:lift=Lift.LOCKED
	# Keep the first stroke within the chapter's running jump height.
	update_rope(dt,previous_stroke)
	if effort:
		velocity=Vector2.ZERO
		windup=0.

# x, top, foot, upper floor, lower floor. Return to TRACK by fan only.
const FLIGHTS := [
	[HATCH,710.,RAIL,Floor.ROOT,Floor.TRACK],
	[STAIR,1890.,2200.,Floor.FORK,Floor.SAND],
	[-3020.,2200.,2780.,Floor.SAND,Floor.DUCT],
	[-2668.,2780.,2870.,Floor.DUCT,Floor.MOTOR]
]

func climb(dt:float)->bool:
	var axis:=Input.get_axis("climb_up","climb_down")
	if ladder==0 and grounded and absf(axis)>.1:
		for i in FLIGHTS.size():
			var span:Array=FLIGHTS[i]
			if i==2 and drive.ramp<=span[0] and span[0]<=drive.ramp+drive.LENGTH:continue
			if i==0 and trial<=2.68:continue
			if absf(feet.x-span[0])<33. and floor_id==(span[3] if axis>0 else span[4]):
				ladder=i+1
				break
	if not ladder:return false
	var flight:Array=FLIGHTS[ladder-1]
	if not gait.active():
		actor.begin_rope_ladder()
		gait.mount(feet,flight[0],flight[1],flight[2],axis>0,facing)
	velocity=Vector2.ZERO
	windup=0.
	gait.advance(dt,axis)
	feet=gait.physical_feet
	if not gait.active():
		floor_id=flight[3] if gait.going_up else flight[4]
		wind_visit=wind_visit or floor_id in [Floor.DUCT,Floor.POWER]
		actor.finish_rope_ladder()
		ladder=0
	return true

func walk(dt:float)->void:
	var axis:=Input.get_axis("move_left","move_right")
	if axis!=0:facing=signf(axis)
	if grounded and windup==0 and Input.is_action_just_pressed("jump"):
		windup=Pose.HOOD_JUMP_WINDUP
	if windup>0:
		windup=maxf(0.,windup-dt)
		if windup==0:
			velocity.y=-595.*Pose.HOOD_JUMP_SCALE
			grounded=false
	if not grounded and velocity.y<0 and Input.is_action_just_released("jump"):
		velocity.y*=Pose.HOOD_JUMP_CUT
	var current_max:=285.*Pose.HOOD_RUN_SPEED_SCALE if grounded else 186.
	velocity.x=move_toward(velocity.x,axis*current_max,dt*(550. if axis!=0 else 1350.))
	var previous:=feet
	feet.x+=velocity.x*dt
	var y:=RAIL
	match floor_id:
		Floor.ROOT:
			feet.x=clampf(feet.x,-75.,2440.)
			y=slope(feet.x)
		Floor.TRACK:
			feet.x=clampf(feet.x,FALL_EDGE-170,2210.)
			check_press(previous)
			if crushed:return
			if feet.y>RAIL+3:feet.x=minf(feet.x,FALL_EDGE-1.)
			if feet.x<FALL_EDGE:
				grounded=false
				y=drive.BOTTOM
			if feet.y>table_y()+3 and feet.y<table_y()+84:
				if previous.x>=TABLE+79:feet.x=maxf(feet.x,TABLE+79)
				if previous.x<=TABLE-79:feet.x=minf(feet.x,TABLE-79)
		Floor.HOIST:
			y=table_y()
			if lift==Lift.TOP and feet.x<TABLE:
				if feet.x<=DOCK_SEAM:floor_id=Floor.BRIDGE
			elif absf(feet.x-TABLE)>71:
				grounded=false
				floor_id=Floor.TRACK
				y=RAIL
		Floor.BRIDGE:
			y=HIGH
			if lift==Lift.TOP and feet.x>DOCK_SEAM:
				floor_id=Floor.HOIST
			elif lift!=Lift.TOP and feet.x>BRIDGE_END:
				grounded=false
				floor_id=Floor.TRACK
				y=RAIL
			elif feet.x< -2830:
				feet.x=-2830
				down_chute=true
				drop=0
				return
		Floor.FORK:
			feet.x=clampf(feet.x,-3110.,STAIR)
			y=1890.
		Floor.SAND:
			feet.x=clampf(feet.x,-3054.,STAIR+20.)
			y=2200.
		Floor.POWER:
			feet.x=clampf(feet.x,-4020.,drive.BANK-14.)
			y=drive.support(self,previous,drive.BOTTOM)
		Floor.DUCT:
			feet.x=clampf(feet.x,-4020.,-1070.)
			# The open gap left of the float remains a drop even at full water.
			if feet.x<drive.BANK and (not drive.docked or feet.x<drive.FLOAT_X):
				floor_id=Floor.POWER
				grounded=false
				y=drive.support(self,previous,drive.BOTTOM)
			else:
				y=drive.support(self,previous,drive.track(feet.x))
			if feet.x>drive.LIP:
				floor_id=Floor.MOTOR
				grounded=false
				y=drive.BOTTOM
		Floor.MOTOR:
			feet.x=clampf(feet.x,-2820.,-1070.)
			y=drive.BOTTOM
			var offset:=feet.x-drive.SEAT
			if absf(offset)<110.:y=drive.CENTRE.y+sqrt(drive.BOWL_RADIUS*drive.BOWL_RADIUS-offset*offset)
			if drive.powered:
				var dx:=absf(feet.x-drive.ball.x)
				if dx<48.:y=lerpf(drive.ball.y-25.,y,smoothstep(8.,48.,dx))
			if not grounded and drive.powered and drive.speed>.74 and absf(feet.x-drive.INLET)<113. and feet.y<drive.BOTTOM-8.:
				drive.flight=true
				return
			if not grounded and drive.speed>.02 and not drive.powered and absf(feet.x-drive.INLET)<113.:
				velocity.y-=dt*drive.speed*1830.
	if not grounded:
		velocity.y+=1430.*dt
		feet.y+=velocity.y*dt
		if floor_id==Floor.TRACK and velocity.y>=0:
			if absf(feet.x-TABLE)<=71 and previous.y<=table_y()+3 and feet.y>=table_y():
				floor_id=Floor.HOIST
				rope_rate-=minf(98.,velocity.y*.24)
				y=table_y()
			elif feet.x<=BRIDGE_END and previous.y<=HIGH and feet.y>=HIGH:
				floor_id=Floor.BRIDGE
				y=HIGH
		if feet.y>=y and velocity.y>=0:
			if floor_id in [Floor.POWER,Floor.DUCT] and feet.x>=drive.FLOAT_X and feet.x<drive.BANK:
				drive.landing_speed=velocity.y
			if velocity.y>1100. and floor_id==Floor.TRACK:
				fall_time=.74
			if entering and floor_id==Floor.ROOT:
				impact_age=0.
				slide_origin=feet.x
				# Keep runout independent of the time spent sliding.
				slide_distance=.56*clampf(velocity.y*.39+velocity.x*.56,310.,490.)
				facing=1.
			grounded=true
			velocity.y=0
	if grounded:
		feet.y=y
		if floor_id==Floor.POWER and drive.docked and y<=WIND:floor_id=Floor.DUCT
		if floor_id==Floor.BRIDGE:high_reached=true

var drowning:=0.
var in_water:=false
var immersion:=0.
var plunge_speed:=0.

func check_basin(dt:float)->void:
	var wet:bool=drive.opened and feet.x>=drive.WALL and feet.x<drive.FLOAT_X and feet.y>=drive.BOTTOM-drive.depth
	if wet and not in_water and velocity.y>0.:
		drive.splash(feet.x,clampf(velocity.y/420.,.3,1.25))
	in_water=wet
	if not wet:return
	# Catch a fall at the surface. A player still standing in shallow water
	# can jump out until the rising water reaches their face.
	if drive.depth<60.:return
	immersion=clampf(feet.y-(drive.BOTTOM-drive.depth),0.,61.)
	plunge_speed=clampf(velocity.y,0.,545.)
	if ladder:
		gait.mode=gait.Mode.NONE
		ladder=0
		actor.finish_rope_ladder()
	drowning=dt
	velocity=Vector2.ZERO
	windup=0.
	grounded=false
	drive.release()

func _physics_process(dt:float)->void:
	clock+=dt
	if drowning>0.:
		drive.tick(dt,self,false)
		drowning+=dt
		var target:=51.-19.*smoothstep(.19,.62,drowning)+119.*smoothstep(1.62,2.58,drowning)
		plunge_speed+=dt*((target-immersion)*66.-plunge_speed*12.)
		immersion=clampf(immersion+plunge_speed*dt,0.,drive.depth)
		feet.y=drive.BOTTOM-drive.depth+immersion
		for stroke in [.49,.87,1.31]:
			if drowning>=stroke and drowning-dt<stroke:
				drive.splash(feet.x,.49-.17*stroke)

		if drowning>=Actor.DROWN_DURATION:
			drive.reset_tank()
			floor_id=Floor.POWER
			feet=Vector2(drive.GATE+drive.REACH,drive.BOTTOM)
			facing=-1.
			grounded=true
			in_water=false
			drowning=0.
		update_view(dt)
		return
	update_machine(dt)
	if fall_time>0:
		fall_time=maxf(0.,fall_time-dt)
		if fall_time==0:
			feet=Vector2(retry_x if crushed else (-1790 if feet.x<FALL_EDGE else -1170),RAIL)
			crushed=false
			grounded=true
			velocity=Vector2.ZERO
			floor_id=Floor.TRACK
	elif drive.flight:
		drive.fly(dt,self)
	elif down_chute:
		drop=minf(1.,drop+dt/1.92)
		feet=Vector2(-2830,HIGH).lerp(Vector2(-2980,1890),drop*drop)
		if drop==1:
			down_chute=false
			floor_id=Floor.FORK
			grounded=true
			velocity=Vector2.ZERO
	elif entering and impact_age>=0.:
		slide(dt)
	elif not effort and not climb(dt):walk(dt)
	check_basin(dt)
	update_view(dt)

func update_view(dt:float)->void:
	var state:=Pose.ACTION_NONE
	var progress:=0.
	if entering and floor_id==Floor.ROOT and not grounded:
		state=&"shaft_fall"
		progress=clampf((feet.y-fall_start)/maxf(1.,slope(feet.x)-fall_start),0.,1.)
	elif entering and impact_age>=0.:
		if impact_age<.62:
			state=Pose.ACTION_FALL_IMPACT
			progress=impact_age/.62
		elif impact_age<SLIDE_TIME:
			state=Pose.ACTION_FALL_DOWNED
		else:
			state=Pose.ACTION_GET_UP
			progress=(impact_age-SLIDE_TIME)/RECOVERY
	elif down_chute:
		state=&"shaft_fall"
		progress=drop
	elif drive.selected>=0:
		if drive.grasp<.32:
			state=&"grip_engage"
			progress=drive.grasp/.32
		elif drive.motion==0.:state=&"grip_hold"
		else:state=&"push" if drive.motion*facing>0. else &"pull"
	elif effort and floor_id==Floor.TRACK:
		if gripping<.34 and arm==0.:
			state=&"grip_engage"
			progress=gripping/.34
		else:
			state=&"lever"
			progress=arm*.86
	elif effort and floor_id==Floor.ROOT and trial<0:
		state=&"grip_engage"
		progress=reaching/.34
	elif effort:
		state=&"lever"
		progress=clampf(trial/.64,0.,.86)
	elif fall_time>0:
		state=Pose.ACTION_FALL_IMPACT
		progress=1.-fall_time/.74
	var pose_feet:=feet+Vector2(0,2)
	var pose_dt:=dt
	if drowning>0.:
		state=Actor.DROWN_ACTION
		# Keep the tread pose through immersion. The shared final clip raises
		# an arm above its root, while here the water already carries the body down.
		progress=minf(drowning,Actor.DROWN_STRUGGLE-.01)/Actor.DROWN_DURATION
		pose_dt*=1.-smoothstep(1.31,Actor.DROWN_STRUGGLE,drowning)
		pose_feet=feet
	pose.apply({"feet":pose_feet,"visual_scale":Pose.HOOD_VISUAL_SCALE*.82,"velocity":velocity,"grounded":grounded,"facing":facing,"action":state,"action_progress":progress,"jump_windup":1.-windup/Pose.HOOD_JUMP_WINDUP if windup>0 else -1.})
	if gait.active():gait.present(pose)
	if drive.selected>=0:
		actor.contact_reach=drive.REACH
		actor.contact_sink=2.
	else:
		actor.contact_reach=22.5
		actor.contact_sink=4.
	actor.sync_pose(pose_dt,pose)
	actor.rotation=0.
	if effort and floor_id==Floor.TRACK:
		actor.grip_offset_x=0.
		actor.body.position.x=0.
		if gripping>=.34:crank_tip=to_local(actor.grip_hand_world())
	if effort and floor_id==Floor.ROOT:
		# The grip clip normally shifts the torso to align with a pushable box.
		# On this fixed pivot the feet stay planted and the hand drives the rod.
		actor.grip_offset_x=0.
		actor.body.position.x=0.
		var hand:=to_local(actor.grip_hand_world())
		if trial<0:
			hand_on_lever=reaching>=.32 and hand.distance_to(lever_tip)<3.
		else:
			lever_tip=hand
	else:hand_on_lever=false
	_frame_route(dt)
	if not integrated:
		camera.position=impact_view()
		camera.zoom=Vector2.ONE*magnification
	gallery.present()

func _frame_route(dt:float)->void:
	# Use travelled distance, including collisions, so coming to rest holds the shot.
	var delta_feet:=feet-previous_focus
	previous_focus=feet
	var reset:=dt>=1. or delta_feet.length()>120.
	if reset or clock==0.:
		delta_feet=Vector2.ZERO
		lead=0.
	if grounded or ladder or reset or clock==0.:
		takeoff_y=feet.y
	# Hold the horizon on ordinary jumps. Follow a longer fall into the shaft.
	var focus:=feet
	if not grounded and not down_chute:
		focus.y=maxf(takeoff_y,feet.y-42.)
	if absf(delta_feet.x)>0. and not ladder:
		lead=lerpf(lead,signf(delta_feet.x)*48.,1.-exp(-absf(delta_feet.x)/125.))
	var at_lift:=smoothstep(-2670.,-2010.,focus.x)*(1.-smoothstep(-1210.,-650.,focus.x))*(1.-smoothstep(1760.,2110.,focus.y))
	# Recenter on the exposed edge when returning from the fan.
	at_lift*=1.-.62*(1.-smoothstep(0.,390.,absf(focus.x-FALL_EDGE)))*smoothstep(RAIL-148.,RAIL,focus.y)
	var target:=focus+Vector2(lead,-116.)
	# Frame the destination before the operator touches the crank. Keep both
	# decks in the same shot throughout the run-up and the counterweight ride.
	var landing_x:=BRIDGE_END
	var shaft_y:=(HIGH+RAIL)*.5-18.
	target.y=lerpf(target.y,shaft_y,at_lift)
	target.x=lerpf(target.x,(landing_x+CRANK)*.5,at_lift*.55)
	var shaft:=0.
	if ladder:
		var top:float=FLIGHTS[ladder-1][1]
		var bottom:float=FLIGHTS[ladder-1][2]
		shaft=smoothstep(top,top+220.,focus.y)*(1.-smoothstep(bottom-220.,bottom,focus.y))
		target.y+=shaft*84.
	var lift_zoom:=minf(.78,get_viewport_rect().size.y/(RAIL-HIGH+336.))
	var zoom:=lerpf(1.02,lift_zoom,maxf(at_lift,.84*shaft))
	zoom=lerpf(zoom,.84,smoothstep(1250.,1550.,focus.y)*(1.-smoothstep(335.,765.,absf(focus.x-1550))))
	# Approach by distance, hold through the stroke and widen with the car.
	var desk:=1.-smoothstep(36.,330.,absf(focus.x-HANDLE))
	desk*=1.-smoothstep(710.,960.,focus.y)
	zoom=lerpf(zoom,1.26,desk)
	if trial>=0. and trial<5.8:
		var reveal:=smoothstep(.3,2.36,trial)*(1.-smoothstep(3.1,5.8,trial))
		target.x=lerpf(target.x,2010.,reveal)
		zoom=lerpf(zoom,.89,reveal)
	# Pan from the hydraulic cutaway to the receiving pit without a cut.
	var room:=smoothstep(2220.,2560.,focus.y)
	var into_pit:=smoothstep(-3640.,-3020.,focus.x)
	var pool_x:=clampf(focus.x+lead,-4010.,-3210.)
	var pit_x:=clampf(focus.x+180.,-3040.,-2230.)
	# Descend facing the open circuit, leave the rollers visible on the left.
	var overview:=smoothstep(-3420.,-3040.,focus.x)*(1.-smoothstep(-2870.,-2570.,focus.x))
	pit_x=lerpf(pit_x,-2580.,overview)
	var frame:=Vector2(lerpf(pool_x,pit_x,into_pit),lerpf(2538.,2730.,into_pit))
	target=target.lerp(frame,room)
	zoom=lerpf(zoom,minf(lerpf(.79,.91,into_pit),get_viewport_rect().size.y/lerpf(852.,730.,into_pit)),room)
	zoom=lerpf(zoom,minf(.84,get_viewport_rect().size.x/1320.),room*overview)
	if drive.state>=drive.Phase.AIR and not drive.flight and floor_id in [Floor.DUCT,Floor.MOTOR]:
		var reveal:=smoothstep(-2730.,-2480.,drive.ball.x)*(1.-smoothstep(.6,2.0,drive.age) if drive.powered else 1.)
		var weight:=reveal*(1.-smoothstep(440.,610.,absf(feet.x-drive.SEAT)))
		target=target.lerp(Vector2(-2550,2795),weight)
		zoom=lerpf(zoom,1.08,weight)
		if weight>0.:framing_event=true
	if drive.flight:
		target.y=feet.y-205.
		target.x=drive.INLET+85.
		zoom=.81
		framing_event=true
	# Follow the drop first. Open the frame across the slope after contact.
	if entering and not reset:
		var reveal:=smoothstep(.12,1.87,clock)
		magnification=lerpf(entry_zoom,1.02,reveal)
		var look:=smoothstep(.18,1.22,clock)*(1.-smoothstep(SLIDE_TIME-.3,SLIDE_TIME+RECOVERY,impact_age))
		target=feet+Vector2(lead+look*115.,-116.+look*47.)
		view.x=lerpf(view.x,target.x,1.-exp(-dt*3.4))
		view.y=lerpf(view.y,target.y,1.-exp(-dt*lerpf(8.,12.,smoothstep(0.,.18,clock))))
		framing_event=true
		return
	# Include the torn web above the player when retracing the slope.
	if integrated and floor_id==Floor.ROOT and not ladder:
		target.y-=84.*(1.-smoothstep(-60.,185.,focus.x))
	# Preserve the entrance, lift reveal and long drops as timed camera moves.
	if reset or clock<1.4 or down_chute or (trial>=0. and trial<5.8) or absf(target.y-view.y)>95.:
		framing_event=true
	if framing_event:
		view=view.lerp(target,1.-exp(-dt*3.5))
		magnification=lerpf(magnification,zoom,1.-exp(-dt*1.65))
		if not drive.flight and clock>=1.4 and (trial<0. or trial>=5.8) and not down_chute and view.distance_to(target)<65. and absf(magnification-zoom)<.025:
			framing_event=false
	else:
		var travel_distance:=delta_feet.length()
		if floor_id==Floor.ROOT and feet.x<490.:travel_distance*=.28
		view=view.lerp(target,1.-exp(-travel_distance/24.))
		magnification=lerpf(magnification,zoom,1.-exp(-travel_distance/48.))
