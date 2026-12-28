extends Node2D
const MAGNET = preload("res://assets/art/westworks/ironworks/relay_magnet.png")
const MOTOR = preload("res://assets/art/westworks/ironworks/relay_motor.png")
const INLET := -2192.
const REACH := 26.5
const HAND_HEIGHT := 34.

var selected := -1
var grasp := 0.
var motion := 0.
var speed := 0.
var wind_travel:=0.
var phase := 0.
var flight := false
var elapsed := 0.
var halo:Texture2D
var contact_age:=10.
var strikes:Array[Vector3]=[]
# Heights in world pixels. Two open tanks, equal depth into the screen.
const WALL:=-4060.
const BANK:=-3670.
const GATE:=-4026.
const FLOAT_X:=-3910.
const BOTTOM:=2870.
const TOP:=2618.
const TRACK_Y:=2780.
const RESERVOIR_WIDTH:=260.
const INITIAL_DEPTH:=600.
const DEPTH:=INITIAL_DEPTH*RESERVOIR_WIDTH/(RESERVOIR_WIDTH+BANK-WALL)
const START:=-3804.
const LENGTH:=128.
const RUNOUT:=-3500.
const FOOT:=-3060.
const DROP_X:=-2790.
const LIP:=-2640.
const SEAT:=-2490.
const R:=25.
const LIMIT:=DROP_X+74.-LENGTH
const magnet:=Vector2(DROP_X,TRACK_Y-252.)
const GRAVITY:=1430.
const POLE_Y:=TRACK_Y-232.
const BOWL_RADIUS:=125.
const CENTRE:=Vector2(SEAT,BOTTOM-60.)
const ARC_RADIUS:=BOWL_RADIUS-R
enum Phase { CHARGE, LIFT, HOLD, FALL, ROLL, AIR, ROCK, LIVE }
var state:=Phase.CHARGE
var ramp:=START
var deck:=BOTTOM-26.
var depth:=0.
var sluice:=0.
var opened:=false
var docked:=false
var flow:=0.
var powered:=false
var ball:=Vector2(DROP_X,TRACK_Y-R)
var rolling:=false
var roll_speed:=0.
var kick:=0.
var blocked:=false
var roller_angle:=0.
var water_front:=Node2D.new()
var surfaces:Array[ShaderMaterial]=[]
var reflection_copy:=BackBufferCopy.new()
const MID_FLOAT:=(FLOAT_X+BANK)*.5
var pitch:=0.
var pitch_speed:=0.
var heave:=0.
# Five world pixels per sample across the receiving chamber.
const DX:=5.
const SAMPLES:=79
var swell:=PackedFloat32Array()
var current:=PackedFloat32Array()
var wave_image:Image
var waves:=ImageTexture.new()
var spray:=Node2D.new()
var splashes:Array[Vector4]=[]
var last_hit:=-10.
var landing_speed:=0.
var previous_arm:=0.
var gate_age:=0.
var loaded:=false
var strike_time:=1.
var strike_force:=0.
var strike_pos:=Vector2.ZERO

func hit(pos:Vector2,force:float)->void:
	strike_time=0.
	strike_force=force
	strike_pos=pos

var age:=0.
var field:=0.
var vy:=0.
var angle:=0.
var angular_speed:=0.
var settled:=0.
var reaction:=0.
var filings:=PackedVector2Array()
var filing_velocity:=PackedVector2Array()
var transit:=false
var coast_speed:=0.
var lift_clear:bool:
	get:return state in [Phase.LIFT,Phase.HOLD,Phase.FALL] and ball.y+R<TRACK_Y-49.

func _ready()->void:
	for i in 32:
		filings.append(filing_rest(i))
		filing_velocity.append(Vector2.ZERO)
	swell.resize(SAMPLES)
	current.resize(SAMPLES)
	wave_image=Image.create_from_data(SAMPLES,1,false,Image.FORMAT_RF,swell.to_byte_array())
	waves.set_image(wave_image)
	add_child(water_front)
	water_front.z_index=10
	reflection_copy.rect=Rect2(-4390,2180,735,701)
	water_front.add_child(reflection_copy)
	for box in [Rect2(-4380,2190,260,680),Rect2(WALL,2190,BANK-WALL,680)]:
		var surface:=ColorRect.new()
		surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
		surface.position=box.position
		surface.size=box.size
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/chapters/westworks/cistern_water.gdshader")
		mat.set_shader_parameter("extent",box.size)
		mat.set_shader_parameter("origin_x",box.position.x+4380.)
		mat.set_shader_parameter("waves",waves)
		surfaces.append(mat)
		surface.material=mat
		water_front.add_child(surface)
	water_front.add_child(spray)
	spray.draw.connect(draw_spray)
	draw_water()

func track(x:float)->float:
	return lerpf(TOP,TRACK_Y,clampf((x-RUNOUT)/(FOOT-RUNOUT),0.,1.))

