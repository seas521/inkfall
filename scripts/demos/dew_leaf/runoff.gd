extends RefCounted
const Blade := preload("blade.gd")
const SOURCE := Vector2(1169,100)
const DX := 12
const N := 49
const START := 782
const LOWER_START := 1040
const LOWER_DX := 10
const HIT_FRACTION := .42 # from the rear bank to the near rim in the oblique view
const FEED := 112.0 # sheet depth per second, one cell wide
const WEIRS := [7, 31, 46]
const GRAVITY := 1350.0

class Packet:
	var pos: Vector2
	var vel: Vector2
	var age := 0.0
	var amount: float
	var width: float
	var start_time: float
	var channel := 0
	var flank := 0
	var attached := false
	var hanging := 0.0
	var previous: Vector2
	var radius := 0.0
	var detached := false

	func _init(p: Vector2, v: Vector2, volume: float, flux: float, t: float) -> void:
		pos = p
		previous = p
		vel = v
		amount = volume
		width = sqrt(flux)
		start_time = t

var depth := PackedFloat64Array()
var bed := PackedFloat64Array()
var flow := PackedFloat64Array()
# Signed transport across the leaf, smoothed over individual packets.
var current := PackedFloat32Array()
var streams := [[],[],[],[]]
var out := [0.0,0.0,0.0]
var impacts := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var strength := [0.0,0.0,0.0,0.0]
var drops: Array[Packet] = []
var rng := RandomNumberGenerator.new()
var spring := true
var clock := 0.0
var feet := Vector2(785,424)
var hood_surface: Callable
var cloth_edge: Callable
var hood := Vector2(785,340)
var foot_speed := 0.0
var walking := true
var fruit_pos := Vector2.ZERO
var fruit_wetness := 0.0
var contact_point := Vector2.ZERO
var strikes := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
var strike_force := PackedFloat32Array([0.,0.,0.,0.])
var hood_force := 0.0
var load_force := PackedFloat32Array([0.,0.,0.,0.])
# One pair of landing patches per leaf, tracking the two sides of a split jet.
var scatter := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
var returned := PackedFloat32Array([0.,0.,0.,0.])
var contact_flow := 0.0
var splinters: Array[Packet] = []
var front_spray: Array[Packet] = []
var lower_center := 1160.0
var lower_right := 1390.0
var lower_right_pool := 0.0
var sheet_back: Array[PackedVector2Array] = [PackedVector2Array(),PackedVector2Array()]
var sheet_front: Array[PackedVector2Array] = [PackedVector2Array(),PackedVector2Array()]
var flow_phase := Vector2.ZERO
var last_hit := PackedFloat64Array([-1.,-1.,-1.,-1.])
var lower_pool := 1.0
var leaf: Blade

var spill_floor: Callable

func _spill_y(x: float) -> float:
	return spill_floor.call(x) if spill_floor.is_valid() else 975.

func _init(blade: Blade) -> void:
	leaf = blade
	rng.seed = 54321
	depth.resize(N)
	flow.resize(N)
	current.resize(N)
	bed.resize(N)
	for i in N:
		depth[i] = maxf(0,bed_at(i)-442)

	for k in 2:
		sheet_back[k].resize(N)
		sheet_front[k].resize(N)
	_project()

func lower_wetness(x: float) -> float:
	# Do not teleport the old puddle to the new impact during a reversal.
	return lower_pool*maxf(0,1-pow((x-lower_center)/125,2)) + lower_right_pool*maxf(0,1-pow((x-lower_right)/115,2))

func _project() -> void:
	# Both collision and drawing sample the same piecewise-linear water mesh.
	# The channel runs behind the raised foreground ridge on the right.
	var right_level := leaf.top(START+DX*WEIRS[2])-15
	var diversion := smoothstep(.025,.13,leaf.angle)
	for k in 2:
		var lower := k==1
		for i in N:
			var x := float(LOWER_START+i*LOWER_DX if lower else START+i*DX)
			var y := leaf.top(x,lower)
			var rear := minf(y,leaf.back(x,lower)+2)
			var wet := lower_wetness(x) if lower else depth[i]/32
			var level := y-19*wet if lower else bed[i]-depth[i]+4
			var film := (8+10*minf(1,wet))*smoothstep(.0,.22,wet)
			if not lower:
				# Keep the shallow feeder runnel connected to the downhill pool.
				var feed := exp(-pow((x-impacts[0].x)/38,2))*minf(1,strength[0])
				# A fast, shallow sheet can be wide even with little depth.
				film = maxf(film,maxf(feed*16,(13+2*sin(x*.13-flow_phase.x*.45))*sqrt(absf(current[i]))))
				level = lerpf(y,level,smoothstep(0,.27,wet))
				var run := diversion*smoothstep(1040,1160,x)*smoothstep(0,10,film)
				level = minf(level,lerpf(y,right_level-(1334-x)*.055,run))
			var span := maxf(film,y-level)
			span *= smoothstep(0,2,minf(i,N-1-i))*(1+.033*sin(x*.19+clock*5.7))
			sheet_back[k][i] = Vector2(x,maxf(rear,y-span))
			sheet_front[k][i] = Vector2(x,y)

