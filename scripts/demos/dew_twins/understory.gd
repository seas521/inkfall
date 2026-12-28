extends Node2D
const Balance := preload("balance.gd")
const Blade := preload("../dew_leaf/blade.gd")
const Ribbon := preload("../dew_leaf/ribbon.gd")
const INK := Color(.029,.029,.029)
const DARK := Color(.016,.016,.016)
const MIST := preload("res://assets/art/dew_leaf/understory.png")
const HEAD := 1160.
var state: Balance
var sky := ShaderMaterial.new()
var pool := Polygon2D.new()
var light := GradientTexture2D.new()
var liquid: Array[Sprite2D] = []
var shafts: Array[Ribbon] = []
var terrain := Node2D.new()
var detail := Node2D.new()
var time := 0.
var foot := Vector2.ZERO
var random := RandomNumberGenerator.new()
var inlet := Vector2.ZERO
var impact := 0.

func _ready() -> void:
	light.width = 96
	light.height = 96
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(.5,.5)
	light.fill_to = Vector2(1.,.5)
	light.gradient = Gradient.new()
	light.gradient.offsets = PackedFloat32Array([0,.13,.38,.72,1])
	light.gradient.colors = PackedColorArray([Color.WHITE,white(.67),white(.22),white(.04),white(0)])
	var backdrop := Sprite2D.new()
	backdrop.texture = MIST
	backdrop.centered = false
	backdrop.position = Vector2(-200,HEAD-470)
	backdrop.scale = Vector2(2260.,1550.)/MIST.get_size()
	sky.shader = preload("mist.gdshader")
	backdrop.material = sky
	backdrop.z_index = -9
	add_child(backdrop)
	terrain.draw.connect(_banks)
	add_child(terrain)
	for i in 3:
		var fall := Ribbon.new(preload("../dew_leaf_depth/spring.gdshader"),1)
		fall.param("seed",float(i+5))
		add_child(fall)
		shafts.append(fall)
	for i in 2:
		var sheet := Sprite2D.new()
		sheet.texture = light
		sheet.centered = false
		sheet.scale = Vector2(250,124)/light.get_size()
		var mat := ShaderMaterial.new()
		mat.shader = preload("pitcher.gdshader")
		sheet.material = mat
		add_child(sheet)
		liquid.append(sheet)
	detail.z_index = 1
	detail.draw.connect(_detail)
	add_child(detail)
	pool.material = ShaderMaterial.new()
	pool.material.shader = preload("pool.gdshader")
	pool.z_index = 7
	add_child(pool)

func white(a: float) -> Color:
	return Color(1,1,1,clampf(a,0.,1.))

func halo(c: Node2D, p: Vector2, size: Vector2, strength: float) -> void:
	c.draw_texture_rect(light,Rect2(p-.5*size,size),false,white(strength))

func update_view(cam: float, player: Vector2) -> void:
	time = state.clock
	sky.set_shader_parameter("clock",time)
	sky.set_shader_parameter("reveal",smoothstep(430.,890.,cam))
	visible = cam>423.1
	modulate.a = smoothstep(423.,494.,cam)
	if not visible:
		return
	var y := state.pool_y
	pool.visible = cam+630.>y
	if pool.visible:
		pool.polygon = PackedVector2Array([Vector2(-200,y-8),Vector2(2060,y-8),Vector2(2060,2300),Vector2(-200,2300)])
		pool.material.set_shader_parameter("clock",time)
		pool.material.set_shader_parameter("surface",y)
		pool.material.set_shader_parameter("leak",state.leak)
		pool.material.set_shader_parameter("bank",player.x)
		pool.material.set_shader_parameter("footsteps",minf(1.,absf(foot.x-player.x)*.3)*smoothstep(y-68,y,player.y))
	foot = player
	for i in 2:
		var x := 516. if i==0 else 1525.
		var target := _water_y(i)
		_fall(i,Vector2(x,HEAD+48.),Vector2(x,target),state.feed[i])
	var crack := state.split()
	crack.y = maxf(crack.y,_water_y(0)-2.)
	_fall(2,crack,Vector2(crack.x-12.,y),state.leak)
	queue_redraw()
	detail.queue_redraw()

