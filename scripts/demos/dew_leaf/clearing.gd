extends Node2D
const Actor := preload("res://scripts/demos/c_zone_debug/hood_river_actor.gd")
const Pose := preload("res://scripts/actors/actor_pose_state.gd")
const Blade := preload("blade.gd")
const Runoff := preload("runoff.gd")
const Garden := preload("garden.gd")
const SCALE := 1.12
const Palette := preload("res://scripts/shared/inkfall_palette.gd")
const UpFrames := preload("res://scripts/actors/rope_climb_up_manifest.gd")
# Preserve the chapter's flight time and rise in units of the boy's height.
const BODY_RATIO := SCALE/Pose.HOOD_VISUAL_SCALE
const LAUNCH := Palette.JUMP_SPEED*Pose.HOOD_JUMP_SCALE*BODY_RATIO
const FALL := Palette.GRAVITY*BODY_RATIO
const CLIMB_SIZE := SCALE*.82
const GRIP := 63.0
const CLEARANCE := Blade.RADIUS+15.0
enum Support { AIR, MAIN, SMALL, LEFT, RIGHT, FRUIT, FROND, CURL, MOSS, STEP, BANK, PASSAGE }
# Lower support -> hanging root x and upper support.
var roots := {Support.SMALL: Vector2i(1160,Support.MAIN)}
var climbing := Support.AIR
var root_x := 0.
var climb_age := 0.
var tendrils := Node2D.new()
var landings: Array[Support] = [Support.FRUIT,Support.MAIN,Support.SMALL,Support.LEFT,Support.RIGHT]

@export_range(1860, 2260, 1) var view_width := 1860.0

var player := CharacterBody2D.new()
var pose := Pose.new()
var actor := Actor.new()
var leaf: Blade
var water: Runoff
var garden := Garden.new()
var footing := Support.MAIN
var facing := 1.0
var windup := 0.0
var slipping := false
var flinch := 0.0
var grip := 0.0
var release := 0.0
var side := 1.0
var hdr_enabled := false
var lens: ShaderMaterial
var saved_lens := {}
var sound := AudioStreamPlayer2D.new()

func _exit_tree() -> void:
	if lens:
		for key in saved_lens:
			lens.set_shader_parameter(key,saved_lens[key])
	sound.stop()
	sound.stream = null
	get_viewport().use_hdr_2d = hdr_enabled

func _frame_cavern() -> void:
	# The illustrated cavern already includes a dark iris around the canopy.
	var film := get_tree().get_first_node_in_group(&"film_look")
	if film:
		lens = film.get("lens_material")
		for key in [&"iris_strength",&"vignette",&"contrast"]:
			saved_lens[key] = lens.get_shader_parameter(key)
		lens.set_shader_parameter("iris_strength",.1)
		lens.set_shader_parameter("vignette",.05)
		lens.set_shader_parameter("contrast",.04)

func _ready() -> void:
	preload("res://scripts/effects/film_look.gd").attach(self)
	_frame_cavern.call_deferred()
	hdr_enabled = get_viewport().use_hdr_2d
	get_viewport().use_hdr_2d = false
	var camera := Camera2D.new()
	camera.position = Vector2(930,423)
	camera.zoom = Vector2.ONE * 1280.0/view_width
	add_child(camera)
	add_child(player)
	add_child(actor)
	actor.load_group("rope_climb_up")
	tendrils.draw.connect(_draw_roots)
	add_child(tendrils)
	actor.rope_allowed = false
	actor.preserve_eye_color = true
	actor.set_gameplay_focus(true)
	actor.z_index = 2
	garden.frame_scale = view_width / 1860.0
	add_child(garden)
	var ambience := preload("res://assets/audio/level01/ambience_rain.mp3").duplicate() as AudioStreamMP3
	ambience.loop = true
	sound.stream = ambience
	sound.volume_db = -25
	sound.panning_strength = 1.7
	add_child(sound)
	if DisplayServer.get_name() != "headless":
		sound.play()
	reset()

func reset() -> void:
	climbing = Support.AIR
	leaf = Blade.new()
	water = Runoff.new(leaf)
	# Enter an already running spring. Warm up with the same step as live play.
	for i in 360:
		leaf.step(1./120,785,true,false,water.depth,water.load_force[2],water.load_force[3])
		water.step(1./120)
	footing = Support.MAIN
	slipping = false
	player.position = Vector2(785,leaf.top(785))
	player.velocity = Vector2.ZERO
	facing = 1
	flinch = 0
	grip = 0
	release = 0
	windup = 0
	if DisplayServer.get_name()!="headless":
		water.hood_surface = _hood_surface
		water.cloth_edge = _cloth_edge
	actor.reset_grip_animation()
	_present(0)
	garden.reset(leaf,water)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().set_meta(&"inkfall_debug_return",20)
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		KEY_R:
			reset()
		KEY_W:
			water.spring = not water.spring

