extends RefCounted
## Heightfield on a deforming leaf. +X runs along the blade, +Z toward
## the camera. Y is measured downwards, as in the side-view controller.
const Blade := preload("cup_blade.gd")
const NX := 49
const NZ := 11
const MID := 5
const COUNT := NX*NZ
const UNIT := 6.0 # effective wetted rows for coupling back to the rib
const DZ := 12.0
var lower: bool
var start: float
var dx: float
var h := PackedFloat32Array()
var floor_y := PackedFloat32Array()
var head := PackedFloat32Array()
var qx := PackedFloat32Array()
var qz := PackedFloat32Array()
var displacement := PackedFloat32Array()
var mean := PackedFloat32Array()
var base := PackedFloat32Array()
var ridge := PackedFloat32Array()
var rear := PackedFloat32Array()
var wet_span := PackedFloat32Array()
var initialized := false
# Reflection transport follows the sustained surface current, separated
# from pressure pulses and dry-cell clipping at the solver rate.
var surface_depth := PackedFloat32Array()
var level := PackedFloat32Array()
var drift := PackedVector2Array()
var drained := 0.0

func _init(small: bool) -> void:
	lower = small
	start = 1040 if lower else 782
	dx = 10 if lower else 12
	drift.resize(COUNT)
	for field in [h,surface_depth,level,floor_y,head,qx,qz,displacement]:
		field.resize(COUNT)
	for line in [mean,base,ridge,rear,wet_span]:
		line.resize(NX)

func column(x: float) -> int:
	return clampi(roundi((x-start)/dx),0,NX-1)

func geometry(leaf: Blade, centre: Vector3, radius: float, boot: Vector2, speed: float, grounded: bool) -> void:
	for i in NX:
		var x := start+i*dx
		ridge[i] = leaf.top(x,lower)
		base[i] = ridge[i] if lower else leaf.trough(x)
		rear[i] = leaf.back(x,lower)
		var on_leaf := grounded and absf(boot.y-ridge[i])<23
		var leg := (x-boot.x)**2
		var shell := radius*radius-(x-centre.x)**2
		for row in NZ:
			var k := i+row*NX
			var z := (row-MID)*DZ
			var bank := (z/60.0)**2
			var bed := base[i]-(9.0 if lower else 18.0)*bank-19.0*bank*bank
			var obstruction := 0.0
			# Intersect each vertical water column with the rolling sphere.
			# The ball rests in the groove. Water must skirt the immersed cap.
			var cut := shell-(z-centre.z)**2
			if not lower and cut>0:
				var r := sqrt(cut)
				var gap := ridge[i]-(centre.y+r)
				var submerged := clampf((h[k]+displacement[k]-gap+3)/9,0,1)
				obstruction = (ridge[i]-centre.y+r)*submerged
				qx[k] += (leaf.rolling*.17-qx[k])*.09*submerged
			if on_leaf and leg+z*z<460:
				var foot := 1.0-(leg+z*z)/460
				obstruction = maxf(obstruction,31*foot)
				qx[k] += (speed*.32-qx[k])*.10*foot
			displacement[k] = lerpf(displacement[k],obstruction,.42)
			floor_y[k] = bed-displacement[k]
			if not initialized:
				h[k] = maxf(0,floor_y[k]-(706 if lower else 442))
				surface_depth[k] = h[k]
			head[k] = floor_y[k]-h[k]
	initialized = true

func step(dt: float) -> void:
	# Staggered pressure/drag step. Each edge is shared, so any water
	# leaving one cell enters its neighbour, even at a moving shoreline.
	var drag := exp(-dt*8)
	var relax := 1.-exp(-dt*19)
	var advect := 1.-exp(-dt*7)
	# Gravity accelerates only the part of each water column above the
	# common sill. Bound the wave speed at deep cells for the 120 Hz step.
	var gx := dt*11200./(dx*dx)
	var gz := dt*11200./(DZ*DZ)
	for k in COUNT:
		if k%NX<NX-1:
			var right := k+1
			var diff := head[right]-head[k]
			var sill := minf(floor_y[k],floor_y[right])
			var wet := clampf(sill-minf(head[k],head[right]),0,30)
			qx[k] = (qx[k]+gx*diff*wet)*drag if wet>0 else 0.
		if k<COUNT-NX:
			var front := k+NX
			var diff := head[front]-head[k]
			var sill := minf(floor_y[k],floor_y[front])
			var wet := clampf(sill-minf(head[k],head[front]),0,30)
			qz[k] = (qz[k]+gz*diff*wet)*drag if wet>0 else 0.
	for k in COUNT:
		if k%NX<NX-1:
			var amount := clampf(qx[k]*dt,-h[k+1],h[k])
			h[k] -= amount
			h[k+1] += amount
			qx[k] = amount/dt
		if k<COUNT-NX:
			var amount := clampf(qz[k]*dt,-h[k+NX],h[k])
			h[k] -= amount
			h[k+NX] += amount
			qz[k] = amount/dt
		# A parcel first breaks up into spray. The reflected surface describes
		# the body of water beneath that spray, not individual packet spikes.
		surface_depth[k] = lerpf(surface_depth[k],h[k],relax)
		var flow := Vector2(qx[k],qz[k]).limit_length(125)
		drift[k] = drift[k].lerp(flow,advect)
		level[k] = floor_y[k]-surface_depth[k]
		if lower:
			var lost := h[k]*dt*1.32
			h[k] -= lost
			drained += lost

