extends Node2D
const Blade := preload("blade.gd")
const Runoff := preload("runoff.gd")
const Ribbon := preload("ribbon.gd")
const TISSUE := preload("tissue.gdshader")
const POOL := preload("pool.gdshader")
const CAVERN := preload("res://assets/art/dew_leaf/cavern.png")

var blade: Blade
var foreground_fade := 1.
var frame_scale := 1.0
var cavern_brightness := 1.0
var water: Runoff
var backs: Array[Ribbon] = []
var faces: Array[Ribbon] = []
var pools: Array[Ribbon] = []
var stems := Node2D.new()
var near := Node2D.new()
var waterlines: Array[Ribbon] = []
var wet_front := Node2D.new()
var rim := Ribbon.new(TISSUE,4)
var glow := GradientTexture2D.new()
var spores := PackedVector4Array()
var falls: Array[Ribbon] = []
var dew := Polygon2D.new()
var beads := Vector2(1270,1310)
var drift := Vector2.ZERO

func _ready() -> void:
	var matte := Polygon2D.new()
	matte.polygon = PackedVector2Array([Vector2(-200,-300),Vector2(2060,-300),Vector2(2060,1200),Vector2(-200,1200)])
	matte.color = Color.BLACK
	matte.z_index = -10
	add_child(matte)
	var cave := Sprite2D.new()
	cave.position = Vector2(930,423)
	cave.texture = CAVERN
	cave.scale = Vector2(1860,846*1.24)*frame_scale/Vector2(CAVERN.get_size())
	cave.material = ShaderMaterial.new()
	cave.material.shader = preload("film.gdshader")
	cave.material.set_shader_parameter("frame_scale",frame_scale)
	cave.material.set_shader_parameter("cavern_brightness",cavern_brightness)
	cave.z_index = -9
	add_child(cave)
	stems.z_index = -8
	stems.draw.connect(_petioles)
	add_child(stems)
	for k in 2:
		waterlines.append(Ribbon.new(preload("immersion.gdshader"),4))
		add_child(waterlines[k])
		backs.append(Ribbon.new(TISSUE,-7))
		pools.append(Ribbon.new(POOL,-6))
		faces.append(Ribbon.new(TISSUE,-5))
		for surface in [backs[k],pools[k],faces[k]]:
			add_child(surface)
		backs[k].param("interior",true)
		for surface in [backs[k],faces[k]]:
			surface.param("small",k==1)
	add_child(rim)
	for i in 4:
		falls.append(Ribbon.new(preload("fall.gdshader"),-1 if i==0 else 5))
		falls[i].param("seed",float(i))
		add_child(falls[i])
	dew.polygon = PackedVector2Array([Vector2(1100,520),Vector2(1470,520),Vector2(1470,780),Vector2(1100,780)])
	dew.material = ShaderMaterial.new()
	dew.material.shader = preload("dew.gdshader")
	dew.z_index = 1
	add_child(dew)
	wet_front.z_index = 5
	wet_front.draw.connect(_wet_front)
	add_child(wet_front)
	near.z_index = 3
	near.draw.connect(_foreground)
	add_child(near)
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,.09,.23,.48,.75,1])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.78),Color(1,1,1,.44),Color(1,1,1,.18),Color(1,1,1,.046),Color(1,1,1,0)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 103
	for i in 1350:
		var t := rng.randf()
		var x := lerpf(686,1525,t)
		if i<390:
			x = rng.randf_range(1050,1480)
		var cluster := .55+.45*sin(x*.031)*cos(x*.018)
		var h := 1+pow(rng.randf(),3)*21*cluster
		if rng.randf()<.045:
			h *= 3.1
		spores.append(Vector4(x,h,rng.randf_range(.35,1.38),rng.randf_range(0,TAU)))

func reset(b: Blade,w: Runoff) -> void:
	blade = b
	water = w
	beads = Vector2(1270,1310)
	drift = Vector2.ZERO
	update_water(0)

func update_water(dt: float) -> void:
	_surface(false)
	_surface(true)
	_fold()
	var rest: float = 1290+blade.small_lean*710+sin(water.clock*1.4)*4-20*water.strength[3]
	for i in 2:
		var target := rest + (i-.5)*(37+15*sin(water.clock*1.55))
		drift[i] += ((target-beads[i])*(12+i*4)-drift[i]*4)*dt
		beads[i] += drift[i]*dt
		var y := blade.top(beads[i],true)-12.5-i*6.7
		dew.material.set_shader_parameter("a" if i==0 else "b",Vector2(beads[i],y))
	for j in 4:
		_build_fall(j)
	stems.queue_redraw()
	near.queue_redraw()
	wet_front.queue_redraw()
	queue_redraw()

