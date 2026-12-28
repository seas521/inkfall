extends "res://scripts/chapters/mine_pair_ladders.gd"
## The mine's registered turn-in/out poses and torso-stabilised gait,
## driven by the west shaft's world coordinates rather than a physics body.
const RUNG := 18.0
const DOWN_SPEED := 79.0
const UP_SPEED := 70.0

func mount(at:Vector2, x:float, upper:float, lower:float, down:bool, face:float)->void:
	physical_feet=at
	ladder_x=x
	top_y=upper
	bottom_y=lower
	from_top=down
	going_up=not down
	facing=face
	phase=0.
	_segment(Mode.ENTER,240 if down else 0,156 if down else 54)
	segment_duration=.68 if down else .5

func advance(dt:float, axis:float)->void:
	if mode==Mode.CLIMB:
		if absf(axis)<.1:return
		going_up=axis<0
		var old:=physical_feet.y
		physical_feet.y=clampf(old+axis*(UP_SPEED if going_up else DOWN_SPEED)*dt,top_y+33.,bottom_y-10.)
		phase=fposmod(phase-(physical_feet.y-old)/(RUNG*2.),1.)
		if going_up and physical_feet.y<=top_y+33.:
			_segment(Mode.EXIT,156,240)
			segment_duration=.68
		elif not going_up and physical_feet.y>=bottom_y-10.:
			_segment(Mode.EXIT,54,0)
		return
	segment_time=minf(segment_time+dt,segment_duration)
	var t:=segment_time/segment_duration
	source_frame=lerpf(frame_from,frame_to,t)
	physical_feet.x=lerpf(segment_from.x,ladder_x,smoothstep(0.,.38,t))
	if mode==Mode.ENTER:
		physical_feet.y=top_y+33.*smoothstep(0.,42.,198.-source_frame) if from_top else bottom_y-10.*smoothstep(36.,54.,source_frame)
	else:
		physical_feet.y=lerpf(segment_from.y,top_y if going_up else bottom_y,support_weight())
	if t>=1.:
		if mode==Mode.ENTER:
			mode=Mode.CLIMB
			phase=float(Master.DATA["loop_entry_top" if from_top else "loop_entry_mount"])/26.
		else:
			mode=Mode.NONE

func present(target)->void:
	apply_pose(target)
	target.feet=physical_feet+(target.feet-physical_feet)*.82
