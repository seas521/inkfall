extends "res://scripts/chapters/cliff_swing_rope.gd"

const Ladder := preload("res://scripts/actors/rope_ladder_manifest.gd")
const LEAVES := preload("res://assets/art/forest_rift/vine.png")
const LADDER_SCALE := .6 * DISPLAY
var skin := Polygon2D.new()
var knot := Vector2.ZERO
var landing := Vector2.ZERO
var ladder_frame := -1.0
var snag_point := Vector2.INF
var allow_ascent := true
var mounting := false
var lowering := false
var origin := Vector2.ZERO
var from_origin := Vector2.ZERO
var blend_age := 1.0
var blend_feet := Vector2.ZERO
var body_tilt := 0.0
var approach_velocity := Vector2.ZERO
var release_pose := 0.0
var release_tilt := 0.0
var release_head := Vector2.ZERO
var falling_pose := false

func anchor() -> Vector2:
	return knot

func wants_catch() -> bool:
	return route.airborne_grab

func prepare_catch() -> void:
	route.airborne_grab = false
	route.grace = 0
	route.drop_time = 0

func ladder_track(key:String, at:float) -> Vector2:
	var t:Array = Ladder.DATA.tracks[clampi(int(at),0,240)][key]
	return (Vector2(t[0],t[1])-Vector2(384,365))*LADDER_SCALE*actor_size

# A single source-space axis runs between alternating hands. The tracked
# hand label switches wrists abruptly; it must not translate the entire body.
func climb_anchor(at:float) -> Vector2:
	if not climbing_up:
		return Vector2(3.0*actor_size,down_eye(at).y+4.0*actor_size)
	var first := 159
	var count := 25
	var stride := -180
	var local := int(at)-first
	var depth := 0.0
	for offset in range(-3,4):
		var unwrapped := local+offset
		var sample := first+posmod(unwrapped,count)
		var turns := floori(float(unwrapped)/count)
		depth += (ladder_track("eye",sample).y+turns*stride*LADDER_SCALE*actor_size)*(4-absi(offset))/16.0
	return Vector2(3.0*actor_size,depth+4.0*actor_size)

# Advance through the filmed hand track. A planted hand keeps its material
# point while the knees gather; only the reach to the next hold changes grip.
var ladder_hold := false
var cycle := 159.0

func down_eye(at:float) -> Vector2:
	var sample := floori(at)
	var eye := ladder_track("eye",sample)
	var following := ladder_track("eye",sample+1)
	if sample==67:
		following = ladder_track("eye",42)+Vector2.DOWN*180*LADDER_SCALE*actor_size
	return eye.lerp(following,at-sample)

func step_climb(dt:float, input:float) -> void:
	if not allow_ascent or absf(input)<.1: return
	var up := input<0
	var start := 159 if up else 42
	var end := 184 if up else 68
	if not ladder_hold or climbing_up!=up:
		var old_feet:Vector2 = route.feet()
		if ladder_hold:
			if up: cycle = Ladder.DATA.up_from_down[clampi(int(cycle)-42,0,25)]
			else: cycle = Ladder.DATA.down_from_up[clampi(int(cycle)-159,0,24)]
		else: cycle = start
		blend_feet = old_feet
		blend_age = 0
	ladder_hold = true
	climb_pose = true
	climbing_up = up
	var old_hand := climb_anchor(cycle)
	var next := cycle+dt*24
	var step := 0.0
	if next>=end:
		next = start+fposmod(next-start,end-start)
		step = (-1 if up else 1)*180*LADDER_SCALE*actor_size
	cycle = next
	var hand_delta := climb_anchor(cycle)-old_hand
	grip = clampf(grip+step+hand_delta.y,minimum_grip,rope_length)

func track(key:String, at:float) -> Vector2:
	if state==State.HANG and climb_pose and ladder_hold and key=="feet_local":
		var feet := ladder_track("feet",cycle)
		if not climbing_up: feet += down_eye(cycle)-ladder_track("eye",cycle)
		return feet-climb_anchor(cycle)
	return super.track(key,at)