func _build_fall(j: int) -> void:
	# Order samples from the oldest (downstream) to the youngest. Use time
	# of flight for texture coordinates so detached tails keep their motion.
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var ages := PackedFloat32Array()
	var prev := -1.0
	var trail: Array = water.streams[j]
	var origin := Runoff.SOURCE if j==0 else water.lip(j-1)
	for p: Runoff.Packet in trail:
		if p.detached:
			continue
		var r := p.radius
		if prev<0:
			# The packet reaching the surface was consumed this step. Extend
			# its neighbour to the actual wet patch, never across an air gap.
			var hit: Vector2 = water.impacts[j]
			var contact := water.clock-water.last_hit[j]<.025
			if water.strike_force[j]>.18 and p.pos.distance_to(water.strikes[j])<15:
				hit = water.strikes[j]
				contact = true
			if contact and p.pos.distance_to(hit)<maxf(13,p.vel.y*.023):
				a.append(hit-Vector2(1.24*r,0))
				b.append(hit+Vector2(1.24*r,0))
				ages.append(p.age+p.pos.distance_to(hit)/maxf(60,p.vel.y))
		elif p.start_time-prev>.015:
			var mid := (a[-1]+b[-1])*.5
			a.append(mid)
			b.append(mid)
			ages.append(ages[-1])
			a.append(p.pos)
			b.append(p.pos)
			ages.append(p.age)
		a.append(p.pos-Vector2(r,0))
		b.append(p.pos+Vector2(r,0))
		ages.append(p.age)
		prev = p.start_time
	if not trail.is_empty() and trail.back().age<=.012:
		var width := float(trail.back().radius)
		a.append(origin-Vector2(width,0))
		b.append(origin+Vector2(width,0))
		ages.append(0.)
		if j>0:
			# The same sheet fans out upstream, flush with the deformed rim.
			for i in range(1,11):
				var u := i*.1
				var s := u*u*(3-2*u)
				var center := origin.x-(j-2)*s*7.0
				var spread := width*(1+1.05*s)
				for side in [-1,1]:
					var x := center+float(side)*spread
					var y := lerpf(origin.y,blade.top(x)-2,u)
					var reach := blade.top(x)-water.contact_y(x,false)
					if absf(origin.x-blade.fruit)<60:
						reach = maxf(reach,18*water.fruit_wetness)
					y -= minf(18,reach)*s
					if side<0:
						a.append(Vector2(x,y))
					else:
						b.append(Vector2(x,y))
				ages.append(-.12*u)
	falls[j].param("clock",water.clock)
	falls[j].strip(a,b,ages)