func raft_y(x:float)->float:
	return deck+(clampf(x,FLOAT_X,BANK)-MID_FLOAT)*tan(pitch)

func runway(x:float)->float:
	return raft_y(x) if x<BANK else track(x)

func height_at(x:float)->float:
	return lerpf(49.,9.,clampf((x-ramp)/LENGTH,0.,1.))

func support(g,old:Vector2,ground:float)->float:
	var x:float=g.feet.x
	if g.floor_id==g.Floor.POWER:
		if x<FLOAT_X:
			if g.grounded and old.y<ground-2.:g.grounded=false
			return ground
		ground=raft_y(x)
		if old.y>ground+5. and old.x<FLOAT_X:
			g.feet.x=FLOAT_X-1.
			g.velocity.x=0.
			return ground
		if old.y<ground-50. and not g.grounded:
			return ground-height_at(x) if x>=ramp and x<=ramp+LENGTH else ground
	elif x<BANK:
		ground=raft_y(x)
	var surface:=ground-height_at(x)
	if x>=ramp and x<=ramp+LENGTH:
		if old.y<=surface+3. or old.x>=ramp and g.grounded:return surface
	if x>ramp-12. and old.x<ramp and old.y>ground-47.:
		g.feet.x=ramp-12.
		g.velocity.x=0.
	if not rolling and ball.y+R>old.y-56. and absf(g.feet.x-DROP_X)<R+11.:
		g.feet.x=DROP_X+signf(old.x-DROP_X)*(R+11.)
		g.velocity.x=0.
	if g.grounded and old.y<ground-13.:g.grounded=false
	return ground

func release()->void:
	selected=-1
	grasp=0.

func grip(dt:float,g,use:bool)->void:
	motion=0.
	if not use or not Input.is_action_pressed("move_right"):blocked=false
	var valve:bool=g.floor_id==g.Floor.POWER and not opened and g.feet.y==BOTTOM
	var ready:bool=g.floor_id==g.Floor.DUCT and docked and not transit and absf(g.feet.y-runway(g.feet.x))<1. and not rolling
	if not use or not (valve or ready) or kick>0.:
		release()
		return
	var edge:=GATE if valve else ramp
	var face:float=-1. if valve else 1.
	var gap:float=(edge-g.feet.x)*face
	if gap<0. or gap>REACH+8.:
		release()
		return
	selected=0 if valve else 1
	g.facing=face
	g.effort=true
	g.velocity=Vector2.ZERO
	var mark:=edge-face*REACH
	g.feet.x=move_toward(g.feet.x,mark,130.*dt)
	if ready:g.feet.y=runway(g.feet.x)
	if absf(g.feet.x-mark)>.01:return
	grasp=minf(.32,grasp+dt)
	if grasp<.32:return
	var hand:Vector2=g.to_local(g.actor.grip_hand_world())
	if absf(hand.x-(edge+face*2.))>4. or absf(hand.y-g.feet.y+HAND_HEIGHT)>6.:return
	if valve:
		sluice=minf(1.,sluice+dt*2.4)
		opened=sluice>=1.
		return
	if blocked:return
	var prev:=ramp
	var axis:=Input.get_axis("move_left","move_right")
	var lower:=ramp>=FOOT
	ramp=clampf(ramp+axis*112.*dt,FOOT if lower else START,LIMIT)
	if not lift_clear and ramp+LENGTH>DROP_X-R and prev+LENGTH<=DROP_X-R:
		ramp=DROP_X-R-LENGTH
		blocked=axis>0.
	motion=ramp-prev
	g.feet.x+=motion
	g.feet.y=runway(g.feet.x)
	g.actor.grip_distance+=absf(motion)
	roller_angle+=motion/10.
	if not lower and ramp+LENGTH*.5>=RUNOUT:
		transit=true
		coast_speed=108.
		release()

func reset_tank()->void:
	heave=0.
	pitch=0.
	pitch_speed=0.
	splashes.clear()
	swell.fill(0.)
	current.fill(0.)
	upload_waves()
	landing_speed=0.
	spray.queue_redraw()
	gate_age=0.
	loaded=false
	opened=false
	sluice=0.
	docked=false
	depth=0.
	deck=BOTTOM-26.
	release()
	queue_redraw()
	draw_water()