func _nearest_grip(hands:Vector2) -> Vector2:
	var hit := super._nearest_grip(hands)
	var offset := _sample_fiber(hit.y).x-hands.x
	var direction := Input.get_axis("move_left","move_right")
	if hit.x>32 or offset*direction< -2:
		hit.x = INF
	return hit

func source_angle(at:float) -> float:
	if state==State.HANG and ladder_hold and climb_pose:
		return angle+body_tilt
	return super.source_angle(at)

func tick(dt:float) -> bool:
	if state==State.HANG:
		# Hips follow the loaded hand with a short lag around that same pivot.
		var target_tilt := clampf(-angle*.85+omega*.045,-.65,.65)
		body_tilt = lerpf(body_tilt,target_tilt,1-exp(-dt*10))
	else:
		body_tilt = 0
	if lowering:
		ladder_frame = minf(42,ladder_frame+24*dt)
		var target := hand()-climb_anchor(42)
		origin = from_origin.lerp(target,smoothstep(10,42,ladder_frame))
		route.player.position = origin+ladder_track("feet",ladder_frame)
		_step_fibers(dt)
		if ladder_frame>=42:
			lowering = false
			ladder_frame = -1
			blend_age = 1
		return true
	if mounting:
		ladder_frame = minf(234,ladder_frame+24*dt)
		origin = from_origin.lerp(landing-ladder_track("feet",234),smoothstep(194,234,ladder_frame))
		route.player.position = origin+ladder_track("feet",ladder_frame)
		_step_fibers(dt)
		if ladder_frame>=234:
			let_go()
			return false
		return true
	if state==State.FREE and route.player.is_on_floor() and route.player.position.distance_to(landing)<22 and Input.is_action_pressed("climb_down") and cooldown<=0:
		grip = minimum_grip
		ladder_hold = true
		cycle = 42
		angle = 0
		omega = 0
		state = State.HANG
		climb_pose = true
		climbing_up = false
		frame = 42
		shown_hand = hand()
		blend_feet = route.feet()
		blend_age = 0
		route.player.collision_mask = 0
		route.player.velocity = Vector2.ZERO
		route.actor.begin_rope_ladder()
		prepare_catch()
		lowering = true
		ladder_frame = 10
		from_origin = route.feet()-ladder_track("feet",10)
		origin = from_origin
		return true
	if state==State.HANG and not Input.is_action_just_pressed("jump") and Input.is_action_pressed("climb_up") and grip<=minimum_grip+.2:
		mounting = true
		ladder_frame = 194
		from_origin = route.feet()-ladder_track("feet",194)
		origin = from_origin
		return true
	if state==State.HANG and not Input.is_action_just_pressed("jump") and Input.is_action_pressed("climb_down") and grip>=rope_length-.2:
		let_go(false)
		return false
	if state==State.REACH:
		age += dt
		# Finish the player's own jump arc while reaching. The catch animation
		# is rooted at the feet until its palm actually meets a material point.
		var axis := Input.get_axis("move_left","move_right")
		route.player.velocity.x = move_toward(route.player.velocity.x,axis*route.WALK,1200*dt)
		route.player.velocity.y += 2500*dt
		route.fall_origin = minf(route.fall_origin,route.feet().y)
		route.slide_player()
		ladder_frame = minf(151,146+age*24)
		origin = route.feet()-ladder_track("feet",ladder_frame)
		var palm := origin+ladder_track("hand",ladder_frame)
		var contact := super._nearest_grip(palm)
		if contact.x<=10 and not route.player.is_on_floor():
			grip = contact.y
			var radial := _sample_fiber(grip)-anchor()
			angle = atan2(radial.x,radial.y)
			approach_velocity = route.player.velocity
			omega = clampf(approach_velocity.dot(Vector2(cos(angle),-sin(angle)))/(grip+swing_body_radius),-1.3,1.3)
			from_origin = origin
			state = State.CATCH
			snag_point=Vector2.INF
			catches += 1
			age = 0
			route.player.velocity = Vector2.ZERO
			route.player.collision_mask = 0
		elif age>.32 or route.player.is_on_floor():
			let_go_after_miss()
		_step_fibers(dt)
		return state!=State.FREE
	if state==State.CATCH and ladder_frame>=0:
		ladder_frame = minf(159,ladder_frame+24*dt)
		age += dt
		omega += (-850.0/(grip+swing_body_radius)*sin(angle)-omega*1.1)*dt
		angle += omega*dt
		var target := hand()-ladder_track("hand",ladder_frame)
		var t := clampf(age/.16,0,1)
		origin = from_origin.lerp(target,smoothstep(0,1,t))+approach_velocity.limit_length(150)*.16*t*(1-t)*(1-t)
		shown_hand = origin+ladder_track("hand",ladder_frame)
		route.player.position = origin+ladder_track("feet",ladder_frame)
		route.fall_origin = route.feet().y
		_step_fibers(dt)
		if ladder_frame>=159:
			blend_feet = route.feet()
			blend_age = 0
			ladder_frame = -1
			state = State.HANG
			ladder_hold = true
			climbing_up = true
			cycle = 159
			grip = clampf(grip+climb_anchor(cycle).y-ladder_track("hand",159).y,minimum_grip,rope_length)
			age = 0
			frame = 42
		return true
	var before := state
	var previous_feet:Vector2 = route.feet()
	var holding := ladder_hold
	var active := super.tick(dt)
	if before==State.HANG and state==State.RELEASE:
		# Keep the exact last silhouette on the tick that restores collision.
		falling_pose = false
		release_pose = route.actor.current_frame_index
		release_tilt = route.actor.rotation
		release_head = route.actor.position+ladder_track("eye",release_pose).rotated(release_tilt)-previous_feet
		if absf(route.player.velocity.x)<10: route.facing = -1
	if holding and not climb_pose:
		ladder_hold = false
		blend_age = 0
		blend_feet = previous_feet
	if before==State.FREE and state==State.REACH:
		ladder_frame = 146
		origin = route.feet()-ladder_track("feet",ladder_frame)
	if state==State.HANG and blend_age<.16:
		blend_age += dt
		var tracked:Vector2 = route.feet()
		route.player.position = blend_feet.lerp(tracked,smoothstep(0,.16,blend_age))
		shown_hand += route.feet()-tracked
	return active

