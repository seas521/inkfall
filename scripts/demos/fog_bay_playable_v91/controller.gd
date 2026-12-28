extends Node2D
# Independent bay: no inherited level layout, invisible rack, old checkpoints or renderer.
const Pose=preload("res://scripts/actors/actor_pose_state.gd")
const Actor=preload("res://scripts/demos/c_zone_debug/hood_river_actor.gd")
const Fan=preload("res://scripts/demos/c_zone_debug/fan_art.gd")
const PLAYER_SIZE=Vector2(13,27)
const CRATE_SIZE=Vector2(144,32)
const FAN_SCALE=.325
const WATER_Y=565.
const FAN_MIN_BUOYANCY:=95.*480.*.5
const FATAL_FALL_SPEED:=600.
const BOAT_HULL_PROFILE=[Vector2(-5,-6),Vector2(8,-3),Vector2(36,-1),Vector2(72,0),Vector2(108,-1),Vector2(136,-3),Vector2(149,-6),Vector2(150,10),Vector2(133,27),Vector2(101,34),Vector2(72,35),Vector2(43,34),Vector2(11,27),Vector2(-6,10)]
# Low left launch shoal, open water, high right cliff with two actual rock footholds.
var LEFT_PROFILE=PackedVector2Array([Vector2(-100,510),Vector2(0,525),Vector2(120,546),Vector2(250,569),Vector2(350,595),Vector2(470,650),Vector2(640,760),Vector2(880,1000),Vector2(-100,1100)])
var RIGHT_PROFILE=PackedVector2Array([Vector2(1298,558),Vector2(1320,550),Vector2(1340,480),Vector2(1360,390),Vector2(1295,360),Vector2(1370,320),Vector2(1510,278),Vector2(1640,250),Vector2(1800,195),Vector2(2014,150),Vector2(2014,1100)])
@export var configure_window:=true
@export var dry_launch:=false
@export var walk_speed:=100.
@export var tow_speed:=75.
@export var pose_motion_scale:=1.
@export var fan_pickup_duration:=.48
var live_output:Sprite2D
var reflection_output:Sprite2D
var composition:Node2D
var cliff_rope:Node2D
var fullframe_seeded:=false
var live_view:SubViewport
var player:CharacterBody2D
var crate:CharacterBody2D
var crate_shape:CollisionShape2D
var actor:Node2D
var fan:Node2D
var art:Node2D
var camera:Camera2D
var pose=Pose.new()
var clock:=0.
var camera_x:=0.
var camera_y:=0.
var facing:=1.
var crate_tilt:=0.
var floating:=true
var fan_owned:=false
var fan_revealed:=true
var fan_on_tree:=true
var fan_on_raft:=false
var fan_ground_facing:=1.
var fan_ground_position:=Vector2(190,550)
var fan_local:=Vector2.ZERO
var dragging:=false
var pushing:=false
var grip_distance:=0.
var grip_side:=-1.
var grip_age:=0.
var rope_span:=115.
var fan_swing:=0.
var fan_pickup_time:=0.
var death_time:=0.
var fall_death:=false
var checkpoint:=0
var checkpoint_fan:=false
var completed:=false
var heave_velocity:=0.
var pitch_velocity:=0.
var hydro_live:=false
var was_loaded:=false
var immersion_load:=0.
var buoyancy_force:=0.
var buoyancy_moment:=0.
var hud:Label
var jump_grace:=0.
var departure_x:=700.

