extends "res://scripts/demos/fog_bay_playable_v91/controller.gd"
const FAR=preload("res://assets/art/fog_bay_route_v94/continuous-valley.png")
const ENTRY=Vector2(-90,525)
const EXIT=Vector2(2600,390)
const FOREST_SCENE = preload("res://scenes/demos/forest_rift.tscn")
const FOREST_JOIN := Vector2(1850,187)
const FOREST_RETURN_X := 1842.0
const SHORE_TEST_START_X := 1745.0
# Match the existing half-scale bay character to the forest actor.
const FOREST_SCALE := .5 / .82
const BAY_ART_RIGHT_EDGE=1914.
const CAPTURE_ORIGIN=Vector2(-600,-200)
const CAPTURE_SIZE=Vector2i(3600,1000)
const CAPTURE_DENSITY=1.5
var travel_open:=0.
var return_close:=0.
var shore_close:=0.
var close_zoom:=2.
var close_offset:=Vector2(68,-94)
var scenery:Node2D
var host
var enable_legacy_exit:=false
var rack
var wood_frame
var tree_pickup_airborne:=false
var forest
var forest_active := false
const WORKS = preload("res://scenes/chapters/westworks.tscn")
var works
var staged_works

var shore_backdrop: ShaderMaterial
var forest_bay_mask := 0
const HANGING_FAN=Vector2(92.5,411)
func _ready()->void:
 configure_window=false;dry_launch=true;walk_speed=285.*Pose.HOOD_RUN_SPEED_SCALE*.5;tow_speed=40.;pose_motion_scale=2.;fan_pickup_duration=1.
 LEFT_PROFILE=PackedVector2Array([Vector2(-900,360),Vector2(-480,366),Vector2(-400,380),Vector2(-340,400),Vector2(-250,430),Vector2(-140,480),Vector2(-60,510),Vector2(0,525),Vector2(120,546),Vector2(250,569),Vector2(350,595),Vector2(470,650),Vector2(640,760),Vector2(880,1000),Vector2(-900,1400)])
 RIGHT_PROFILE=PackedVector2Array([Vector2(1298,558),Vector2(1320,550),Vector2(1340,480),Vector2(1360,390),Vector2(1295,360),Vector2(1370,320),Vector2(1510,278),Vector2(1640,250),Vector2(1800,195),Vector2(2014,150),Vector2(2110,151),Vector2(2210,183),Vector2(2330,255),Vector2(2440,334),Vector2(2530,385),Vector2(2600,390),Vector2(3000,390),Vector2(3000,1400)])
 # A short, level continuation of the mine landing, then downhill to the
 # existing shoal. The accepted water, rack and fan coordinates stay fixed.
 LEFT_PROFILE=PackedVector2Array([Vector2(-900,525),ENTRY,Vector2(0,525),Vector2(120,546),Vector2(250,569),Vector2(350,595),Vector2(470,650),Vector2(640,760),Vector2(880,1000),Vector2(-900,1400)])
 if not enable_legacy_exit:
  # Follow the painted bank after the great tree, then overlap the forest's
  # matching grade. The previous straight profile ran above the visible soil.
  RIGHT_PROFILE.resize(8)
  RIGHT_PROFILE.append_array(PackedVector2Array([
   Vector2(1728,222),Vector2(1745,225),Vector2(1761,221),Vector2(1785,209),
   Vector2(1808,204),Vector2(1820,196),FOREST_JOIN,Vector2(1868,181.6),
   Vector2(1868,1400),Vector2(1298,1400)
  ]))
 super._ready()
 var previous_ladder=cliff_rope
 cliff_rope=preload("res://scripts/chapters/fog_bay_v101/cliff_ladder.gd").new()
 cliff_rope.level=self;cliff_rope.z_index=previous_ladder.z_index
 live_view.add_child(cliff_rope);previous_ladder.queue_free()
 # One continuous far plate for approach, lake and forest return. Accepted
 # banks/water/boat are unchanged; standalone V93 keeps its original far plate.
 composition.plates[0].hide()
 composition.extend_foreground(Vector2i(1300,600),preload("res://scripts/chapters/fog_bay_v97/near_extension.gd").new(),not enable_legacy_exit)
 if not enable_legacy_exit:
  composition.plates[3].material.set_shader_parameter("forest_overlap",true)
 _cache_near_optics()
 # Water/air blend against the approved opaque atmosphere in its native LDR
 # space; both sides still pass through the same final Film exactly once.
 var far:=ColorRect.new();far.position=Vector2(0,-1400);far.size=Vector2(4300,3600)
 far.z_index=-10;far.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var backdrop:=ShaderMaterial.new();backdrop.shader=preload("res://assets/shaders/fog_bay_route_v94/panorama.gdshader")
 backdrop.set_shader_parameter("landscape",FAR)
 backdrop.set_shader_parameter("left_extension",preload("res://assets/art/fog_bay_entry_v97/left-distance.png"))
 backdrop.set_shader_parameter("bay_original",preload("res://assets/art/fog_bay_static_v90/00-distant-atmosphere.png"))
 backdrop.set_shader_parameter("cover_only",true);far.material=backdrop;add_child(far)
 if not enable_legacy_exit:
  shore_backdrop=backdrop
  shore_backdrop.set_shader_parameter("shore_depth",true)
  configure_shore_landscape(shore_backdrop)
 live_view.size=Vector2i(Vector2(CAPTURE_SIZE)*CAPTURE_DENSITY);live_view.size_2d_override=CAPTURE_SIZE
 var capture_camera:=Camera2D.new();capture_camera.position=CAPTURE_ORIGIN+Vector2(CAPTURE_SIZE)*.5;live_view.add_child(capture_camera)
 for output in [live_output,reflection_output]:
  output.scale=Vector2.ONE/CAPTURE_DENSITY
  output.position=CAPTURE_ORIGIN
  output.material.set_shader_parameter("capture_origin",CAPTURE_ORIGIN);output.material.set_shader_parameter("capture_size",Vector2(CAPTURE_SIZE))
 rack=preload("res://scripts/chapters/fog_bay_v94/boat_rack.gd").new();rack.level=self;add_child(rack)
 scenery=preload("res://scripts/chapters/fog_bay_v94/shore_walk.gd").new();scenery.level=self;scenery.z_index=25;add_child(scenery)
 if not enable_legacy_exit:
  mount_forest()
  wood_frame = preload("res://scripts/chapters/fog_bay_v94/shore_wood_frame.gd").new()
  wood_frame.name = "OldValleyWoodFrame"
  add_child(wood_frame)
  wood_frame.install(_wood_frame_ground, Vector2(1388.0, forest.to_global(Vector2(710,0)).x))
  forest.shore_wood_frame = wood_frame
 restore_checkpoint()

