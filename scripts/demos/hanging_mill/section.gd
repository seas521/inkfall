extends Node2D
const INK := Color("090a0b")
const IRON := Color("191b1c")
const GRAY := Color("414344")
const BRIGHT := Color("eee9da")
var game
var connected_routes:=false
var glow := GradientTexture2D.new()

func _ready() -> void:
	var air:=ColorRect.new()
	air.position=Vector2(-3200,-1800)
	air.size=Vector2(6400,3600)
	air.z_index=-4
	var m:=ShaderMaterial.new()
	m.shader=preload("res://scripts/demos/hanging_mill/air.gdshader")
	air.material=m
	add_child(air)
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1,.5)
	glow.width=256
	glow.height=256
	glow.gradient=Gradient.new()
	glow.gradient.offsets=PackedFloat32Array([0,.22,.55,1])
	glow.gradient.colors=PackedColorArray([Color(1,1,1,.65),Color(1,1,1,.27),Color(1,1,1,.07),Color.TRANSPARENT])
	var fixed:=Node2D.new()
	fixed.z_index=-2
	fixed.draw.connect(draw_station.bind(fixed))
	add_child(fixed)

func draw_station(n:Node2D) -> void:
	var grey:=Color(0,0,0,.18)
	for i in range(-6,7):
		var x:=i*454+70
		n.draw_rect(Rect2(x,-900,48,2200),grey)
		for y in [-410,115,680]:
			n.draw_line(Vector2(x,y),Vector2(x+454,y),grey,16)
			n.draw_line(Vector2(x,y-53),Vector2(x+454,y-53),grey,4)
			for k in 13:
				n.draw_line(Vector2(x+k*36,y),Vector2(x+k*36,y-53),grey,3)
			n.draw_line(Vector2(x+30,y+120),Vector2(x+180,y),grey,17)
			n.draw_line(Vector2(x+454,y+120),Vector2(x+340,y),grey,17)
	for i in 5:
		n.draw_line(Vector2(-2500,855+i*14),Vector2(2500,855+i*14),grey,13)
	for x in [-1678,-466,466,1780]:
		n.draw_rect(Rect2(x-18,-1000,36,1890),Color("292b2d"))
		for y in range(-800,900,100):
			n.draw_rect(Rect2(x-24,y,48,8),IRON)
	for i in range(-22,24):
		var x:=i*113
		var y:float=-392-absf(sin(i*1.31))*68
		n.draw_rect(Rect2(x,-1400,115,y+1400),IRON)
		if i%3==0:
			var pts:=PackedVector2Array()
			for j in 33:
				pts.append(Vector2(x+j*11,-401+sin(j*PI/32)*(85+68*sin(i))))
			n.draw_polyline(pts,IRON,4,true)
	n.draw_rect(Rect2(-3000,872,6000,1500),INK)

func box(x:float,y:float,w:float,h:float,c:=INK) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func line(x:float,y:float,a:float,b:float,w:=3.0,c:=INK) -> void:
	draw_line(Vector2(x,y),Vector2(a,b),c,w,true)

func light(x:float,y:float,r:float) -> void:
	draw_texture_rect(glow,Rect2(x-r,y-r,r*2,r*2),false)

func lamp(x:float,y:float,tilt:=0.0) -> void:
	line(x-tilt,y-66,x,y,2)
	light(x,y,100)
	draw_circle(Vector2(x,y),5,BRIGHT)
	line(x-13,y-5+tilt*.3,x+13,y-5-tilt*.3,7)

func beam(x:float,end:float,y:float) -> void:
	box(x,y,end-x,14)
	box(x,y+30,end-x,5)
	var count:=maxi(1,roundi((end-x)/54))
	var step:=(end-x)/count
	for i in count:
		line(x+i*step,y+12,x+(i+.5)*step,y+31,5)
		line(x+(i+.5)*step,y+31,x+(i+1)*step,y+12,5)

func stairs(x:float,top:float,bottom:float) -> void:
	for side in [-19,19]: line(x+side,top-22,x+side,bottom,5,IRON)
	for i in range(0,int(bottom-top),18):
		line(x-20,top+i,x+20,top+i,4,IRON)

func pulley(x:float,y:float,r:float) -> void:
	var center:=Vector2(x,y)
	draw_arc(center,r,0,TAU,40,INK,r*.22,true)
	for i in 4:
		var v:=Vector2.from_angle(i*PI/4+game.drop*.014)*r
		draw_line(center-v,center+v,INK,3,true)
	draw_circle(center,r*.23,INK)

func wagon(x:float,y:float,full:bool) -> void:
	for dx in [-39,39]: pulley(x+dx,y-12,11)
	draw_colored_polygon(PackedVector2Array([Vector2(x-49,y-19),Vector2(x-64,y-68),Vector2(x+64,y-68),Vector2(x+49,y-19)]),IRON)
	box(x-68,y-71,136,6)
	if full:
		for i in 11: draw_circle(Vector2(x-49+i*10,y-66),10+absf(sin(i*4.5))*11,INK)

