extends "../dew_leaf/blade.gd"
## Share the loaded trough with the foot/fruit supports and the water pass.
## While unloaded the rolled lip retains its original side-view silhouette.
var lower_load := PackedFloat32Array()

# Sample the immutable silhouettes once. Elastic offsets are still
# evaluated at the current x, including the actor and stone contacts.
static var profiles: Array[PackedFloat32Array] = []

func _init() -> void:
	if not profiles.is_empty():
		return
	for outline in [RIDGE, SMALL, BACK, SMALL_BACK, KEEL, SMALL_KEEL]:
		var line := PackedFloat32Array()
		for i in 482:
			line.append(curve(outline,660+2*i))
		profiles.append(line)

func _sample(line: int, x: float) -> float:
	var u := clampf((x-660)*.5,0,480)
	var i := int(u)
	return lerpf(profiles[line][i],profiles[line][i+1],u-i)

func back(x: float, lower: bool) -> float:
	if lower:
		return _sample(3,x)+small.at(x)*.84
	var edge := smoothstep(0,135,minf(x-686,1525-x))
	return _sample(2,x)+lerpf(rib.at(x),curl.at(x),edge)

func step(dt: float, x: float, on_top: bool, on_small: bool, depths: PackedFloat64Array, stream: float, right_stream := 0.0) -> void:
	super(dt,x,on_top,on_small,depths,stream*.72,right_stream*.72)
	# The lower leaf also carries the mass of water left behind when
	# the stream moves away. Couple it back through the local vein.
	if lower_load.is_empty():
		return
	for i in small.v.size():
		var column := (small.first+small.pitch*i-1040)/10
		if column>=0 and column<lower_load.size()-1:
			var j := int(column)
			var load_y := lerpf(lower_load[j],lower_load[j+1],column-j)
			small.v[i] += dt*83*.56*load_y

func trough(x: float) -> float:
	return 481-.00055*(x-PIVOT)**2+bend(x)

func top(x: float, lower := false) -> float:
	if lower:
		return _sample(1,x)+small_bend(x)
	var y := _sample(0,x)
	if angle<=.032 and angle>=-.08:
		return y+bend(x)
	var right := smoothstep(.032,.123,angle)*smoothstep(978,1150,x)*(1-smoothstep(1334,1440,x))
	var left := smoothstep(.08,.175,-angle)*smoothstep(801,933,x)*(1-smoothstep(1155,1220,x))
	return lerpf(y,481-.00055*(x-PIVOT)**2,right+.53*left)+bend(x)

func underside(x: float, lower := false) -> float:
	if lower:
		return _sample(5,x)+small.at(x)*(1-.21*exp(-pow((x-1316)/119,2)))
	var edge := .43*smoothstep(0,155,minf(x-686,1525-x))
	var y := _sample(4,x)+lerpf(rib.at(x),curl.at(x),edge)
	if x>1160 and x<1470:
		var folded := smoothstep(1160,1250,x)*(1-smoothstep(1380,1470,x))
		y = maxf(y,top(x)+folded*22)
	return y
