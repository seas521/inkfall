extends Node2D
## Loose guy lines run from exposed roots to different depths in the opposite wall.
var rest := PackedVector2Array()
var nodes := PackedVector2Array()
var previous := PackedVector2Array()
var contact_ids:=PackedInt32Array()
var contact_targets:=PackedVector2Array()
var contact_grip:=PackedFloat32Array()
var pinned := PackedByteArray()
var ends := PackedInt32Array()
var length := PackedFloat32Array()
var weight := PackedFloat32Array()
var breaks := PackedFloat32Array()
var foothold := PackedInt32Array()
var load_position := 0.0
var load_weight := 0.0
var rip_age := -1.0
var rip_links := PackedInt32Array()
var rip_kick := 0.0

# A material coordinate on the strand touched by the cloak hem.
var hem_link:=-1
var hem_fraction:=0.0
var hem_side:=0
var hem_origin:=Vector2.ZERO
var hem_point:=Vector2.ZERO
var hem_strength:=0.0
var hem_peeling:=false
var hem_face:=Node2D.new()

# Keep the caught cells in material coordinates until the last stitch peels.
var caught_nodes:=PackedInt32Array()
var caught_offsets:=PackedVector2Array()
var caught_weights:=PackedFloat32Array()

func gather_cells() -> void:
	var frontier:=PackedInt32Array([ends[2*hem_link],ends[2*hem_link+1]])
	var seen:={}
	for ring in 4:
		var following:=PackedInt32Array()
		for n in frontier:
			if seen.has(n):continue
			seen[n]=true
			var offset:=nodes[n]-hem_origin
			if pinned[n] or offset.length()>27 or foothold.has(n):continue
			caught_nodes.append(n)
			caught_offsets.append(offset)
			caught_weights.append((1.0-smoothstep(4,32,offset.length()))*(1.0-.09*ring))
			for j in length.size():
				if ends[2*j]==n:following.append(ends[2*j+1])
				elif ends[2*j+1]==n:following.append(ends[2*j])
		frontier=following

func release_hem() -> void:
	caught_nodes.clear()
	caught_offsets.clear()
	caught_weights.clear()
	hem_link=-1
	hem_strength=0
	hem_peeling=false
	hem_face.queue_redraw()

func follow_hem(left:Vector2,right:Vector2,dt:float) -> Vector2:
	var edges:=[left,right]
	if hem_link<0:
		var nearest:=1.6*1.6
		for j in length.size():
			var a:=nodes[ends[j*2]]
			var b:=nodes[ends[j*2+1]]
			var d:=b-a
			if d.length_squared()<.01:continue
			for side in 2:
				var t:=clampf((edges[side]-a).dot(d)/d.length_squared(),0,1)
				var hit:=a+d*t
				var distance:=hit.distance_squared_to(edges[side])
				if distance<nearest:
					nearest=distance
					hem_link=j
					hem_fraction=t
					hem_side=side
					hem_origin=hit
					hem_point=hit
		if hem_link<0:return Vector2.ZERO
		gather_cells()
	var lip:Vector2=edges[hem_side]
	var stretch:=lip.distance_to(hem_origin)
	if stretch>27:hem_peeling=true
	hem_strength=move_toward(hem_strength,0 if hem_peeling else 1,dt*(1.65 if hem_peeling else 10.0))
	if hem_strength<=0:
		release_hem()
		return Vector2.ZERO
	var inward:=lip.direction_to(edges[1-hem_side])
	# As the bond unzips its contact patch slides back to the very edge.
	var seated:=lip+inward*2.5*hem_strength
	var free:=nodes[ends[hem_link*2]].lerp(nodes[ends[hem_link*2+1]],hem_fraction)
	hem_point=free.lerp(seated,smoothstep(0,.68,hem_strength))
	hem_face.queue_redraw()
	return hem_origin.direction_to(lip)*maxf(0,stretch-7)*.72*hem_strength

func hem_patch() -> void:
	if hem_link<0:return
	# Only the last few fibres touching the cloth come forward.
	var a:=nodes[ends[hem_link*2]]
	var b:=nodes[ends[hem_link*2+1]]
	var reach:=2.7*hem_strength
	var points:=PackedVector2Array([hem_point.move_toward(a,reach),hem_point,hem_point.move_toward(b,reach)])
	hem_face.draw_polyline(points,Color(.70,.70,.70,.64*hem_strength),.62,true)

func join(a:int,b:int,thickness:float) -> void:
	ends.append(a)
	ends.append(b)
	length.append(rest[a].distance_to(rest[b])*1.008)
	weight.append(thickness)
	breaks.append(INF)