func _surface(lower: bool) -> void:
	var k := int(lower)
	var back := PackedVector2Array()
	var ridge := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 181:
		var x := lerpf(1014,1610,i/180.) if lower else lerpf(686,1525,i/180.)
		var y := blade.top(x,lower)
		var rear := blade.back(x,lower)
		var base := blade.underside(x,lower)
		back.append(Vector2(x,minf(y,rear)+sin(x*.32)*.65+sin(x*.155)*.63))
		ridge.append(Vector2(x,y))
		bottom.append(Vector2(x,maxf(base,y)))
	backs[k].strip(back,ridge)
	faces[k].strip(ridge,bottom)
	var far := water.sheet_back[k].duplicate()
	var close := water.sheet_front[k]
	var impact := (3 if water.strength[3]>water.strength[2] else 2) if lower else 0
	var start := Runoff.LOWER_START if lower else Runoff.START
	var dx := Runoff.LOWER_DX if lower else Runoff.DX
	var pool := pools[k]
	pool.param("clock",water.clock)
	pool.param("span",dx*(Runoff.N-1))
	pool.param("drift",water.flow_phase[k])
	if not lower:
		pool.param("current",water.current)
	pool.param("contact",Runoff.HIT_FRACTION)
	pool.param("secondary",Vector2(water.impacts[5-impact].x-start,water.strength[5-impact]) if lower else Vector2.ZERO)
	pool.param("hit",water.impacts[impact].x-start)
	pool.param("force",water.strength[impact])
	var l := water.scatter[k*2]
	var r := water.scatter[k*2+1]
	pool.param("runback",Vector4(l.x-start,l.y,r.x-start,r.y))
	pool.strip(far,close)
	# Refract only the part of each silhouette below the local free surface.
	# Above it the dry silhouette stays crisp, even at high water.
	var surface := waterlines[k]
	var boot := water.feet
	var in_pool := absf(boot.y-blade.top(boot.x,lower))<7
	surface.param("boot",boot if in_pool else Vector2(-200,0))
	surface.param("stone",water.fruit_pos if not lower else Vector2(-200,0))
	surface.param("clock",water.clock)
	surface.param("light",water.strength[impact])
	surface.param("boot_speed",water.foot_speed if in_pool else 0.0)
	surface.param("roll_speed",blade.rolling if not lower else 0.0)
	for i in far.size():
		var x := far[i].x
		var wet := water.lower_wetness(x) if lower else water.depth[i]/24
		var d := minf(1,wet)
		var contact := exp(-pow((x-boot.x)/23,2)) if in_pool else 0.0
		var bow := 0.0
		if not lower:
			var dist := absf(x-blade.fruit)
			bow = exp(-pow((dist-23)/14,2))*(4+absf(blade.rolling)*.053)
			d = maxf(d,minf(1,maxf(water.wet_depth(x+20),water.wet_depth(x-20))/28)*.71)
		var h := (22+bow+contact*(4+absf(water.foot_speed)*.022))*sqrt(d)
		var surface_y := close[i].y-h
		if not lower:
			# Project the shared free surface across the wet face of the fruit.
			# Only its contact meniscus follows the local tangent of the leaf.
			var dist := absf(x-blade.fruit)
			var head := water.bed[i]-water.depth[i]
			var center_head := water.head_at(blade.fruit)
			var height := water.fruit_pos.y+Blade.RADIUS-23*sqrt(d)
			var meniscus := height+clampf(head-center_head,-5,5)*.52-bow*.32*sqrt(d)
			var mask := (1-smoothstep(22,50,dist))*smoothstep(.03,.51,d)
			surface_y = lerpf(surface_y,meniscus,mask)
		far[i].y = clampf(surface_y,far[i].y-2,close[i].y)
	if not lower:
		# Continue the near-side film beyond the last hydraulic cell. The lip
		# is offset in depth from the rear channel that actually feeds it.
		close = close.duplicate()
		for i in range(1,6):
			var x := close[-1].x+dx
			var pt := Vector2(x,blade.top(x))
			close.append(pt)
			far.append(pt)
		for i in far.size():
			var p := close[i]
			var dist := absf(p.x-blade.fruit)
			if dist>68:
				continue
			var edge := 1-smoothstep(23,62,dist)
			var surface_y := water.fruit_pos.y+Blade.RADIUS-26-.10*(p.x-blade.fruit)*signf(blade.fruit-Blade.PIVOT)
			var depth := clampf(p.y-surface_y,0,31)*water.fruit_wetness*edge
			far[i].y = minf(far[i].y,p.y-depth)
	surface.strip(far,close)

func _fold() -> void:
	# The near wall of the groove occludes the wet fruit. Its two raised
	# shoulders grow out of the curled blade and part at the active outlet.
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 231:
		var x := 740.+i*3
		var y := blade.top(x)
		var left := exp(-pow((x-838)/46,2))
		var right := exp(-pow((x-1364)/64,2))
		var edge := 15*left+18*right
		var roll := exp(-pow((x-blade.fruit)/44,2))
		var crest := edge*(.42+.58*roll)+roll*4
		crest *= smoothstep(3,30,absf(x-1334))*smoothstep(3,28,absf(x-866))
		a.append(Vector2(x,y-crest))
		b.append(Vector2(x,y+.7))
	rim.strip(a,b)

func _petioles() -> void:
	for j in 3:
		var small := j>0
		var root := [Vector2(877,1010),Vector2(985,1010),Vector2(1220,1010)][j] as Vector2
		var base: float = water.spill_floor.call(root.x)+24. if water.spill_floor.is_valid() else root.y
		var x := [991.,1122.,1316.][j] as float
		var tip := Vector2(x,blade.underside(x,small)-(14 if j==1 else 37))
		var a := PackedVector2Array()
		var b := PackedVector2Array()
		for i in 51:
			var t := i/50.
			var p := root.bezier_interpolate(root+Vector2(-15,-238),tip+Vector2(-12 if j==0 else -30,64),tip,t)
			if p.y>base:
				continue
			var w := 17-6*sin(t*PI)+29*pow(t,8)
			if j==1:
				w = 14+11*pow(t,5)
			if small:
				w *= .6
			var left := p-Vector2(w,0)
			var right := p+Vector2(w,0)
			a.append(left)
			b.append(right)
		b.reverse()
		a.append_array(b)
		stems.draw_colored_polygon(a,Color(.064,.064,.064))

