extends Node2D
## World-space silhouettes, behind the fixed walking surfaces.
const WHEEL=preload("res://assets/art/descent/mine-shaft-v1/pulley.png")
const FRAME=preload("res://assets/art/descent/mine-shaft-v1/headframe.png")
const SHADE:=Color(0,0,0,.38)
var g
var glow:Texture2D

func halo(p:Vector2,r:float,energy:float) -> void:
	draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(1,1,1,energy))

func moth(p:Vector2,s:float,phase:float) -> void:
	var d:=s*(.32+.68*absf(sin(phase)))
	for side in [-1,1]:
		draw_set_transform(p,side*(.36+.6*sin(phase)),Vector2(side*d,s))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(9,-10),Vector2(14,-8),Vector2(9,1),Vector2(5,4)]),Color(1,1,1,.87))
	draw_set_transform(Vector2.ZERO)
	draw_circle(p,s*1.5,Color.WHITE)

func flock(p:Vector2,count:int,radius:float,rise:float) -> void:
	for i in count:
		var t:float=g.clock*(.54+.23*cos(i*36.1))+i*11.93
		var offset:=Vector2(sin(t)*cos(i*18.3)*radius,cos(t*1.29)*radius*.38)
		offset.y-=rise*(.62+.38*sin(i*1.9))
		var v:=p+offset
		var size:=.21+.16*cos(i*4.3)
		halo(v,48*size,.69)
		moth(v,size,t*13)

func works(p:Vector2,r:float) -> void:
	var view:Vector2=p+(g.camera.position-p)*.24
	halo(view,r*2.6,.5)
	draw_texture_rect(FRAME,Rect2(view-Vector2(1.42,1.28)*r,Vector2(2.84,4)*r),false,SHADE)
	for side in [-1,1]:
		var a:=view+Vector2(side*r,0)
		draw_line(a,a+Vector2(0,1600),SHADE,5)
	var turn:=0.0
	if g.found_at.has(44): turn=(g.clock-g.found_at[44])*.31
	draw_set_transform(view,turn)
	draw_texture_rect(WHEEL,Rect2(Vector2.ONE*-r,Vector2.ONE*r*2),false,Color(0,0,0,.58))
	draw_set_transform(Vector2.ZERO)

func skeleton() -> void:
	# Rib pairs share a bowed spine; their free ends taper into the valley.
	var spine:=PackedVector2Array()
	for i in 20:
		var t:=i/19.0
		var p:=Vector2(-6000+3650*t,3920-275*sin(t*PI)+t*110)
		spine.append(p)
		var length:=850*pow(maxf(0,sin(t*PI)),.61)+125
		var rib:=PackedVector2Array()
		for side in [-1,1]:
			for j in 25:
				var u:float=(j if side<0 else 24-j)/24.0
				var x:float=u*(t*420-380)-145*sin(u*PI)+side*(34*(1-u)+1)
				rib.append(p+Vector2(x,length*u))
		draw_colored_polygon(rib,Color(0,0,0,.32))
	draw_polyline(spine,SHADE,49,true)

# Same hanging fixtures at each branch and above the nest gate.
func lamps(base:Vector2,site:int) -> void:
	for j in 3:
		var key:int=g.LAMP_SITES[j]
		var tip:=base+Vector2((j-1)*65,-j*30)
		draw_line(tip-Vector2(0,680),tip,Color(0,0,0,.71),5,true)
		draw_line(tip-Vector2(0,38),tip,Color(0,0,0,.81),13,true)
		draw_line(tip-Vector2(17,0),tip+Vector2(17,0),Color.BLACK,9,true)
		var bulb:=tip+Vector2(0,10)
		draw_circle(bulb,9,Color("151515"))
		if not g.found_at.has(key): continue
		var age:float=g.clock-g.found_at[key]
		var light:=smoothstep(.56,1.28,age)
		if key==site and age<2.4:
			for k in 16:
				var t:=clampf((age-k*.055)/(.86+.16*sin(k)),0,1)
				var start:=base+Vector2(168*sin(k*3.4),163+12*cos(k))
				var pos:=start.lerp(bulb,t)+Vector2(36*cos(k+t*6),-42)*sin(t*PI)
				if t>0 and t<1:
					moth(pos,.52*sin(t*PI),k+age*14)
					halo(pos,28,.48*sin(t*PI))
		halo(bulb,102,light*.96)
		draw_circle(bulb,7.5,Color(1,1,1,light),true,-1,true)
		if light>0:
			var t:float=g.clock*1.7+j
			moth(bulb+Vector2(20*cos(t),26+12*sin(t*2)),.34*light,t*7)

func _draw() -> void:
	var cam:Vector2=g.camera.position
	for i in [35,38,41,44,4]:
		var p:Vector2=g.world.marks[i]+Vector2(230,-290)
		if cam.distance_to(p)<2600: works(p,365 if i==35 else 215)
	if cam.y>2750 and cam.x< -900: skeleton()
	if cam.x>5350:
		for i in [57,59,65,68]:
			var p:Vector2=g.world.marks[i]-Vector2(0,245)
			if p.distance_to(cam)>2000: continue
			var top:=p-Vector2(0,660)
			halo(p,417,.72)
			for side in [-1,1]:
				draw_line(top+Vector2(side*72,0),p+Vector2(side*124,1130),SHADE,29)
			draw_line(p-Vector2(125,0),p+Vector2(125,0),SHADE,16)
			var rise:=0.0
			if g.found_at.has(i): rise=240*smoothstep(0,2.6,g.clock-g.found_at[i])
			flock(p,48,310,rise)
		if g.seen.has(59) and absf(cam.x-g.LIFT_X)<1600:
			for id in [36,37]:
				var perch:=Vector2(g.LIFT_X,g.world.height(id,g.LIFT_X)-121)
				if absf(cam.y-perch.y)<1200: flock(perch,25,62,0)
			if g.soaring: flock(g.feet-Vector2(0,94),37,50,0)
	if cam.y< -1650 and absf(cam.x)<2100:
		lamps(Vector2(625,-3040),32)
		if g.nest_open():
			halo(Vector2(-370,-3090),630,.36)
			flock(Vector2(-370,-3090),182,597,0)

	for site in g.LAMP_SITES:
		var base:Vector2=g.world.marks[site]-Vector2(0,180)
		if base.distance_to(cam)<2100: lamps(base,site)