func _wood_frame_ground(x: float) -> float:
 if x < FOREST_JOIN.x:
  return ground_y(x)
 var local_x: float = forest.to_local(Vector2(x, 0)).x
 return forest.to_global(Vector2(local_x, forest.height_at(forest.soil, local_x))).y

func configure_shore_landscape(material: ShaderMaterial) -> void:
 material.set_shader_parameter("shore_hollow",preload("res://assets/art/forest_rift/hollow-distance.jpg"))
 material.set_shader_parameter("shore_ridge",preload("res://assets/art/forest_rift/canopy-air.jpg"))
 material.set_shader_parameter("shore_view_centre",camera.position)

func mount_forest() -> void:
 forest = FOREST_SCENE.instantiate()
 forest.chapter_shore = true
 forest.shore_scale = FOREST_SCALE
 forest.shore_walk_speed = walk_speed / FOREST_SCALE
 forest.shore_wood_frame = wood_frame
 forest.scale = Vector2.ONE * FOREST_SCALE
 var entry_x: float = forest.FOREST_START_X
 # The source terrain's registered left approach starts at this demo coordinate.
 forest.position = FOREST_JOIN - Vector2(entry_x,704.0) * FOREST_SCALE
 forest.shore_soil_start = entry_x + (1814.0-FOREST_JOIN.x) / FOREST_SCALE
 # Register the sparse grass on the visible bank's carried terrain profile.
 for bank_point in RIGHT_PROFILE:
  if bank_point.x>=1728.0 and bank_point.x<1814.0:
   forest.shore_grass_edge.append((bank_point-forest.position)/FOREST_SCALE)
 add_child(forest)
 configure_shore_landscape(forest.shore_grove_material)
 forest.set_physics_process(false)
 forest.player.collision_layer = 0
 forest.actor.hide()
 forest.hud.hide()
 # Build the underground planes with the forest. The active route stays null
 # until the crossing, including when returning to the shore.
 if not is_instance_valid(staged_works):
  staged_works = WORKS.instantiate()
  staged_works.integrated = true
  staged_works.z_index = 160
  staged_works.scale = Vector2.ONE * FOREST_SCALE
  staged_works.hide()
  add_child(staged_works)