func _ready()->void:
	composition=preload("res://scenes/debug/fog_bay_static_v90.tscn").instantiate();composition.configure_window=false;add_child(composition)
	if configure_window:
		RenderingServer.set_default_clear_color(Color("777777"))
		get_window().content_scale_size=Vector2i(1280,720)
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
		get_window().title="Inkfall · 雾湾 / 玩家与船"
	live_view=SubViewport.new();live_view.size=Vector2i(3828,1644);live_view.size_2d_override=Vector2i(1914,822);live_view.size_2d_override_stretch=true;live_view.transparent_bg=true;live_view.world_2d=World2D.new();live_view.use_hdr_2d=false
	live_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;add_child(live_view)
	var reflection=Sprite2D.new();reflection_output=reflection;reflection.centered=false;reflection.texture=live_view.get_texture();reflection.scale=Vector2.ONE*.5;reflection.z_index=15
	var reflection_material=ShaderMaterial.new();reflection_material.shader=preload("res://assets/shaders/fog_bay_static_v90/live_reflection.gdshader");reflection.material=reflection_material;add_child(reflection)
	var actors=Sprite2D.new();live_output=actors;actors.centered=false;actors.texture=live_view.get_texture();actors.scale=Vector2.ONE*.5;actors.z_index=35;add_child(actors)
	var air:=ShaderMaterial.new();air.shader=preload("res://assets/shaders/fog_bay_static_v90/water_subject_air.gdshader");actors.material=air
	var mist:=ColorRect.new();mist.size=Vector2(1914,822);mist.mouse_filter=Control.MOUSE_FILTER_IGNORE;mist.z_index=37
	var mist_material:=ShaderMaterial.new();mist_material.shader=preload("res://assets/shaders/fog_bay_static_v90/water_air.gdshader");mist.material=mist_material;add_child(mist)
	for profile in [LEFT_PROFILE,RIGHT_PROFILE]:
		var body:=StaticBody2D.new();body.collision_layer=1
		var shape:=CollisionPolygon2D.new();shape.polygon=profile;body.add_child(shape);add_child(body)
	player=_body(PLAYER_SIZE,4,3);player.floor_snap_length=12.;player.floor_max_angle=deg_to_rad(48.)
	player.platform_floor_layers=0
	crate=_body(CRATE_SIZE,2,1);crate_shape=crate.get_child(0);crate.floor_snap_length=12.
	# Recessed cabin floor: soles stand below the gunwale and behind the near hull.
	crate_shape.shape.size=Vector2(144,24);crate_shape.position=Vector2(72,20)
	camera=Camera2D.new();camera.position=Vector2(957,411);add_child(camera)
	art=preload("res://scripts/demos/fog_bay_playable_v91/art.gd").new();art.level=self;live_view.add_child(art)
	actor=Actor.new();actor.z_index=5;actor.preserve_eye_color=true;live_view.add_child(actor)
	fan=Fan.new();fan.z_index=6;live_view.add_child(fan)
	var ui:=CanvasLayer.new();ui.layer=30;add_child(ui)
	hud=Label.new();hud.position=Vector2(30,28);hud.add_theme_font_size_override("font_size",16);hud.modulate=Color(.7,.7,.7,.75);ui.add_child(hud)
	cliff_rope=preload("res://scripts/demos/fog_bay_playable_v91/cliff_rope.gd").new();cliff_rope.level=self;cliff_rope.z_index=6;live_view.add_child(cliff_rope)
	restore_checkpoint()

func _body(size:Vector2,layer:int,mask:int)->CharacterBody2D:
	var b:=CharacterBody2D.new();b.collision_layer=layer;b.collision_mask=mask;b.safe_margin=.08
	var s:=CollisionShape2D.new();var r:=RectangleShape2D.new();r.size=size;s.shape=r;s.position=size*.5;b.add_child(s);add_child(b);return b

func ground_y(x:float)->float:
	var result:=1500.
	for profile in [LEFT_PROFILE,RIGHT_PROFILE]:
		for i in range(profile.size()-2):
			var a:Vector2=profile[i];var b:Vector2=profile[i+1]
			if x>=minf(a.x,b.x) and x<=maxf(a.x,b.x) and absf(a.x-b.x)>.01:
				result=minf(result,lerpf(a.y,b.y,(x-a.x)/(b.x-a.x)))

	return result

func fan_rest_position()->Vector2:
	return crate.position+fan_local.rotated(crate_tilt) if fan_on_raft else fan_ground_position
func crate_top_at(x:float)->float:
	return crate.position.y+8.+(x-crate.position.x-72.)*tan(crate_tilt)
func is_riding()->bool:
	var feet:=player.position+Vector2(6.5,27)
	return absf(feet.x-crate.position.x-72.)<73. and absf(feet.y-crate_top_at(feet.x))<13. and player.velocity.y>=-2.
