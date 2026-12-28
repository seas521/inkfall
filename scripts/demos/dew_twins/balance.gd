extends RefCounted
## The side channels start at the weirs. The middle fall returns to the
## small leaf. Volumes are measured in pitcher capacities.
const DELAY := 0.78
const SHELVES := [
	[508,891, 584,876, 720,899, 822,910, 961,888, 1064,907, 1190,942, 1390,909, 1512,935, 1632,921],
	[301,1100, 393,1073, 505,1081, 616,1059],
	[106,1277, 219,1259, 291,1273, 413,1252],
	[30,1448, 120,1452, 217,1435, 264,1441],
	[-180,1593, 76,1623, 195,1637, 289,1654, 368,1657, 404,1665],
	[75,1826, 320,1842, 470,1875, 734,1896, 993,1900, 1150,1888, 1424,1860, 1665,1834, 1860,1838],
]
const REST_Y := 1630.
const SEAT := Vector2(468,1602)
var clock := 0.
var channel := Vector2.ZERO
var history := PackedVector3Array()
var feed := Vector2.ZERO
var fill := Vector2.ZERO
var leak := 0.
var lean := 0.
var speed := 0.
var patch := 0.
var sealed := false
var lift := 0.
var drained := 0.
var completed := false
var pool_y: float:
	get: return lerpf(1815.,1950.,drained)
var open: bool:
	get: return drained>.68 and lift>.79

func mouth(i: int) -> Vector2:
	var sign_x := -1. if i==0 else 1.
	return Vector2((520. if i==0 else 1525.)-lean*8.,REST_Y+sign_x*lean*68.)

func split() -> Vector2:
	return mouth(0)+Vector2(-44,40)

func aligned() -> bool:
	return absf(split().y-SEAT.y)<12.

func plug(dt: float, pushing: bool) -> void:
	if sealed:
		return
	var limit := 1. if aligned() else .34
	patch = move_toward(patch,limit if pushing else 0.,dt*(1.28 if pushing else 1.75))
	if patch>=1. and aligned():
		sealed = true

func step(dt: float, left: float, right: float) -> void:
	clock += dt
	channel = channel.lerp(Vector2(left,right),1.-exp(-dt*6.))
	history.append(Vector3(clock,channel.x,channel.y))
	while history.size()>0 and history[0].x<=clock-DELAY:
		var sample := history[0]
		history.remove_at(0)
		feed = Vector2(sample.y,sample.z)
	# The split drains faster than a pinhole. Keep a small wet pool
	# running through the split even under a steady stream.
	leak = 0. if sealed else 2.25*sqrt(fill.x)
	for i in 2:
		var drain := .27*sqrt(fill[i]) + (leak if i==0 else 0.)
		fill[i] = clampf(fill[i]+dt*(feed[i]*.65-drain),0.,1.)
	var torque := fill.y-fill.x
	speed += ((torque-lean)*23.-speed*6.8)*dt
	lean += speed*dt
	# Take up the slack before lifting the hanging root.
	lift = move_toward(lift,smoothstep(.26,.89,-lean),dt*.72)
	drained = clampf(drained+dt*(lift*.235-.13),0.,1.)
