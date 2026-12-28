extends "../dew_leaf/runoff.gd"
const Basin := preload("basin.gd")
const RATE := FEED*Basin.UNIT
const Cup := preload("cup_blade.gd")
var upper := Basin.new(false)
var small := Basin.new(true)
var sphere := SphereShape3D.new()
var fruit_center_3d := Vector3.ZERO
# Finite film held at each rolled lip. Drain this store, not an
# instantaneous cell flux, so small wave crests cannot pulse the jet.
var lip_film := PackedFloat64Array([0.,0.,0.])
var poured := 0.0
var received := 0.0

func _init(b: Cup) -> void:
	super(b)
	sphere.radius = Blade.RADIUS

# Only operates on this private pair of blade/flow states before attaching
# the actor or publishing any of their arrays to the render pass.
func prime() -> void:
	for i in 120:
		leaf.step(1./120,785,true,false,depth,load_force[2],load_force[3])
		step(1./120)

func _sheet(dt: float) -> void:
	fruit_center_3d = Vector3(fruit_pos.x,fruit_pos.y,0)
	upper.geometry(leaf as Cup,fruit_center_3d,sphere.radius,feet,foot_speed,walking)
	small.geometry(leaf as Cup,fruit_center_3d,0,feet,foot_speed,not walking)
	upper.step(dt)
	small.step(dt)
	var arm := (leaf.fruit-Blade.PIVOT)/(270.0 if leaf.fruit>Blade.PIVOT else 210.0)
	var open := smoothstep(.06,.142,maxf(absf(leaf.angle),absf(arm)*.15))
	for j in 3:
		var i: int = WEIRS[j]
		var crest := 449.0-open*32
		if j!=1:
			crest = lerpf(405,429,open)+(j-1)*arm*2
		crest += leaf.bend(START+DX*i)
		lip_film[j] += upper.spill(i,crest,2.6*dt*RATE,dt)
		var volume := lip_film[j]*(1-exp(-dt*12))
		if lip_film[j]<.001:
			volume = lip_film[j]
		lip_film[j] -= volume
		poured += volume
		out[j] = volume/(dt*RATE)
	upper.summarize()
	small.summarize()
	(leaf as Cup).lower_load = small.mean
	for i in N:
		var flux := 0.0
		for row in Basin.NZ:
			flux += upper.qx[i+row*N]
		flow[i] = flux/Basin.UNIT
		current[i] = lerpf(current[i],clampf(flux/RATE,-1,1),1-exp(-dt*12))
		depth[i] = upper.mean[i]
		bed[i] = upper.base[i]

func _deposit(p: Packet, channel: int, redirected := false) -> void:
	var target := upper if channel==0 else small
	var z := 0.0
	if redirected:
		z = clampf(p.vel.x*.075+sin(p.start_time*43)*7,-19,19)
	var amount := p.amount*RATE
	# Runoff leaves the crown on both sides of the immersed stone.
	var cut := sphere.radius**2-(p.pos.x-fruit_center_3d.x)**2
	if channel==0 and cut>0 and redirected:
		var edge := sqrt(cut)+Basin.DZ*.6
		var share := .5+.22*clampf(z/19,-1,1)
		target.inject(p.pos.x,edge,amount*share,p.vel)
		target.inject(p.pos.x,-edge,amount*(1-share),p.vel)
	else:
		target.inject(p.pos.x,z,amount,p.vel)
	if channel==0:
		received += amount

func disturb(x: float, impulse: float) -> void:
	if upper.wet_span[upper.column(x)]>1:
		upper.kick(x,impulse)
		spray(Vector2(x,contact_y(x,false)),.43,9)

func lower_wetness(x: float) -> float:
	return clampf(small.wet_span[small.column(x)]/16,0,1.2)

func _project() -> void:
	if not upper.initialized:
		super()
		return
	for k in 2:
		var b := upper if k==0 else small
		for i in N:
			var x := b.start+i*b.dx
			var h := minf(b.wet_span[i]*.72,b.ridge[i]-b.rear[i])
			sheet_front[k][i] = Vector2(x,b.ridge[i])
			sheet_back[k][i] = Vector2(x,b.ridge[i]-maxf(0,h))

func contact_y(x: float, lower: bool) -> float:
	var b := small if lower else upper
	var u := clampf((x-b.start)/b.dx,0,N-1.001)
	var i := int(u)
	var a := i+Basin.MID*N
	var surface := lerpf(b.projected(a),b.projected(a+1),u-i)
	var ridge := lerpf(b.ridge[i],b.ridge[i+1],u-i)
	return minf(ridge,surface)