func update_float(dt:float,g)->void:
	if not opened:return
	gate_age+=dt
	var old_surface:=raft_y(g.feet.x)
	var prev_depth:=depth
	var head:=maxf(0.,1.-depth/DEPTH)
	var intake:=smoothstep(0.,22.,depth)
	depth=minf(DEPTH,depth+dt*sluice*lerpf(6.,84.,intake)*sqrt(head))
	var riding:bool=g.floor_id in [g.Floor.POWER,g.Floor.DUCT] and not g.ladder and g.grounded and g.feet.x>=FLOAT_X and g.feet.x<BANK
	var load_arm:float=clampf((g.feet.x-MID_FLOAT)/120.,-1.,1.) if riding else 0.
	var buoyancy:=smoothstep(14.,40.,depth)
	var latch:=smoothstep(DEPTH-13.,DEPTH,depth)
	var timber:=1.-smoothstep(BANK-LENGTH,BANK,ramp)
	# Torque about the centre of buoyancy, then about the shore shoe.
	var trim:=lerpf(load_arm*.061+.013*timber, minf(load_arm-1.,0.)*.009 if riding else 0.,latch)
	if riding and not loaded:
		var force:=clampf(landing_speed/420.,.13,1.18)*buoyancy
		heave+=134.*force
		pitch_speed+=(load_arm-latch)*force
		if force>.04:splash(FLOAT_X-3.,force,-1.)
	elif loaded and not riding and g.velocity.y<0.:
		# The foot pushes down first, then the unweighted hull springs back.
		heave+=68.*buoyancy
		pitch_speed+=(previous_arm-latch)*.46*buoyancy
		splash(FLOAT_X-3.,.56*buoyancy,-1.)
	previous_arm=load_arm
	landing_speed=0.
	loaded=riding
	if prev_depth<18. and depth>=18.:
		pitch_speed=.39
		disturb(FLOAT_X,-39.)
	pitch_speed+=dt*(42.*(trim*buoyancy-pitch)-3.7*pitch_speed)
	pitch=clampf(pitch+dt*pitch_speed,-.081,.081)
	var rise:=(depth-prev_depth)/dt
	var target:=BOTTOM-depth-12.+(5. if riding else 0.)
	heave+=dt*((target-deck)*65.-(heave+rise)*5.6)
	deck=clampf(deck+dt*heave,TOP-6.,BOTTOM-26.)
	if deck>=BOTTOM-26.:heave=minf(heave,0.)
	deck=lerpf(deck,TOP-(BANK-MID_FLOAT)*tan(pitch),latch)
	if riding:g.feet.y+=raft_y(g.feet.x)-old_surface
	if depth>=DEPTH:
		docked=true
		if riding:g.floor_id=g.Floor.DUCT

func change(next:Phase)->void:
	state=next
	age=0.

func update_ball(dt:float)->void:
	age+=dt
	contact_age+=dt
	reaction*=exp(-dt*16.)
	match state:
		Phase.CHARGE:
			if age>=.14 and age-dt<.14:contact_age=0.
			field=1.-exp(-age*3.2)
			if age>.64:
				arc(Vector2(DROP_X,TRACK_Y-3))
				change(Phase.LIFT)
		Phase.LIFT,Phase.HOLD,Phase.FALL:
			# Retained coil current after the lower contact breaks. The pole
			# trips the cutout on impact. Residual pull delays detachment.
			if state==Phase.LIFT:field=move_toward(field,1.,dt*1.5)
			elif state==Phase.HOLD and age>.32:field*=exp(-dt*7.)
			elif state==Phase.FALL:field*=exp(-dt*10.)
			var gap:=maxf(0.,ball.y-R-POLE_Y)
			var pull:=field*field*12200./pow(1.+gap/115.,2.)
			vy+=(GRAVITY-pull)*dt
			ball.y+=vy*dt
			if ball.y<=POLE_Y+R:
				ball.y=POLE_Y+R
				if state==Phase.LIFT:
					reaction=1.
					hit(ball,-4.6)
					change(Phase.HOLD)
				vy=-vy*.14 if vy< -210. else 0.
			elif state==Phase.HOLD and field<.35:change(Phase.FALL)
			if state!=Phase.FALL:return
			if kick<=0. and ramp+LENGTH>DROP_X-R and ball.y+R>=TRACK_Y-height_at(DROP_X):
				if ramp+LENGTH>=DROP_X+54.:
					rolling=true
					hit(ball,3.5)
					ball.y=TRACK_Y-R-height_at(DROP_X)
					roll_speed=vy*.17
					change(Phase.ROLL)
					return
				kick=.27
				blocked=true
				release()
			if ball.y>=TRACK_Y-R:
				ball.y=TRACK_Y-R
				if vy>230.:
					hit(ball,6.)
					arc(Vector2(DROP_X,TRACK_Y-3))
					vy*=-.17
				else:
					vy=0.
					change(Phase.CHARGE)
		Phase.ROLL:
			roll_speed+=dt*(246. if ball.x<ramp+LENGTH else -45.)
			ball.x=minf(LIP,ball.x+roll_speed*dt)
			ball.y=TRACK_Y-R-height_at(ball.x)*(1.-smoothstep(ramp+LENGTH,LIP,ball.x))
			if ball.x>=LIP:
				vy=0.
				change(Phase.AIR)
		Phase.AIR:
			vy+=GRAVITY*dt
			ball+=Vector2(roll_speed,vy)*dt
			var offset:=ball-CENTRE
			if offset.y>0. and offset.length()>=ARC_RADIUS:
				angle=atan2(offset.x,offset.y)
				# Project onto the bowl tangent, losing normal impact energy.
				angular_speed=(roll_speed*cos(angle)-vy*sin(angle))*.84/ARC_RADIUS
				hit(ball,4.)
				change(Phase.ROCK)
				place_ball()
		Phase.ROCK:
			# Solid sphere rolling without slip, with viscous and dry losses.
			angular_speed-=dt*(5./7.*GRAVITY/ARC_RADIUS*sin(angle)+2.25*angular_speed)
			angular_speed=move_toward(angular_speed,0.,dt*.44)
			angle+=angular_speed*dt
			place_ball()
			if absf(angle)<.046 and absf(angular_speed)<.16:settled+=dt
			else:settled=0.
			if settled>.24:
				angular_speed=0.
				angle=0.
				place_ball()
				powered=true
				contact_age=0.
				arc(CENTRE+Vector2(-11.,123.))
				change(Phase.LIVE)
		Phase.LIVE:
			if age>=.24 and age-dt<.24:arc(Vector2(INLET,BOTTOM+144))

