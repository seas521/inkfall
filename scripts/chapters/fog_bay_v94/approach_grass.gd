extends Node2D
const SOURCE=preload("res://assets/art/fog_bay_static_v90/20-left-shoal.png")
const OPTICS=preload("res://scripts/chapters/mine_cached_softness.gd")
const PATCHES=[Rect2(0,468,87,90),Rect2(65,490,95,88),Rect2(145,505,98,92)]
# Designed masses and bare passages in one shared shoreline coordinate system.
# Widths, densities and heights vary independently; these are not tuft slots.
const MEADOWS=[Vector3(-924,106,.90),Vector3(-744,61,.26),Vector3(-625,119,1.),Vector3(-445,67,.73),Vector3(-316,40,.15),Vector3(-170,101,.94),Vector3(-24,47,.38)]
var level
var ground:Callable
var path_scale:=1.
var path_origin:=0.
var start_x:=-950.
var end_x:=28.
var depth:=25
var foreground:=false
var blades:Node2D
var placements:Array[Dictionary]=[]
func surface(x:float)->float:
 return float(ground.call(x)) if ground.is_valid() else level.ground_y(x)
func _ready()->void:
 _layout()
 blades=Node2D.new();blades.draw.connect(_draw_blades);add_child(blades)
 var ink:=ShaderMaterial.new();ink.shader=preload("res://assets/shaders/fog_bay_route_v94/approach_grass.gdshader")
 blades.material=ink
 var low:=INF;var high:=-INF
 for i in 50:
  var x:float=lerpf(start_x,end_x,i/49.)*path_scale+path_origin
  var y:=surface(x);low=minf(low,y);high=maxf(high,y)
 var bounds:=Rect2(Vector2(start_x*path_scale+path_origin-65.*path_scale,low-90.*path_scale),Vector2((end_x-start_x+130.)*path_scale,high-low+110.*path_scale))
 OPTICS.node(self,blades,bounds,(2.1 if foreground else .85)*path_scale,depth)
func _layout()->void:
 # Sample the whole route rather than advancing one sprite-width at a time.
 # Each overlap is reproducible across the mine's and bay's coordinate worlds.
 var rng:=RandomNumberGenerator.new();rng.seed=941122
 if foreground:
  rng.seed=950113
  for i in 22:
   var x:=rng.randf_range(-410.,30.)
   var cover:float=maxf(1.-smoothstep(30.,85.,absf(x+305.)),maxf((1.-smoothstep(12.,42.,absf(x+155.)))*.65,(1.-smoothstep(15.,55.,absf(x+32.)))*.60))
   if rng.randf()>cover:continue
   var patch:Rect2=PATCHES[rng.randi_range(0,PATCHES.size()-1)]
   var h:=rng.randf_range(.28,.43)
   var w:=rng.randf_range(.40,.75)
   var flip:=rng.randf()<.5
   if x>=start_x and x<=end_x:placements.append({"x":x,"patch":patch,"h":h,"w":w,"flip":flip})
  return
 # Short, overlapping blades form a continuous turf foundation. Sparse
 # tall growth is secondary; the whole cover retreats before the wet shoal.
 for i in 720:
  var x:=rng.randf_range(-980.,28.)
  var retreat:float=1.-smoothstep(-410.,-30.,x)
  var cover:float=(.66+.26*sin(x*.027+1.2)*sin(x*.027+1.2))*retreat
  if rng.randf()>cover:continue
  var patch:Rect2=PATCHES[rng.randi_range(0,PATCHES.size()-1)]
  var h:float=rng.randf_range(.10,.22)*lerpf(.45,1.,retreat)
  var w:=rng.randf_range(.18,.42)
  var flip:=rng.randf()<.5
  if x>=start_x and x<=end_x:placements.append({"x":x,"patch":patch,"h":h,"w":w,"flip":flip})
 # Restart the seed so the larger grass masses stay fixed when coverage changes.
 rng.seed=941122
 for i in 270:
  var x:=rng.randf_range(-980.,34.)
  var density:=0.
  for meadow in MEADOWS:
   var d:float=absf(x-meadow.x)/(meadow.y*.5)
   var mass:float=1.-smoothstep(.38,1.,d)
   density=maxf(density,mass*meadow.z)
  density*=(.72+.28*sin(x*.061+1.4)*sin(x*.061+1.4))*(1.-smoothstep(-420.,-30.,x))
  if rng.randf()>density:continue
  var patch:Rect2=PATCHES[rng.randi_range(0,PATCHES.size()-1)]
  var tall:=rng.randf()<.22
  var h:float=rng.randf_range(.42,.73) if tall else rng.randf_range(.20,.43)
  var w:float=rng.randf_range(.55,1.18)
  var flip:=rng.randf()<.46
  if x>=start_x and x<=end_x:
   placements.append({"x":x,"patch":patch,"h":h,"w":w,"flip":flip})
func _draw_blades()->void:
 for tuft in placements:
  var x:float=tuft.x*path_scale+path_origin
  var patch:Rect2=tuft.patch
  var source_base:=Vector2(patch.get_center().x,525.+patch.get_center().x*.17)
  var slope:float=atan2(surface(x+4.*path_scale)-surface(x-4.*path_scale),8.*path_scale)
  var mirror:float=-1. if tuft.flip else 1.
  var w:float=tuft.w*path_scale
  var h:float=tuft.h*path_scale
  var opacity:float=1.-smoothstep(-20.,28.,tuft.x)
  # The rail and bumper must read through the lower planting, while the
  # intentionally near grass overlaps a few ankles and wheels from in front.
  if not foreground:opacity*=1.-(smoothstep(-350.,-325.,tuft.x)*(1.-smoothstep(-135.,-115.,tuft.x)))
  blades.draw_set_transform(Vector2(x,surface(x)+(12.*path_scale if foreground else 0.)),slope-atan(.17*h/(w*mirror)),Vector2(w*mirror,h))
  blades.draw_texture_rect_region(SOURCE,Rect2(patch.position-source_base,patch.size),patch,Color(1,1,1,opacity))
 blades.draw_set_transform(Vector2.ZERO)