func boat_ground_y(x:float)->float:
	# Only the launch shoal supports a beached hull. The far cliff is a side
	# obstacle, never a height field that can lift the boat onto its overhang.
	var result:=1500.
	for i in range(LEFT_PROFILE.size()-2):
		var a:Vector2=LEFT_PROFILE[i];var b:Vector2=LEFT_PROFILE[i+1]
		if x>=minf(a.x,b.x) and x<=maxf(a.x,b.x) and absf(a.x-b.x)>.01:
			result=minf(result,lerpf(a.y,b.y,(x-a.x)/(b.x-a.x)))
	return result
func _shore_limit(angle:float)->float:
	var limit:=1500.
	for x in [-66.,-36.,0.,36.,66.]:
		var bottom:=Vector2(x,18.-9.*pow(x/72.,2.)).rotated(angle)
		limit=minf(limit,boat_ground_y(crate.position.x+72.+bottom.x)-16.-bottom.y)
	if dry_launch:
		for x in [-72.,72.]:
			var corner:=Vector2(x,12.).rotated(angle)+Vector2(72,20)
			limit=minf(limit,boat_ground_y(crate.position.x+corner.x)-corner.y-.12)
	return limit
func can_pick_up_fan()->bool:
	if fan_owned or death_time>0:return false
	var hand:=player.position+Vector2(6.5+facing*9,5)
	return hand.distance_to(fan_rest_position())<35. if fan_on_tree else (player.position+Vector2(6.5,27)).distance_to(fan_rest_position())<62.
func can_grab()->bool:
	var dx:=absf(player.position.x+6.5-crate.position.x-72.)
	return player.is_on_floor() and not is_riding() and dx>85. and dx<155. and absf(player.position.y+15.-crate.position.y)<55.
func _begin_boat_grip(side:float,push:bool)->void:
	if fan_owned:_drop_fan()
	dragging=true;pushing=push;grip_side=side;grip_age=0.
	rope_span=absf(player.position.x+6.5-crate.position.x-72.)
	facing=-side
func _drop_fan()->void:
	fan_owned=false;fan_on_tree=false;fan_on_raft=is_riding()
	fan_swing=0.
	fan_ground_position=player.position+Vector2(6.5+facing*12.,25)
	if fan_on_raft:fan_local=(fan_ground_position-crate.position).rotated(-crate_tilt)
	fan_ground_facing=facing
func swing_fan()->bool:
	if not fan_owned or fan_swing>0. or fan_pickup_time>0. or dragging:return false
	fan_swing=1.63;return true

func _boat_is_afloat()->bool:
	return buoyancy_force>0. and _shore_limit(crate_tilt)-crate.position.y>1.