func _draw() -> void:
	var g=game
	var y:float=g.drop
	# Stationary pipe mouths, catch tray and skimming droplets.
	for p in [Vector2(-325,-163),Vector2(962,476)]:
		line(p.x-98,p.y-25,p.x,p.y-25,19,IRON)
		line(p.x,p.y-28,p.x,p.y,16,IRON)
		box(p.x-12,p.y-6,24,6)
	for p in [Vector2(-309,245),Vector2(986,825)]:
		light(p.x,p.y,33)
		box(p.x-65,p.y,130,11,IRON)
		for j in 18:
			var t:=fposmod(float(g.clock)*2.4+j*.163,1)
			draw_circle(p+Vector2(cos(j*36.0)*24*t,-sin(t*PI)*(4+j*.55)),1,Color(1,1,1,.55*(1-t)))
	beam(-1560 if connected_routes else -1760,-420,0)
	beam(420,1080,0)
	if not connected_routes: box(1058,-390,104,390)
	box(1162,-390,630,118)
	for i in 8:
		var px:=845+i*25
		line(px,-275,px,-231-34*sin(i),5,IRON)
	light(998,-86,290)
	line(852,-272,1059,-272,19)
	line(970,-268,1059,-162,18)
	if not connected_routes: box(-1860,-400,280,420)
	lamp(-764,-137)
	light(991,-84,206)

	# Counterweight, hoist ropes and the guide stops.
	for x in [-382,379]:
		line(x,-809,x,y-300,7)
		pulley(x,-355,37)
		line(x-37,-355,x+37,-355,9)
	line(-509,-355,-509,-10-y,5)
	box(-558,-9-y,98,110)
	for i in 4: box(-565,-6-y+i*29,112,7,IRON)
	var u:=smoothstep(.28,1,g.cart)
	line(-1540,-156,-450,-156,8,IRON)
	line(-1540,-65,-1240,-65,8,IRON)
	line(-1240,-65,-760,-156,8,IRON)
	wagon(-1240-g.cart*195,-160,false)
	wagon(-620-620*u,-160+91*clampf((620*u-140)/480,0,1),true)
	if not g.uncoupled: line(-1190-g.cart*195,-184,-668,-184,6)
	line(-1150,-170,-1150,-48,3)
	line(-1380,-150,-1380,-50,2,IRON)
	if not g.uncoupled: draw_circle(Vector2(-1150,-48),7,BRIGHT)
	line(-1380,0,-1380-28*int(g.released),-50,6)
	if not g.released: light(-1380,-50,39)
	# Mobile structure: same transform as both decks and the slanted lamp.
	for x in [-416,416,236]:
		line(x,y-299,x,y+300,12,Color(0,0,0,.47))
		for j in [0,300]:
			var dx:=56 if x<0 else -56
			line(x,y+j-58,x+dx,y+j,9,IRON)
	beam(-420,420,y-300)
	beam(-420,420,y)
	beam(-420,420,y+300)
	for i in range(-280,-20,23):
		line(245,y+i,407,y+i,1.6,Color(0,0,0,.23))
	box(228,y-296,16,296)
	box(397,y-300,23,300)
	if not g.landed(): box(-420,y+28,17,272)
	else: box(-420,y+28,17,165)
	if g.moving() or g.landed():
		box(-420,y-280,14,176 if connected_routes and g.landed() else 280)
	if g.moving(): box(408,y+25,12,275)
	stairs(-198,y,y+300)
	lamp(-149,y-86,13)
	line(0,y-270,0,y-53,5)
	for j in range(0,210,15): draw_arc(Vector2(0,y-263+j),5,0,TAU,10,INK,2)
	draw_circle(Vector2(0,y-52),10,INK)
	if not g.landed(): light(0,y-52,54)
	lamp(127,y+152)
	# Pawl and east annex.
	var q:float=g.pawl
	line(521,38,411+114*q,38+72*q,20)
	draw_circle(Vector2(521,38),17,INK)
	beam(420,1630 if connected_routes else 1760,300)
	if not connected_routes: box(1648,36,150,275)
	beam(1232,1380,48)
	beam(1500,1760,48)
	line(1380,48,1500,48,5,IRON)
	for i in 6: line(1390+i*19,48,1390+i*19,57,2,IRON)
	line(1232,48,1232,-206,7,IRON)
	line(1709,48,1709,-285,12,IRON)
	box(1537,19,97,29,IRON)
	for i in 16:
		var grain:=clampf(q*1.8-i*.053,0,1)
		draw_circle(Vector2(1564+i*3-53*grain,13+grain*31),3.5,INK)
	if g.unlocked: stairs(1280,48,300)
	if not g.dark: lamp(1185,97)
	box(1097 if g.dark else 899,16,158,126,IRON)
	line(900,12,1256,12,6)
	line(988,142,988,255,3)
	draw_circle(Vector2(988,255),6,BRIGHT if not g.dark else INK)
	light(1475,-100,187)
	line(1590,48,1590+q*59,-11+q*60,10)
	if not g.unlocked:
		var m:Vector2=g.moth()
		light(m.x,m.y,57)
		for side in [-1,1]:
			draw_set_transform(m,side*(.17+.48*sin(g.clock*15)),Vector2(side,1))
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(37,-38),Vector2(50,-32),Vector2(26,3),Vector2(22,15),Vector2(9,12)]),INK)
		draw_set_transform(Vector2.ZERO)
		draw_circle(m,5,INK)
	draw_pit()
	var roof:=y-300
	wagon(325-g.roof_car*213,roof,false)
	if g.sail:
		draw_colored_polygon(PackedVector2Array([Vector2(326-g.roof_car*213,roof-69),Vector2(276-g.roof_car*213,roof-121),Vector2(326-g.roof_car*213,roof-167)]),INK)
	if g.landed():
		stairs(328,300,412)
		stairs(328,0,300)
		if g.roof_car<1: box(291,-9,78,10)
	for i in 94:
		var t:float=g.clock*.46+i
		draw_circle(Vector2(sin(i*25.66)*1770+sin(t)*10,cos(i*68.75)*750+cos(t*.7)*16),1.3,Color(1,1,1,.24))

