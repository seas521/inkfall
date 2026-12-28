extends RefCounted
## World coordinates use the 1860 × 846 composition from the west study.
## The three outlines share a petiole, two flexible wings and a local footprint.
const RIDGE := [686,444, 718,430, 769,423, 850,437, 944,474, 994,482, 1061,481, 1126,496, 1165,482, 1254,433, 1304,417, 1390,421, 1454,395, 1500,350, 1525,338]
const BACK := [686,444, 733,422, 805,425, 895,432, 979,417, 1030,418, 1120,404, 1180,389, 1245,358, 1260,355, 1315,318, 1374,306, 1430,299, 1496,316, 1525,338]
const KEEL := [686,444, 735,444, 781,461, 859,527, 932,565, 960,577, 988,599, 1028,582, 1071,570, 1174,557, 1237,535, 1315,470, 1430,428, 1475,389, 1511,343, 1525,338]
const SMALL := [1014,712, 1050,704, 1115,716, 1190,701, 1265,689, 1320,671, 1400,639, 1480,618, 1562,610, 1610,620]
const SMALL_BACK := [1014,712, 1065,691, 1112,677, 1230,669, 1358,642, 1450,619, 1540,609, 1610,620]
const SMALL_KEEL := [1014,712, 1057,705, 1121,731, 1164,732, 1235,752, 1294,766, 1317,781, 1356,745, 1450,700, 1548,631, 1597,618, 1610,620]
const PIVOT := 1070.0
const POCKETS := [860.0, 1070.0, 1340.0]
const RADIUS := 34.0
# Each vein is an elastic chain. The curled back edge is coupled to the
# walking surface, with its own inertia. Positive deflections point down.
class Vein:
	var first: float
	var pitch: float
	var y := PackedFloat32Array()
	var v := PackedFloat32Array()
	var load_y := PackedFloat32Array()

	func _init(start: float, spacing: float, count: int) -> void:
		first = start
		pitch = spacing
		y.resize(count)
		v.resize(count)
		load_y.resize(count)

	func at(x: float) -> float:
		var u := clampf((x-first)/pitch,0,y.size()-1)
		var i := mini(int(u),y.size()-2)
		return cubic_interpolate(y[i],y[i+1],y[maxi(i-1,0)],y[mini(i+2,y.size()-1)],u-i)

	func kick(x: float, speed: float, radius: float) -> void:
		for i in v.size():
			v[i] += speed*exp(-pow((first+i*pitch-x)/radius,2))

	func integrate(dt: float, stiffness: float, tension: float, drag: float) -> void:
		for i in y.size():
			var laplace := y[maxi(0,i-1)]+y[mini(y.size()-1,i+1)]-2*y[i]
			v[i] += dt*((load_y[i]-y[i])*stiffness + laplace*tension - v[i]*drag)
		for i in y.size():
			y[i] += v[i]*dt

var rib := Vein.new(686,24,36)
var curl := Vein.new(686,24,36)
var small := Vein.new(1014,24,26)
var angle := 0.0
var small_lean := 0.0
var pressure_x := 785.0
var weight := 0.0
var fruit := PIVOT
var rolling := 0.0
var rotation := 0.0
var stone := preload("stone_fruit.gd").new()

static func curve(points: Array, x: float) -> float:
	var i := 0
	while i < points.size()-4 and x > points[i+2]:
		i += 2
	var l := maxi(0,i-2)
	var r := mini(points.size()-2,i+4)
	var dx := float(points[i+2]-points[i])
	var t := clampf((x-points[i])/dx,0,1)
	var m: float = float(points[i+3]-points[l+1])/(points[i+2]-points[l])
	var n: float = float(points[r+1]-points[i+1])/(points[r]-points[i])
	return lerpf(points[i+1],points[i+3],t*t*(3-2*t)) + dx*t*(1-t)*lerpf(m,-n,t)

func bend(x: float) -> float:
	return rib.at(x)

func small_bend(x: float) -> float:
	return small.at(x)

func back(x: float, lower: bool) -> float:
	if lower:
		return curve(SMALL_BACK,x)+small.at(x)*.84
	var edge := smoothstep(0,135,minf(x-686,1525-x))
	return curve(BACK,x)+lerpf(rib.at(x),curl.at(x),edge)