# Only after the unreturnable drop and the whole camera blend.
# The bay controller still owns input and the checkpoint, so retain it.
func release_forest() -> void:
 if not is_instance_valid(forest):return
 forest.hide()
 forest.process_mode=Node.PROCESS_MODE_DISABLED
 forest.queue_free()
 forest=null

func reset_forest() -> void:
 if is_instance_valid(works):
  works.queue_free()
  works = null
 if enable_legacy_exit:return
 if forest_active:
  player.collision_layer = 4
  player.collision_mask = forest_bay_mask
  forest_active = false
 release_forest()
 mount_forest()

func active_feet() -> Vector2:
 if is_instance_valid(works): return works.to_global(works.feet)
 return forest.to_global(forest.feet()) if forest_active else player.position+Vector2(6.5,27)

func active_velocity() -> Vector2:
 if is_instance_valid(works): return works.velocity * FOREST_SCALE
 return forest.player.velocity * FOREST_SCALE if forest_active else player.velocity

func active_facing() -> float:
 if is_instance_valid(works): return works.facing
 return forest.facing if forest_active else facing

func enter_forest(feet: Vector2) -> void:
 forest_active = true
 forest_bay_mask = player.collision_mask
 player.collision_layer = 0
 player.collision_mask = 0
 forest.player.collision_layer = 4
 forest.player.position = forest.to_local(feet)
 forest.player.position.y = forest.height_at(forest.soil,forest.player.position.x)
 forest.player.velocity = Vector2.ZERO
 forest.slide_player()
 forest.player.apply_floor_snap()
 forest.player.velocity = player.velocity / FOREST_SCALE
 forest.facing = facing
 forest.fall_origin = forest.feet().y
 forest.actor.support_offset = actor.support_offset
 if forest.actor.has_clip(actor.current_clip):
  forest.actor.play(actor.current_clip,actor.current_frame_index)
 forest.camera.position = forest.to_local(camera.position)
 forest.present(0)
 forest.hud.show()
 actor.hide()

func return_from_forest() -> void:
 var feet := active_feet()
 player.position = Vector2(feet.x,ground_y(feet.x))-Vector2(6.5,27)
 player.velocity = active_velocity()
 facing = forest.facing
 if actor.has_clip(forest.actor.current_clip):
  actor.play(forest.actor.current_clip,forest.actor.current_frame_index)
 player.collision_layer = 4
 player.collision_mask = forest_bay_mask
 forest.player.collision_layer = 0
 forest_active = false
 forest.actor.hide()
 forest.hud.hide()
 _present(0.0)

func start_above_works() -> void:
 # Use the normal chapter camera and the same torn web as the rock impact.
 var web = forest.encounter
 var edge: float = web.LEFT
 var lip: float = web.floor_y(edge)
 var centre: float = (edge + web.wall_x_at(lip)) * .5
 enter_forest(forest.to_global(Vector2(edge-122.,lip)))
 forest.phase = forest.Phase.COMPLETE
 forest.checkpoint = forest.feet()
 forest.fall_origin = forest.feet().y
 forest.player.velocity = Vector2.ZERO
 forest.rock.hide()
 forest.rock.collision_layer = 0
 web.torn = true
 web.web.tear(centre,540.)
 frame_camera(10.,active_feet())
 camera.force_update_scroll()
 sync_forest_projection()

