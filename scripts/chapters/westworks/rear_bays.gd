extends RefCounted
## Rear bearing walls, one depth behind the accessible edge. All the steel
## and stone in this plane share a coverage mask before haze is applied.
const Plates=preload("res://scripts/chapters/westworks/foundry.gd")

static func bearing(g,x:float,cap:float,foot:float,width:float)->void:
	# The cast head sits under the girder. The shaft widens into a masonry shoe.
	var half:=width*.5
	g.stamp(Plates.pier,x-width*2.6,cap-8,width*5.2,236)
	g.n.draw_colored_polygon(PackedVector2Array([
		Vector2(x-half,cap+163),Vector2(x+half,cap+163),
		Vector2(x+half,foot-107),Vector2(x+half+13,foot-94),
		Vector2(x+half+23,foot),Vector2(x-half-29,foot),
		Vector2(x-half-17,foot-88),Vector2(x-half,foot-105)
	]),Color.BLACK)
	g.bar(x-half-19,foot-96,width+35,15)

static func paint(g,plane:Node2D)->void:
	g.n=plane
	g.rng.seed=91203
	# The landing is cantilevered from the west wall. Its last bearing
	# ends short of the lift ropes, leaving the shaft open to the incline.
	g.stamp(Plates.span,-2780,1047,580,67)
	g.stamp(Plates.span,-2217,1047,576,67)
	bearing(g,-1802,1082,1642,54)
	bearing(g,-2310,1082,1720,65)
	g.cord(Vector2(-2038,1093),Vector2(-1802,1116),64,5)
	g.rock([Vector2(-3350,1035),Vector2(-2890,1181),Vector2(-2525,1282),Vector2(-2268,1470),
		Vector2(-2072,1508),Vector2(-1912,1570),Vector2(-1742,1592),
		Vector2(-1691,1630),Vector2(-1414,1652),Vector2(-1034,1584),
		Vector2(-872,1620)],488,12,g.DARK,[
			Vector2(-1520,1958),Vector2(-2010,1990),Vector2(-2280,1820),
			Vector2(-2410,1800),Vector2(-2580,1630),Vector2(-2670,1610),
			Vector2(-2760,1480),Vector2(-3160,1550)])
	# The mill hopper stands over a loading gallery with a deep central opening.
	g.stamp(Plates.span,859,1173,619,68)
	g.stamp(Plates.span,1464,1173,624,68)
	for x in [981.,1972.]:bearing(g,x,1211,1684,48)
	g.rock([Vector2(610,1698),Vector2(887,1592),Vector2(1090,1622),
		Vector2(1330,1644),Vector2(1520,1580),Vector2(1830,1616),
		Vector2(2044,1536),Vector2(2220,1391)],510,14)
	# A cast exhaust duct bends into the retaining wall behind the fan.
	# Keep the open shaft free of crossbars and false landing silhouettes.
	g.bar(-1685,1760,622,1530)
	g.bar(-1830,1760,113,494)
	g.bar(-1844,2220,140,27)
	var elbow:=PackedVector2Array([Vector2(-1774,2230)])
	for i in 25:
		var a:=PI*.5*i/24.
		elbow.append(Vector2(-1524,2440)+Vector2(-cos(a),sin(a))*250.)
	elbow.append(Vector2(-1240,2690))
	plane.draw_polyline(elbow,Color.BLACK,112.)
	g.bar(-1843,2392,138,20)
	g.bar(-1883,1760,13,645)
	g.cord(Vector2(-1876,2397),Vector2(-1786,2420),64,8)
	g.bar(-1915,1750,286,138)
	g.line(-1903,1874,-1656,2100,50)
	# Recessed plinth below the electrical cradle.
	g.bar(-2820,2850,1560,560)
	g.bar(-2670,1750,192,1120)
	g.bar(-2498,2020,54,792)
	g.line(-2454,2480,-2602,2690,59)
	# The lower suction line turns down behind the fan housing.
	var intake:=PackedVector2Array([Vector2(-1470,2690)])
	for i in 25:
		var a:=PI*.5*i/24.
		intake.append(Vector2(-1684,2880)+Vector2(-sin(a),-cos(a))*190.)
	intake.append(Vector2(-1874,3060))
	plane.draw_polyline(intake,Color.BLACK,112.)
	g.bar(-1946,2845,144,20)