func contact_y(x: float, lower: bool) -> float:
	var k := int(lower)
	var u := (x-LOWER_START)/LOWER_DX if lower else (x-START)/DX
	if u<0 or u>N-1:
		return leaf.top(x,lower)
	var i := mini(int(u),N-2)
	var far := lerpf(sheet_back[k][i].y,sheet_back[k][i+1].y,u-i)
	var near := lerpf(sheet_front[k][i].y,sheet_front[k][i+1].y,u-i)
	return lerpf(far,near,HIT_FRACTION)

func bed_at(i: int) -> float:
	var x := float(START+i*DX)
	# The near-side channel is displaced by the submerged fruit and shoes.
	var fruit_dam := 12*exp(-pow((x-leaf.fruit)/27,2))
	var boot := 4*exp(-pow((x-feet.x)/12,2)) if walking else 0.0
	return 481 - fruit_dam - boot - .00055*(x-Blade.PIVOT)*(x-Blade.PIVOT) + leaf.bend(x)

func lip(j: int) -> Vector2:
	var x := float(START+WEIRS[j]*DX)
	return Vector2(x,leaf.top(x)+[10,14,10][j])

func disturb(x: float, impulse: float) -> void:
	var i := clampi(roundi((x-START)/DX),1,N-2)
	if depth[i] > 1:
		flow[i-1] -= impulse
		flow[i] += impulse
		spray(Vector2(x,contact_y(x,false)),.56,12)

func _sheet(dt: float) -> void:
	# Staggered fluxes. Transfer only available water and stop dry cells
	# exchanging momentum up a dry slope.
	for i in N:
		bed[i] = bed_at(i)
	for i in N-1:
		var head := (bed[i+1]-depth[i+1]) - (bed[i]-depth[i])
		flow[i] += dt*(head*1860 - flow[i]*9)
	for i in N-1:
		var volume := clampf(flow[i]*dt,-depth[i+1],depth[i])
		depth[i] -= volume
		depth[i+1] += volume
		flow[i] = volume/dt
	for i in N:
		var flux := clampf((flow[maxi(0,i-1)]+flow[i])/(2*FEED),-1,1)
		var speed := 18.0 if absf(flux)>absf(current[i]) else 5.5
		current[i] = lerpf(current[i],flux,1-exp(-speed*dt))
	for j in 3:
		var k: int = WEIRS[j]
		# The front fold lifts as the loaded wing uncurls. Use actual
		# head at each rim, so even a fast reversal has a wet trailing edge.
		var wing := (leaf.fruit-Blade.PIVOT)/(270.0 if leaf.fruit>Blade.PIVOT else 210.0)
		var opened := smoothstep(.06,.142,maxf(absf(leaf.angle),absf(wing)*.15))
		var crest := 449.0 - opened*31.0
		if j!=1:
			crest = lerpf(405,429,opened)+clampf((j-1)*wing,-1,1)*12
		crest += leaf.bend(START+DX*k)
		var head := maxf(0,crest-(bed[k]-depth[k]))
		out[j] = minf(depth[k]/(dt*FEED),minf(2.6,pow(head/7,1.5)))
		depth[k] -= out[j]*dt*FEED

func head_at(x: float) -> float:
	var i := clampf((x-START)/DX,0,N-1)
	return lerpf(bed[int(i)],bed[mini(N-1,int(i)+1)],i-int(i))-wet_depth(x)

func wet_depth(x: float) -> float:
	var i := clampf((x-START)/DX,0,N-1)
	return lerpf(depth[int(i)],depth[mini(N-1,int(i)+1)],i-int(i))

func wake(x: float, speed: float, count: int) -> void:
	var wet := minf(wet_depth(x)/24,1)
	if wet<.13:
		return
	for i in count:
		var pos := Vector2(x+rng.randfn(0,5),leaf.top(x)-16*wet)
		var vel := Vector2(rng.randfn(speed*.51,58),rng.randf_range(-237,-79)*sqrt(wet))
		front_spray.append(Packet.new(pos,vel,0,rng.randf_range(.51,2.51),clock))