func place_ball()->void:
	ball=CENTRE+Vector2(sin(angle),cos(angle))*ARC_RADIUS

func filing_rest(i:int)->Vector2:
	var side:=1. if i%2==0 else -1.
	return Vector2(DROP_X+side*(28.+45.*absf(sin(i*53.72))),TRACK_Y-3.)

func move_filings(dt:float)->void:
	for i in filings.size():
		var p:=filings[i]
		var rest:=filing_rest(i)
		var pole:=Vector2(DROP_X+signf(rest.x-DROP_X)*(33.+11.*sin(6.7*i)),magnet.y+31.+absf(sin(9.3*i))*4.)
		var gap:=pole-p
		var force:=minf(9600.,field*field*(1700.+1380.*sin(i*78.9))*200./maxf(gap.length(),32.))
		var v:Vector2=filing_velocity[i]+(Vector2.DOWN*1050.+gap.normalized()*force)*dt
		v.x+=(pole.x-p.x)*field*dt*25.
		if field<.26:v.x+=(rest.x-p.x)*dt*22.
		p+=v*dt
		if p.y<=pole.y:
			p=pole
			v=Vector2.ZERO
		elif p.y>=rest.y:
			p=rest
			v=Vector2.ZERO
		filings[i]=p
		filing_velocity[i]=v

func tick(dt:float,g,use:bool)->void:
	if not visible and not opened:return
	elapsed+=dt
	strike_time+=dt
	while not strikes.is_empty() and elapsed-strikes[0].z>.58:strikes.pop_front()
	update_float(dt,g)
	if opened:step_water(dt)
	grip(dt,g,use)
	if transit:
		var previous:=ramp
		coast_speed=minf(310.,coast_speed+320.*dt)
		ramp=minf(FOOT+54.,ramp+dt*minf(coast_speed,sqrt(2.*480.*(FOOT+54.-ramp))))
		roller_angle+=(ramp-previous)/10.
		transit=ramp<FOOT+54.
	if kick>0.:
		var shift:=move_toward(ramp,DROP_X-R-LENGTH-15.,dt*410.)-ramp
		ramp+=shift
		roller_angle+=shift/10.
		if g.floor_id==g.Floor.DUCT and g.feet.x<ramp:g.feet.x=minf(g.feet.x,ramp-24.)
		kick=maxf(0.,kick-dt)
	update_ball(dt)
	if not rolling:move_filings(dt)
	var pulse:=state==Phase.CHARGE
	# A pulse drives the rotor only while the ball bridges the test contacts.
	# Free-running blades lose speed to air drag and bearing friction.
	if powered and age>=.24 or pulse:
		speed=move_toward(speed,1. if powered else .47,dt*.78)
	else:
		speed=move_toward(speed,0.,dt*(1.02+2.1*speed*speed))
	wind_travel+=dt*speed*195.
	flow=fposmod(flow+dt*speed*.58,1.)
	phase=fposmod(phase+dt*speed*8.2,TAU)
	queue_redraw()
	draw_water()

func arc(p:Vector2)->void:
	strikes.append(Vector3(p.x,p.y,elapsed))

