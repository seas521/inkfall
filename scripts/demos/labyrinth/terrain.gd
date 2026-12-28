extends "res://scripts/demos/hanging_mill/section.gd"
## Fixed tunnels and movable mill share a single canvas and camera.
const STONE:=Color("101113")
const AIR:=Color("a6a6a4")
var rock_layer:=Node2D.new()

var cart_front:=Node2D.new()
var vista:=preload("res://scripts/demos/labyrinth/landmarks.gd").new()

func _ready() -> void:
	connected_routes=true
	super._ready()
	var air:=get_child(0) as ColorRect
	air.position=Vector2(-15000,-5200)
	air.size=Vector2(30000,13000)
	air.material.shader=preload("res://scripts/demos/labyrinth/air.gdshader")
	cart_front.z_index=5
	cart_front.draw.connect(draw_cart)
	add_child(cart_front)
	vista.g=game
	vista.glow=glow
	vista.z_index=-3
	add_child(vista)
	rock_layer.draw.connect(land)
	rock_layer.z_index=-1
	add_child(rock_layer)

func draw_station(n:Node2D) -> void:
	# Long verticals give a fixed reference as the cage descends.
	for x in [-467,468]:
		n.draw_rect(Rect2(x-19,-1080,38,1950),Color(0,0,0,.54))
		for i in range(-900,830,115):
			n.draw_rect(Rect2(x-25,i,50,10),IRON)
	for j in [-710,-374,124,845]:
		n.draw_line(Vector2(-1620,j),Vector2(1730,j),Color(0,0,0,.23),16)
		for i in range(-1540,1730,95):
			n.draw_line(Vector2(i,j),Vector2(i,j-50),Color(0,0,0,.23),4)
		n.draw_line(Vector2(-1620,j-50),Vector2(1730,j-50),Color(0,0,0,.23),4)

func land() -> void:
	var w=game.world
	var n:=rock_layer
	var random:=RandomNumberGenerator.new()
	random.seed=91826
	var vault:=PackedVector2Array([Vector2(-1060,-4100)])
	for j in 111:
		var x:float=-1060+j*15
		var y:float=-3520+pow((x+265)/46,2)+random.randf_range(-15,20)
		vault.append(Vector2(x,y))
		if j%4==1: n.draw_line(Vector2(x,y-12),Vector2(x+7,y+random.randf_range(28,131)),IRON,5)
	vault.append(Vector2(590,-4100))
	n.draw_colored_polygon(vault,INK)
	for id in w.lanes:
		if id in [14,16,17,49]: continue
		var pts:PackedVector2Array=w.lanes[id]
		var mine:bool=id in [12,13,15,18,19,20,21,22,24,30,35,37,42]
		for k in range(1,pts.size()):
			var a:=pts[k-1]
			var b:=pts[k]
			var length:=a.distance_to(b)
			var cuts:=maxi(2,int(length/34))
			# Ground the silhouette with deep rock faces and steel trestles.
			if mine:
				for j in range(0,cuts,13):
					var foot:=a.lerp(b,float(j)/cuts)
					n.draw_line(foot,foot+Vector2(0,390),Color(0,0,0,.28),29)
					n.draw_line(foot+Vector2(0,155),foot+Vector2(90,0),Color(0,0,0,.32),16)
			else:
				var body:=PackedVector2Array([a,b])
				for i in range(cuts,-1,-1):
					var q:=a.lerp(b,float(i)/cuts)
					body.append(q+Vector2(0,305+78*sin(q.x*.009)+21*sin(q.x*.052)))
				n.draw_colored_polygon(body,Color(0,0,0,.6))
			var poly:=PackedVector2Array([a,b])
			for i in range(cuts,-1,-1):
				var t:=float(i)/cuts
				var thickness:=32.0 if mine else 65+28*sin(t*6.28)+random.randf_range(-12,16)
				poly.append(a.lerp(b,t)+Vector2(0,thickness))
			n.draw_colored_polygon(poly,INK)
			if mine:
				for i in range(0,cuts,2):
					var q:=a.lerp(b,float(i)/cuts)
					n.draw_line(q+Vector2(0,30),q+Vector2(33,6),IRON,6)
				n.draw_line(a+Vector2(0,35),b+Vector2(0,35),INK,6)
			var roof:=PackedVector2Array()
			var base:float=random.randf_range(230,345)
			for i in cuts+1:
				var t:=float(i)/cuts
				var p:=a.lerp(b,t)
				var gap:=base+sin(t*TAU)*32+random.randf_range(-17,17)
				roof.append(p-Vector2(0,gap))
				if i%5==1 and not mine:
					n.draw_line(p,p+Vector2(random.randf_range(-8,8),-random.randf_range(3,16)),STONE,2)
			if id==10:
				roof.append(b-Vector2(0,950))
				roof.append(a-Vector2(0,950))
				n.draw_colored_polygon(roof,INK)
			elif not mine and length>480 and id not in [32,34,45,46,48]:
				roof.append(b-Vector2(0,base+130))
				roof.append(a-Vector2(0,base+130))
				n.draw_colored_polygon(roof,Color(0,0,0,.31))
			if mine and length>430:
				var from:=a-Vector2(0,246)
				var to:=b-Vector2(0,246)
				var cable:=PackedVector2Array()
				for i in 29:
					var t:=i/28.0
					cable.append(from.lerp(to,t)+Vector2(0,52*sin(t*PI)))
				n.draw_polyline(cable,Color(0,0,0,.39),3,true)
				n.draw_line(from,to,Color(0,0,0,.21),14)
	# Narrow mouths share the exact floor sample used by the crouch test.
	for d in w.ducts:
		var roof:=PackedVector2Array()
		for i in 17:
			var x:=lerpf(d.y,d.z,i/16.0)
			roof.append(Vector2(x,w.height(int(d.x),x)-59-random.randf_range(0,3)))
		var ceiling:=roof[-1].y-184
		n.draw_line(Vector2(d.y-50,ceiling),Vector2(d.z+50,ceiling),IRON,12)
		for x in [d.y+18,d.z-22]:
			n.draw_line(Vector2(x,ceiling),Vector2(x,w.height(int(d.x),x)-76),IRON,7)
		roof.append(roof[-1]-Vector2(22,85))
		roof.append(roof[0]+Vector2(18,-92))
		n.draw_colored_polygon(roof,INK)
	for s in w.shafts:
		if s.lock=="return": continue
		var a:Vector2=s.a
		var b:Vector2=s.b
		if s.fall:
			for j in range(35,int(b.y-a.y)-15,80):
				n.draw_polyline(PackedVector2Array([a+Vector2(-9,j),a+Vector2(0,j+9),a+Vector2(9,j)]),Color(0,0,0,.49),3)
			continue
		for side in [-19,19]: n.draw_line(a+Vector2(side,-21),b+Vector2(side,0),IRON,5)
		for j in range(0,int(b.y-a.y),18):
			n.draw_line(a+Vector2(-20,j),a+Vector2(20,j),IRON,4)
	for i in w.marks:
		if i in [3,11,12,32] or i in game.LAMP_SITES: continue
		var p:Vector2=w.marks[i]
		var h:=172.0
		n.draw_texture_rect(glow,Rect2(p-Vector2(115,h+115),Vector2(230,230)),false)
		n.draw_line(p-Vector2(0,h+85),p-Vector2(0,h),IRON,3)
		n.draw_circle(p-Vector2(0,h),6,BRIGHT)
		n.draw_line(p-Vector2(14,h+5),p+Vector2(14,-h-5),INK,7)
		if i in [44,68,52,55,45,28,2]:
			n.draw_arc(p-Vector2(0,h),26,0,TAU,40,IRON,4,true)
