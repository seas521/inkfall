extends Node2D
# The original one-way wooden drying rack, around the approved V93 boat.
# Physics remains in the bay's world; only drawing goes into its actor buffer.
const Manifest=preload("res://scripts/actors/hood_actor_manifest.gd")
const Pose=preload("res://scripts/actors/actor_pose_state.gd")
const Actor=preload("res://scripts/demos/c_zone_debug/hood_river_actor.gd")
const BEAMS=[Vector2(32,170),Vector2(205,255)]
const TOP=465.
const MASK=8
const INK=Color(.012,.012,.012)
var level
var time:=-1.
var total:=1.
var snap:=.1
var start_t:=0.
var corner:=Vector2.ZERO
var side:=1.
var from_feet:=Vector2.ZERO
var end_feet:=Vector2.ZERO
var v0:=Vector2.ZERO
var bridge_left:=0.
var bridge_total:=0.
var bridge_start:=0
var cooldown:=0.
var jumped_from_boat:=false
var visuals:Node2D
var climbs_started:=0
var climbs_finished:=0

func _ready()->void:
 for span in BEAMS:
  var body:=StaticBody2D.new();body.collision_layer=MASK;body.collision_mask=0
  var shape:=CollisionShape2D.new();var box:=RectangleShape2D.new();box.size=Vector2(span.y-span.x,5.)
  shape.shape=box;shape.position=Vector2((span.x+span.y)*.5,TOP+2.5)
  shape.one_way_collision=true;shape.one_way_collision_margin=1.
  body.add_child(shape);add_child(body)
 visuals=Node2D.new();visuals.name="original_wooden_rack";visuals.z_index=1
 visuals.draw.connect(_draw_rack);level.live_view.add_child(visuals)
 level.actor.load_group("climb")
 reset()

func reset()->void:
 time=-1.;bridge_left=0.;cooldown=.25;jumped_from_boat=false
 level.player.collision_mask=3|MASK

func active()->bool:return time>=0.

func observe_support()->void:
 if level.player.is_on_floor() or level.is_riding():jumped_from_boat=level.is_riding()
 # The base ladder restores its own mask. Rack collisions remain regional.
 if not level.cliff_rope.held:level.player.collision_mask|=MASK

func scale_value()->float:
 # Match the exact half-scale actor after the regional Pose.apply override.
 return Actor.DISPLAY_SCALE*Pose.HOOD_VISUAL_SCALE*.5

func clip_point(point:Array)->Vector2:
 return corner+Vector2(-side*float(point[0]),float(point[1]))*scale_value()

func clip_feet(frame:float)->Vector2:
 var data:Dictionary=Manifest.CLIPS["climb"]
 var points:Array=data.get("lead_feet",[])
 if points.is_empty():return clip_point(data["start_feet"])
 var at:float=clampf(frame,0.,float(points.size()-1))
 var i:=int(floor(at));var j:=mini(i+1,points.size()-1)
 return clip_point([lerpf(points[i][0],points[j][0],at-i),lerpf(points[i][1],points[j][1],at-i)])

func feet()->Vector2:
 var data:Dictionary=Manifest.CLIPS["climb"]
 var hang:=clip_feet(float(data.get("lead_frames",0)))
 if time<snap:
  var duration:=maxf(bridge_total+snap-start_t,.08)
  var elapsed:float=bridge_total-bridge_left+time-start_t
  var s:=clampf(elapsed/duration,0.,1.)
  return from_feet*(2.*s*s*s-3.*s*s+1.)+v0*duration*(s*s*s-2.*s*s+s)+hang*(-2.*s*s*s+3.*s*s)
 return hang.lerp(end_feet,smoothstep(0.,1.,(time-snap)/maxf(total-snap,.1)))

func root_point()->Vector2:
 if bridge_left>0.:return feet()
 if time>=snap:return corner
 var data:Dictionary=Manifest.CLIPS["climb"]
 return corner+feet()-clip_feet(time/total*float(int(data.frames)-1))