func configure(left:Vector2,wall_x:Callable,root_point:Callable) -> void:
	z_index=0
	hem_face.z_index=9
	add_child(hem_face)
	hem_face.draw.connect(hem_patch)
	var right:=Vector2(wall_x.call(left.y),left.y)
	var rng:=RandomNumberGenerator.new()
	rng.seed=80531
	# The oldest tie runs from a root on the left to a crack in the far wall.
	# Later strands share its off-centre junction and fan down into the shaft.
	var junctions:=[left.lerp(right,.37)+Vector2.DOWN*13,
		left.lerp(right,.57)+Vector2.DOWN*22,left.lerp(right,.72)+Vector2.DOWN*11]
	for junction:Vector2 in junctions:
		rest.append(junction)
		pinned.append(0)
	join(0,1,.71)
	join(1,2,.66)
	var spokes:Array[PackedInt32Array]=[]
	var root_pins:=[Vector2(131,105),Vector2(134,111),Vector2(114,117),Vector2(119,124),Vector2(98,115)]
	var depths:=[0,0,0,0,0,56,38,24,11,-48,-26,-9]
	for ray in depths.size():
		var side:=left if ray<5 else right
		var anchor:=side+Vector2((-1 if ray<4 else 1)*rng.randf_range(1,13),depths[ray])
		if ray<5:anchor=root_point.call(root_pins[ray])
		else:anchor.x=float(wall_x.call(anchor.y))+2.5
		var start:int=[0,0,1,1,0,1,2,1,2,2,2,2][ray]
		var hub:=rest[start]
		var ids:=PackedInt32Array([start])
		for part in range(1,13):
			var t:=part/12.0
			if part<12:t+=rng.randf_range(-.025,.025)
			var p:=hub.lerp(anchor,t)+Vector2.DOWN*sin(t*PI)*rng.randf_range(1.8,3.2)
			ids.append(rest.size())
			rest.append(p)
			pinned.append(int(part==12))
			join(ids[part-1],ids[part],rng.randf_range(.48,.78))
		spokes.append(ids)
	foothold=spokes[0].duplicate()
	foothold.reverse()
	foothold.append_array(PackedInt32Array([1,2]))
	foothold.append_array(spokes[-1].slice(1))
	for ray in spokes.size():
		var next:=(ray+1)%spokes.size()
		for part in range(2,12):
			if rng.randf()<.15:continue
			var a:=spokes[ray][part]
			var b:=spokes[next][clampi(part+rng.randi_range(-1,1),1,11)]
			if rest[a].distance_to(rest[b])>96:continue
			var mid:=rest[a].lerp(rest[b],rng.randf_range(.36,.63))
			mid+=mid.direction_to(rest[spokes[ray][0]])*rng.randf_range(1,3)
			var index:=rest.size()
			rest.append(mid)
			pinned.append(0)
			join(a,index,.4)
			join(index,b,.4)
	# A loose upper guy grows out of the root lacing and rises towards the
	# upper wall fixing. Its middle can brush a sleeve above the walking mesh.
	var last:=spokes[1][10]
	var start_point:=rest[last]
	var tip:=spokes[9][-1]
	var previous_lace:=-1
	for part in range(1,22):
		var t:=part/22.0
		var index:=rest.size()
		rest.append(start_point.lerp(rest[tip],t)+Vector2.DOWN*sin(PI*t)*9)
		pinned.append(0)
		join(last,index,.62)
		# A loose row of cells hangs below the guy. The cross ties pass
		# the hem load down into the sheet as the loose row straightens.
		if part%2==1:
			var lace:=rest.size()
			rest.append(rest[index]+Vector2(-3,6+3*sin(t*PI*3)))
			pinned.append(0)
			join(index,lace,.4)
			if previous_lace>=0:join(previous_lace,lace,.4)
			previous_lace=lace
			if part in [5,11,17]:join(lace,spokes[9][clampi(part-8,1,11)],.4)
		if part in [6,12,17]:join(index,spokes[9][clampi(part-9,1,11)],.38)
		last=index
	join(last,tip,.62)
	nodes=rest.duplicate()
	previous=rest.duplicate()

func support_y(x:float) -> float:
	for i in range(1,foothold.size()):
		var a:=nodes[foothold[i-1]]
		var b:=nodes[foothold[i]]
		if x<=b.x:return lerpf(a.y,b.y,clampf((x-a.x)/maxf(.01,b.x-a.x),0,1))
	return nodes[foothold[-1]].y

func contact_near(foot:Vector2,other:int,occupied:Array) -> int:
	var best:=-1
	var nearest:=INF
	for i in nodes.size():
		# The lower crossed threads lift out of the sheet; the load-bearing
		# edge still supports the character when the foot settles.
		if pinned[i] or i==other or occupied.has(i) or foothold.has(i):continue
		var dist:=nodes[i].distance_squared_to(foot)
		if dist<nearest:
			best=i
			nearest=dist
	return best

func press(x:float,speed:float) -> void:
	for i in nodes.size():
		if not pinned[i]:previous[i].y-=speed/60.0*exp(-pow((nodes[i].x-x)/15,2))