func _within(s: Support, x: float) -> bool:
	match s:
		Support.FRUIT: return absf(x-leaf.fruit)<CLEARANCE
		Support.MAIN: return x >= 686 and x <= 1525
		Support.SMALL: return x >= 1014 and x <= 1610
		Support.LEFT: return x <= 449
		Support.RIGHT: return x >= 1643
	return false

func _floor(s: Support, x: float) -> float:
	match s:
		Support.FRUIT:
			var center := leaf.fruit_center()
			var dx := x-center.x
			var foot := dx-clampf(dx,-12,12)
			return center.y+leaf.stone.crown(clampf(foot,-26,26))
		Support.MAIN: return leaf.top(x)
		Support.SMALL: return leaf.top(x,true)
		Support.LEFT: return Blade.curve([0,155, 100,198, 225,259, 300,286, 395,340, 449,387],x)
		Support.RIGHT: return Blade.curve([1643,496, 1725,474, 1800,463, 1860,447],x)
	return INF

func _sole(x: float) -> float:
	return _floor(footing,x)

func _drop_through(x: float) -> bool:
	return footing==Support.MAIN and x>1014

func _draw_roots() -> void:
	for floor_id in roots:
		var link: Vector2i = roots[floor_id]
		var x := float(link.x)
		var top := _floor(link.y,x)+3.
		var end := _floor(floor_id,x)-43.
		var line := PackedVector2Array()
		for i in 33:
			var t := i/32.
			var pt := Vector2(x+sin(t*8.)*sin(t*PI)*2.,lerpf(top,end,t))
			line.append(pt)
			if i in [5,19,27]:
				var side_x := 1. if i==19 else -1.
				tendrils.draw_colored_polygon(PackedVector2Array([pt,pt+Vector2(side_x*9,3),pt+Vector2(side_x*14,15),pt+Vector2(side_x*4,10)]),Color.BLACK)
		tendrils.draw_polyline(line,Color.BLACK,4.,true)
		tendrils.draw_line(line[-1],line[-1]+Vector2(1,13),Color.BLACK,1.4,true)
		tendrils.draw_circle(line[-1],3.,Color(.73,.73,.73),true,-1,true)

func _climb(dt: float) -> bool:
	if climbing==Support.AIR and roots.has(footing) and windup<=0. and Input.is_action_pressed("interact") and not Input.is_action_just_pressed("jump"):
		var link: Vector2i = roots[footing]
		if absf(player.position.x-link.x)<35.:
			root_x = link.x
			climbing = link.y
			footing = Support.AIR
			climb_age = 0.
			player.velocity = Vector2.ZERO
	if climbing==Support.AIR:
		return false
	if not Input.is_action_pressed("interact"):
		climbing = Support.AIR
		return false
	climb_age += dt
	var dest := root_x
	if climbing==Support.MAIN and absf(leaf.fruit-root_x)<CLEARANCE:
		dest = leaf.fruit+(-CLEARANCE if root_x<=leaf.fruit else CLEARANCE)
	var height := _floor(climbing,dest)
	var reach := 1.-smoothstep(0.,65.,player.position.y-height)
	player.position.x = move_toward(player.position.x,lerpf(root_x,dest,reach),dt*270.)
	if climb_age>.14:
		player.position.y = move_toward(player.position.y,height,dt*125.)
	if is_equal_approx(player.position.y,height) and is_equal_approx(player.position.x,dest):
		footing = climbing
		climbing = Support.AIR
	return true

func _recover_fall() -> void:
	# An accidental fall does not undo a solved counterweight.
	if footing==Support.AIR and player.position.y>970:
		player.position = Vector2(785,leaf.top(785))
		player.velocity = Vector2.ZERO
		footing = Support.MAIN
		slipping = false
		windup = 0

func _move_axis() -> float:
	return Input.get_axis("move_left","move_right")