func discharges()->void:
	for event in strikes:
		var t:=elapsed-event.z
		var p:=Vector2(event.x,event.y)
		var flash:=exp(-t*15.)+.42*exp(-absf(t-.086)*68.)
		haze(p,Vector2(210,157),flash*.59)
		haze(p,Vector2(64,45),minf(1.,flash*1.7))
		if t<.14:
			var path:=PackedVector2Array([p])
			for j in range(1,9):
				var u:=j/8.
				path.append(p+Vector2(sin(u*PI)*(7.+sin(j*31.+floor(t*45.))*5.),-u*17.))
			draw_polyline(path,Color(1,1,1,flash*.4),5.,true)
			draw_polyline(path,Color(1,1,1,minf(1.,flash*3.)),1.6,true)
		for i in 21:
			var seed:=i*72.93+event.z*41.
			var age:=t-.042*absf(sin(seed*6.))
			var life:=.19+.33*absf(sin(seed*17.))
			if age<0. or age>=life:continue
			var v:=Vector2(sin(seed)*153.,-60.-absf(cos(seed*3.))*171.)
			var q:=p+v*age+Vector2.DOWN*536.*age*age
			var intensity:=1.-smoothstep(life*.2,life,age)
			if q.y>p.y+11.:continue
			draw_line(q,q-(v+Vector2.DOWN*1072.*age)*.021,Color(1,1,1,intensity),1.45,true)
			if i%3==0:haze(q,Vector2(10,8),intensity*.6)

func fly(dt:float,g)->void:
	# The upper ledge catches the current and turns it over the lip.
	var drift:=smoothstep(0.,150.,g.RAIL+192.-g.feet.y)
	var dx:float=lerpf(INLET,g.FALL_EDGE+50.,drift)-g.feet.x
	g.velocity.x=clampf(dx*6.,-235.,320.)
	if g.feet.y>g.RAIL+10.:g.velocity.x=minf(g.velocity.x,(g.FALL_EDGE-17.-g.feet.x)/dt)
	g.velocity.y=move_toward(g.velocity.y,-448.,dt*1620.)
	g.feet+=g.velocity*dt
	g.facing=1.
	if g.feet.y<=g.RAIL-45. and g.feet.x>=g.FALL_EDGE+4.:
		flight=false
		g.floor_id=g.Floor.TRACK
		g.takeoff_y=g.RAIL
		g.velocity=Vector2(132.,-222.)

func _draw()->void:
	draw_bus()
	draw_set_transform(Vector2(INLET,BOTTOM+74.))
	draw_fan()
	draw_set_transform(Vector2.ZERO)
	discharges()

func haze(p:Vector2,r:Vector2,alpha:float)->void:
	draw_texture_rect(halo,Rect2(p-r,r*2.),false,Color(1,1,1,alpha))

func casting(part:Texture2D,centre:Vector2)->void:
	var size:=part.get_size()*.5
	draw_texture_rect(part,Rect2(centre-size*.5,size),false,Color.BLACK)

func terminal(p:Vector2,on:bool)->void:
	draw_circle(p,7.,Color.BLACK,true,-1.,true)
	if on:
		haze(p,Vector2(42,33),.28)
		haze(p,Vector2(12,10),.58)
		draw_circle(p,2.,Color(.65,.65,.65),true,-1.,true)

func bar(x:float,y:float,w:float,h:float)->void:
	draw_rect(Rect2(x,y,w,h),Color.BLACK)

func cable(points:PackedVector2Array)->void:
	# The sheath stays opaque even when live. Only exposed gaps can arc.
	var run:=PackedVector2Array([points[0]])
	for i in range(1,points.size()):
		var a:=points[i-1]
		var b:=points[i]
		var sag:=0. if a.y>2800. else minf(33.,absf(b.x-a.x)*.092)
		for j in range(1,13):
			var f:=j/12.
			run.append(a.lerp(b,f)+Vector2.DOWN*4.*sag*f*(1.-f))
		if i<points.size()-1:
			bar(b.x-6,b.y-9,12,17)
			bar(b.x-9,b.y-3,18,5)
	draw_polyline(run,Color.BLACK,5.,true)

func disturb(x:float,impulse:float)->void:
	for i in range(1,SAMPLES-1):
		var d:=(WALL+DX*i-x)/11.
		current[i]+=impulse*exp(-d*d)

func splash(x:float,force:float,side:float=0.)->void:
	if depth<4. or force<.03:return
	last_hit=elapsed
	splashes.append(Vector4(x,elapsed,force,side))
	disturb(x,force*142.)

func upload_waves()->void:
	wave_image.set_data(SAMPLES,1,false,Image.FORMAT_RF,swell.to_byte_array())
	waves.update(wave_image)

func step_water(dt:float)->void:
	if splashes.is_empty() and docked and elapsed-last_hit>3.:return
	for e in splashes:
		var t:=elapsed-e.y
		if t>=.17 and t-dt<.17:disturb(e.x,-92.*e.z)
		if t>=.42 and t-dt<.42:disturb(e.x,36.*e.z)
	while not splashes.is_empty() and elapsed-splashes[0].y>.76:splashes.pop_front()
	var steps:=maxi(1,ceili(dt*120.))
	var h:=dt/steps
	for substep in steps:
		for i in range(1,SAMPLES-1):
			var acceleration:=1296.*(swell[i-1]+swell[i+1]-2.*swell[i])
			current[i]+=h*(acceleration-3.4*current[i])
		for i in range(1,SAMPLES-1):
			swell[i]=clampf((swell[i]+current[i]*h)*(1.-.85*h),-9.,9.)
	upload_waves()
	spray.queue_redraw()