func _physics_process(dt:float)->void:
	if configure_window and Input.is_action_just_pressed("ui_cancel"):
		get_tree().set_meta(&"inkfall_debug_return",18)
		get_window().content_scale_size=Vector2i(1280,720)
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
		get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		return
	clock+=dt
	if Input.is_action_just_pressed("restart"):restore_checkpoint()
	if death_time>0.:
		death_time+=dt
		if death_time>2.7:restore_checkpoint()
		_present(dt);return
	if cliff_rope.tick(dt):
		_update_boat(dt,0.,cliff_rope.catch_on_deck())
		art.raft_waves(crate.position.x+72.,70.,crate.velocity.x,heave_velocity,pitch_velocity,dt)
		_present(dt)
		return
	var direction:=Input.get_axis("move_left","move_right")
	var riding:=is_riding()
	if riding and Input.is_action_just_pressed("jump") and cliff_rope.begin_from_boat():
		_update_boat(dt,0.,true)
		_present(dt)
		return
	var relative:Vector2=(player.position+Vector2(6.5,27)-crate.position-Vector2(72,16)).rotated(-crate_tilt)
	if Input.is_action_just_pressed("interact") and not dragging:
		var side:=signf(player.position.x+6.5-crate.position.x-72.)
		if can_grab() and direction!=0.:
			_begin_boat_grip(side,direction*side<0.)
		elif can_pick_up_fan():
			fan_owned=true;checkpoint_fan=true;fan_on_tree=false;fan_on_raft=false;fan_pickup_time=fan_pickup_duration
		elif fan_owned:_drop_fan()
		elif can_grab():
			_begin_boat_grip(side,false)
	if not Input.is_action_pressed("interact"):dragging=false
	if Input.is_action_pressed("blade_toggle"):swing_fan()
	if fan_swing>0.:
		var previous:=fan_swing;fan_swing=maxf(0.,fan_swing-dt)
		if previous>.93 and fan_swing<=.93:
			art.emit_gust(fan.to_global(Vector2(0,-85)),facing)
			# Partial water support permits backing away after touching a shallow bank.
			# A dry hull cannot receive the stroke through the rider.
			if riding and buoyancy_force>=FAN_MIN_BUOYANCY:
				crate.velocity.x=clampf(crate.velocity.x-facing*135.,-190.,190.)
				pitch_velocity+=facing*.045
	fan_pickup_time=maxf(0.,fan_pickup_time-dt)
	if dragging and absf(direction)>.01:
		pushing=direction*grip_side<0.
	if not dragging:pushing=false
	var force_direction:=direction
	if dragging and pushing:
		var hand:Vector2=actor.grip_hand_world()
		var edge:Vector2=art.hull_edge_at(hand,grip_side)
		if edge.is_finite():
			var palm_reach:float=(hand.x-(player.position.x+6.5))*-grip_side
			rope_span=clampf(absf(edge.x+grip_side*palm_reach-crate.position.x-72.),72.,148.)
		else:rope_span=move_toward(rope_span,90.,45.*dt)
		# Being close is insufficient. The actual current palm must touch the
		# visible silhouette before any push force can accelerate the boat.
		if not edge.is_finite() or hand.distance_to(edge)>.8:force_direction=0.
	var old:Vector2=crate.position
	_update_boat(dt,force_direction,riding)
	if riding:
		player.position=crate.position+Vector2(72,16)+relative.rotated(crate_tilt)-Vector2(6.5,27)
		player.velocity.y=maxf(0.,heave_velocity)
	var moved:float=crate.position.x-old.x
	if dragging:
		grip_age+=dt;grip_distance+=absf(moved)
		facing=-grip_side
		player.velocity.x=moved/dt+clampf((crate.position.x+72.+grip_side*rope_span-6.5-player.position.x)*12.,-80.,80.)
	else:
		if direction!=0. and fan_swing<=0.:facing=direction
		var speed:float=direction*walk_speed if fan_swing<=0. and fan_pickup_time<=0. else 0.
		player.velocity.x=move_toward(player.velocity.x,speed,600.*dt)
	player.velocity.y=minf(850.,player.velocity.y+1250.*dt)
	jump_grace=maxf(0.,jump_grace-dt)
	if player.is_on_floor() or riding:jump_grace=.10
	if Input.is_action_just_pressed("jump") and jump_grace>0.:
		player.velocity.y=-330.;jump_grace=0.;dragging=false
	var impact_speed:=player.velocity.y
	_move_player(dt, direction)
	if impact_speed>=FATAL_FALL_SPEED and (player.is_on_floor() or is_riding()):
		death_time=.001;fall_death=true;dragging=false;fan_swing=0.
		if is_riding():player.position.y=crate_top_at(player.position.x+6.5)-27.
		player.velocity=Vector2.ZERO
	if floating:art.raft_waves(crate.position.x+72.,70.,crate.velocity.x,heave_velocity,pitch_velocity,dt)
	if death_time<=0. and not riding and is_riding():art.emit_water_impact(player.position.x+6.5,180.,25.)
	if player.position.y>590. and not is_riding() and ground_y(player.position.x+6.5)>620.:
		death_time=.001;dragging=false;art.emit_water_impact(player.position.x+6.5,220.,25.)
	if player.position.x>2495. and player.is_on_floor():checkpoint=1
	if player.position.x>2980. and player.position.y<450.:completed=true
	_update_camera(dt);_present(dt)

func _move_player(_dt: float, _direction: float) -> void:
	player.move_and_slide()