func _split(p: Packet, point: Vector2, radius: float, vx: float, channel: int, on_hood: bool, surface_y := INF) -> void:
	var dx := p.pos.x-point.x
	var bias := clampf(dx/radius,-.93,.93)
	contact_point = Vector2(p.pos.x,surface_y if on_hood else point.y+leaf.stone.crown(dx))
	strikes[channel] = contact_point
	var impulse := clampf(p.width*p.vel.y/550,0,1.5)
	strike_force[channel] = minf(1,strike_force[channel]+.39*impulse)
	contact_flow = maxf(contact_flow,strike_force[channel])
	if on_hood:
		hood_force = maxf(hood_force,strike_force[channel])
	# Keep the intercepted volume on the same side of the main leaf.
	for side in [-1,1]:
		var portion: float = .5*(1+side*bias)
		var speed := rng.randf_range(85,162)*(1+.12*impulse)
		var v := Vector2(float(side)*speed+vx*.43,rng.randf_range(-62,16))
		if on_hood:
			# Inelastic impact strips off most normal velocity. Surface water
			# keeps the tangential component and follows the moving cloth.
			v = Vector2(float(side)*rng.randf_range(30,79)+vx*.66,p.vel.y*.14)
		var d := Packet.new(contact_point,v,p.amount*portion,p.width*p.width*portion,clock)
		d.channel = channel
		d.flank = side if on_hood else 0
		d.attached = on_hood
		splinters.append(d)
	var count := int(rng.randf()<impulse*.33) if on_hood else ceili(2*impulse)
	for i in count:
		var v := Vector2(rng.randfn(0,122)+vx*.35,rng.randf_range(-201,14))
		if on_hood:
			v *= Vector2(.47,.44)
		var mist := Packet.new(contact_point,v,0,rng.randf_range(.12,1.33),clock)
		mist.channel = channel
		front_spray.append(mist)

func _deposit(p: Packet, channel: int, redirected := false) -> void:
	if channel==0:
		var k := clampi(roundi((p.pos.x-START)/DX),0,N-1)
		depth[k] += p.amount*FEED
		if redirected:
			flow[k] += p.vel.x*.06
	elif channel==2:
		lower_pool += p.amount*1.45
		lower_center = lerpf(lower_center,p.pos.x,clampf(p.amount*6,0,1))
	elif channel==3:
		lower_right_pool += p.amount*1.45
		lower_right = lerpf(lower_right,p.pos.x,clampf(p.amount*6,0,1))

func _run_down(p: Packet, dt: float) -> void:
	var edge := INF
	if cloth_edge.is_valid():
		edge = cloth_edge.call(p.pos.y,p.flank)
	elif p.pos.y>=hood.y-20 and p.pos.y<=hood.y+62:
		edge = hood.x+p.flank*(sqrt(maxf(0,400-(p.pos.y-hood.y)**2)) if p.pos.y<hood.y else 10.)
	# A drop can leave an overhang, then encounter a sleeve farther down.
	if not is_finite(edge) or p.pos.y>feet.y+1:
		p.attached = false
		return
	var gap := (p.pos.x-edge)*p.flank
	if gap<0 and gap> -25:
		p.attached = true
	elif gap>4+2*p.width or gap<=-25:
		p.attached = false
	if not p.attached:
		return
	var offset := clampf(edge-p.pos.x,-12,12)
	# Project out of the silhouette. Capillary pull toward receding fabric
	# is limited so beads retain momentum after detaching.
	if gap<0:
		p.pos.x += offset
	else:
		p.pos.x += offset*(1-exp(-24*dt))
	p.vel.x = lerpf(p.vel.x,foot_speed,1-exp(-19*dt))
	p.vel.y *= exp(-5.2*dt)

# Surface tension holds a bead briefly at an overhang. Merge nearby
# parcels on the same edge until weight overcomes retention.
func _release_edge(p: Packet, index: int) -> bool:
	for i in range(index+1,splinters.size()):
		var bead := splinters[i]
		if bead.hanging<=0 or bead.channel!=p.channel or bead.flank!=p.flank:
			continue
		if bead.pos.distance_squared_to(p.previous)<36:
			bead.amount += p.amount
			bead.width = minf(2.2,sqrt(bead.width**2+p.width**2))
			if bead.amount>.029:
				bead.hanging = 0
			return true
	p.pos = p.previous
	p.hanging = rng.randf_range(.047,.102)
	p.vel = Vector2(p.vel.x*.26+rng.randfn(0,9),rng.randf_range(22,63))
	return false

