extends SceneTree
# Run godot --headless -s tools/westworks/bake_pair.gd after editing the
# registered mine masks or stair profile. No pixel tracing during play.
const Room=preload("res://scripts/chapters/mine_cart_pair_room.gd")
const Output="res://assets/art/descent/mine-pair-v3/walkable.res"
var room:=Room.new()
const ORIGIN=Room.ORIGIN
const STAIR_END=Room.STAIR_END
const LOWER_Y=Room.LOWER_Y
const Scenery=Room.Scenery
var terrain_bits:BitMap
var terrain_image:Image
func floor_y(x:float)->float:
 return room.floor_y(x)
func _initialize()->void:
 terrain_image=Scenery.FRONT.get_image()
 _terrain_collision()
 var heights:=PackedInt32Array()
 for x in range(280,911):heights.append(roundi(lower_floor_y(ORIGIN.x+x)))
 var data:=Resource.new()
 data.set_meta("floor",heights)
 var shapes:Array[PackedVector2Array]=[]
 for body in room.bodies:shapes.append(body.get_child(0).polygon)
 data.set_meta("lower",shapes.pop_back())
 data.set_meta("banks",shapes)
 var result:=ResourceSaver.save(data,Output,ResourceSaver.FLAG_COMPRESS)
 print("Bake ",result," banks ",shapes.size()," heights ",heights.size())
 room.free()
 quit(result)
func lower_floor_y(x:float)->float:
 if terrain_image==null:return LOWER_Y
 var px:=clampi(roundi(x-ORIGIN.x),280,910)
 for y in range(940,799,-1):
  if terrain_bits!=null and not terrain_bits.get_bit(px,y):return ORIGIN.y+float(y+1)
 return LOWER_Y
func _terrain_collision()->void:
 # Art contains signs, ladders, posts and beams as well as geology. Never
 # turn their dark pixels into walking-plane collisions. Only banks below
 # their walking surface and the lower terrain can contribute solid rock.
 var envelope:=BitMap.new();envelope.create_from_image_alpha(terrain_image,.40)
 envelope.grow_mask(20,Rect2i(Vector2i.ZERO,terrain_image.get_size()))
 var original:=Scenery.SOURCE.get_image()
 var bitmap:=BitMap.new();bitmap.create(terrain_image.get_size())
 for y in terrain_image.get_height():
  for x in terrain_image.get_width():
   if envelope.get_bit(x,y) and original.get_pixel(x,y).get_luminance()<.15:bitmap.set_bit(x,y,true)
 var geology:=BitMap.new();geology.create(terrain_image.get_size())
 for y in terrain_image.get_height():
  for x in terrain_image.get_width():
   if not bitmap.get_bit(x,y):continue
   var world:=ORIGIN+Vector2(x,y)
   var bank:=world.x< -410.0 or world.x>=STAIR_END
   var lower_decoration:=x>=240 and x<850 and y>=800 and y<880
   if ((bank and world.y>=floor_y(world.x)) or y>=800) and not lower_decoration:
    geology.set_bit(x,y,true)
 terrain_bits=geology
 # The lower walking edge needs a continuous support plane. Simplifying
 # ink pixels into rock polygons creates tiny re-entrant vertices that
 # can pin the capsule after a slow pickup/throw, despite a flat normal.
 # Keep the source bitmap for visual/ladder registration; recess only the
 # collision seam, and cover it with a gently sampled one-way surface.
 var collision:BitMap=geology.duplicate()
 for x in range(250,927):
  var top:=roundi(lower_floor_y(ORIGIN.x+x)-ORIGIN.y)
  for y in range(maxi(800,top-10),mini(941,top+10)):collision.set_bit(x,y,false)
 for polygon:PackedVector2Array in collision.opaque_to_polygons(Rect2i(Vector2i.ZERO,terrain_image.get_size()),3.0):
  var area:=0.0
  for i in polygon.size():area+=polygon[i].cross(polygon[(i+1)%polygon.size()])
  if absf(area)<700:continue
  var world:=PackedVector2Array()
  for point in polygon:world.append(ORIGIN+point)
  room._solid(world,false,true)
 var lower_top:=PackedVector2Array()
 for px in range(250,927,12):
  var at_x:float=ORIGIN.x+px
  var at_y:float=(lower_floor_y(at_x-6)+lower_floor_y(at_x)+lower_floor_y(at_x+6))/3.0
  lower_top.append(Vector2(at_x,at_y))
 var lower_shape:=lower_top.duplicate()
 for i in range(lower_top.size()-1,-1,-1):lower_shape.append(lower_top[i]+Vector2(0,12))
 room._solid(lower_shape,true)