func _update_boat(dt:float,direction:float,riding:bool)->void:
	# Buoyancy applies everywhere; shallow terrain can support the hull but never
	# switches gravity on or snaps a floating boat toward the submerged riverbed.
	var support:=_shore_limit(crate_tilt)
	floating=support>art.water_line(crate.position.x+72.)-32.
	crate.floor_snap_length=0.
	if dry_launch and not floating:
		var slope:float=atan2(boat_ground_y(crate.position.x+144.)-boat_ground_y(crate.position.x),144.)
		crate_tilt=lerpf(crate_tilt,clampf(slope,-.23,.23),1.-exp(-dt*4.));pitch_velocity=0.
	if dragging and grip_age>.25:
		crate.velocity.x=move_toward(crate.velocity.x,direction*tow_speed,380.*dt)
	elif floating:
		var drag:=absf(crate.velocity.x)*.22+crate.velocity.x*crate.velocity.x*.0024
		crate.velocity.x=move_toward(crate.velocity.x,0.,drag*dt)
	else:crate.velocity.x=move_toward(crate.velocity.x,0.,190.*dt)
	_hydrostatics(dt,riding)
	# Only sweep horizontal displacement: move_and_slide also applies grounded
	# floor-snap/platform state, which cannot own the boat's waterline.
	var collision:=crate.move_and_collide(Vector2(crate.velocity.x*dt,0.))
	if collision!=null:crate.velocity.x=0.
	if crate.position.x<60.:crate.position.x=60.;crate.velocity.x=maxf(0.,crate.velocity.x)
	if crate.position.x>1300.:crate.position.x=1300.;crate.velocity.x=minf(0.,crate.velocity.x)
	if dragging and not can_grab() and absf(player.position.y+15.-crate.position.y)>55.:dragging=false

func _hydrostatics(delta:float,riding:bool)->void:
	hydro_live=true
	var passenger_mass:=28. if riding else 0.
	var mass:=95.+passenger_mass
	var gravity:=480.
	var inertia:=mass*144.*144./12.
	var passenger_x:=clampf(player.position.x+6.5-crate.position.x-72.,-65.,65.)
	if riding and not was_loaded:
		heave_velocity+=clampf(player.velocity.y,0.,320.)*passenger_mass/mass*.32
		pitch_velocity+=clampf(player.velocity.y,0.,320.)*passenger_mass*passenger_x/inertia*.18
	was_loaded=riding
	var steps:=maxi(1,int(ceil(delta*120.)));var dt:=minf(delta,.05)/steps
	for step in steps:
		var force:=mass*gravity;var torque:=passenger_mass*gravity*passenger_x
		var submerged_sum:=0.;var lift_sum:=0.
		for i in 9:
			var lx:float=-64.+16.*i;var bottom:float=19.-10.*pow(absf(lx)/72.,2.)
			var local:=Vector2(lx,bottom).rotated(crate_tilt)
			var at:=crate.position+Vector2(72,16)+local
			var depth:=clampf(at.y-art.water_line(at.x),0.,35.)
			var lift:=depth*660.;force-=lift;torque-=lift*local.x
			submerged_sum+=depth;lift_sum+=lift
		immersion_load=submerged_sum;buoyancy_force=lift_sum;buoyancy_moment=torque
		heave_velocity+=(force/mass-heave_velocity*4.6)*dt
		pitch_velocity+=(torque/inertia-pitch_velocity*3.8)*dt
		crate.position.y+=heave_velocity*dt
		crate_tilt=clampf(crate_tilt+pitch_velocity*dt,-.19,.19)
		if absf(crate_tilt)>=.189:pitch_velocity*=.75
		var support:=_shore_limit(crate_tilt)
		if crate.position.y>support:crate.position.y=support;heave_velocity=minf(heave_velocity,0.);pitch_velocity*=.8
	crate_shape.rotation=crate_tilt;crate.velocity.y=heave_velocity

func _update_camera(dt:float)->void:
	# Aspect-preserving cover. Only crop within the approved registered plates;
	# no stretched texture, mirrored border, extra scenery or letterbox.
	var extent:Vector2=get_viewport_rect().size
	var zoom_value:float=maxf(extent.x/1914.,extent.y/822.)*1.002
	camera.zoom=Vector2.ONE*zoom_value
	var half:Vector2=extent/(2.*zoom_value)
	var feet:Vector2=player.position+Vector2(6.5,27)
	var target_x:float=clampf(feet.x+210.,half.x,1914.-half.x)
	if not fullframe_seeded:
		camera.position=Vector2(target_x,411.);fullframe_seeded=true
	else:
		camera.position.x=lerpf(camera.position.x,target_x,1.-exp(-dt*1.8))
	camera.position.x=clampf(camera.position.x,half.x,1914.-half.x)
	camera.position.y=clampf(411.,half.y,822.-half.y)
	camera_x=camera.position.x-640.;camera_y=camera.position.y-360.