func draw_spray()->void:
	for e in splashes:
		var t:=elapsed-e.y
		var y:=BOTTOM-depth
		var force:=sqrt(e.z)
		for i in int(32.*force):
			var seed:=i*47.61+e.y*9.
			var age:=t-.066*absf(sin(seed))
			if age<0.:continue
			var side:=e.w if e.w!=0. else signf(sin(seed))
			var v:=Vector2(side*(25.+126.*absf(cos(seed*3.))),-86.-164.*pow(absf(sin(seed*2.)),3.))*force
			var point:=Vector2(e.x,y-1.)+v*age+Vector2.DOWN*518.*age*age
			if point.y>y or point.x<=WALL or point.x>=FLOAT_X:continue
			var tail:=(v+Vector2.DOWN*1036.*age)*.011
			var opacity:=(.31+.37*absf(sin(seed*7.)))*(1.-smoothstep(.22,.52,age))
			spray.draw_line(point,point-tail,Color(1,1,1,opacity),1.45,true)

func draw_water()->void:
	var in_frame:=get_viewport_rect().intersects(get_global_transform_with_canvas()*reflection_copy.rect)
	water_front.visible=in_frame
	if not in_frame:return
	for i in surfaces.size():
		var mat:=surfaces[i]
		var height:=depth if i==1 else INITIAL_DEPTH-depth*(BANK-WALL)/RESERVOIR_WIDTH
		mat.set_shader_parameter("level",680.-height)
		mat.set_shader_parameter("gate_age",gate_age)
		mat.set_shader_parameter("surge",smoothstep(0.,14.,depth)*sqrt(maxf(0.,1.-depth/DEPTH)))
		mat.set_shader_parameter("raft",float(i==1 and depth>12.))
		water_front.get_child(i+1).visible=height>.2

func draw_valve()->void:
	# A rising stem behind a cast handwheel. The hand reaches the near rim.
	var hub:=Vector2(GATE-18.,BOTTOM-HAND_HEIGHT)
	bar(WALL-14,2825-sluice*42,14,47)
	bar(WALL,2805-sluice*42,4,54)
	bar(WALL-3,2804-sluice*42,10,4)
	bar(WALL-4,2815,12,15)
	bar(WALL-2,2851,12,15)
	draw_colored_polygon(PackedVector2Array([hub+Vector2(-17,-13),hub+Vector2(1,-4),hub+Vector2(1,4),hub+Vector2(-17,11)]),Color.BLACK)
	draw_set_transform(hub,sluice*4.3+.2)
	draw_arc(Vector2.ZERO,18.,0.,TAU,48,Color.BLACK,3.3,true)
	for i in 5:
		var arm:=Vector2.RIGHT.rotated(i*TAU/5.)
		var tangent:=arm.orthogonal()
		draw_colored_polygon(PackedVector2Array([arm*3.+tangent*2.,arm*12.+tangent*2.6,arm*18.+tangent*1.8,arm*18.-tangent*1.6,arm*12.+tangent*.25,arm*3.-tangent*2.]),Color.BLACK)
	draw_circle(Vector2.ZERO,5.,Color.BLACK,true,-1.,true)
	draw_set_transform(Vector2.ZERO)