func barrier(p:Vector2) -> void:
	for i in range(-1,2):
		line(p.x+9*i,p.y-172,p.x+9*i,p.y,6)
	for i in 4: box(p.x-18,p.y-167+i*48,36,8)

func draw_cart() -> void:
	var x:float=game.cart_x
	var y:float=game.world.height(24,x)
	var slope:=atan((game.world.height(24,x+33)-game.world.height(24,x-33))/66)
	cart_front.draw_set_transform(Vector2(x,y),slope)
	for offset in [-39,39]:
		cart_front.draw_circle(Vector2(offset,-11),11,INK)
		cart_front.draw_circle(Vector2(offset,-11),4,GRAY)
	var hull:=PackedVector2Array([Vector2(-48,-16),Vector2(-64,-55),Vector2(64,-55),Vector2(48,-16)])
	cart_front.draw_colored_polygon(hull,INK)
	cart_front.draw_line(Vector2(-68,-55),Vector2(68,-55),IRON,6)
	if game.seen.has(38) and x< -5600:
		cart_front.draw_texture_rect(glow,Rect2(19,-97,84,84),false)
		cart_front.draw_circle(Vector2(61,-55),4,BRIGHT)

func _draw() -> void:
	vista.queue_redraw()
	cart_front.queue_redraw()
	if game.seen.has(56):
		var a:=Vector2(-3300,4000)
		var b:=Vector2(-3130,4230)
		draw_line(a+Vector2(0,14),b+Vector2(0,14),INK,20)
		for i in 12:
			var p:=a.lerp(b,i/11.0)
			draw_line(p,p+Vector2(-12,33),IRON,7)

	if absf(game.camera.position.x)<3700 and absf(game.camera.position.y)<2350:
		super._draw()
	var w=game.world
	for gate in w.gates:
		if not game.open(gate.lock): barrier(gate.at)
	for s in w.shafts:
		if s.lock=="return" and game.open(s.lock):
			for side in [-19,19]: draw_line(s.a+Vector2(side,-21),s.b+Vector2(side,0),IRON,5)
			for j in range(0,int(s.b.y-s.a.y),18):
				draw_line(s.a+Vector2(-20,j),s.a+Vector2(20,j),IRON,4)
		if not game.open(s.lock):
			box(s.a.x-43,s.a.y-9,86,12)
			line(s.a.x-20,s.a.y-9,s.a.x+20,s.a.y-40,5)
	if not game.landed():
		barrier(Vector2(1045,0))
		barrier(Vector2(1284,600))
	else:
		barrier(Vector2(1634,300))
	if not game.guide: return
	if game.lane in [45,48] and not game.seen.has(56):
		draw_string(ThemeDB.fallback_font,Vector2(-3400,3910),"断层   ·   上方根底廊 / 下方空肺",HORIZONTAL_ALIGNMENT_CENTER,370,18,INK)
	for i in w.marks:
		if i in [3,11,12]: continue
		var p:Vector2=w.marks[i]
		if p.distance_squared_to(game.camera.position)>1550000: continue
		draw_string(ThemeDB.fallback_font,p+Vector2(-100,22),w.names[i],HORIZONTAL_ALIGNMENT_CENTER,200,17,Color("c4c4be"))
