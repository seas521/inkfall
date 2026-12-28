extends RefCounted
## A hard, lobed fruit with flexible remnants of its calyx. Local coordinates
## are shared by the support, the spring's contact and the rotating silhouette.
var shell := PackedVector2Array()
var rotated := PackedVector2Array()
var turn := INF
var lobes: Array[PackedVector2Array] = []
var husk: Array[PackedVector2Array] = []

# Each group of six numbers gives two handles and the end of a cubic.
static func _shape(x: float, y: float, segments: Array) -> PackedVector2Array:
	var path := PackedVector2Array([Vector2(x,y)])
	for i in range(0,segments.size(),6):
		var p := path[-1]
		var a := Vector2(segments[i],segments[i+1])
		var b := Vector2(segments[i+2],segments[i+3])
		var end := Vector2(segments[i+4],segments[i+5])
		for j in range(1,9):
			path.append(p.bezier_interpolate(a,b,end,j/8.))
	return path

func _init() -> void:
	shell = _shape(-5,-28,[
		-15,-34,-27,-26,-31,-16, -36,-13,-38,0,-34,10,
		-31,20,-21,29,-12,30, -6,34,7,34,14,29,
		24,26,31,19,34,11, 39,-3,35,-15,27,-21,
		23,-29,9,-35,-1,-29, -3,-28,-4,-28,-5,-28])
	lobes.append(_shape(-3,-27,[14,-21,23,-4,12,22, 29,1,23,-24,-3,-27]))
	lobes.append(_shape(-5,-26,[-19,-19,-25,-3,-20,13, -21,-7,-13,-18,-5,-26]))
	# Torn leaf tips fold against the shoulder as they pass under the fruit.
	husk.append(_shape(-3,-23,[-6,-40,-22,-32,-31,-43, -26,-27,-18,-27,-3,-23]))
	husk.append(_shape(-6,-23,[-12,-36,-8,-47,4,-52, 0,-47,4,-41,1,-33, 0,-29,-4,-25,-6,-23]))
	husk.append(_shape(-4,-24,[3,-43,22,-36,29,-46, 23,-31,11,-32,-4,-24]))

func rotate(angle: float) -> void:
	if turn==angle:
		return
	turn = angle
	rotated = Transform2D(angle,Vector2.ZERO)*shell

func crown(dx: float) -> float:
	var y := INF
	for i in range(1,rotated.size()):
		var a := rotated[i-1]
		var b := rotated[i]
		if dx>=minf(a.x,b.x) and dx<=maxf(a.x,b.x) and a.x!=b.x:
			y = minf(y,lerpf(a.y,b.y,(dx-a.x)/(b.x-a.x)))
	return y

func draw(node: Node2D, center: Vector2, ground: Callable) -> void:
	node.draw_set_transform(center,turn)
	for leaf in husk:
		# Compress along the radial axis, preserving the shape of each tip.
		var scale_y := 1.0
		for i in range(0,leaf.size(),2):
			var offset := leaf[i].rotated(turn)
			if offset.y>8:
				scale_y = minf(scale_y,(float(ground.call(center.x+offset.x))-center.y)/offset.y)
		var curl := clampf(scale_y,.24,1)
		node.draw_colored_polygon(Transform2D.IDENTITY.scaled(Vector2(curl,curl))*leaf,Color(.038,.038,.038))
	node.draw_colored_polygon(shell,Color(.055,.055,.055))
	for lobe in lobes:
		node.draw_colored_polygon(lobe,Color(.096,.096,.096))
	node.draw_set_transform(Vector2.ZERO)
	# Only the upward shoulder picks up a broken reflection from the spring.
	for i in range(1,rotated.size()):
		var a := rotated[i-1]
		var b := rotated[i]
		var light := clampf((a.dot(Vector2(.43,-.9))-20)/14,0,1)
		if light>0:
			node.draw_line(center+a,center+b,Color(1,1,1,.12*light*light),1.1,true)