func _deflected(dt: float) -> void:
	returned.fill(0.)
	for j in scatter.size():
		scatter[j].y *= exp(-14*dt)
	for i in range(splinters.size()-1,-1,-1):
		var p := splinters[i]
		if p.hanging>0:
			p.hanging = maxf(0,p.hanging-dt)
			p.pos.x += foot_speed*dt
			p.previous = p.pos
			if absf(foot_speed)>80:
				p.hanging = 0
			continue
		p.previous = p.pos
		p.vel.y += dt*GRAVITY
		p.age += dt
		p.pos += p.vel*dt
		if p.flank!=0 and p.attached:
			_run_down(p,dt)
			if not p.attached and p.pos.y<feet.y-25 and absf(foot_speed)<80:
				if _release_edge(p,i):
					splinters.remove_at(i)
				continue
		var missed := p.channel!=0 and (p.pos.x<1014 or p.pos.x>1610)
		var surface := _spill_y(p.pos.x) if missed else contact_y(p.pos.x,p.channel!=0)
		if p.pos.y >= surface:
			if not missed:
				p.pos.y = surface
				_deposit(p,p.channel,true)
				returned[p.channel] += p.amount/dt
				var patch := (0 if p.channel==0 else 2)+int(p.flank>0 if p.flank else p.vel.x>0)
				var mix_x := 1.0 if scatter[patch].y<.02 else .12
				scatter[patch].x = lerpf(scatter[patch].x,p.pos.x,mix_x)
				scatter[patch].y = minf(.65,scatter[patch].y+p.amount*10)
				if p.flank==0 or rng.randf()<.26:
					spray(p.pos,.24 if p.flank else .35,1,p.channel)
			splinters.remove_at(i)
	for i in range(front_spray.size()-1,-1,-1):
		var d := front_spray[i]
		d.vel.y += dt*GRAVITY
		d.pos += d.vel*dt
		d.age += dt
		if d.age>.48 or d.pos.y>=contact_y(d.pos.x,d.channel!=0):
			front_spray.remove_at(i)

func spray(p: Vector2, scale: float, count: int, channel := 0) -> void:
	for i in count:
		var a := rng.randf_range(-1.25,1.25)
		var speed := lerpf(65,395,rng.randf()**1.7)*scale
		var v := Vector2(sin(a),-cos(a))*speed
		var d := Packet.new(p+Vector2(rng.randfn(0,4)*scale,0),v,0,rng.randf_range(.16,1.95),clock)
		d.channel = channel
		drops.append(d)

# Slender-jet approximation. Each sample holds a fixed volume. Stretching
# reduces its cross-section. Adjacent parcels exchange momentum until the
# neck breaks, after which each bead falls freely and keeps its own mass.
func _jet(trail: Array, dt: float, nozzle: float) -> void:
	for i in trail.size():
		var p: Packet = trail[i]
		if p.detached:
			continue
		var length := maxf(.1,p.vel.y*dt)
		if i>0:
			var q: Packet = trail[i-1]
			if not q.detached and p.start_time-q.start_time<1.5*dt:
				length = maxf(.1,q.pos.distance_to(p.pos))
				var exchange := (q.vel-p.vel)*minf(.12,dt*6)
				var share := p.amount/(q.amount+p.amount)
				p.vel += exchange*(1-share)
				q.vel -= exchange*share
		var volume := nozzle*nozzle*p.amount*124
		p.radius = lerpf(p.radius,sqrt(volume/length),1-exp(-55*dt))
		if p.age>.055 and length>4.4*p.radius:
			p.detached = true
			p.radius = pow(.75*volume,1./3.)