func _fall(i: int, a: Vector2, b: Vector2, volume: float) -> void:
	var mesh := shafts[i]
	mesh.visible = volume>.008 and b.y>a.y
	if not mesh.visible: return
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	var ages := PackedFloat32Array()
	var k := 5.8*sqrt(minf(1.4,volume))
	for j in 42:
		var u := j/41.
		var p := a.lerp(b,u)
		p.x += .92*sin(u*5.+time*2.3)*u
		var w := k*(1.15-.49*sqrt(u)+.36*pow(u,14))
		l.append(p-Vector2(w,0))
		r.append(p+Vector2(w,0))
		ages.append(.017+.63*sqrt(u+.005))
	mesh.param("clock",time)
	mesh.strip(l,r,ages)

func _water_y(i: int) -> float:
	return state.mouth(i).y+86.-80.*sqrt(state.fill[i])

# Tapered black forms share endpoints with the support curves.
func stalk(c: Node2D, a: Vector2, b: Vector2, d: Vector2, e: Vector2, w: float, tip: float, color := INK) -> void:
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	var n := clampi(ceili(a.distance_to(e)*.094),6,48)
	for j in n+1:
		var u := float(j)/n
		var p := a.bezier_interpolate(b,d,e,u)
		var dir := a.bezier_derivative(b,d,e,u).normalized().orthogonal()
		var radius := lerpf(w,tip,u)*.5*(1.+.04*sin(15.*u))
		l.append(p-dir*radius)
		r.append(p+dir*radius)
	r.reverse()
	l.append_array(r)
	c.draw_colored_polygon(l,color)

func speck(c: Node2D, foot_pt: Vector2, h: float, strength: float) -> void:
	var p := foot_pt+Vector2(.36*h*sin(foot_pt.x*.28),-h)
	c.draw_line(foot_pt,p,white(strength*.52),.66,true)
	c.draw_circle(p,clampf(.097*h,.62,2.6),white(strength),true,-1,true)
	if h>9:
		halo(c,p,Vector2.ONE*(12+h),strength*.44)

# Small pairs of pointed leaves pin the trailing flower stems to the arch.
func leaflet(c: Node2D, root: Vector2, extent: Vector2) -> void:
	var normal := extent.orthogonal()
	var shape := PackedVector2Array()
	for f in [Vector2.ZERO,Vector2(.27,.19),Vector2(.54,.13),Vector2(.49,.09),
			Vector2(.72,.06),Vector2(1.,-.17),Vector2(.64,-.15),Vector2(.45,-.18),Vector2(.21,-.11)]:
		shape.append(root+extent*f.x+normal*f.y)
	c.draw_colored_polygon(shape,INK)

func _banks() -> void:
	# Dry ledge, low return arch and layered scrolls in the moss shaft.
	random.seed = 1726
	for i in [5,4,3,2,1,0]:
		var profile: Array = Balance.SHELVES[i]
		var a: float = profile[0]
		var b: float = profile[-2]
		var mid := Vector2(lerpf(a,b,.34),Blade.curve(profile,lerpf(a,b,.34)))
		var outline := PackedVector2Array()
		for k in 121:
			var x := lerpf(a,b,k/120.)
			var y := Blade.curve(profile,x)
			outline.append(Vector2(x,y+1.4*sin(x*.086)+random.randf_range(-1.,1.)))
		if i==5:
			outline.append_array(PackedVector2Array([Vector2(1990,2250),Vector2(-240,2250),Vector2(-240,1800)]))
		elif i==4:
			outline.append_array(PackedVector2Array([Vector2(409,1680),Vector2(390,1698),Vector2(344,1705),Vector2(154,1719),Vector2(5,1793),Vector2(-70,2020),Vector2(-240,2100)]))
		else:
			for k in range(120,-1,-1):
				var u := k/120.
				var x := lerpf(a,b,u)
				outline.append(Vector2(x,Blade.curve(profile,x)+3+pow(sin(PI*u),.76)*(54.-25.*u)))
			var end := Vector2(-108,mid.y+510) if i>0 else Vector2(196,1464)
			stalk(terrain,end,end+Vector2(0,-226),mid-Vector2(75,-109),mid+Vector2(3,11),29.,12.)
		terrain.draw_colored_polygon(outline,DARK)
		if i==5: continue
		for n in int((b-a)*.59):
			var x := random.randf_range(a+3,b-3)
			var p := Vector2(x,Blade.curve(profile,x)+2)
			var h := random.randf_range(3,17)*(1.+.58*cos(x*.044))
			if i==4 and x>270: h *= .27
			if random.randf()<.29:
				speck(terrain,p,h*1.4,random.randf_range(.28,.87))
			else:
				var to := p+Vector2(h*random.randf_range(-.75,.75),-h)
				terrain.draw_colored_polygon(PackedVector2Array([p-Vector2(3,0),p.lerp(to,.6)-Vector2(2,1),to,p+Vector2(2,0)]),DARK)
	for j in 32:
		var x := random.randf_range(42.,226.)
		var a := Vector2(x,Blade.curve(Balance.SHELVES[4],x)+3.)
		var h := random.randf_range(16,72)*(1.4-x/220.)
		var end := a+Vector2(h*random.randf_range(-.55,.72),-h*.92)
		var sprig := PackedVector2Array()
		for k in 12:
			sprig.append(a.bezier_interpolate(a-Vector2(0,h*.7),end-Vector2(12,h*.3),end,k/11.))
		terrain.draw_polyline(sprig,INK,1.65,true)
		if j%3==0:
			speck(terrain,end,5.,.85)
			halo(terrain,end,Vector2(26,24),.4)
		else:
			leaflet(terrain,end,Vector2(11.,6.))
	# Curled intake lips above the two suspended bowls.
	for x in [516.,1525.]:
		var p := Vector2(x,HEAD+48)
		var side := -1. if x>1000 else 1.
		var root := Vector2(820,919) if x<1000 else Vector2(1356,923)
		stalk(terrain,root,root+Vector2(-side*59,157),p+Vector2(side*18,-111),p,61,11)
		stalk(terrain,p+Vector2(side*48,-86),p+Vector2(side*30,-56),p-Vector2(side*20,18),p+Vector2(-side*5,-3),37,0)