func let_go_after_miss() -> void:
	# The jump still owns velocity, fall height and the eventual landing.
	state = State.FREE
	ladder_frame = -1
	cooldown = .18
	route.actor.rotation = 0
	if route.player.is_on_floor() and route.feet().y-route.fall_origin>route.LETHAL_FALL:
		route.fail()

func let_go(on_branch := true) -> void:
	mounting = false
	ladder_hold = false
	ladder_frame = -1
	state = State.FREE
	cooldown = .42
	if on_branch:
		route.actor.finish_rope_ladder()
	else:
		route.actor.climb_exit = 0
		route.actor.previous_grounded = false
		route.actor.ungrounded_time = 1
	route.actor.rotation = 0
	route.player.collision_mask = route.PLAYER_COLLISION_MASK
	route.player.velocity = Vector2.ZERO if on_branch else Vector2(cos(angle)*grip*omega,180*LADDER_SCALE*actor_size*24/26)
	route.fall_origin = route.feet().y

func present_free_fall(dt:float) -> void:
	var actor = route.actor
	var pose := Pose.new()
	pose.apply({"feet":route.feet(),"velocity":route.player.velocity,"grounded":false,"facing":route.facing,"visual_scale":Pose.HOOD_VISUAL_SCALE*actor_size})
	if not falling_pose:
		actor.air_set = "stand"
		actor.takeoff_time = 0
		actor.ungrounded_time = 1
		actor.climb_exit = 0
		falling_pose = true
	actor.rotation = 0
	actor.sync_pose(dt,pose)
	# The locomotion fall and its landing use the same sole registration.
	# Ease out the remaining head offset during flight, before ground contact.
	var natural_head:Vector2 = route.to_local(actor.eye_light.global_position)-route.feet()
	release_head = release_head.move_toward(natural_head,180*dt)
	actor.position += release_head-natural_head
	actor.ghost_time = 0
	actor.ghost.hide()