func underside(x: float, lower: bool) -> float:
	if lower:
		return curve(SMALL_KEEL,x)+small.at(x)*(1-.21*exp(-pow((x-1316)/119,2)))
	return curve(KEEL,x)+lerpf(rib.at(x),curl.at(x),.43*smoothstep(0,155,minf(x-686,1525-x)))

func top(x: float, lower := false) -> float:
	if lower:
		return curve(SMALL,x)+small_bend(x)
	return curve(RIDGE,x)+bend(x)

func fruit_center() -> Vector2:
	stone.rotate(rotation)
	var cy := INF
	for p in stone.rotated:
		if p.y>0:
			cy = minf(cy,top(fruit+p.x)-p.y)
	return Vector2(fruit,cy+2)

func roll(dt: float, holding: bool, drive: float, min_x := -INF, max_x := INF) -> void:
	var closest := PIVOT
	for pocket: float in POCKETS:
		if absf(pocket-fruit) < absf(closest-fruit):
			closest = pocket
	if holding:
		var resistance := 1.0-.57*exp(-pow((fruit-PIVOT)/26,2))
		var slope := (top(fruit+6)-top(fruit-6))/12
		rolling = move_toward(rolling,drive*110*resistance*clampf(1+.42*drive*slope,.67,1.15),dt*380)
	else:
		# A released fruit settles in the fluted track, even on a loaded blade.
		rolling += (clampf((closest-fruit)*5,-117,117)-rolling)*minf(1,dt*14)
	var last := fruit
	fruit = clampf(fruit+dt*rolling,POCKETS[0],POCKETS[2])
	# Stop against the player's near side before accumulating rotation.
	if fruit<min_x or fruit>max_x:
		fruit = clampf(fruit,min_x,max_x)
		rolling = 0
	if fruit == POCKETS[0] or fruit == POCKETS[2]:
		rolling = 0
	rotation += (fruit-last)/RADIUS

func step(dt: float, x: float, on_top: bool, on_small: bool, depths: PackedFloat64Array, stream: float, right_stream := 0.0) -> void:
	if on_top:
		pressure_x = x
	weight = move_toward(weight,float(on_top),dt*8)
	var arm := (fruit-PIVOT)/(270.0 if fruit>PIVOT else 210.0)
	var reach := clampf((pressure_x-PIVOT)/420,-1,1)
	var effort := weight*reach*smoothstep(.56,1,absf(reach))
	for i in rib.y.size():
		var px := rib.first+i*rib.pitch
		var d := (px-PIVOT)/390
		var water_index := roundi((px-782)/12)
		var water := depths[water_index] if water_index>=0 and water_index<depths.size() else 0.0
		# Flexible wings cup inwards. The opposite wing only receives
		# the smaller rotation transmitted through the petiole.
		var load_here := 0.0
		if d*arm>0:
			load_here += absf(arm)*62*smoothstep(.02,.68,absf(d))
		if d*effort>0:
			load_here += absf(effort)*53*smoothstep(.08,.81,absf(d))
		var pressure := weight*23*exp(-pow((px-pressure_x)/53,2))
		var pocket := 19*exp(-pow((px-fruit)/57,2))
		var roll := (arm*.82+effort)*d*13
		rib.load_y[i] = 94*tanh((load_here+pressure+pocket+roll)/94)+water*.27-11
		# Load travels around the bowl before it reaches the thin tips.
		var edge := smoothstep(.57,1.05,absf(d))
		curl.load_y[i] = rib.y[i]*(.57+edge*.46) + (arm+effort)*d*14
	rib.integrate(dt,131,493,14.7)
	curl.integrate(dt,64,173,9.2)
	# Effective hydraulic crossfall comes from the two deformed outlets.
	angle = (bend(1334)-bend(866))/342
	for i in small.y.size():
		var dx := small.first+i*small.pitch
		var contact := 45*exp(-pow((dx-x)/72,2)) if on_small else 0.0
		var water_load := stream*exp(-pow((dx-1160)/99,2)) + right_stream*exp(-pow((dx-1365)/95,2))
		small.load_y[i] = contact+10*water_load-5
	small.integrate(dt,83,292,10.8)
	small_lean = (small.at(1440)-small.at(1150))/290

func land(x: float, speed: float, lower: bool) -> void:
	var surface := small if lower else rib
	surface.kick(x,speed*.59,66)
