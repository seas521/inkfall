extends "res://scripts/demos/c_zone_debug/crooked_tree_art.gd"
# Foreground continuation is real silhouette geometry in the padded optical
# cache, not an enlarged/stretched copy of the lake image.
func _draw()->void:
 _limb([Vector2(-680,980),Vector2(-607,735),Vector2(-558,497),Vector2(-480,249),Vector2(-350,51),Vector2(-191,-86),Vector2(12,-134),Vector2(267,-170)],[91,85,72,63,54,39,23,4])
 _limb([Vector2(-390,106),Vector2(-238,127),Vector2(-106,97),Vector2(23,44),Vector2(116,10)],[40,29,18,10,1])
 _limb([Vector2(-209,-79),Vector2(-85,-24),Vector2(45,6),Vector2(206,-16)],[28,19,9,1])
 _limb([Vector2(-507,333),Vector2(-610,123),Vector2(-674,-154),Vector2(-655,-400)],[38,23,12,1])
 _limb([Vector2(-359,65),Vector2(-357,-110),Vector2(-268,-279),Vector2(-150,-400)],[31,20,10,1])
 # Connected leaves straddle the old x=0 crop. Irregular bunches deliberately
 # remain above the approach player's head and leave the bay's centre open.
 var rng:=RandomNumberGenerator.new();rng.seed=9411
 for origin in [Vector2(-240,126),Vector2(-128,97),Vector2(-27,57),Vector2(23,23),Vector2(-90,-25),Vector2(-195,-70),Vector2(-350,-104),Vector2(-499,236)]:
  for i in 13:
   var p:Vector2=origin+Vector2(rng.randf_range(-40.,40.),rng.randf_range(-18.,22.))
   var angle:=rng.randf_range(-2.7,2.7)
   var length:=rng.randf_range(12.,34.)
   var leaf:=PackedVector2Array()
   for j in 20:
    var t:float=j/19.
    leaf.append(p+Vector2(sin(t*PI)*length*.27,-t*length).rotated(angle))
   for j in 20:
    var t:float=1.-j/19.
    leaf.append(p+Vector2(-sin(t*PI)*length*.37,-t*length).rotated(angle))
   draw_colored_polygon(leaf,INK)