func present(dt:float) -> void:
	var tilt := 0.0
	var display_frame := ladder_frame
	var display_origin := origin
	if state==State.RELEASE:
		if falling_pose or (age>=.08 and route.player.velocity.y>=95):
			present_free_fall(dt)
			return
		# The ladder take already contains hands opening and the legs dropping.
		# Follow the ballistic body at the head while the filmed feet unfold.
		display_frame = release_pose if age==0 else minf(108,91+age*24)
		tilt = lerpf(release_tilt,0,smoothstep(0,.30,age))
		var head_to_feet := (ladder_track("eye",display_frame)-ladder_track("feet",display_frame)).rotated(tilt)
		if age>0: release_head = release_head.move_toward(head_to_feet,76*dt)
		display_origin = route.feet()+release_head-ladder_track("eye",display_frame).rotated(tilt)
	elif ladder_frame<0 and ladder_hold and state==State.HANG and climb_pose:
		display_frame = cycle
		tilt = body_tilt
		display_origin = route.feet()-ladder_track("feet",cycle).rotated(tilt)
	if display_frame<0:
		super.present(dt)
		return
	var pose := Pose.new()
	pose.apply({"feet":display_origin,"action":&"rope_ladder","action_progress":(floorf(display_frame)+.0001)/240.0,"facing":-1,"visual_scale":Pose.HOOD_VISUAL_SCALE*actor_size})
	route.actor.sync_pose(dt,pose)
	route.actor.body_offset = Vector2.ZERO
	route.actor.body.position = Vector2.ZERO
	route.actor.rotation = tilt
	route.actor.ghost.hide()

func _step_fibers(dt:float) -> void:
	if snag_point.is_finite() and state in [State.FREE,State.REACH]:
		var reach := knot.distance_to(snag_point)
		for i in fibers.size():
			var d := (rope_length+28.0)*float(i)/FIBER_COUNT
			var u := clampf(d/reach,0,1)
			fibers[i]=knot.lerp(snag_point,u)+Vector2.DOWN*(9*sin(PI*u)+maxf(0,d-reach))
		fiber_previous=fibers.duplicate()
		_rebuild_strands()
		update_skin()
		return
	if state==State.CATCH:
		# Pin the fiber to the contact, even on the first REACH → CATCH tick.
		shown_hand = hand()
	super._step_fibers(dt)
	update_skin()

func _ready() -> void:
	super._ready()
	loaded_straightening = 1.6
	skin.texture = LEAVES
	var stem := ShaderMaterial.new()
	stem.shader = preload("res://scripts/demos/forest_rift/vine_stem.gdshader")
	skin.material = stem
	var uvs := PackedVector2Array()
	var strips: Array[PackedInt32Array] = []
	for i in FIBER_COUNT+1:
		var v := float(i)*LEAVES.get_height()/FIBER_COUNT
		uvs.append(Vector2(0,v))
		uvs.append(Vector2(LEAVES.get_width(),v))
		if i<FIBER_COUNT:
			strips.append(PackedInt32Array([2*i,2*i+1,2*i+2]))
			strips.append(PackedInt32Array([2*i+1,2*i+3,2*i+2]))
	skin.uv = uvs
	skin.polygons = strips
	add_child(skin)
	update_skin()

func update_skin() -> void:
	var vertices := PackedVector2Array()
	for i in fibers.size():
		var tangent := fibers[mini(i+1,FIBER_COUNT)]-fibers[maxi(0,i-1)]
		var half_width := tangent.normalized().orthogonal()*30.0
		vertices.append(fibers[i]-half_width)
		vertices.append(fibers[i]+half_width)
	skin.polygon = vertices

func _draw() -> void:
	pass # The textured skin follows the same material points as the hand.