func draw_bus()->void:
	var ink:=Color.BLACK
	bar(-4122,BOTTOM-42,65,42)
	var pressure:=sqrt(maxf(0.,1.-depth/DEPTH)) if opened else 0.
	if pressure>0.:
		# The jet curves down in air, then breaks up into entrained bubbles underwater.
		var submerged:=smoothstep(9.,38.,depth)
		for i in 54:
			var u:=fposmod(i*.618+elapsed*(1.42+.47*sin(i*6.2)),1.)
			var reach:=u*pressure*104.
			var spread:=sin(51.2*i)*(3.+u*9.)
			var dy:=lerpf(38.*u*u,-u*u*43.,submerged)
			var point:=Vector2(WALL+reach,BOTTOM-23.+spread+dy)
			if point.y>BOTTOM:continue
			var strength:=pressure*(1.-u*u)*(.26+.17*sin(i*39.))
			var tangent:=Vector2(1.,dy*.018)
			draw_line(point,point+tangent*lerpf(7.,1.6,submerged),Color(1,1,1,strength),1.25,true)
	draw_valve()
	for x in [FLOAT_X+6.,BANK-8.]:
		bar(x-2,TOP,4,252)
		bar(x-4,TOP,8,5)
		bar(x-8,raft_y(x)+4,16,19)
	draw_set_transform(Vector2(MID_FLOAT,deck),pitch)
	bar(-120,0,240,21)
	bar(-114,20,228,6)
	for x in [-114.,-72.,84.]:
		bar(x,-1.,6.,29.)
	for i in 6:roller(Vector2(START-MID_FLOAT+i*24.,10.))
	draw_set_transform(Vector2.ZERO)
	for pair in [[BANK,RUNOUT],[RUNOUT,FOOT],[FOOT,-2890.]]:
		draw_line(Vector2(pair[0],track(pair[0])+2.),Vector2(pair[1],track(pair[1])+2.),ink,4.,true)
	bar(FLOAT_X,deck,BANK-FLOAT_X,10)
	for x in [FLOAT_X,FLOAT_X+37.,BANK-27.]:
		bar(x,deck-1.,6.,15.)
	for i in 31:
		var x:=BANK+10.+i*25.
		roller(Vector2(x,track(x)+10.))
	var mid:=ramp+LENGTH*.5
	var theta:=atan2(runway(ramp+LENGTH)-runway(ramp),LENGTH)
	draw_set_transform(Vector2(mid,(runway(ramp)+runway(ramp+LENGTH))*.5),theta)
	# Split oak runners and a tapering plank, with daylight between the joints.
	draw_colored_polygon(PackedVector2Array([Vector2(-64,-49),Vector2(-19,-35),Vector2(8,-26),Vector2(64,-9),Vector2(64,-2),Vector2(54,-1),Vector2(-62,-39)]),ink)
	bar(-64,-42,11,42)
	bar(-66,-10,129,10)
	draw_line(Vector2(-56,-9),Vector2(-23,-30),ink,8.,true)
	bar(-27,-30,7,27)
	bar(-66,-40,14,5)
	bar(-7,-3,64,4)
	draw_set_transform(Vector2.ZERO)
	# Leads enter the backs of the two castings, away from the ball seat.
	cable(PackedVector2Array([Vector2(DROP_X-16,TRACK_Y),Vector2(-2810,2850),Vector2(-2750,2880),Vector2(SEAT-91,BOTTOM+39)]))
	cable(PackedVector2Array([Vector2(SEAT+89,BOTTOM+40),Vector2(INLET-121,BOTTOM+135),Vector2(INLET,BOTTOM+144)]))
	for side in [-1.,1.]:
		bar(DROP_X+side*27.-2,2200,4,magnet.y-2200)
		terminal(Vector2(DROP_X+side*17,TRACK_Y-5),state==Phase.CHARGE)
	var shake:=-reaction*4.8*sin(age*62.)
	var head:=magnet+Vector2(0,shake)
	cable(PackedVector2Array([Vector2(DROP_X-84.,2220.),Vector2(DROP_X-76.,2330.),head+Vector2(-38,-24)]))
	bar(head.x-38.,head.y-31.,76,9)
	casting(MAGNET,head)
	if not rolling:
		for i in filings.size():
			var p:=filings[i]
			draw_line(p,p+Vector2(sin(i*8.),clampf(filing_velocity[i].y*.006,-4.,4.)-1.),ink,1.2,true)
	for side in [-1.,1.]:
		# Recess the replaceable contact in the end of each cast guide.
		var rail:=PackedVector2Array()
		for i in 33:
			var t:=lerpf(.225,1.08,i/32.)
			rail.append(CENTRE+Vector2(side*sin(t),cos(t))*BOWL_RADIUS)
		for i in range(32,-1,-1):
			var t:=lerpf(.225,1.08,i/32.)
			var rib:=14.+20.*smoothstep(.65,1.08,t)
			rail.append(CENTRE+Vector2(side*sin(t),cos(t))*(BOWL_RADIUS+rib))
		draw_colored_polygon(rail,ink)
		draw_set_transform(CENTRE,0.,Vector2(side,1.))
		draw_colored_polygon(PackedVector2Array([Vector2(10,123),Vector2(19,123),
			Vector2(33,121),Vector2(35,131),Vector2(22,133),Vector2(17,130),
			Vector2(10,130)]),ink)
		draw_set_transform(Vector2.ZERO)
	# The pole and the captured ball recoil as one silhouette.
	draw_circle(ball+Vector2(0,shake),R,ink,true,-1.,true)
	if contact_age<.34:draw_contact_flash(contact_age)

func draw_contact_flash(t:float)->void:
	# The open circuit spits from the supply side only. Nothing spans the gap.
	var tip:=CENTRE+Vector2(-10.,124.)
	var flash:=exp(-t*26.)+.61*exp(-absf(t-.097)*63.)
	if powered:
		for side in [-1.,1.]:
			var seat:=CENTRE+Vector2(side*10.,123.)
			haze(seat,Vector2(45,32),flash*.82)
			draw_circle(seat,2.1,Color(1,1,1,flash),true,-1.,true)
		return
	haze(tip,Vector2(35,24),flash*.45)
	if t<.14:
		var flick:=sin(floor(t*60.)*23.)
		var filament:=PackedVector2Array([tip,tip+Vector2(4.,flick*3.-2.),
			tip+Vector2(6.,1.),tip+Vector2(10.+flick*2.,-3.+flick*3.)])
		draw_polyline(filament,Color(1,1,1,flash*.27),4.,true)
		draw_polyline(filament,Color(1,1,1,minf(1.,flash*2.7)),1.35,true)
	for i in 7:
		var seed:=i*72.1+floorf((elapsed-t)*13.)
		var a:=t-.053*absf(sin(seed))
		if a<0.:continue
		var v:=Vector2(22.+39.*cos(seed*4.),-51.-79.*absf(sin(seed*7.)))
		var pt:=tip+v*a+Vector2.DOWN*390.*a*a
		if pt.y>tip.y+3.:continue
		var fade:=1.-smoothstep(.055,.27,a)
		draw_line(pt,pt-(v+Vector2.DOWN*780.*a)*.022,Color(1,1,1,.83*fade),1.3,true)