# Foreshorten the depth of the upper cup around a common datum.
# Use a single transform for the whole basin, independent of local slope.
func projected(k: int) -> float:
	return level[k] if lower else 480.+(level[k]-480.)*.76

func spill(i: int, crest: float, limit: float, dt: float) -> float:
	# The near rim draws from three neighbouring faces. A stone sitting
	# over the outlet can never seal both shoulders of the groove.
	var demand := 0.
	var share := PackedFloat32Array()
	share.resize(15)
	for j in 15:
		var k := (6+j/5)*NX+i+j%5-2
		if displacement[k]>8.:
			continue
		var above := maxf(0,crest-floor_y[k]+h[k])
		share[j] = minf(h[k],dt*32.*above*sqrt(above))
		demand += share[j]
	if demand<=0:
		return 0.
	# Share the limited rim capacity across the outlet instead of
	# emptying cells in scan order, which creates alternating jets.
	var fraction := minf(1.,limit/demand)
	for j in 15:
		h[(6+j/5)*NX+i+j%5-2] -= share[j]*fraction
	return demand*fraction

func inject(x: float, z: float, volume: float, velocity: Vector2) -> void:
	# A falling sheet covers several cells at impact. A symmetric footprint
	# distributes all of its volume without driving a single cell dry.
	var spread := clampf(velocity.y*.016,0,10)
	_land(x,z,volume*.44,velocity)
	for side in [-1.,1.]:
		_land(x+side*spread,z,volume*.14,velocity)
		_land(x,z+side*spread,volume*.14,velocity)

func _land(x: float, z: float, volume: float, velocity: Vector2) -> void:
	var u := clampf((x-start)/dx,0,NX-1.001)
	var v := clampf(z/DZ+MID,0,NZ-1.001)
	var origin := int(u)+NX*int(v)
	for j in 2:
		for i in 2:
			var amount := volume*(1-absf(u-int(u)-i))*(1-absf(v-int(v)-j))
			var k := origin+i+j*NX
			h[k] += amount
			var impulse := amount*minf(14,velocity.y*.019)
			qx[k] += impulse+amount*velocity.x*.04
			qz[k] += impulse
			if k>=NX: qz[k-NX] -= impulse
			if k%NX>0: qx[k-1] -= impulse

func summarize() -> void:
	for i in NX:
		# The dry column inside a solid is not a wave peak. Continue the
		# two wet shoulders across the occluded region for interpolation.
		var mid := MID*NX+i
		if displacement[mid]>.1:
			var span_cells := 1
			while span_cells<MID and displacement[mid+span_cells*NX]>.1:
				span_cells += 1
			var extent := span_cells*NX
			for row in range(1-span_cells,span_cells):
				var k := mid+row*NX
				var across := lerpf(level[mid-extent],level[mid+extent],.5+.5*row/span_cells)
				level[k] = lerpf(across,level[k],smoothstep(.1,3.,surface_depth[k]))
		var total := 0.0
		var span := 0.0
		for row in NZ:
			var k := i+row*NX
			total += h[k]
			if h[k]>.12:
				span = maxf(span,h[k]+displacement[k]*.15)
		mean[i] = total/UNIT
		wet_span[i] = span

func kick(x: float, impulse: float) -> void:
	var i := clampi(column(x),1,NX-2)
	for row in range(MID-1,MID+2):
		var k := row*NX+i
		qx[k-1] -= impulse
		qx[k] += impulse
		qz[k-NX] -= impulse
		qz[k] += impulse