func _physics_process(dt: float) -> void:
	tendrils.queue_redraw()
	var on_root := _climb(dt)
	var axis := 0. if on_root else _move_axis()
	var x := player.position.x
	var gap := leaf.fruit-x
	var grounded := footing!=Support.AIR
	if not on_root and grounded and Input.is_action_just_pressed("jump") and windup<=0:
		if Input.is_action_pressed("climb_down") and _drop_through(x):
			slipping = true
			footing = Support.AIR
			player.velocity.y = 70
		else:
			windup = Pose.HOOD_JUMP_WINDUP
	var holding := not on_root and footing==Support.MAIN and windup<=0 and Input.is_action_pressed("interact")
	if holding and grip<=0 and absf(gap)<86:
		side = signf(gap) if absf(gap)>2 else facing
		facing = side
		grip = .001
		release = 0
	if not holding and grip>0:
		grip = 0
		release = .18
	release = maxf(0,release-dt)
	if grip>0:
		grip += dt
	var old_fruit := leaf.fruit
	var on_track := not on_root and (footing==Support.MAIN or (footing==Support.AIR and not slipping and player.position.y<=leaf.top(x)+3 and player.position.y>_floor(Support.FRUIT,leaf.fruit)+2))
	var blocked := on_track and grip<=0 and (footing==Support.MAIN or absf(gap)>=CLEARANCE-.001)
	var min_x := minf(leaf.fruit,x+CLEARANCE) if blocked and gap>0 else -INF
	var max_x := maxf(leaf.fruit,x-CLEARANCE) if blocked and gap<0 else INF
	leaf.roll(dt,grip>0,axis*smoothstep(.1,.32,grip),min_x,max_x)
	if floori(leaf.fruit/9)!=floori(old_fruit/9):
		water.wake(leaf.fruit+signf(leaf.rolling)*24,leaf.rolling,5)
	if grip>0:
		player.position.x = move_toward(x,leaf.fruit-side*GRIP,dt*235)
		player.velocity.x = (player.position.x-x)/dt
		actor.grip_distance += absf(player.position.x-x)/SCALE
	else:
		if axis!=0:
			facing = signf(axis)
		var max_speed := 172.0 if grounded else Palette.RUN_SPEED*Pose.HOOD_AIR_SPEED_SCALE*BODY_RATIO
		player.velocity.x = move_toward(player.velocity.x,max_speed*axis,dt*(690 if grounded else 1240))
		player.position.x += player.velocity.x*dt
	if blocked and (leaf.fruit-player.position.x)*signf(gap)<CLEARANCE:
		player.position.x = leaf.fruit-signf(gap)*CLEARANCE
		player.velocity.x = 0
	if footing==Support.FRUIT:
		player.position.x += leaf.fruit-old_fruit
	player.position.x = clampf(player.position.x,85,1810)
	if windup>0:
		windup = maxf(0,windup-dt)
		if windup<=0:
			player.velocity.y = LAUNCH
			if footing==Support.MAIN:
				water.disturb(x,140)
				leaf.rib.kick(x,94,52)
			if footing==Support.SMALL:
				leaf.small.kick(x,180,66)
			footing = Support.AIR
	if footing!=Support.AIR and not _within(footing,player.position.x):
		footing = Support.AIR
	water.walking = footing==Support.MAIN
	water.feet = player.position
	water.foot_speed = player.velocity.x
	var old_cap := _floor(Support.FRUIT,player.position.x) if footing==Support.AIR else INF
	var old_y := _floor(Support.MAIN,player.position.x)
	var old_small := _floor(Support.SMALL,player.position.x)
	var previous_hit := water.hood_force
	for i in 2:
		leaf.step(dt*.5,player.position.x,footing in [Support.MAIN,Support.FRUIT],footing==Support.SMALL,water.depth,water.load_force[2],water.load_force[3])
	if footing==Support.AIR and not on_root:
		if not Input.is_action_pressed("jump"):
			player.velocity.y = maxf(player.velocity.y,LAUNCH*Pose.HOOD_JUMP_CUT)
		player.velocity.y += FALL*dt
		var y := player.position.y
		player.position.y += player.velocity.y*dt
		for s: Support in landings:
			if (slipping and s in [Support.MAIN,Support.FRUIT]) or not _within(s,player.position.x):
				continue
			var h := _floor(s,player.position.x)
			var prev := old_y if s==Support.MAIN else (old_small if s==Support.SMALL else h)
			if s==Support.FRUIT:
				prev = maxf(old_cap,_floor(Support.FRUIT,x))
			if y<=prev+3 and player.position.y>=h and player.velocity.y>=0:
				slipping = false
				footing = s
				if s==Support.FRUIT:
					leaf.land(leaf.fruit,player.velocity.y,false)
				if s==Support.MAIN or s==Support.SMALL:
					leaf.land(player.position.x,player.velocity.y,s==Support.SMALL)
					if s==Support.MAIN:
						water.disturb(player.position.x,320)
				break
	if footing!=Support.AIR:
		player.velocity.y = 0
		player.position.y = _sole(player.position.x)
	_recover_fall()
	if footing==Support.MAIN and absf(player.velocity.x)>20 and floori(x/43)!=floori(player.position.x/43):
		water.disturb(x,66)
		water.wake(x,player.velocity.x,9)
	flinch = maxf(0,flinch-dt)
	water.feet = player.position
	_present(dt)
	water.hood = actor.eye_light.global_position + Vector2(-11*facing,0) if actor.eye_light.visible else player.position-Vector2(0,70)
	for i in 2:
		water.step(dt*.5)
	if previous_hit<.42 and water.hood_force>=.42 and flinch<=0:
		flinch = .36
	garden.update_water(dt)
	var lateral := float(water.out[2])-float(water.out[0])
	sound.position = Vector2(1090+345*lateral,490)
	sound.volume_db = linear_to_db(.0001+.1*minf(1,(water.strength[0]+water.contact_flow)*.63+water.strength[2]*.37+.45*absf(lateral)))