func _draw() -> void:
	if not state: return
	random.seed = 659
	# A single rooted, forked petiole. The crown and neck flex together.
	var neck := Vector2(997+state.lean*6,HEAD+375)
	stalk(self,Vector2(835,2044),Vector2(979,1845),Vector2(970,1673),neck,139,38)
	stalk(self,Vector2(977,2030),Vector2(886,1928),Vector2(1009,1650),neck,158,22)
	for j in 9:
		var root := Vector2(random.randf_range(638.,1203.),1901.)
		stalk(self,Vector2(933,1760),Vector2(935,1840),root.lerp(Vector2(933,1831),.32),root,48.,2.)
	# Low rootlets break the waterline, revealing a bank as the pool falls.
	var foot_bank := PackedVector2Array()
	for k in 101:
		var x := 654.+k*6.
		var y := 1788.+absf(x-952.)*.36+6.*sin(.044*x)+2.*sin(.25*x)
		foot_bank.append(Vector2(x,y))
	foot_bank.append(Vector2(1254,1914))
	foot_bank.append(Vector2(654,1914))
	draw_colored_polygon(foot_bank,Color(.074,.074,.074))
	stalk(self,Vector2(960,1749),Vector2(970,1810),Vector2(821,1792),Vector2(689,1905),61.,3.)
	stalk(self,Vector2(974,1743),Vector2(1007,1828),Vector2(1122,1783),Vector2(1230,1895),53.,3.)
	for j in 164:
		var x := random.randf_range(789.,1142.)
		var d := absf(x-956.)
		if d<35.: continue
		var y := 1792.+.36*d+6.*sin(.044*x)
		var h := random.randf_range(4.,18.)*(1.+.5*sin(.11*x))
		if j%11==0: h*=2.2
		speck(self,Vector2(x,y),h,random.randf_range(.27,.86))
	for i in 2:
		_bough(i,neck)
	var root_end := Vector2(1330,1918.-state.lift*187.)
	var attachment := _arm(1,neck,.65)
	for j in 5:
		var a := attachment+Vector2((j-2)*4.,-4)
		var e := root_end+Vector2((j-2)*13.,-absf(j-2)*14.)
		var b := a+Vector2(-132+45*j,130)
		var d := e+Vector2(77-45*j,-96)
		stalk(self,a,b,d,e,3.+j,13.)
		for k in 4:
			var p := a.bezier_interpolate(b,d,e,.38+.135*k+.019*j)
			var dir := 1. if (j+k)%2 else -1.
			stalk(self,p,p+Vector2(4*dir,15),p+Vector2(17*dir,14),p+Vector2(22*dir,31),7,.2)
		stalk(self,e-Vector2(0,8),e+Vector2(0,12),e+Vector2(j*7-18,20),e+Vector2(j*12-29,25),14.,.2)
	# Outer root arches make the revealed walkway legible at low water.
	stalk(self,Vector2(2110,1615),Vector2(1672,1720),Vector2(1740,2090),root_end-Vector2(0,32),127,9,Color(.083,.083,.083))
	for j in 90:
		var x := random.randf_range(535,1730)
		var y := Blade.curve(Balance.SHELVES[5],x)
		if y<state.pool_y:
			speck(self,Vector2(x,y+1),random.randf_range(3,17),.6*state.drained)
	for i in 2:
		_bowl(i)