func tear(x:float,speed:float) -> void:
	rip_age=0
	load_weight=0
	rip_kick = clampf(speed*.012, 1.8, 6.8)
	var impact_y := support_y(x)
	press(x,speed*.42)
	for j in length.size():
		var a:=nodes[ends[j*2]]
		var b:=nodes[ends[j*2+1]]
		if (a.x-x)*(b.x-x)<=0:
			breaks[j] = .008 + minf(.14,absf((a.y+b.y)*.5-impact_y)*.0021)
			rip_links.append(j)

func release_broken_threads(dt: float) -> void:
	rip_age += dt
	for i in range(rip_links.size()-1,-1,-1):
		var j := rip_links[i]
		if rip_age < breaks[j]:
			continue
		var a := ends[j*2]
		var b := ends[j*2+1]
		# Each cut end springs back along its own strand, starting from the
		# stretched pose under the stone. The anchor points never move.
		var fibre := nodes[a].direction_to(nodes[b]) * rip_kick * (.65+.43*weight[j])
		if not pinned[a]: previous[a] += fibre - Vector2.DOWN*rip_kick*.20
		if not pinned[b]: previous[b] -= fibre + Vector2.DOWN*rip_kick*.20
		rip_links.remove_at(i)

func tick(dt:float) -> void:
	var torn := rip_age>=0.0
	var inertia := .958
	if torn:
		release_broken_threads(dt)
		inertia = lerpf(.984,.966,smoothstep(1.4,3.7,rip_age))
	for i in nodes.size():
		if pinned[i]:continue
		var p:=nodes[i]
		var tension:=(rest[i]-p)*12.0
		if torn:
			var draft := sin(rip_age*1.8+rest[i].y*.053)*11.0 + sin(rip_age*3.1+rest[i].x*.028)*5.0
			tension = Vector2(draft*smoothstep(1.0,2.4,rip_age),260.0)
		var local_load:=exp(-pow((p.x-load_position)/16,2))*load_weight
		nodes[i]+=(p-previous[i])*inertia+(tension+Vector2.DOWN*(52+local_load*105))*dt*dt
		previous[i]=p
	for pass_index in 5:
		for j in length.size():
			if rip_age>=breaks[j]:continue
			var a:=ends[j*2]
			var b:=ends[j*2+1]
			var d:=nodes[b]-nodes[a]
			var stretch:=1.0-length[j]/maxf(.01,d.length())
			if stretch<=0:continue
			if not pinned[a]:nodes[a]+=d*stretch*(1. if pinned[b] else .5)
			if not pinned[b]:nodes[b]-=d*stretch*(1. if pinned[a] else .5)
		# Lift a material point and allow its neighbouring cells to redistribute
		# tension before the next solver pass. A released point keeps its velocity.
		for i in contact_ids.size():
			var n:=contact_ids[i]
			var move:=(contact_targets[i]-nodes[n]).limit_length(4.0)*(.55*contact_grip[i])
			nodes[n]+=move
			previous[n]+=move*.84
		if hem_link>=0:
			# Lift the connected pocket, leaving the outer cells trailing.
			# Lower grips let go first as the contact unzips at the hem.
			var travel:=hem_point-hem_origin
			for i in caught_nodes.size():
				var n:=caught_nodes[i]
				var w:=caught_weights[i]
				var grip:=smoothstep((1-w)*.65,1.0,hem_strength)
				var offset:=caught_offsets[i]
				var lift:=minf(maxf(0,offset.y)*.70,absf(travel.x)*.34)
				var target:=hem_origin+offset+travel*w-Vector2.DOWN*lift
				var shift:=(target-nodes[n]).limit_length(3)*grip*.48
				nodes[n]+=shift
				previous[n]+=shift*.82
			# Carry tension into each side using its own remaining material length.
			for side in 2:
				var n:=ends[hem_link*2+side]
				if pinned[n]:continue
				var d:=hem_point-nodes[n]
				var span:=length[hem_link]*(hem_fraction if side==0 else 1.0-hem_fraction)
				var move:=d.normalized()*maxf(0,d.length()-span)*.52*hem_strength
				nodes[n]+=move
				previous[n]+=move*.72
	queue_redraw()

func _draw() -> void:
	for j in length.size():
		if rip_age>=breaks[j]:continue
		var a:=nodes[ends[j*2]]
		var b:=nodes[ends[j*2+1]]
		var slack:=maxf(0,length[j]-a.distance_to(b))
		var sag:=minf(3.4,sqrt(slack*length[j])*.36)
		var quarter:=Vector2.DOWN*sag*.75
		var points:=PackedVector2Array([a,a.lerp(b,.25)+quarter,(a+b)*.5+Vector2.DOWN*sag,a.lerp(b,.75)+quarter,b])
		var sheen:=.18+.30*weight[j]+.12*sin(rest[ends[j*2]].x*.096)
		if j==hem_link:
			points=PackedVector2Array([a,hem_point,b])
		draw_polyline(points,Color(.72,.72,.72,sheen),weight[j],true)
