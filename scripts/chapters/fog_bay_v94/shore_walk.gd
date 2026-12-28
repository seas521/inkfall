extends Node2D
var level
var ground:Node2D
func _ready()->void:
 var grass:=preload("res://scripts/chapters/fog_bay_v94/approach_grass.gd").new();grass.level=level;grass.start_x=-305.;add_child(grass)
 var near_grass:=preload("res://scripts/chapters/fog_bay_v94/approach_grass.gd").new();near_grass.level=level;near_grass.start_x=-305.;near_grass.foreground=true;near_grass.depth=42;add_child(near_grass)
 var landing_grass:=preload("res://scripts/chapters/fog_bay_v101/landing_grass.gd").new();landing_grass.level=level;add_child(landing_grass)
 ground=Node2D.new();ground.name="ground";ground.draw.connect(_draw_ground);add_child(ground)
 var tree:=preload("res://scripts/demos/c_zone_debug/crooked_tree_art.gd").new()
 tree.name="fan_crooked_tree";tree.position=Vector2(-60,525);tree.scale=Vector2.ONE*.5;add_child(tree)
 queue_redraw()
func _draw_ground()->void:
 # Real walking profiles continue both portals; no foreground-only fake shelf.
 for span in [Vector2(-900,0),Vector2(1910,3000)]:
  if span.x>0. and not level.enable_legacy_exit:continue
  var edge:=PackedVector2Array()
  for i in range(int(span.x),int(span.y)+1,5):edge.append(Vector2(i,level.ground_y(i)))
  var solid:=edge.duplicate();solid.append(Vector2(span.y,1450));solid.append(Vector2(span.x,1450))
  # The continuous_shore regional plate owns the entire left soil surface.
  # Keep its grass here, but never double-composite an opaque left polygon.
  if span.x>0.:ground.draw_colored_polygon(solid,Color(.005,.005,.005))
  if span.x<0.:continue
  var rng:=RandomNumberGenerator.new();rng.seed=int(span.x)+1604
  var x:float=span.x
  while x<span.y:
   var y:float=level.ground_y(x)
   var h:float=rng.randf_range(3.,11.)
   for k in 3:
    var lean:float=rng.randf_range(-7.,7.)
    ground.draw_colored_polygon(PackedVector2Array([Vector2(x-1,y+1),Vector2(x+lean,y-h),Vector2(x+1,y+1)]),Color(.008,.008,.008))
   x+=rng.randf_range(2.,5.)

func _draw()->void:
 if not level.enable_legacy_exit:return
 # Foreground roots join into the near terrain; sparse trunks frame the corridor.
 for spec in [Vector3(2220,12,35),Vector3(2520,20,-38),Vector3(2900,17,27)]:
  var base:=Vector2(spec.x,level.ground_y(spec.x))
  var top:=base+Vector2(spec.z,-460)
  draw_colored_polygon(PackedVector2Array([base+Vector2(-spec.y,7),base+Vector2(-spec.y*.55,-70),top+Vector2(-4,0),top+Vector2(5,0),base+Vector2(spec.y*.7,-65),base+Vector2(spec.y*1.4,7)]),Color(.012,.012,.012))
  draw_polyline(PackedVector2Array([base+Vector2(0,-200),base+Vector2(spec.z*.4+50,-260),base+Vector2(spec.z*.4+80,-300)]),Color(.012,.012,.012),4.,true)