func _present(dt:float)->void:
	var action:StringName=Pose.ACTION_NONE;var progress:=0.
	if death_time>0.:
		action=Pose.ACTION_FALL_IMPACT if fall_death else &"water_drown"
		progress=clampf(death_time/(.75 if fall_death else 2.7),0.,1.)
	elif fan_pickup_time>0.:action=Pose.ACTION_PICKUP;progress=1.-fan_pickup_time/fan_pickup_duration
	elif fan_swing>0.:action=Pose.ACTION_THROW_RELEASE;progress=1.-fan_swing/1.63
	elif dragging:
		if grip_age<.25:
			action=&"grip_engage" if pushing else &"pull"
			progress=grip_age/.25
		elif absf(crate.velocity.x)<1.:action=&"grip_hold"
		else:action=&"push" if pushing else &"pull"
	pose.apply({"feet":player.position+Vector2(6.5,27),"velocity":player.velocity*pose_motion_scale,"grounded":player.is_on_floor() or is_riding(),"facing":facing,"action":action,"action_progress":progress,"equipment":Pose.EQUIPMENT_THROWABLE if fan_owned else Pose.EQUIPMENT_NONE,"small_item_kind":&"fan" if fan_owned else &"","monochrome":true,"visual_scale":Pose.HOOD_VISUAL_SCALE*.5,"fog_blur":0.7})
	actor.grip_distance=grip_distance*pose_motion_scale;actor.contact_reach=8.5 if pushing else 17.;actor.contact_sink=1. if pushing else 2.;actor.rope_allowed=not pushing;actor.rope_hold=1. if dragging and not pushing else 0.;actor.fan_ground_target=fan_rest_position()
	# The active movement owns the actor once per frame. Updating idle here and
	# ladder again below continually restarts the clip transition and root blend.
	var on_ladder:bool=cliff_rope.held or cliff_rope.exit_time>=0.
	if not on_ladder:_sync_ground_actor(dt)

	if death_time>0.:
		if not fall_death:actor.position.y+=smoothstep(.9,2.7,death_time)*65.
		actor.modulate.a=1.-smoothstep(1.9,2.7,death_time)
	else:actor.modulate.a=1.
	fan.visible=fan_owned and not dragging and death_time<=0.
	if on_ladder:cliff_rope.present(dt)
	elif fan.visible:actor.drive_fan(fan,FAN_SCALE);fan.queue_redraw()
	art.sync(dt,camera_x,true)
	hud.text="A / D 移动   空格 跳跃   F 拾取 / 抓住拖绳   E 挥扇   W/S 爬绳   R 重来" if clock<9. else ("雾湾出口 · 可由此衔接谷底森林" if completed else "")
	hud.modulate.a=.75 if completed else (1.-smoothstep(6.,9.,clock))*.75

func _sync_ground_actor(dt: float) -> void:
	actor.sync_pose(dt, pose)

func restore_checkpoint()->void:
	for key in ["move_left","move_right","interact","jump","blade_toggle"]:Input.action_release(key)
	player.position=Vector2(1338,ground_y(1338.)-27.) if checkpoint==1 else Vector2(120,519)
	crate.position=Vector2(300,540)
	player.velocity=Vector2.ZERO;crate.velocity=Vector2.ZERO;crate_tilt=0.;crate_shape.rotation=0.
	heave_velocity=0.;pitch_velocity=0.;death_time=0.;fan_swing=0.;fan_pickup_time=0.;dragging=false;pushing=false;was_loaded=false
	fall_death=false
	buoyancy_force=0.;art.gust_leaves.clear()
	art.reset_tow_ropes()
	fan_owned=checkpoint_fan;fan_on_tree=false;fan_on_raft=false;fan_ground_position=Vector2(190,550)
	actor.reset_grip_animation()
	if cliff_rope!=null:cliff_rope.reset()
	camera.position=Vector2(957,411)
	camera.zoom=Vector2.ONE;completed=false;fullframe_seeded=false
	_update_camera(0.)
