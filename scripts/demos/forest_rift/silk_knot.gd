extends Node2D
## Each loose strand stays tied to its own node on the load-bearing web.
var web
var center := Vector2.ZERO
var angle := 0.0
var radius := 0.0
var pickup := PackedFloat32Array()
var anchors := PackedInt32Array()
var recoil := PackedFloat32Array()

func configure(span) -> void:
	web=span
	z_index=9
	for x in [43,35,27,18,11,4]:
		var nearest:=0
		var aim:=Vector2(web.bank_left+x,web.rest[0].y+4)
		for i in web.rest.size():
			if web.rest[i].distance_squared_to(aim)<web.rest[nearest].distance_squared_to(aim):
				nearest=i
		anchors.append(nearest)
		pickup.append(INF)
		recoil.append(-1.0)

func wind(local_center:Vector2,turn:float,size:float,travel:float) -> void:
	center=local_center
	angle=turn
	radius=size
	for i in anchors.size():
		var anchor:Vector2=web.contact_node(anchors[i])
		if is_inf(pickup[i]) and absf(global_position.x-anchor.x)<radius+1:
			pickup[i]=angle
		if travel>0 and i<anchors.size()-2 and global_position.x<anchor.x-24-i*2:
			recoil[i]=1
	queue_redraw()

func drag(dt:float) -> void:
	for i in anchors.size():
		var extension:=global_position.distance_to(web.contact_node(anchors[i]))
		if recoil[i]>=0:recoil[i]=minf(1,recoil[i]+dt*6)
		elif extension>44+i*3:recoil[i]=0
	queue_redraw()

func _draw() -> void:
	for i in anchors.size():
		if is_inf(pickup[i]):continue
		var length:=absf(angle-pickup[i])
		var sweep:=minf(PI*1.35,length)
		var band:=PackedVector2Array()
		for j in 19:
			var t:=j/18.0
			var phase:=PI*.5-sweep*t-maxf(0,length-sweep)
			var r:=radius*(.88+.07*sin(i*3.1+phase*2))
			var across:=cos(phase)*r*(.36+.06*(i%3))
			var rise:=sin(phase)*r*.84
			var point:=center+Vector2(across,rise).rotated((i%3-1)*.46+.25)
			point.x+=(i-2.5)*.8*t
			band.append(point)
		if sweep>.03:draw_polyline(band,Color(.60,.60,.60,.49),.8,true)
		if recoil[i]>=1:continue
		var anchor:=to_local(web.to_global(web.contact_node(anchors[i])))
		var tip:=band[0]
		var mid:=anchor.lerp(tip,.5)+Vector2.DOWN*maxf(0,3-anchor.distance_to(tip)*.08)
		var back:=maxf(0,recoil[i])
		var tone:=Color(.67,.66,.64,.56)
		draw_line(anchor,mid.lerp(anchor,back),tone,.72,true)
		draw_line(tip,mid.lerp(tip,back),tone,.72,true)