func draw_pit() -> void:
	var g=game
	beam(-1280,-1020,600)
	beam(-900,-420,600)
	line(-1020,600,-960,600+minf(1,g.sunk*5)*60,9)
	line(-900,600,-960,600+minf(1,g.sunk*5)*60,9)
	beam(420,444,600)
	beam(844,1280 if connected_routes else 1400,600)
	beam(263,1330,412)
	stairs(1130,412,600)
	box(-1350,388,120,259)
	if not connected_routes: box(1298,412,75,206)
	lamp(-930,456)
	lamp(772,459)
	for x in [-960,644]:
		var level:float=g.high if x<0 else g.low
		var w:=171 if x<0 else 198
		box(x-w,level,w*2,856-level,Color(.09,.12,.13,.62))
		var energy:=minf(1,absf(g.low-g.high)*.014) if g.valve else 0.0
		for strip in 42:
			var a:float=x-w+strip*2.0*w/42.0
			var b:float=a+2.0*w/42.0
			line(a,level+sin(strip*.64+g.clock*3)*(.6+energy*2.8),b,level+sin((strip+1)*.64+g.clock*3)*(.6+energy*2.8),1.8,Color(.91,.93,.94,.78))
		for j in 26:
			var dx:=sin(j*5.18)*(w-34)
			var depth:=fposmod(j*17, maxf(4,850-level))
			line(x+dx-16,level+depth,x+dx+16,level+depth+cos(j+g.clock),1,Color(1,1,1,.12))
		if x<0 and g.sunk>.12 and g.sunk<1:
			for k in 27:
				var t:=clampf((g.sunk-.12-k*.008)*1.6,0,1)
				draw_circle(Vector2(x+cos(k*7.56)*t*105,level-absf(sin(k*3.81))*sin(t*PI)*46),1.8,Color(1,1,1,.7*(1-t)))
		for s in [-1,1]: line(x+s*w,601,x+s*w,858,8,IRON)
		box(x-w-6,852,w*2+12,9)
	line(-789,831,446,831,32,IRON)
	line(-789,831,446,831,18,GRAY)
	if g.valve:
		for i in 25:
			var t:=fposmod(i*47.0+g.transfer*6,1190)
			line(t-770,829,t-763,829,2,BRIGHT)
	if not g.valve: light(-351,548,68)
	pulley(-351,548,26)
	line(-351,575,-351,831,6)
	if not g.valve: box(-363,815,24,32)
	var wy:float=g.sunk*g.sunk*251
	draw_set_transform(Vector2(g.wheel,560+wy),(g.wheel+725)/39.0)
	draw_circle(Vector2.ZERO,38,IRON)
	pulley(0,0,39)
	draw_set_transform(Vector2.ZERO)
	if 600+wy>g.high:
		box(g.wheel-41,g.high,82,855-g.high,Color(.37,.42,.43,.24))
	var fy:float=g.bridge_y()
	beam(444,844,fy)
	for i in 4:
		var x:=453+i*99
		line(x,fy+34,x+83,fy+99,6,IRON)
		line(x+83,fy+34,x,fy+99,6,IRON)
		box(x,fy+97,83,29,IRON)
	# The safety fence retracts into the rail only at the upper stop.
	var gate:=smoothstep(600,622,fy)
	if gate>0:
		for i in 3: line(429+i*6,600,429+i*6,600-120*gate,4)
		box(424,600-120*gate,22,6)