func _arm(i: int, neck: Vector2, u: float) -> Vector2:
	var side := -1. if i==0 else 1.
	var end := Vector2(1001+side*535,HEAD+316+side*state.lean*67.)
	return neck.bezier_interpolate(neck+Vector2(80*side,-183),end+Vector2(-118*side,-138.),end,u)

func _bough(i: int, neck: Vector2) -> void:
	var side := -1. if i==0 else 1.
	var end := Vector2(1001+side*535,HEAD+316+side*state.lean*67.)
	var b := neck+Vector2(80*side,-183)
	var d := end+Vector2(-118*side,-138.)
	stalk(self,neck+Vector2(0,10),b,d,end,38.,3.)
	var mouth := state.mouth(i)
	for j in 2:
		var foot_pt := mouth+Vector2(-74 if j==0 else 75,4)
		var knot := neck.bezier_interpolate(b,d,end,.975-.055*j)
		var drift := Vector2(9.*side+5*sin(time*1.9),26)
		stalk(self,knot,knot+drift,foot_pt-Vector2(13*side,28),foot_pt,5.,2.)
		stalk(self,knot,knot+drift+Vector2(12,0),foot_pt-Vector2(22*side,28),foot_pt+Vector2(9,0),1.6,.75)
	for j in 220:
		var u := random.randf()
		var p := neck.bezier_interpolate(b,d,end,u)
		var v := p-Vector2(0,lerpf(15,2,u))
		var h := random.randf_range(1,9)
		if j%19==0: h *= 2.1
		speck(self,v,h,random.randf_range(.32,.9))
		if j%7==0:
			var delta := Vector2(side*random.randf_range(12,33),random.randf_range(-31,26))
			stalk(self,p,p+delta*.46-Vector2(0,10),p+delta*.73,p+delta,6,.1)
	for j in 23:
		var u := .06+random.randf()*.91
		var at := neck.bezier_interpolate(b,d,end,u)
		var shape := Vector2(side*random.randf_range(10,32),random.randf_range(-27.,39.))
		var twig := at+shape
		stalk(self,at,at+shape*.55,twig-Vector2(4,9),twig,3.,.75)
		leaflet(self,twig,shape*.76)
		if j%3==0: leaflet(self,at+shape*.7,Vector2(12.*side,-18.))
	for j in 13:
		var u := [.19,.23,.26,.33,.42,.43,.47,.50,.54,.61,.73,.76,.81][j] as float
		var p := neck.bezier_interpolate(b,d,end,u)
		var length := random.randf_range(24,62) if j!=6 else 86.
		var q := p+Vector2(9.*sin(.97*time+j*3.+i)+random.randf_range(-11,11),length)
		stalk(self,p,p+Vector2(7,8),q-Vector2(3,11),q,2.1,1.)
		var k := 1.34 if j==6 else random.randf_range(.25,.71)
		_bell(q,k,.97 if j==6 else random.randf_range(.48,.82))

func _bell(p: Vector2,k: float,power: float) -> void:
	halo(self,p+Vector2(0,14*k),Vector2(76,90)*k,power*.56)
	for side in [-1.,1.]:
		stalk(self,p,p+Vector2(side*7,3)*k,p+Vector2(side*3,27)*k,p+Vector2(side*17,21)*k,8*k,.7,white(power*.79))
	stalk(self,p,p+Vector2(1,8)*k,p+Vector2(0,19)*k,p+Vector2(-1,25)*k,12*k,2.,white(power))