func tick_forest(dt: float) -> void:
 if not is_instance_valid(works):
  var silk = forest.encounter
  var pos: Vector2 = forest.feet()
  var lip: float = silk.floor_y(silk.LEFT)
  if silk.torn and pos.y > lip + 66. and pos.x >= silk.LEFT and pos.x <= silk.wall_x_at(pos.y)+6. and forest.death_time < 0:
   works = staged_works
   staged_works = null
   works.position = forest.to_global(Vector2((silk.LEFT + silk.wall_x_at(lip))*.5,lip+66.))
   works.view = works.to_local(camera.global_position)
   works.magnification = camera.zoom.x * FOREST_SCALE
   works.feet = works.to_local(forest.to_global(pos))
   works.facing = forest.facing
   works.velocity = forest.player.velocity
   works.begin_descent(forest.actor)
   forest.actor.hide()
   forest.hud.hide()
   forest.return_marker.hide()
   works.show()
 if is_instance_valid(works):
  works._physics_process(dt)
  camera.position = works.to_global(works.impact_view())
  camera.zoom = Vector2.ONE * (works.magnification / FOREST_SCALE)
  camera_x = camera.position.x - 640.
  camera_y = camera.position.y - 360.
  return
 forest._physics_process(dt)
 var feet := active_feet()
 frame_camera(dt,feet)
 sync_forest_projection()
 if feet.x<FOREST_RETURN_X and forest.player.is_on_floor():
  return_from_forest()

func restore_checkpoint()->void:
 if is_instance_valid(works):
  reset_forest()
  start_above_works()
  return
 if forest_active:
  forest.fail()
  forest.death_time = 1.15
  return
 var fan_stowed := checkpoint == 1 and not checkpoint_fan and fan_on_raft
 super.restore_checkpoint()
 if checkpoint==0:
  player.position=ENTRY-Vector2(6.5,27);crate.position=Vector2(82,505)
  fan_ground_position=HANGING_FAN;fan_on_tree=not fan_owned
  # Solve beached rest before first render; preview and active use one state.
  crate_tilt=clampf(atan2(boat_ground_y(crate.position.x+144.)-boat_ground_y(crate.position.x),144.),-.23,.23)
  crate.position.y=_shore_limit(crate_tilt)
  crate_shape.rotation=crate_tilt;heave_velocity=0.;pitch_velocity=0.
  art.sync(0.,camera_x,true)
 else:
  completed=true;crate.position=Vector2(1154,543)
  fan_on_raft = fan_stowed
 tree_pickup_airborne=false
 shore_close=0. if checkpoint==0 else 1.
 if rack!=null:rack.reset()
 travel_open=0. if checkpoint==0 else 1.;return_close=1. if checkpoint==1 else 0.
 if camera!=null:
  camera.position=player.position+Vector2(74.5,-67.);camera.zoom=Vector2.ONE*1.68

func start_on_shore() -> void:
 checkpoint = 1
 checkpoint_fan = false
 fan_on_raft = true
 fan_local = Vector2(96, 8)
 restore_checkpoint()
 var feet := Vector2(SHORE_TEST_START_X, ground_y(SHORE_TEST_START_X))
 player.position = feet - Vector2(6.5, 27)
 player.apply_floor_snap()
 facing = 1.0
 frame_camera(10.0, feet)
 camera.force_update_scroll()
 sync_forest_projection()
 _present(0.0)
func _physics_process(dt:float)->void:
 if forest_active:
  tick_forest(dt)
  return
 if wood_frame != null and (death_time > 0.0 or cliff_rope.held):
  wood_frame.release()
 # A ledge owns physics and presentation for its duration, as in the river.
 if rack!=null:
  if Input.is_action_just_pressed("restart"):restore_checkpoint();return
  if rack.tick(dt):
   clock+=dt;_update_boat(dt,0.,false);_update_camera(dt);_present(dt);return
  rack.observe_support()
 if Input.is_action_just_pressed("interact") and can_pick_up_fan() and fan_on_tree:
  tree_pickup_airborne=true
 _prepare_boat_contact()
 super._physics_process(dt)
 if tree_pickup_airborne:
  # Tree collection keeps the jump pose; the crouching pickup is for the ground.
  fan_pickup_time=0.
  if player.is_on_floor() or is_riding():tree_pickup_airborne=false
 if cliff_rope.held:_update_camera(dt)
 if player.position.y>1400. and death_time<=0.:death_time=.001
 if forest != null:
  var feet := active_feet()
  if feet.x>=FOREST_JOIN.x and player.is_on_floor() and death_time<=0.:
   enter_forest(feet)
  else:
   sync_forest_projection()

func _move_player(dt: float, direction: float) -> void:
 if wood_frame == null:
  super._move_player(dt, direction)
  return
 var feet := player.position + Vector2(6.5, 27)
 var gripping: bool = wood_frame.begin_motion(feet, player.is_on_floor() and not is_riding(), direction, dt)
 if gripping:
  facing = wood_frame.facing
  player.velocity.x = wood_frame.speed
  wood_frame.slide_gripping_player(player)
  wood_frame.follow(player.position + Vector2(6.5, 27))
 else:
  super._move_player(dt, direction)

