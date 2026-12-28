extends SceneTree
## godot --headless --script tools/check_dew_leaf.gd
const Blade := preload("res://scripts/demos/dew_leaf/blade.gd")
const Runoff := preload("res://scripts/demos/dew_leaf/runoff.gd")
const DT := 1.0 / 120.0
var blade := Blade.new()
var water := Runoff.new(blade)
var failed := false

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _check_contacts() -> void:
	for j in [0,2,3]:
		if water.strength[j]<.05:
			continue
		var k := int(j!=0)
		var hit: Vector2 = water.impacts[j]
		var front := water.sheet_front[k]
		var back := water.sheet_back[k]
		var u := (hit.x-front[0].x)/(front[1].x-front[0].x)
		if u<0 or u>front.size()-1:
			_check(false,"Stream left the mesh on channel %d"%j)
			return
		var i := mini(int(u),front.size()-2)
		var near := front[i].lerp(front[i+1],u-i)
		var far := back[i].lerp(back[i+1],u-i)
		_check(hit.distance_to(far.lerp(near,Runoff.HIT_FRACTION))<.1,"Floating impact on channel %d"%j)

func _advance(steps: int, player_x := 0.0) -> void:
	water.walking = player_x>0
	water.feet.x = player_x
	for tick in steps:
		blade.step(DT,player_x,water.walking,false,water.depth,water.load_force[2],water.load_force[3])
		water.step(DT)
		if not failed:
			_check_contacts()

func _check_shower(channel: int) -> void:
	var x: float = water.impacts[channel].x
	water.feet = Vector2(x,blade.top(x,true))
	water.hood = water.feet-Vector2(0,70)
	_advance(140)
	_check(water.hood_force>.5 and water.strike_force[channel]>.5,"Lower stream missed hood")
	_check(water.strength[channel]<.05 and water.load_force[channel]>.1,"Deflected water must reach the small leaf without passing through the hood")
	_check(water.strength[0]>.5,"Intercepting the waterfall should not stop the source")
	water.hood = Vector2(785,340)
	_advance(160)
	_check(water.hood_force<.01 and water.strength[channel]>.1,"Stream should reconnect after stepping out")

func _check_shell() -> void:
	var test := Blade.new()
	for i in 256:
		test.fruit = lerpf(Blade.POCKETS[0],Blade.POCKETS[2],i/255.)
		test.rotation = (test.fruit-Blade.PIVOT)/Blade.RADIUS
		var center := test.fruit_center()
		var contact := -INF
		for pt in test.stone.rotated:
			contact = maxf(contact,center.y+pt.y-test.top(center.x+pt.x))
		_check(absf(contact-2)<.01,"Fruit lost contact with supporting leaf")
		_check(is_finite(test.stone.crown(0)),"Missing shell surface")

func _initialize() -> void:
	_check_shell()
	_advance(480,785)
	_check(water.out[1]>.3,"Central fruit should leave the middle spillway wet")
	_check_shower(2)
	var before := blade.bend(785)
	var opposite := blade.bend(1430)
	blade.land(785,560,false)
	_advance(6,785)
	_check(blade.bend(785)-before>4 and absf(blade.bend(1430)-opposite)<1,"Landing must flex locally")
	_advance(560,1480)
	_check(water.out[2]>.25,"Standing near the tip should divert the sheet")
	_advance(600)
	_check(water.out[1]>.25,"Unweighted blade should drain at the central rim")
	for side in [0,2]:
		blade.fruit = Blade.POCKETS[side]
		_advance(780)
		_check(water.out[side]>.25,"Fruit alone must sustain its outlet")
		_check(water.fruit_wetness>.35,"Spilling water should wet the pocket")
		if side==0:
			for i in range(15,31):
				_check(water.current[i]<-.2 and water.sheet_front[0][i].y-water.sheet_back[0][i].y>4,"Broken left runnel at %d"%i)
		else:
			_check(water.strength[3]>.1 and blade.small_bend(water.lower_right)>blade.small_bend(water.lower_center),"Right-hand stream should flex the receiving leaf at impact")
			_check_shower(3)
		_advance(720,1500 if side==0 else 700)
		_check(water.out[2-side]<.05 and water.out[side]>.1,"Opposing load should not reverse the flow")
	blade.fruit = Runoff.SOURCE.x
	_advance(160)
	_check(water.contact_flow>.6 and not water.splinters.is_empty(),"Fruit should split the falling jet")
	blade.fruit = Blade.PIVOT
	water.hood = Vector2(1166,383)
	_advance(120)
	_check(water.contact_flow>.6 and water.contact_point.y<383,"Hood should interrupt the jet above the pool")
	water.spring = false
	_advance(8)
	_check(not water.streams[0].is_empty(),"Turning off the spring must leave the airborne tail")
	_advance(180)
	_check(water.streams[0].is_empty() and water.splinters.is_empty(),"Jet should clear the air")
	_advance(780)
	_check(water.strength[0]<.001 and water.out.max()<.01,"Dry spillways must stop emitting")
	for depth in water.depth:
		_check(is_finite(depth) and depth>=0,"Invalid water depth")
	_check(water.splinters.is_empty() and water.front_spray.is_empty(),"Runoff did not clear")
	call_deferred("_check_rollback")

func _check_rollback() -> void:
	var game := preload("res://scenes/demos/dew_leaf.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for direction in [1,-1]:
		game.reset()
		# Let the fruit roll back from either side of the central pocket.
		game.leaf.fruit = Blade.PIVOT+direction*75
		game.player.position.x = game.leaf.fruit-direction*game.GRIP
		var start_x: float = game.player.position.x
		for tick in 80:
			game._physics_process(DT*2)
			if (game.leaf.fruit-game.player.position.x)*direction < game.CLEARANCE-.01:
				_check(false,"Rolling fruit crossed player")
				break
		_check(is_equal_approx(start_x,game.player.position.x) and is_zero_approx(game.leaf.rolling),"Rollback must stop at player")
		game.player.position.x -= direction*95
		for tick in 95:
			game._physics_process(DT*2)
		_check(absf(game.leaf.fruit-Blade.PIVOT)<1,"Blocked fruit should roll again after player retreats")
		# The player can approach again, grip, and reverse without crossing.
		game.player.position.x = game.leaf.fruit-direction*game.GRIP
		var push := "move_right" if direction>0 else "move_left"
		var pull := "move_left" if direction>0 else "move_right"
		Input.action_press("interact")
		Input.action_press(push)
		for tick in 80:
			game._physics_process(DT*2)
		var furthest: float = game.leaf.fruit
		Input.action_release(push)
		Input.action_press(pull)
		for tick in 90:
			game._physics_process(DT*2)
		Input.action_release(pull)
		Input.action_release("interact")
		_check((furthest-Blade.PIVOT)*direction>40 and (furthest-game.leaf.fruit)*direction>60,"Cannot reverse push/pull")
		_check((game.leaf.fruit-game.player.position.x)*direction>=game.CLEARANCE-.01,"Grip crossed shell")
	game.queue_free()
	await process_frame
	if not failed:
		print("Dew leaf load, runoff, upper and lower contact, shutoff and rollback checks passed")
	quit(1 if failed else 0)