func _halo(p: Vector2, size: Vector2, alpha: float) -> void:
	draw_texture_rect(glow,Rect2(p-size*.5,size),false,Color(1,1,1,alpha))

func _draw() -> void:
	if not blade:
		return
	for i in spores.size():
		var s := spores[i]
		var lower := i<390
		var x := s.x
		var y := blade.back(x,lower)
		var p := Vector2(x,y+1)
		var tip := p+Vector2(s.y*(.32*cos(s.w)+.065*sin(water.clock*2+s.w)),-s.y)
		var a := .65+.23*sin(water.clock*1.74+s.w)
		if s.y>6:
			draw_line(p,tip,Color(1,1,1,a*.6),.65,true)
		if s.y>24:
			_halo(tip,Vector2.ONE*38,.44)
		draw_circle(tip,s.z*(1.75 if s.y>18 else 1.),Color(1,1,1,a),true,-1,true)
	_halo(Runoff.SOURCE,Vector2(66,105),.5*float(water.spring))
	for j in 4:
		var force := sqrt(minf(1,water.strength[j]))
		if force>.04:
			var footprint := force*(1.0 if j==0 else .72)
			_halo(water.impacts[j],Vector2(158,68)*footprint,.39*force)
			_halo(water.impacts[j],Vector2(76,18)*footprint,.69*force)
		for parcel: Runoff.Packet in water.streams[j]:
			if parcel.detached:
				draw_circle(parcel.pos,parcel.radius,Color(1,1,1,.77),true,-1,true)
	for d in water.drops:
		var bright := 1-smoothstep(.22,.63,d.age)
		var trail := d.vel*minf(d.age,.005)
		draw_line(d.pos,d.pos-trail,Color(1,1,1,bright*.72),d.width,true)
		if d.width>.9:
			draw_circle(d.pos,d.width*.67,Color(1,1,1,bright*.82),true,-1,true)


func _wet_front() -> void:
	for p in water.splinters:
		if p.flank!=0:
			# Narrow rivulets catch light unevenly, leaving the face in shadow.
			var glint := .5+.5*sin(p.start_time*49+p.pos.y*.16+p.flank)
			var alpha := (.19+.38*glint if p.attached else .54)*p.width
			var width := (.9+glint)*p.width
			if p.age>0 and p.hanging<=0 and p.previous.distance_squared_to(p.pos)<100:
				wet_front.draw_line(p.pos,p.previous,Color(1,1,1,alpha),width,true)
			if not p.attached:
				wet_front.draw_circle(p.pos,width*.69,Color(1,1,1,alpha),true,-1,true)
			continue
		var fade := smoothstep(.028,.33,p.age)
		var c := Color(1,1,1,minf(.86,p.width*(.9-.38*fade)))
		wet_front.draw_line(p.pos,p.pos-p.vel*minf(p.age,lerpf(.024,.008,fade)),c,(2.95-1.4*fade)*p.width,true)
	for d in water.front_spray:
		var light := .86*(1-smoothstep(.12,.48,d.age))
		var streak := d.vel*minf(d.age,.005)
		wet_front.draw_line(d.pos,d.pos-streak,Color(1,1,1,light),d.width,true)
		if d.width>.87:
			wet_front.draw_circle(d.pos,d.width*.72,Color(1,1,1,light),true,-1,true)
	if water.contact_flow>.01:
		wet_front.draw_texture_rect(glow,Rect2(water.contact_point-Vector2(23,12),Vector2(46,24)),false,Color(1,1,1,.39*water.contact_flow))

func _foreground() -> void:
	var center := blade.fruit_center()
	blade.stone.draw(near,center,blade.top)
	var line := PackedVector2Array()
	for i in range(-38,39,2):
		var x := center.x+i
		line.append(Vector2(x,blade.top(x)+1))
	near.draw_polyline(line,Color(.04,.04,.04),3,true)
	# The lip and the hanging jets recede into the foreground darkness together.
	if foreground_fade<=0.: return
	var fade := PackedVector2Array([Vector2(0,790),Vector2(1860,790),Vector2(1860,958),Vector2(0,958)])
	near.draw_polygon(fade,PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color.BLACK*Color(1,1,1,foreground_fade),Color(0,0,0,foreground_fade)]))
	if frame_scale>1.0:
		near.draw_rect(Rect2(0,958,1860,242),Color(0,0,0,foreground_fade))