func _sync_ground_actor(dt: float) -> void:
 if wood_frame != null:
  wood_frame.apply_grip(actor, pose, 1.0)
 super._sync_ground_actor(dt)

func sync_forest_projection() -> void:
 forest.camera.position = forest.to_local(camera.position)
 forest.update_camera(0.0)

func _update_camera(dt:float)->void:
 frame_camera(dt,player.position+Vector2(6.5,27))

func frame_camera(dt:float,feet:Vector2)->void:
 if camera==null:return
 travel_open=1.
 var closed:float=1.-smoothstep(430.,510.,feet.y) if completed or forest_active else 0.
 return_close=lerpf(return_close,closed,1.-exp(-dt*1.5))
 var extent:Vector2=get_viewport_rect().size
 var wide:float=maxf(extent.x/1914.,extent.y/822.)*1.002
 # Flight opens the lens; the accepted bay camera takes over continuously.
 # The high bank closes the lens. Descending toward the boat restores the
 # bay overview while the completed crossing remains recorded.
 var target_zoom:float=lerpf(lerpf(close_zoom,wide,travel_open),close_zoom,return_close)
 var near_centre:=feet+close_offset
 var half:=extent/(2.*wide)
 var approach_x:=feet.x+400.
 var bay_x:=clampf(feet.x+210.,half.x,1914.-half.x)
 var overview:=Vector2(lerpf(approach_x,bay_x,smoothstep(0.,300.,feet.x)),411)
 var target:Vector2=near_centre.lerp(overview,travel_open).lerp(near_centre,return_close)
 if not enable_legacy_exit:
  # Evaluate the same world-space target on both sides of the handoff.
  # Apply the shore limits to the target before damping, so walking back
  # into the old framing never clamps the live camera in a single frame.
  var view_half:=extent/(2.*camera.zoom.x)
  var shore_target:=target
  shore_target.x=minf(shore_target.x,BAY_ART_RIGHT_EDGE-view_half.x)
  if completed:
   shore_target.y=maxf(shore_target.y,view_half.y)
  var approach:=smoothstep(1640.,1935.,feet.x)
  target=shore_target.lerp(near_centre,approach)
  var grove_depth:=smoothstep(1740.,2095.,feet.x)
  var grove_target:=near_centre
  if forest!=null:
   grove_target=forest.to_global(forest.walk_camera_target(forest.to_local(feet)))
  if forest_active:
   grove_target=forest.to_global(forest.framing())
  target=target.lerp(grove_target,grove_depth)
  target_zoom=lerpf(target_zoom,1.25/FOREST_SCALE,smoothstep(1850.,2095.,feet.x))
 camera.zoom=camera.zoom.lerp(Vector2.ONE*target_zoom,1.-exp(-dt*1.7))
 # Start tracking a committed fall above the seam, before the new route
 # inherits the camera. Ordinary jumps on solid ground keep the old framing.
 var vertical_rate:=2.
 if forest_active and forest.encounter.torn:
  var web=forest.encounter
  var foot:Vector2=forest.feet()
  if foot.x>=web.LEFT and foot.x<=web.wall_x_at(foot.y)+6.:
   var depth:float=foot.y-web.floor_y(web.LEFT)
   vertical_rate+=6.*smoothstep(-24.,66.,depth)*smoothstep(0.,390.,forest.player.velocity.y)
 camera.position.x=lerpf(camera.position.x,target.x,1.-exp(-dt*2.))
 camera.position.y=lerpf(camera.position.y,target.y,1.-exp(-dt*vertical_rate))
 if shore_backdrop!=null:
  shore_backdrop.set_shader_parameter("shore_view_centre",camera.position)
 if forest!=null:
  forest.shore_grove_material.set_shader_parameter("shore_view_centre",camera.position)
 camera_x=camera.position.x-640.;camera_y=camera.position.y-360.
func can_pick_up_fan()->bool:
 if fan_on_tree:
  if fan_owned or death_time>0. or player.is_on_floor() or is_riding():return false
  var hand:=player.position+Vector2(6.5+facing*7.,5.)
  return hand.distance_to(HANGING_FAN)<15.
 return super.can_pick_up_fan()