func _fall(dt: float, channel: int, origin: Vector2, velocity: Vector2, rate: float) -> void:
	var trail: Array = streams[channel]
	var nozzle := 8.5 if channel==0 else 15.0
	if rate > .0001:
		var parcel := Packet.new(origin,velocity,rate*dt,rate,clock)
		parcel.radius = nozzle*parcel.width
		trail.append(parcel)
	_jet(trail,dt,nozzle)
	var landed := 0.0
	for i in range(trail.size()-1,-1,-1):
		var p: Packet = trail[i]
		p.vel.y += dt*GRAVITY
		p.pos += p.vel*dt
		p.age += dt
		var lower := channel!=0
		# Fast stretches shed fine drops that separate under their own momentum.
		if p.age>.13 and p.width>.18 and rng.randf()<dt*2.4*minf(p.width,1.5):
			var polarity := 1 if rng.randf()>.5 else -1
			var v := Vector2(p.vel.x+polarity*rng.randf_range(12,67),p.vel.y*rng.randf_range(.64,.97))
			var d := Packet.new(p.pos+Vector2(polarity*4*p.width,0),v,0,rng.randf_range(.18,1.65),clock)
			d.channel = channel
			front_spray.append(d)
		var over_leaf := not lower or (p.pos.x>1014 and p.pos.x<1610)
		var floor_y := contact_y(p.pos.x,lower) if over_leaf else _spill_y(p.pos.x)
		# Only the waterfall below the lip can strike the player on the small leaf.
		if p.pos.y<floor_y:
			var delta := p.pos-hood
			if (not lower or hood.y>origin.y) and absf(delta.x)<29 and delta.y>=-32 and delta.y<24:
				var top := INF
				if hood_surface.is_valid():
					top = hood_surface.call(p.pos.x)
				elif absf(delta.x)<20:
					top = hood.y-sqrt(400-delta.x*delta.x)
				if p.pos.y>=top:
					_split(p,hood,20,foot_speed,channel,true,top)
					trail.remove_at(i)
					continue
			if not lower and absf(p.pos.x-fruit_pos.x)<37 and p.pos.y>=fruit_pos.y-36 and p.pos.y>=fruit_pos.y+leaf.stone.crown(p.pos.x-fruit_pos.x):
				_split(p,fruit_pos,Blade.RADIUS,leaf.rolling,0,false)
				trail.remove_at(i)
				continue
		if p.pos.y < floor_y:
			continue
		trail.remove_at(i)
		if not over_leaf or floor_y > 920:
			if not over_leaf and spill_floor.is_valid():
				impacts[channel] = Vector2(p.pos.x,floor_y)
				last_hit[channel] = clock
			continue
		_deposit(p,channel)
		landed += p.amount/dt
		impacts[channel] = Vector2(p.pos.x,floor_y)
	if landed > .001:
		last_hit[channel] = clock
		var energy := clampf(sqrt(landed),.15,1.2)
		spray(impacts[channel],energy*(1 if channel==0 else .76),ceili(minf(landed,2)*dt*470),channel)
	load_force[channel] = lerpf(load_force[channel],minf(2,landed+returned[channel]),1-exp(-16*dt))
	strength[channel] = lerpf(strength[channel],minf(2,landed),1-exp(-16*dt))

func step(dt: float) -> void:
	clock += dt
	fruit_pos = leaf.fruit_center()
	contact_flow *= exp(-17*dt)
	hood_force *= exp(-13*dt)
	for j in 4:
		strike_force[j] *= exp(-17*dt)
	_sheet(dt)
	# The near side of the fruit stays wetted by the upstream pool even
	# when the spillway drains the cell under the stone on the same tick.
	var supply := maxf(wet_depth(leaf.fruit-32),wet_depth(leaf.fruit+32))
	var target := smoothstep(0,15,supply)
	fruit_wetness = lerpf(fruit_wetness,target,1-exp(-dt*(14 if target>fruit_wetness else 4)))
	_project()
	_deflected(dt)
	_fall(dt,0,SOURCE,Vector2(-5+2*sin(clock*6),121),float(spring))
	for j in 3:
		_fall(dt,j+1,lip(j),Vector2(leaf.angle*90+(j-1)*54+7,96+clampf(leaf.rib.v[7+j*10]*.32,-42,74)),out[j])
	lower_pool *= exp(-1.45*dt)
	lower_right_pool *= exp(-1.45*dt)
	flow_phase += Vector2(leaf.angle,leaf.small_lean)*dt*160
	for j in 4:
		if strength[j]>.001:
			impacts[j].y = contact_y(impacts[j].x,j!=0)
	for i in range(drops.size()-1,-1,-1):
		var d := drops[i]
		d.vel.y += dt*GRAVITY
		d.pos += d.vel*dt
		d.age += dt
		if d.age>.63:
			drops.remove_at(i)
		elif d.vel.y>0 and d.pos.y>=contact_y(d.pos.x,d.channel!=0):
			# Larger beads skip once before disappearing into the film.
			if d.width>1.08 and d.vel.y>106:
				d.pos.y = contact_y(d.pos.x,d.channel!=0)
				d.vel *= Vector2(.56,-.28)
				d.width *= .54
			else:
				drops.remove_at(i)
