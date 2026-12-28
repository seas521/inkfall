extends Node2D
# Small foreground blades, with irregular masses and bare intervals.
const OPTICS=preload("res://scripts/chapters/mine_cached_softness.gd")
var level
var blades:Array[PackedVector2Array]=[]
func _ready()->void:
 set_meta("bay_landing_grass",true)
 var rng:=RandomNumberGenerator.new();rng.seed=1011122
 for mass in [Vector3(-298,13,.45),Vector3(-260,25,.75),Vector3(-205,18,.40),Vector3(-159,32,.68),Vector3(-105,23,.60),Vector3(-51,18,.48)]:
  for i in int(mass.y*1.8):
   if rng.randf()>mass.z:continue
   var x:=rng.randfn(mass.x,mass.y*.46)
   if x< -313. or x> -22.:continue
   var root:=Vector2(x,level.ground_y(x)+.8)
   var height:=rng.randf_range(3.2,8.4)
   var lean:=rng.randf_range(-height*.7,height*.7)
   var width:=rng.randf_range(.45,1.0)
   var tip:=root+Vector2(lean,-height)
   var control:=root+Vector2(lean*.12,-height*.88)
   var shape:=PackedVector2Array()
   for j in 6:
    var t:float=j/5.
    shape.append(root*(1.-t)*(1.-t)+control*2.*t*(1.-t)+tip*t*t+Vector2(-width*(1.-t),0))
   for j in range(4,-1,-1):
    var t:float=j/5.
    shape.append(root*(1.-t)*(1.-t)+control*2.*t*(1.-t)+tip*t*t+Vector2(width*(1.-t),0))
   blades.append(shape)
 var source:=Node2D.new();source.draw.connect(func():
  for shape in blades:source.draw_colored_polygon(shape,Color(.006,.006,.006)))
 OPTICS.node(self,source,Rect2(-321,512,310,18),.65,43)