func roller(p:Vector2)->void:
	draw_circle(p,9.5,Color.BLACK,true,-1.,true)
	draw_line(p,p+Vector2.RIGHT.rotated(roller_angle)*10.,Color.BLACK,3.,true)

# Swept blade stations: radius, tangential offset and height. Project the
# rotating castings onto the side elevation with a slight view of the roof.
const VANE := [
	Vector3(10,-6,-5), Vector3(44,-16,-12), Vector3(91,-17,-16),
	Vector3(115,-12,-14), Vector3(120,1,-7), Vector3(118,24,5),
	Vector3(110,31,8), Vector3(78,25,11), Vector3(41,10,8), Vector3(10,6,4)
]

func draw_fan()->void:
	var ink:=Color.BLACK
	casting(MOTOR,Vector2(0,55))
	for side:float in [-1.,1.]:
		draw_set_transform(Vector2(INLET,BOTTOM+74.),0.,Vector2(side,1.))
		# Cast inlet flange, rolled throat and tapered motor cradle.
		draw_colored_polygon(PackedVector2Array([
			Vector2(109,-75),Vector2(148,-75),Vector2(148,106),Vector2(52,106),
			Vector2(52,96),Vector2(98,86),Vector2(117,72),Vector2(126,55),
			Vector2(130,32),Vector2(130,-28),Vector2(127,-44),Vector2(120,-57),
			Vector2(112,-63)]),ink)
		draw_colored_polygon(PackedVector2Array([
			Vector2(17,66),Vector2(131,41),Vector2(131,60),Vector2(112,59),
			Vector2(43,78),Vector2(17,91)]),ink)
		draw_rect(Rect2(123,29,20,6),ink)
		draw_rect(Rect2(99,-75,43,6),ink)
	draw_set_transform(Vector2(INLET,BOTTOM+74.))
	for blade in 3:
		var angle:=phase+blade*TAU/3.
		var axis:=Vector2.from_angle(angle)
		var outline:=PackedVector2Array()
		for v:Vector3 in VANE:
			var xy:=axis*v.x+axis.orthogonal()*v.y
			outline.append(Vector2(xy.x,v.z+xy.y*.14))
		draw_colored_polygon(Geometry2D.convex_hull(outline).slice(0,-1),ink)
	draw_rect(Rect2(-18,-11,36,22),ink)
	draw_circle(Vector2(0,-10),12,ink,true,-1.,true)
	# Steel grating seen edge on. Bearing bars sit inside the two flanges.
	draw_rect(Rect2(-124,-74,248,3),ink)
	draw_rect(Rect2(-124,-65,248,3),ink)
	for j in range(-10,11):
		draw_rect(Rect2(j*10-1,-72,5 if j%5==0 else 2,8),ink)
	# A torn strip caught under the upstream clamp shows even a weak draft.
	var root:=Vector2(112,-73)
	draw_line(root,root+Vector2(7,-12),ink,4.,true)
	var end:=root+Vector2(7,-12)
	for j in 8:
		var t:=j/7.
		var bend:=sin(13.*elapsed-5.*t)*.41+sin(22.*elapsed-9.*t)*.19
		var next:=end+Vector2.from_angle(.12+t*.85-speed*(1.84+t*.77+bend))*3.85
		draw_line(end,next,ink,4.2-3.*t,true)
		end=next
	if speed<.02:return
	var plume:=lerpf(175.,1207.,smoothstep(.47,1.,speed))
	for i in 36:
		var u:=fposmod(flow+i*.618,1.)
		var x:=sin(i*43.)*(83.+u*21.)+sin(u*11.+i)*14.
		var p:=Vector2(x+smoothstep(.79,1.,u)*105.,-77.-u*plume)
		var fade:=speed*smoothstep(0.,.09,u)*(1.-smoothstep(.83,1.,u))
		var drift:=Vector2(1.6*cos(u*11.+i)+smoothstep(.79,1.,u)*4.,-1.-plume*(.003+.002*sin(i*4.)))
		draw_line(p,p+drift,Color(.84,.84,.84,.48*fade),1.4,true)