func _present(dt:float)->void:
 actor.set_gameplay_focus(player.position.x<360.)
 if rack!=null:
  rack.try_begin()
  if rack.active():
   rack.present(dt)
   pose.visual_scale=Pose.HOOD_VISUAL_SCALE*.5;actor._apply()
   actor.apply_surface_contact(dt,player,false,.5)
   art.sync(dt,camera_x,true)
   if fan_on_tree:art.fan_pickup.rotation=-.75
   hud.text="";return
 var pickup:=fan_pickup_time
 if tree_pickup_airborne:fan_pickup_time=0.
 super._present(dt)
 # The ladder owns a separate pose; normalize the actual current actor pose too.
 pose.visual_scale=Pose.HOOD_VISUAL_SCALE*.5
 actor.pose.visual_scale=pose.visual_scale;actor._apply()
 if death_time<=0. and not cliff_rope.held and cliff_rope.exit_time<0.:
  var drag_ground: Callable = wood_frame.drag_ground() if wood_frame != null else Callable()
  actor.apply_surface_contact(dt,player,player.is_on_floor() or is_riding(),.5,drag_ground)
  if fan.visible:actor.drive_fan(fan,FAN_SCALE)
 if tree_pickup_airborne:fan_pickup_time=pickup
 if fan_on_tree:art.fan_pickup.rotation=-.75
 hud.text="S 下爬绳梯" if cliff_rope.can_descend_from_bank() else ("W / S 爬梯　空格 松手" if cliff_rope.held else "")
 actor.ghost_time=0.;actor.ghost.hide()

func _cache_near_optics()->void:
 # Both directions of static foliage defocus are cached, not just horizontal.
 var plate:Sprite2D=composition.plates[4]
 var cache:=SubViewport.new();cache.size=composition.foreground_cache.size
 cache.world_2d=World2D.new();cache.transparent_bg=true;cache.disable_3d=true
 cache.render_target_update_mode=SubViewport.UPDATE_ONCE;add_child(cache)
 var source:=Sprite2D.new();source.centered=false;source.texture=plate.texture
 source.material=plate.material;cache.add_child(source)
 plate.texture=cache.get_texture()
 var unlit:=CanvasItemMaterial.new();unlit.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
 unlit.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA;plate.material=unlit

func _boat_grip_valid()->bool:
 return player.is_on_floor() and not is_riding() and absf(player.position.y+15.-crate.position.y)<55.
func can_push_hull()->bool:
 if not _boat_grip_valid():return false
 var feet:=player.position+Vector2(6.5,27)
 var side:=signf(feet.x-crate.position.x-72.)
 if side==0.:return false
 # Resolve contact against the visible curved hull at prospective palm height,
 # not the rope's long reach or the rectangular buoyancy collider.
 var edge:Vector2=art.hull_edge_at(feet+Vector2(0,-12.),side)
 if not edge.is_finite():
  edge=art.hull_edge_at(Vector2(feet.x,crate.position.y+12.),side)
 if not edge.is_finite():return false
 var gap:float=(feet.x-edge.x)*side
 return gap>=-8. and gap<=21.
func can_take_rope()->bool:
 if not _boat_grip_valid():return false
 var dx:=absf(player.position.x+6.5-crate.position.x-72.)
 return dx>=125. and dx<155.
func can_grab()->bool:
 var side:=signf(player.position.x+6.5-crate.position.x-72.)
 var direction:=Input.get_axis("move_left","move_right")
 if direction*side<-.01:return can_push_hull()
 if direction*side>.01:return can_take_rope()
 return can_push_hull() or can_take_rope()
func _prepare_boat_contact()->void:
 if cliff_rope.held or cliff_rope.exit_time>=0. or death_time>0. or not Input.is_action_pressed("interact"):return
 var direction:=Input.get_axis("move_left","move_right")
 var side:=signf(player.position.x+6.5-crate.position.x-72.)
 var intent:=direction*side
 if dragging:
  if absf(intent)<=.01 or pushing==(intent<0.):return
  # Changing between hull contact and the tow rope requires a new grip.
  dragging=false;pushing=false
 if intent<-.01 or (absf(intent)<=.01 and Input.is_action_just_pressed("interact")):
  if can_push_hull():_begin_boat_grip(side,true)
 elif intent>.01 and can_take_rope():
  _begin_boat_grip(side,false)
