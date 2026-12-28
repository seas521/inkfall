extends "../dew_leaf_depth/clearing.gd"

const Balance := preload("balance.gd")
const Grove := preload("understory.gd")
var pair := Balance.new()
var forest := Grove.new()
var skipped := Support.AIR
var checkpoint := false
var pressing := false
var hands := 0.
var advancing := false
var camera: Camera2D
var focus_y := 423.
var depth_pass: DepthGarden
var creek := AudioStreamPlayer2D.new()
var creak := AudioStreamPlayer2D.new()

func _ready() -> void:
	roots.merge({
		Support.BANK: Vector2i(160,Support.STEP),
		Support.STEP: Vector2i(231,Support.MOSS),
		Support.MOSS: Vector2i(352,Support.CURL),
		Support.CURL: Vector2i(562,Support.FROND),
		Support.FROND: Vector2i(1062,Support.SMALL),
	})
	landings.append_array([Support.FROND,Support.CURL,Support.MOSS,Support.STEP,Support.BANK,Support.PASSAGE])
	super()
	camera = get_viewport().get_camera_2d()
	for child in garden.get_children():
		if child is DepthGarden:
			depth_pass = child
			break
	add_child(forest)
	var rain := preload("res://assets/audio/level01/ambience_rain.mp3").duplicate() as AudioStreamMP3
	rain.loop = true
	creek.stream = rain
	creek.pitch_scale = 1.28
	creek.volume_db = -60
	add_child(creek)
	creak.stream = preload("res://assets/audio/level01/tree_creak_02.mp3")
	creak.volume_db = -17
	add_child(creak)
	if DisplayServer.get_name()!="headless":
		creek.play()

func _exit_tree() -> void:
	for audio in [creek,creak]:
		audio.stop()
		audio.stream = null
	super()

func reset() -> void:
	pair = Balance.new()
	forest.state = pair
	pressing = false
	hands = 0.
	checkpoint = false
	skipped = Support.AIR
	focus_y = 423.
	garden.foreground_fade = 1.
	if camera:
		camera.position.y = focus_y
		creak.stop()
	super()
	water.spill_floor = _spill_floor

func _spill_floor(x: float) -> float:
	var profile: Array = Balance.SHELVES[0]
	return Blade.curve(profile,x) if x>=profile[0] and x<=profile[-2] else 975.

func _within(s: Support, x: float) -> bool:
	if s==skipped:
		return false
	if s<Support.FROND:
		return super(s,x)
	if s==Support.PASSAGE and not pair.open:
		return false
	var profile: Array = Balance.SHELVES[s-Support.FROND]
	return x>=profile[0] and x<=profile[-2]

func _floor(s: Support, x: float) -> float:
	if s>=Support.FROND:
		return Blade.curve(Balance.SHELVES[s-Support.FROND],x)
	return super(s,x)

func _drop_through(_x: float) -> bool:
	if footing in [Support.MAIN,Support.SMALL] or (footing>=Support.FROND and footing<=Support.STEP) or (footing==Support.BANK and pair.open):
		skipped = footing
		return true
	return false

func _move_axis() -> float:
	return 0. if pressing else super()

func _recover_fall() -> void:
	if footing!=Support.AIR:
		skipped = Support.AIR
	if footing==Support.BANK:
		checkpoint = true
	# Recover on the last safe bank. The fruit and repair survive a fall.
	if footing==Support.AIR and (player.position.y>2010 or (player.position.y>pair.pool_y+42 and not pair.open)):
		footing = Support.BANK if checkpoint else Support.MAIN
		var x := 250. if checkpoint else 785.
		player.position = Vector2(x,_floor(footing,x))
		player.velocity = Vector2.ZERO
		slipping = false
		skipped = Support.AIR
		windup = 0.
	if footing==Support.PASSAGE and player.position.x>1490:
		pair.completed = true

func _present(dt: float) -> void:
	if not pressing:
		super(dt)
		return
	cloth_rows.clear()
	var action := &"grip_engage" if hands<.2 else (&"push" if advancing else &"grip_hold")
	actor.contact_reach = 26.
	actor.contact_sink = 2.
	pose.apply({"feet":player.position,"velocity":player.velocity,"grounded":true,
		"facing":1.0,"action":action,"action_progress":minf(hands/.2,1.),"visual_scale":SCALE})
	actor.sync_pose(dt,pose)
	actor.apply_surface_contact(dt,player,true,SCALE/Pose.HOOD_VISUAL_SCALE,_sole)

func _seat_bark(dt: float) -> void:
	var was := pressing
	pressing = (was or not pair.sealed) and footing==Support.BANK and player.position.x>274. and Input.is_action_pressed("interact") and not Input.is_action_just_pressed("jump") and windup<=0.
	if was and not pressing:
		release = .18
	hands = hands+dt if pressing else 0.
	var before := pair.patch
	var target := 314.+pair.patch*58.
	var touching := pressing and absf(player.position.x-target)<3.
	pair.plug(dt,touching and hands>.2 and Input.is_action_pressed("move_right"))
	advancing = pair.patch>before
	if not pressing:
		return
	facing = 1.
	var old := player.position.x
	player.position.x = move_toward(old,314.+pair.patch*58.,dt*190.)
	player.velocity.x = 0.
	actor.grip_distance += absf(player.position.x-old)/SCALE
	if pair.patch>=1. and before<1.:
		_rub(1.32)

func _rub(pitch: float) -> void:
	if DisplayServer.get_name()=="headless": return
	creak.position = pair.split()
	creak.pitch_scale = pitch
	creak.play()

func _physics_process(dt: float) -> void:
	_seat_bark(dt)
	super(dt)
	var old := pair.lean
	pair.step(dt,water.out[0],water.out[2])
	if absf(old)<.45 and absf(pair.lean)>=.45:
		_rub(.8)
	creek.position = Vector2(lerpf(510,1520,pair.feed.y/(.01+pair.feed.x+pair.feed.y)),1650)
	creek.volume_db = linear_to_db(.001+.079*minf(1.,pair.feed.length())+.06*pair.leak)
	# Follow the descent, never the apex of each jump up the moss shaft.
	var p := player.position
	if climbing!=Support.AIR or footing!=Support.AIR or player.velocity.y>0:
		focus_y = 423.+1155.*smoothstep(733.,1580.,p.y)
	camera.position.y = lerpf(camera.position.y,focus_y,1.-exp(-dt*5.))
	garden.foreground_fade = 1.-smoothstep(423.,530.,camera.position.y)
	var deep := camera.position.y>1480
	if depth_pass.visible==deep:
		depth_pass.visible = not deep
		depth_pass.target.render_target_update_mode = SubViewport.UPDATE_DISABLED if deep else SubViewport.UPDATE_ALWAYS
	forest.inlet = water.impacts[1]
	forest.impact = 1.-smoothstep(.015,.15,water.clock-water.last_hit[1])
	forest.update_view(camera.position.y,p)