# Follow the current animation, including the raised hood tip and the recoil.
# Godot caches the texture opacity mask. Only query near an incoming packet.
func _hood_surface(x: float) -> float:
	var sprite := actor.sprite
	var pt := sprite.to_local(Vector2(x,water.hood.y-32))
	var step := sprite.to_local(Vector2(x,water.hood.y-31))-pt
	for i in 54:
		if sprite.is_pixel_opaque(pt):
			return water.hood.y-32+i
		pt += step
	return INF

# Use the opaque span nearest the torso. Ignore isolated hairline pixels.
var cloth_rows := {}
func _cloth_edge(y: float, direction: int) -> float:
	var row := roundi((y-player.position.y)*.5)
	var key := row*3+direction
	if cloth_rows.has(key):
		return cloth_rows[key]
	var sprite := actor.sprite
	var edge := INF
	var x := player.position.x+direction*34
	var pt := sprite.to_local(Vector2(x,player.position.y+row*2))
	var step := sprite.to_local(Vector2(x-direction,player.position.y+row*2))-pt
	for i in 52:
		if sprite.is_pixel_opaque(pt) and sprite.is_pixel_opaque(pt+step):
			edge = x-i*direction
			break
		pt += step
	cloth_rows[key] = edge
	return edge

func _present(dt: float) -> void:
	cloth_rows.clear()
	if climbing!=Support.AIR:
		var frame := 14+int(climb_age*28.)%71
		var offset: Array = UpFrames.DATA.tracks[frame].feet_local
		var hand := player.position-Vector2(offset[0],offset[1])*Actor.DISPLAY_SCALE*CLIMB_SIZE
		hand.x = root_x
		pose.apply({"feet":hand,"grounded":false,"velocity":Vector2.ZERO,"facing":-1.,
			"action":&"rope_climb_up","action_progress":frame/120.,"visual_scale":CLIMB_SIZE})
		actor.sync_pose(dt,pose)
		return
	var action := Pose.ACTION_NONE
	var progress := 0.0
	if grip>0:
		if grip<.2:
			action = &"grip_engage"
			progress = grip/.2
		elif absf(leaf.rolling)>2:
			action = &"push" if side*leaf.rolling>0 else &"pull"
		else:
			action = &"grip_hold"
		var dy := player.position.y-Actor.GRIP_HAND_HEIGHT*Actor.DISPLAY_SCALE*SCALE-leaf.fruit_center().y
		actor.contact_reach = maxf(1,absf(leaf.fruit-player.position.x)-sqrt(maxf(50,Blade.RADIUS**2-dy*dy)))
		actor.contact_sink = 3.5
	elif release>0 and footing!=Support.AIR:
		action = &"grip_release"
		progress = 1-release/.18
	elif flinch>0 and footing==Support.SMALL and windup<=0 and absf(player.velocity.x)<18:
		action = Pose.ACTION_HIT
		progress = sin(PI*flinch/.36)*.62
	pose.apply({"feet":player.position,"velocity":player.velocity,"grounded":footing!=Support.AIR,
		"jump_windup":1-windup/Pose.HOOD_JUMP_WINDUP if windup>0 else -1.0,
		"facing":facing,"action":action,"action_progress":progress,"visual_scale":SCALE})
	actor.sync_pose(dt,pose)
	actor.apply_surface_contact(dt,player,footing!=Support.AIR,SCALE/Pose.HOOD_VISUAL_SCALE,_sole)
