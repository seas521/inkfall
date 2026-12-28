extends "res://scripts/demos/fog_bay_playable_v91/cliff_rope.gd"
# Chapter-only anchor drawing; recorded tracks and ladder simulation are inherited.
const WALL_OFFSET=Vector2(10.,0.)
func point(y:float)->Vector2:
 return super.point(y)+WALL_OFFSET

func can_descend_from_bank() -> bool:
 if super.can_descend_from_bank():
  return true
 if held or cooldown > 0.0 or not level.player.is_on_floor():
  return false
 var feet: Vector2 = level.player.position + Vector2(6.5, 27)
 var lip_x := point(ANCHOR.y).x
 # The painted lip extends past the inland landing point. Match the visible
 # top rung so a player stopped beside it can still mount from above.
 return feet.x >= lip_x - 6.0 and feet.x <= lip_x + 17.0 and absf(feet.y - level.ground_y(feet.x)) < 5.0

func tick(dt:float)->bool:
 var was_mounting:=mounting
 var result:=super.tick(dt)
 if mounting and not was_mounting:transition_target+=WALL_OFFSET
 return result
func _draw()->void:
 if nodes.size()<2:return
 # Weathered anchor: lower end buried behind the sloping earth, exposed head
 # projects above it. Both ladder rails are separately lashed around the post.
 draw_colored_polygon(PackedVector2Array([
  Vector2(1317,348),Vector2(1311,327),Vector2(1312,323),
  Vector2(1315,325),Vector2(1318,322),Vector2(1322,324),
  Vector2(1324,344)
 ]),Color(.025,.025,.025))
 draw_line(Vector2(1318,326),Vector2(1321,343),Color(.065,.065,.065),.7,true)
 draw_line(Vector2(1315,324),Vector2(1318,330),Color(.005,.005,.005),1.,true)
 for k in 4:
  draw_polyline(PackedVector2Array([Vector2(1313+k*.5,333+k*2.),Vector2(1318+k*.4,335+k*2.),Vector2(1323+k*.25,332+k*2.)]),Color(.12,.12,.12),1.1,true)
 # Both rails now descend vertically from inside the cliff lip. Moving
 # their physical contact with the drawing removes the bracket-like corner.
 draw_set_transform(WALL_OFFSET)
 for side in [-1.,1.]:
  for i in LINKS:
   var a:Vector2=rail_center(i)+Vector2(side*(5.*cos(twist)+.4*sin(i*.45)),0)
   var b:Vector2=rail_center(i+1)+Vector2(side*(5.*cos(twist)+.4*sin((i+1)*.45)),0)
   var width:float=1.8+.25*sin(i*.61)+.16*sin(i*1.73)
   draw_line(a,b,Color(.04,.04,.04),width,true)
   if i%3==0:draw_line(a+Vector2(-.4,0),b+Vector2(.3,0),Color(.12,.12,.12),.5,true)
 # Worn wooden rungs: slight uneven ends and tilt, while foot spacing stays consistent.
 var y:float=ANCHOR.y+100.*TRACK_SCALE
 var index:=0
 while y<ANCHOR.y+LENGTH-3.:
  var p:=super.point(y)
  var slope:float=sin(index*2.7)*.7+sin(twist)*5.
  var a:=p+Vector2(-7.1,slope);var b:=p+Vector2(7.4,-slope)
  var outline:=PackedVector2Array([a+Vector2(-.6,-1.),a.lerp(b,.3)+Vector2(0,-1.2),b+Vector2(.3,-.8),b+Vector2(-.6,1.2),a+Vector2(.4,1.5)])
  draw_colored_polygon(outline,Color(.035,.035,.035))
  draw_line(a+Vector2(1.,-.6),b-Vector2(1.,.6),Color(.095,.095,.095),.5,true)
  for side in [-1.,1.]:draw_circle(p+Vector2(side*5.,-side*slope*.65),1.4,Color(.045,.045,.045),true,-1,true)
  y+=RUNG_PITCH;index+=1
 for spec in [Vector3(28.,-1.,2.),Vector3(76.,1.,2.5),Vector3(116.,-1.,2.)]:
  var p:=super.point(ANCHOR.y+spec.x)+Vector2(spec.y*5.,0.)
  draw_polyline(PackedVector2Array([p,p+Vector2(spec.y*spec.z,1.),p+Vector2(spec.y*(spec.z+.3),3.)]),Color(.09,.09,.09),.55,true)