func _bowl(i: int) -> void:
	var p := state.mouth(i)
	var cracked := i==0 and not state.sealed
	# A curled edge rolls out of the same leaf wall, with an open
	# V-cut in its near side and an unbroken tendon at the keel.
	var rim := PackedVector2Array()
	for j in 61:
		var u := j/60.
		var x := 2.*u-1.
		var cut := 0.
		if cracked:
			cut = 64.*maxf(0.,1.-absf(x*125.+44.+3.*sin(x*33.))/16.)
		rim.append(p+Vector2(125.*x,-29.*pow(absf(x),3.)+cut+2.1*sin(6*x+i)+1.3*sin(15*x)))
	for j in range(60,-1,-1):
		var x := j/30.-1.
		rim.append(p+Vector2(125.*x,92.-116.*pow(absf(x),2.17)))
	draw_colored_polygon(rim,DARK)
	for side in [-1.,1.]:
		if i==0 and side<0: continue
		var corner := p+Vector2(123*side,-21)
		stalk(self,corner,corner+Vector2(29*side,-62),corner+Vector2(-29*side,-62),corner+Vector2(-18*side,-35),9,5)
		stalk(self,corner+Vector2(-18*side,-35),corner+Vector2(-13*side,-25),corner+Vector2(-1*side,-38),corner+Vector2(-8*side,-39),5,1)
	# The moving water is clipped to the inside of that same section in pitcher.gdshader.
	var level := state.fill[i]
	var sheet := liquid[i]
	sheet.position = p-Vector2(125,30)
	sheet.visible = level>.001
	if not sheet.visible: return
	var mat := sheet.material as ShaderMaterial
	mat.set_shader_parameter("clock",time+float(i)*2.32)
	mat.set_shader_parameter("water_y",_water_y(i)-p.y)
	mat.set_shader_parameter("jet",minf(1.,state.feed[i]))
	mat.set_shader_parameter("sway",state.speed)
	mat.set_shader_parameter("level",level)
	mat.set_shader_parameter("spout",(516. if i==0 else 1525.)-p.x)
	if not cracked:
		var u := fmod(time*(1.+level)+i*.6,1.)
		var q := p+Vector2(0,92.+u*u*240.)
		if q.y<state.pool_y: draw_line(q,q+Vector2(0,3.+4*u),white(.77),1.6,true)

func _detail() -> void:
	random.seed = 812
	# Bark slides in the notch on the rock, then travels with the pitcher.
	var tip := state.split()+Vector2(9,8) if state.sealed else Vector2(410+67*state.patch,1602)
	var base := tip-Vector2(70+9*state.patch,0)
	if not state.sealed:
		stalk(detail,Vector2(365,1659),Vector2(384,1643),Vector2(389,1620),Vector2(392,1602),29,11)
		stalk(detail,Vector2(388,1632),Vector2(380,1610),Vector2(364,1606),Vector2(354,1613),16,.5)
	else:
		stalk(detail,tip-Vector2(18,44),tip-Vector2(8,30),tip-Vector2(11,-3),tip+Vector2(-5,19),26,5)
	stalk(detail,base,base+Vector2(20,13),tip-Vector2(23,17),tip,29.,9.,DARK)
	stalk(detail,base-Vector2(0,3),base+Vector2(18,-11),tip+Vector2(-34,3),tip+Vector2(2,1),13,1)
	for i in 3:
		speck(detail,base+Vector2(3+i*8,-10+i),5.+2*i,.81)
	for i in 2:
		var rate := minf(1.,state.feed[i])
		if rate<.01: continue
		var x := 516. if i==0 else 1525.
		var hit := Vector2(x,_water_y(i))
		halo(detail,Vector2(x,HEAD+49),Vector2(38,46),.58*rate)
		_splash(hit,rate*.54)
		for j in 19:
			var u := fmod(time*1.46+random.randf(),1.)
			var pt := Vector2(x+random.randf_range(-9,9),lerpf(HEAD+55,hit.y,u*u))
			detail.draw_line(pt,pt+Vector2(0.,u*5),white(.7*rate),.9,true)
	if state.leak>.08:
		_splash(Vector2(state.split().x-12,state.pool_y-3),state.leak*.7)
	if impact>.01 and inlet.y>850.:
		_splash(inlet,impact*.72)
	for j in 7:
		var x := 1630.+j*21.
		var base_y := Blade.curve(Balance.SHELVES[5],x)
		var h := (58.+21.*cos(j*1.7))*(.35+.65*state.drained)
		var bud := Vector2(x+6*sin(time+j)+16.,base_y-h)
		stalk(detail,Vector2(x,base_y+3),Vector2(x,base_y-22),bud-Vector2(18,19),bud,6,.6)
		halo(detail,bud,Vector2(63,72),.07+(.54 if state.completed else .11)*state.drained)
		detail.draw_circle(bud,2.5 if state.completed else 1.2,white(.18+(.79 if state.completed else .23)*state.drained))

func _splash(hit: Vector2, rate: float) -> void:
	halo(detail,hit,Vector2(94,20),rate*.65)
	for j in 34:
		var u := fmod(time*2.65+random.randf(),1.)
		var v := Vector2(random.randf_range(-58,58),random.randf_range(-120,-22))
		var start := hit+Vector2(v.x*u,v.y*u*(1.-u))*sqrt(rate)
		detail.draw_circle(start,random.randf_range(.6,1.55),white(rate*(1.-u)),true,-1,true)
