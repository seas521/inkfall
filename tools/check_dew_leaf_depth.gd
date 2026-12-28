extends SceneTree
## godot --headless --script tools/check_dew_leaf_depth.gd
const Cup := preload("res://scripts/demos/dew_leaf_depth/cup_blade.gd")
const Water := preload("res://scripts/demos/dew_leaf_depth/depth_water.gd")
const DT := 1.0 / 120.0
var blade := Cup.new()
var water := Water.new(blade)
var failed := false
var initial := 0.0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _balance() -> float:
	var sum := water.poured-water.received
	for h in water.upper.h:
		sum += h
	for h in water.lip_film:
		sum += h
	return sum

func _advance(steps: int, x := 0.0, below := false) -> void:
	water.walking = x>0 and not below
	for tick in steps:
		blade.step(DT,x,water.walking,below,water.depth,water.load_force[2],water.load_force[3])
		if x>0:
			water.feet = Vector2(x,blade.top(x,below))
			water.hood = water.feet-Vector2(0,70)
		else:
			water.feet = Vector2.ZERO
			water.hood = Vector2.ZERO
		water.step(DT)
	_check(absf(_balance()-initial)<.2,"Upper leaf lost or created water")
	for basin in [water.upper,water.small]:
		for h in basin.h:
			_check(is_finite(h) and h>=0,"Invalid depth")

func _shower(channel: int) -> void:
	var x: float = water.impacts[channel].x
	_advance(180,x,true)
	_check(water.hood_force>.5 and water.strength[channel]<.05,"Hood must stop the jet")
	_check(water.load_force[channel]>.05,"Runoff must return to the leaf")
	_advance(210)
	_check(water.hood_force<.01 and water.strength[channel]>.25,"Jet did not reconnect")

func _still_water() -> void:
	# Closed sloping bed without a feed, outlets, fruit or player.
	var pool := Water.Basin.new(false)
	var fixed := Cup.new()
	var volume := 0.
	var crest := 0.
	var left := pool.MID*pool.NX+pool.column(950.)
	var right := pool.MID*pool.NX+pool.column(1034.)
	for tick in 480:
		pool.geometry(fixed,Vector3.ZERO,0.,Vector2.ZERO,0.,false)
		if tick==0:
			for amount in pool.h:
				volume += amount
			_check(pool.h[left]>0. and pool.h[right]>0. and absf(pool.h[left]-pool.h[right])>2.,"Test needs a sloped bed")
		if tick==10:
			_check(absf(pool.qx[left])<.001,"Still water began flowing uphill")
			pool.kick(990.,120.)
		pool.step(DT)
		crest = maxf(crest,absf(pool.level[left]-442.))
	_check(crest>.01,"Impulse did not propagate")
	_check(absf(pool.projected(left)-pool.projected(right))<.05,"Resting surface follows bed slope")
	for amount in pool.h:
		volume -= amount
	_check(absf(volume)<.1,"Water volume changed in closed cup")

func _initialize() -> void:
	_still_water()
	water.step(DT)
	initial = _balance()
	_advance(480,785)
	_check(water.out[1]>.3,"Centre outlet dry")
	var basin := water.upper
	var middle := basin.column(blade.fruit)+basin.MID*basin.NX
	_check(basin.displacement[middle]>20 and basin.h[middle]<1,"Fruit did not displace water")
	_check(basin.h[middle-3*basin.NX]>1 and basin.h[middle+3*basin.NX]>1,"Wet shoulders missing")
	var spike := 0.0
	for frame in 120:
		var previous: float = water.out[1]
		_advance(2,785)
		spike = maxf(spike,absf(previous-water.out[1]))
	_check(spike<.25,"Outlet pulses at rest")
	_shower(2)
	_advance(480,1430)
	_check(water.out[2]>.35 and water.out[1]<.05,"Player should tip the right lip")
	_advance(480)
	_check(water.out[1]>.35,"Centre did not recover")
	blade.fruit = Cup.POCKETS[2]
	_advance(660)
	_check(water.out[2]>.35 and water.fruit_wetness>.25,"Right pocket did not irrigate")
	_shower(3)
	blade.fruit = Cup.POCKETS[0]
	_advance(720)
	_check(water.out[0]>.35 and water.out[2]<.05,"Left spillway did not open")
	water.spring = false
	_advance(600)
	_check(water.strength[0]<.01 and water.out[0]<.1,"Water did not drain")
	print("Dew leaf depth: ", "FAIL" if failed else "PASS", " max outlet step ",spike," balance ",_balance()-initial)
	quit(int(failed))
