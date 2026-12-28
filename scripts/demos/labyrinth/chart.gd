extends Node2D
var game
const PALE:=Color("e7e4da")
const GOLD:=Color("ffc081")
const DIM:=Color("84898c")

var center:=Vector2.ZERO
var scale_factor:=1.0

func at(p:Vector2) -> Vector2:
	return Vector2(640,352)+(p-center)*scale_factor

func label(p:Vector2,txt:String,size:int,c:Color) -> void:
	draw_string_outline(ThemeDB.fallback_font,p,txt,HORIZONTAL_ALIGNMENT_CENTER,98,size,5,Color("111316"))
	draw_string(ThemeDB.fallback_font,p,txt,HORIZONTAL_ALIGNMENT_CENTER,98,size,c)

# Only reveal walked cells and the immediate mouths of side passages.
func explored(p:Vector2,margin:=1) -> bool:
	var cell:=Vector2i((p/90).round())
	for i in range(-margin,margin+1):
		for j in range(-margin,margin+1):
			if game.trail.has(cell+Vector2i(i,j)): return true
	return false

func trace(a:Vector2,b:Vector2) -> void:
	var count:=maxi(1,ceili(a.distance_to(b)/80))
	for j in count:
		var p:=a.lerp(b,float(j)/count)
		var q:=a.lerp(b,float(j+1)/count)
		var mid:=(p+q)*.5
		if explored(mid,3): draw_line(at(p),at(q),PALE if explored(mid) else DIM,2,true)

func _draw() -> void:
	var w=game.world
	var area:=Rect2(game.feet,Vector2.ZERO)
	for cell in game.trail: area=area.expand(Vector2(cell)*90)
	center=area.get_center()
	scale_factor=minf(0.24,minf(1160/(area.size.x+820),540/(area.size.y+710)))
	draw_rect(Rect2(0,0,1280,720),Color(.045,.05,.06,.98))
	draw_string(ThemeDB.fallback_font,Vector2(38,49),"地下迷宫     /     "+game.objective(),HORIZONTAL_ALIGNMENT_LEFT,-1,20,PALE)
	draw_string(ThemeDB.fallback_font,Vector2(940,49),"M   继续行走     ·     已到达   %d / 69" % game.seen.size(),HORIZONTAL_ALIGNMENT_RIGHT,290,16,PALE)
	for id in w.lanes:
		if id==49 and not game.seen.has(56): continue
		var path:PackedVector2Array=w.lanes[id]
		for j in range(1,path.size()): trace(path[j-1],path[j])
	for s in w.shafts:
		var a:=at(s.a)
		var b:=at(s.b)
		if s.lock!="return" or game.open(s.lock): trace(s.a,s.b)
		if s.fall and explored((s.a+s.b)/2,3):
			var mid:Vector2=(a+b)/2
			draw_polyline(PackedVector2Array([mid-Vector2(4,4),mid,mid+Vector2(4,-4)]),PALE,2)
		if explored(s.a,3) and not game.open(s.lock): draw_circle(a,4,Color("cb7c73"))
	for gate in w.gates:
		if explored(gate.at,3) and not game.open(gate.lock): draw_circle(at(gate.at),5,Color("cb7c73"))
	for pair in [[Vector2(-198,game.drop),Vector2(-198,game.drop+300)],[Vector2(-401,300+game.drop),Vector2(1630 if not game.landed() else 1280,300+game.drop)],[Vector2(-420,0),Vector2(1040,0)]]:
		trace(pair[0],pair[1])
	for i in w.marks:
		if not game.seen.has(i): continue
		var p:=at(w.marks[i])
		var c:=GOLD
		draw_circle(p,3.6,c)
		var bottom:bool=i in [1,6,7,11,12,13,16,21,31,38,41,44,48,49,53,55,56,66,68]
		var offset:=Vector2(-49,18 if bottom else -8)
		if i==11: offset=Vector2(-84,18)
		if i==12: offset=Vector2(-37,26)
		if i==0: offset=Vector2(-49,-15)
		if i==3: offset=Vector2(-39,-11)
		label(p+offset,w.names[i],14,c)
	if game.seen.has(59): trace(Vector2(game.LIFT_X,2120),Vector2(game.LIFT_X,-2200))
	if game.secret: label(at(Vector2(-440,-2800))-Vector2(49,9),"星群",14,GOLD)
	draw_arc(at(game.feet),9,0,TAU,36,GOLD,3,true)
	for j in 3:
		var n:int=game.LAMP_SITES[j]
		var p:=Vector2(916+j*116,686)
		draw_arc(p,6,0,TAU,24,DIM,2,true)
		if game.seen.has(n):
			draw_circle(p,4,GOLD)
			label(p+Vector2(-4,6),w.names[n],15,PALE)
	draw_string(ThemeDB.fallback_font,Vector2(38,693),"◎ 当前位置     橙色 已到达     灰色 路口     红点 尚未接通     ﹀ 单向落差",HORIZONTAL_ALIGNMENT_LEFT,-1,15,PALE)