func try_begin()->bool:
 if active() or cooldown>0. or not jumped_from_boat:return false
 if level.player.is_on_floor() or level.is_riding() or level.death_time>0.:return false
 if level.fan_owned or level.dragging or level.fan_swing>0. or level.cliff_rope.held:return false
 if level.player.velocity.y< -240. or level.player.velocity.y>230.:return false
 var p:Vector2=level.player.position+Vector2(6.5,27)
 if p.y<TOP+15. or level.player.position.y>TOP+22.5 or level.player.position.y<TOP-20.:return false
 var direction:=Input.get_axis("move_left","move_right")
 side=signf(direction) if direction!=0. else level.facing
 # Beam catch, matching river_controller._find_rack_climb; the mast slot is
 # physically open and cannot be grabbed or used as an invisible platform.
 var data:Dictionary=Manifest.CLIPS["climb"]
 var found:=false
 for span in BEAMS:
  if p.x<span.x+7. or p.x>span.y-7.:continue
  corner=Vector2(p.x+side*7.,TOP)
  end_feet=clip_point(data["end_feet"])
  if end_feet.x>=span.x+4. and end_feet.x<=span.y-4.:found=true;break
 if not found:return false
 from_feet=p;v0=level.player.velocity.limit_length(130.)
 total=float(data.frames)/float(data.fps);snap=float(data.lead_frames)/float(data.fps)
 var lead:=0;bridge_total=0.;bridge_left=0.
 var air:=String(level.actor.current_clip)
 var from_air:Dictionary=data.get("from_air",{})
 if from_air.has(air):
  var table:Array=from_air[air];lead=int(table[clampi(level.actor.current_frame_index,0,table.size()-1)])
 var bridge:Dictionary=Manifest.CLIPS.get("grab_bridge",{})
 if bridge.has("bridge_start") and Dictionary(bridge.bridge_start).has(air):
  var table:Array=bridge.bridge_start[air];var leads:Array=bridge.bridge_lead[air]
  var at:=clampi(level.actor.current_frame_index,0,table.size()-1)
  bridge_start=int(table[at]);lead=int(leads[at]);bridge_total=float(bridge.bridge_frames)/float(bridge.fps);bridge_left=bridge_total
 start_t=float(lead)/float(int(data.frames)-1)*total;time=start_t
 level.facing=side;level.player.velocity=Vector2.ZERO;level.player.collision_mask=0
 level.jump_grace=0.;level.dragging=false;climbs_started+=1
 return true

func tick(dt:float)->bool:
 cooldown=maxf(0.,cooldown-dt)
 if not active():return false
 if bridge_left>0.:bridge_left=maxf(0.,bridge_left-dt)
 else:time+=dt
 var direction:=Input.get_axis("move_left","move_right")
 if bridge_left<=0. and time<snap+.5 and direction*side< -.5:
  level.player.position=feet()-Vector2(6.5,27)
  level.player.velocity=Vector2(-side*20.,30.)
  time=-1.;cooldown=.45;level.player.collision_mask=3|MASK;return true
 if time>=total:
  level.player.position=end_feet-Vector2(6.5,27);level.player.velocity=Vector2.ZERO
  time=-1.;cooldown=.45;level.player.collision_mask=3|MASK;jumped_from_boat=false
  climbs_finished+=1
  return true
 level.player.position=feet()-Vector2(6.5,27);level.player.velocity=Vector2.ZERO
 return true

func present(dt:float)->void:
 var grab:=-1
 if bridge_left>0. and bridge_total>0.:
  var data:Dictionary=Manifest.CLIPS["grab_bridge"]
  grab=bridge_start+mini(int((1.-bridge_left/bridge_total)*int(data.bridge_frames)),int(data.bridge_frames)-1)
 level.pose.apply({"feet":root_point(),"velocity":Vector2.ZERO,"grounded":false,"facing":side,"action":Pose.ACTION_CLIMB,"action_progress":clampf(time/total,0.,1.),"grab_frame":grab,"monochrome":true,"visual_scale":Pose.HOOD_VISUAL_SCALE*.5,"fog_blur":.7})
 level.actor.sync_pose(dt,level.pose);level.fan.visible=false

func _beam(a:Vector2,b:Vector2,width:float)->void:
 var n:=Vector2(-(b-a).y,(b-a).x).normalized()*width*.5
 visuals.draw_colored_polygon(PackedVector2Array([a+n,b+n*.92,b-n,a-n*1.08]),INK)

func _draw_rack()->void:
 # Weathering stays below the registered one-way top. No upper rail across
 # the current boat's mast; both planks terminate at its real clearance slot.
 for span in BEAMS:
  visuals.draw_colored_polygon(PackedVector2Array([Vector2(span.x,TOP),Vector2(span.y,TOP),Vector2(span.y-1.,TOP+5.),Vector2(span.x+1.,TOP+5.5)]),INK)
 _beam(Vector2(38,TOP+3),Vector2(45,level.ground_y(45)+3),5.)
 _beam(Vector2(249,TOP+3),Vector2(245,level.ground_y(245)+3),4.)
 _beam(Vector2(40,TOP+29),Vector2(70,TOP+4),3.)
 _beam(Vector2(245,TOP+35),Vector2(218,TOP+4),3.)
 for x in [39.,248.]:
  for i in 3:visuals.draw_line(Vector2(x-3.,TOP+5.+i*1.6),Vector2(x+3.,TOP+4.+i*1.6),Color(.07,.07,.07),.65,true)
