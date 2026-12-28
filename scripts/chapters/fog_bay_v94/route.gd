extends Node
# A retained regional controller. Portals overlap in world space with matched
# foot/camera projection and shared atmosphere; no chapter reload or timed fade.
const Bay=preload("res://scripts/chapters/fog_bay_v94/chapter_bay.gd")
const Pose=preload("res://scripts/actors/actor_pose_state.gd")
const MINE_MAP=Vector2(2950,-3978)
const EXIT_MAP=Vector2(-2360,-350)
var level
var stage
var view:SubViewport
var layer:CanvasLayer
var output:TextureRect
var output_material:ShaderMaterial
var sky_layer:CanvasLayer
var sky:ColorRect
var sky_material:ShaderMaterial
var active:=false
var finished:=false
var initialized:=false
var lock:=0.
var mapping:=Vector2(570,-478)
var exit_pose=Pose.new()
var focus_proxy:Node2D
var saved_cull:=0
var covered_materials:Array[ShaderMaterial]=[]
var original_shaders:Array[Shader]=[]
var installed_shaders:Array[Shader]=[]
var encoder_layer:CanvasLayer
var encoder_material:ShaderMaterial
var decoder_layer:CanvasLayer
var decoder_material:ShaderMaterial
var camera_seeded:=false
var camera_frame:=-1
var warmup_frames:=0
func prepare()->void:
 if initialized:return
 initialized=true
 var extent:=Vector2i(level.get_viewport_rect().size)
 view=SubViewport.new();view.size=Vector2i(level.get_viewport().get_texture().get_size());view.size_2d_override=extent;view.size_2d_override_stretch=true
 view.world_2d=World2D.new();view.use_hdr_2d=false;view.transparent_bg=true;view.render_target_update_mode=SubViewport.UPDATE_DISABLED;add_child(view)
 stage=Bay.new();stage.host=level
 stage.enable_legacy_exit=level.enable_legacy_bay_exit
 view.add_child(stage);stage.set_physics_process(false)
 stage.actor.sprite.material.set_shader_parameter("forest_environment_blend",0.)
 stage.actor.set_gameplay_focus(false)
 var shore=preload("res://scripts/chapters/fog_bay_v94/continuous_shore.gd").new()
 stage.add_child(shore)
 var face:PackedVector2Array=level.bridge_to_c.mine_trial.gap.art.pair_room.relay.exit_scene.face
 # Sample the complete contour rather than truncating its first64 points
 # (which accidentally extruded the upper cliff into a straight lower wall).
 var profile:=preload("res://scripts/chapters/fog_bay_v101/landing_contour.gd").sample(face,MINE_MAP)
 shore.material.set_shader_parameter("face_count",profile.size())
 shore.material.set_shader_parameter("landing_face",profile)
 # Transfer raw scenery before the shared optical pass. Adjacent pixels
 # are finished together rather than blending two independently graded views.
 layer=CanvasLayer.new();layer.layer=88;add_child(layer)
 output=TextureRect.new();output.texture=view.get_texture();output.size=Vector2(extent);output.mouse_filter=Control.MOUSE_FILTER_IGNORE
 output.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;output.stretch_mode=TextureRect.STRETCH_SCALE
 output_material=ShaderMaterial.new()
 var composite:=Shader.new()
 composite.code="""shader_type canvas_item;
render_mode unshaded;
uniform vec2 camera;
uniform vec2 projection_size=vec2(1280.,720.);
uniform float zoom=1.;
uniform int port=0;
void fragment(){
 vec4 c=texture(TEXTURE,UV);
 c.rgb/=max(c.a,.001);
 // SubViewport texture contains linear render colours; keep them linear.
 float x=(UV.x-.5)*projection_size.x/zoom+camera.x;
 if(port==2)c.a*=1.-smoothstep(2580.,2640.,x);
 COLOR=c;
}
"""
 output_material.shader=composite
 output.material=output_material;layer.add_child(output)
 var resolved:=BackBufferCopy.new();resolved.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT;layer.add_child(resolved)
 layer.hide()
 sky_layer=CanvasLayer.new();sky_layer.layer=-4;add_child(sky_layer)
 sky=ColorRect.new();sky.size=Vector2(extent);sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
 sky_material=ShaderMaterial.new()
 var mine_sky:=Shader.new()
 # Only the mine-side screen projection needs an entrance matte. The native
 # bay panorama/UVs are unchanged; p.x>=0 keeps precisely its original colour.
 mine_sky.code=preload("res://assets/shaders/fog_bay_route_v94/panorama.gdshader").code.replace("COLOR=vec4(c,coverage);","COLOR=vec4(c,coverage*smoothstep(-1050.,-850.,p.x));")
 sky_material.shader=mine_sky;sky_material.set_shader_parameter("landscape",Bay.FAR);sky_material.set_shader_parameter("left_extension",preload("res://assets/art/fog_bay_entry_v97/left-distance.png"));sky_material.set_shader_parameter("bay_original",preload("res://assets/art/fog_bay_static_v90/00-distant-atmosphere.png"));sky_material.set_shader_parameter("screen_projection",true);sky.material=sky_material;sky_layer.add_child(sky);sky_layer.hide()
 _build_focus_proxy()
 _prepare_shared_optics()
 _build_colour_transfer()
 warmup_frames=8
 stage.live_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 for group in ["core","small","fan","grip"]:level.actor.load_group(group)
func _inside_works()->bool:
 return is_instance_valid(stage.works) and not stage.works.entering

func _resize()->void:
 var extent:Vector2=level.get_viewport_rect().size
 var raster:=Vector2i(level.get_viewport().get_texture().get_size())
 # The mine buffer is supersampled for the shore composite. Once the
 # forest is fully out of shot, match the display with modest AA headroom.
 if _inside_works():
  var screen:=get_window().size
  var scale:=maxf(float(screen.x)/extent.x,float(screen.y)/extent.y)
  raster=raster.min(Vector2i(extent*maxf(1.5,scale*1.08)))
 if view.size!=raster:view.size=raster
 if view.size_2d_override!=Vector2i(extent):view.size_2d_override=Vector2i(extent)
 output.size=extent;sky.size=extent
 output_material.set_shader_parameter("projection_size",extent);sky_material.set_shader_parameter("screen_size",extent)

func enter_shore_test() -> void:
 _enter()
 stage.start_on_shore()

func _enter(right:bool=false)->void:
 prepare();active=true;lock=.5
 var incoming_foot:Vector2=level.player.position+Vector2(13,54)
 var incoming_velocity:Vector2=level.player.velocity
 level.scene1.low_stance.reset();level.player.collision_mask=0;level.player.velocity=Vector2.ZERO
 if right:
  mapping=EXIT_MAP
  stage.player.position=(incoming_foot-mapping)*.5-Vector2(6.5,27)
  stage.completed=true;stage.return_close=1.;stage.travel_open=1.
 else:
  # Keep the existing exit bank's height at this portal; its slope is shared.
  mapping=MINE_MAP
  stage.player.position=(incoming_foot-mapping)*.5-Vector2(6.5,27)
 stage.player.velocity=incoming_velocity*.5
 if right or not camera_seeded:
  stage.camera.position=(level.camera.position-mapping)*.5;stage.camera.zoom=level.camera.zoom*2.
 camera_seeded=true
 stage.shore_close=0. if not right else 1.
 stage.close_zoom=1.68
 stage.close_offset=Vector2(70.5,-67.)
 stage.travel_open=1.
 stage.facing=level.facing
 stage.camera.force_update_scroll()
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;layer.show();sky_layer.show()
 level.pause_panel.get_parent().layer=130
 level.fan.hide();level.art.fan_pickup.hide();level.art.crate_art.hide();level.art.raft_front.hide()
func _sync_sky()->void:
 if not initialized:return
 var at:Vector2=(level.camera.position-mapping)*.5
 if finished and not active:
  # Preserve continuity at the bank, then let the distant forest recede slowly.
  var d:float=maxf(0.,at.x-2700.)
  at.x=2700.+d*.08 if d>0. else at.x
 sky_material.set_shader_parameter("camera",at);sky_material.set_shader_parameter("zoom",level.camera.zoom.x*2.)
func tick(dt:float)->bool:
 lock=maxf(0.,lock-dt)
 var foot:Vector2=level.player.position+Vector2(13,54)
 if not active:
  # Build/import the bay while still inside the mine, before its first visible
  # frame. Keep rendering disabled until takeover; gameplay remains asleep.
  if not initialized and level.bridge_to_c!=null and level.bridge_to_c.active:prepare()
  if level.bridge_to_c==null:return false
  if not initialized:return false
  if not level.bridge_to_c.active and not level.bridge_to_c.in_c_zone:
   sky_layer.hide()
   if layer.visible:reset_mine_preview()
   _sync_shared_optics()
   return false
  var relay=level.bridge_to_c.mine_trial.gap.art.pair_room.relay
  if not level.bridge_to_c.in_c_zone:
   # The exit vista exists behind the cave before launch. Its projection is
   # the same one used in flight and on the shore; cart state only wakes the
   # regional foreground/player buffer, never replaces distant scenery.
   mapping=MINE_MAP;_resize();_sync_sky();sky_layer.show()
   var failing:bool=level.bridge_to_c.failure_time>0. or level.bridge_to_c.respawn_reveal>0.
   if relay.cart_landed or relay.airborne or failing:
    layer.show()
   elif layer.visible:
    # A reset/finished failure returns presentation along with physics.
    # Keep the registered distance, release only the regional actor buffer.
    reset_mine_preview()
   # Finish the mine's death/reveal before transferring input. An arrival
   # checkpoint is inside the portal; early takeover freezes its reveal.
   if not failing and lock<=0. and relay.cart_landed and foot.x>=2770. and relay.rider<0:_enter(false)
  elif lock<=0. and finished and foot.x<2830. and foot.x>2730.:_enter(true)
  if not active:return false
 _resize()
 stage._physics_process(dt)
 var p:Vector2=stage.active_feet()
 mapping=EXIT_MAP if stage.enable_legacy_exit and p.x>2050. else MINE_MAP
 level.player.position=p*2.+mapping-Vector2(13,54)
 level.player.velocity=stage.active_velocity()*2.;level.facing=stage.active_facing()
 level.camera.position=stage.camera.position*2.+mapping;level.camera.zoom=stage.camera.zoom*.5
 level.camera_x=level.camera.position.x-640.;level.camera_y=level.camera.position.y-360.
 level.camera.force_update_scroll();stage.camera.force_update_scroll()
 focus_proxy.position=mapping;focus_proxy.show()
 level.art.sync(dt,level.camera_x,true)
 _sync_sky()
 output_material.set_shader_parameter("camera",stage.camera.position);output_material.set_shader_parameter("zoom",stage.camera.zoom.x)
 output_material.set_shader_parameter("port",2 if stage.enable_legacy_exit and p.x>2050. else 1)
 # Only one actor is drawn while the regional controller owns input.
 level.actor.hide();level.fan.hide()
 if stage.enable_legacy_exit and stage.completed and p.x>=Bay.EXIT.x:
  _leave(false)
 elif p.x< -125. and stage.facing<0. and lock<=0.:
  _leave(true)
 return true
func _leave(left:bool)->void:
 active=false;lock=1.;finished=not left
 level.pause_panel.get_parent().layer=30 if left else 130
 # Retain the shore behind the player until it leaves the camera, rather
 # than dropping the whole regional picture on the control handoff.
 # Left return keeps the same retained picture through the ownership frame.
 # The preview takes over next frame without flashing the whole bay off.
 level.player.collision_mask=43 if left else 11;level.actor.finish_rope_ladder();level.actor.show()
 level.fan_owned=stage.fan_owned;level.fan_on_tree=false;level.fan_revealed=false;level.fan_left_behind=false
 level.fan_walk_target=INF;level.pickup_time=0.;level.put_down_time=0.;level.fan_swing=0.
 level.floating=false;level.dragging=false
 level.chapter_framing.zoom=level.camera.zoom.x;level.chapter_framing.last_feet=level.player.position+Vector2(13,54)
 if not left:
  level.bridge_to_c.active=false;level.bridge_to_c.in_c_zone=true
  level.checkpoint=2;level.marsh_save=0;level.checkpoint_fan=stage.fan_owned
  level.air_top_y=376.;level.in_air=false
  level.player.position.y=430.-54.
 else:
  level.bridge_to_c.active=true;level.bridge_to_c.in_c_zone=false
  if level.actor.has_clip(stage.actor.current_clip):
   level.actor.pose.facing=stage.actor.pose.facing
   level.actor.play(stage.actor.current_clip,stage.actor.current_frame_index);level.actor._apply()
  var pose_transform:Transform2D=stage.actor.body.transform
  level.actor.body.transform=Transform2D(pose_transform.x*2.,pose_transform.y*2.,pose_transform.origin*2.)
  level.actor.position=stage.actor.position*2.+MINE_MAP;level.actor.rotation=stage.actor.rotation
  sky_layer.show();focus_proxy.show()
func restore()->void:
 if active:stage.restore_checkpoint()
func reset_mine_preview()->void:
 if not initialized or active:return
 layer.hide();stage.actor.hide();focus_proxy.hide();level.actor.show()
 camera_seeded=false;camera_frame=-1
 stage.camera.position=(level.camera.position-MINE_MAP)*.5
 stage.camera.zoom=level.camera.zoom*2.
 _sync_sky();_sync_shared_optics()
func restore_exit()->void:
 # The new shore replaces the old river crossing: death before the next C
 # save must restore this shore, never the removed boat or the mine.
 mapping=EXIT_MAP
 level.player.position=Bay.EXIT*2.+mapping-Vector2(13,54)
 level.player.velocity=Vector2.ZERO;level.player.collision_mask=11
 level.air_top_y=level.player.position.y;level.in_air=false
 level.fan_owned=level.checkpoint_fan;level.fan_on_tree=false;level.fan_revealed=false
 level.camera.position=level.player.position+Vector2(141,-134)
 level.camera.zoom=Vector2.ONE*.84
 level.camera_x=level.camera.position.x-640.;level.camera_y=level.camera.position.y-360.
 level.chapter_framing.zoom=.84;level.chapter_framing.last_feet=level.player.position+Vector2(13,54)
 level.art.sync(0.,level.camera_x,true)
 level.art.crate_art.hide();level.art.raft_front.hide();level.art.fan_pickup.hide()
 level.pause_panel.get_parent().layer=130

func reset()->void:
 active=false;finished=false;lock=0.;camera_seeded=false;camera_frame=-1
 if is_instance_valid(level.pause_panel):level.pause_panel.get_parent().layer=30
 if initialized:
  stage.reset_forest()
  if stage.wood_frame != null:
   stage.wood_frame.reset()
  stage.checkpoint=0;stage.checkpoint_fan=false;stage.restore_checkpoint()
  layer.hide();sky_layer.hide();encoder_layer.hide();decoder_layer.hide();focus_proxy.hide();view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _process(_dt:float)->void:
 if initialized:
  warmup_frames=maxi(0,warmup_frames-1)
  var rendering:bool=layer.visible or warmup_frames>0
  var below:=_inside_works()
  # The player can return up the slope and see the original lip and torn web.
  if below and is_instance_valid(stage.forest):
   var mine=stage.works
   var top:float=mine.view.y-view.get_visible_rect().size.y*.5/mine.magnification
   stage.forest.visible=top<200.
  stage.live_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if rendering and not below else SubViewport.UPDATE_DISABLED
  view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if rendering else SubViewport.UPDATE_DISABLED
  _prepare_shared_optics()
  _sync_shared_optics()
 if initialized and not active and not finished and level.bridge_to_c.active:
  # Follow the final host camera even while the regional buffer is asleep.
  _resize();_sync_sky()
 if initialized and not active and not finished and layer.visible:
  # Presentation follows the host's final pose once, after physics.
  _preview_mine_approach(0.)
  return
 if not initialized or active or not finished:return
 _resize()
 var at:Vector2=(level.camera.position-mapping)*.5
 var zoom_value:float=level.camera.zoom.x*2.
 var visible_left:float=at.x-level.get_viewport_rect().size.x/(2.*zoom_value)
 if visible_left>=2640.:
  level.pause_panel.get_parent().layer=30
  layer.hide();view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  return
 stage.camera.position=at;stage.camera.zoom=Vector2.ONE*zoom_value
 output_material.set_shader_parameter("camera",at);output_material.set_shader_parameter("zoom",zoom_value)
 output_material.set_shader_parameter("port",2)
 _sync_sky()
 # Both sides of the spatial overlap present the same live pose. Drawing a
 # static retired player here would leave a ghost at the old handoff point.
 var source=level.actor.pose
 if source!=null:
  exit_pose.apply({"feet":(source.feet-mapping)*.5,"velocity":source.velocity,"grounded":source.grounded,"facing":source.facing,"action":source.action,"action_progress":source.action_progress,"equipment":source.equipment,"small_item_kind":source.small_item_kind,"visual_scale":Pose.HOOD_VISUAL_SCALE*.5,"monochrome":true,"fog_blur":.7,"clip_flip_h":source.clip_flip_h,"frame_root_offset":source.frame_root_offset*.5})
  exit_pose.visual_scale=source.visual_scale*.5
  stage.actor.sync_pose(0.,exit_pose)
  if stage.actor.has_clip(level.actor.current_clip):
   stage.actor.play(level.actor.current_clip,level.actor.current_frame_index);stage.actor._apply()
  stage.fan.visible=level.fan.visible
  if stage.fan.visible:stage.actor.drive_fan(stage.fan,stage.FAN_SCALE)
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;layer.show()

func _preview_mine_approach(dt:float)->void:
 stage.camera.position=(level.camera.position-MINE_MAP)*.5
 stage.camera.zoom=level.camera.zoom*2.
 _sync_sky()
 _sync_shared_optics()
 # The real bay is already visible beside the landing during flight. Its
 # world-space overlap conceals neither a ledge nor a second walking actor.
 stage.camera.force_update_scroll()
 # The preview must contain the exact live host frame. Otherwise its opaque
 # background swallows the old actor before the input takeover at x2770.
 var actor_at:Vector2=(level.actor.position-MINE_MAP)*.5
 var capture:=Rect2(stage.CAPTURE_ORIGIN,Vector2(stage.CAPTURE_SIZE)).grow(-96.)
 var draw_host:bool=level.bridge_to_c.failure_time>0. or level.bridge_to_c.respawn_reveal>0. or not capture.has_point(actor_at)
 stage.actor.visible=not draw_host;stage.fan.hide()
 if stage.actor.pose==null:stage.actor.pose=stage.pose
 if not stage.actor.has_clip(level.actor.current_clip) and level.actor.has_clip(level.actor.current_clip):
  stage.actor.textures[String(level.actor.current_clip)]=level.actor.textures[String(level.actor.current_clip)]
 if stage.actor.has_clip(level.actor.current_clip) and level.actor.pose!=null:
  stage.actor.pose.facing=level.actor.pose.facing
  stage.actor.pose.visual_scale=level.actor.pose.visual_scale*.5
  stage.actor.play(level.actor.current_clip,level.actor.current_frame_index);stage.actor._apply()
  var host_body:Transform2D=level.actor.body.transform
  stage.actor.body.transform=Transform2D(host_body.x*.5,host_body.y*.5,host_body.origin*.5)
 stage.actor.set_gameplay_focus(true)
 stage.actor.position=(level.actor.position-MINE_MAP)*.5
 stage.actor.rotation=level.actor.rotation
 stage.actor.ghost_time=0.;stage.actor.ghost.hide()
 level.actor.ghost_time=0.;level.actor.ghost.hide()
 focus_proxy.position=MINE_MAP;focus_proxy.visible=not draw_host
 stage._update_boat(dt,0.,false);stage.art.sync(dt,0.,true)
 # Fatal free fall extends below the bay's fixed capture texture. Render
 # that pose in the host world so it cannot be cropped before leaving view.
 level.actor.visible=draw_host
 if stage.fan_on_tree:stage.art.fan_pickup.rotation=-.75
 output_material.set_shader_parameter("camera",stage.camera.position)
 output_material.set_shader_parameter("zoom",stage.camera.zoom.x)
 output_material.set_shader_parameter("port",1)
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;layer.show()

func _build_focus_proxy()->void:
 # Use the existing V83/V84 gameplay coverage, not an extra blur pass. The
 # private actor viewport otherwise looks like distant scenery to Film.
 const MASK=1<<19
 saved_cull=level.get_viewport().canvas_cull_mask
 level.get_viewport().canvas_cull_mask=saved_cull&~MASK
 focus_proxy=Node2D.new();focus_proxy.name="bay_gameplay_coverage";focus_proxy.visibility_layer=MASK
 focus_proxy.position=MINE_MAP;focus_proxy.scale=Vector2.ONE*2.;level.add_child(focus_proxy)
 var actors:=Sprite2D.new();actors.centered=false;actors.visibility_layer=MASK
 actors.texture=stage.live_view.get_texture();actors.position=stage.CAPTURE_ORIGIN;actors.scale=Vector2.ONE/stage.CAPTURE_DENSITY
 focus_proxy.add_child(actors)
 for points in [stage.LEFT_PROFILE,stage.RIGHT_PROFILE]:
  var soil:=Polygon2D.new();soil.visibility_layer=MASK;soil.polygon=points;soil.color=Color.WHITE;focus_proxy.add_child(soil)
 var tree:=preload("res://scripts/demos/c_zone_debug/crooked_tree_art.gd").new()
 tree.visibility_layer=MASK;tree.position=Vector2(-60,525);tree.scale=Vector2.ONE*.5;focus_proxy.add_child(tree)
 for child in stage.scenery.get_children():
  if child.get_script()!=preload("res://scripts/chapters/fog_bay_v94/approach_grass.gd") and not child.get_meta("bay_landing_grass",false):continue
  for source in child.get_children():
   if source is Sprite2D:
    var grass:=Sprite2D.new();grass.centered=false;grass.visibility_layer=MASK;grass.texture=source.texture;grass.transform=source.transform;focus_proxy.add_child(grass)
 level.art.valley_player_focus._register(focus_proxy)
 focus_proxy.hide()
func _prepare_shared_optics()->void:
 # The regional buffer supplies raw transparent scenery at layer 88.
 # One Film pass processes both worlds together, without a finished-image seam.
 var candidates:Array[ShaderMaterial]=[level.art.forest_integration.material_value]
 for film in get_tree().get_nodes_in_group("film_look"):
  if film.lens_material!=null:candidates.append(film.lens_material)
 for mat in candidates:
  var known:=covered_materials.find(mat)
  if known>=0 and mat.shader==installed_shaders[known]:continue
  var original:Shader=original_shaders[known] if known>=0 else mat.shader
  var shader:=Shader.new()
  var code:String=original.code
  var declaration:="uniform vec2 regional_lens=vec2(2.,3.);\nuniform vec2 bay_world=vec2(0.,1.);\nuniform bool bay_active=false;\n"
  if code.contains("float optical_profile="):
   declaration+="vec3 bay_encode(vec3 c){return mix(c*12.92,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),c));}\nvec3 bay_decode(vec3 c){return mix(c/12.92,pow(max((c+.055)/1.055,vec3(0.)),vec3(2.4)),step(vec3(.04045),c));}\n"
   code=code.replace("if(player_plane_focus<=0.0)return 1.0;","if(player_plane_focus<=0.0 || (bay_active && bay_world.x+uv.x*bay_world.y>380.))return 1.0;")
   var split:int=code.find("void fragment()")
   var body:String=code.substr(split)
   for pair in [["route_softness","local_route"],["mine_atmosphere","local_mine"],["environment_softness","local_environment"],["player_plane_focus","local_focus"],["grain","local_grain"],["scratches","local_scratches"]]:
    var regex:=RegEx.new();regex.compile("\\b"+pair[0]+"\\b");body=regex.sub(body,pair[1],true)
   body=body.replace("vec2 uv = SCREEN_UV;","""float regional=smoothstep(regional_lens.x,regional_lens.y,SCREEN_UV.x);
 float shore=bay_active?(1.-smoothstep(180.,380.,bay_world.x+SCREEN_UV.x*bay_world.y)):0.;
 float local_route=route_softness*(1.-regional);
 float local_mine=mine_atmosphere*(1.-regional);
 float local_environment=environment_softness*(1.-regional);
 float local_focus=player_plane_focus*mix(1.-regional,1.,shore);
 float local_grain=mix(grain,.022,regional);
 float local_scratches=mix(scratches,.2,regional);
 vec2 uv=SCREEN_UV;""")
   body=body.replace("float activity=1.0-smoothstep(.30,1.55,reach);","float activity=mix(1.0-smoothstep(.30,1.55,reach),1.0,shore);")
   # Colour transfer is paired in route-owned layers, not this shared material.
   code=code.substr(0,split)+body
  else:
   code=code.replace("COLOR=vec4(scene+vec3(bounce+scatter),1.0);","COLOR=vec4(mix(scene+vec3(bounce+scatter),texture(screen_tex,SCREEN_UV).rgb,smoothstep(regional_lens.x,regional_lens.y,SCREEN_UV.x)),1.);")
  shader.code=code.replace("render_mode unshaded;","render_mode unshaded;\n"+declaration)
  if known<0:
   original_shaders.append(original);covered_materials.append(mat);installed_shaders.append(shader)
  else:installed_shaders[known]=shader
  mat.shader=shader
func _sync_shared_optics()->void:
 var lens:=Vector2(2.,3.)
 var bounds:=Vector2.ZERO
 var distance_visible:bool=sky_layer.visible or layer.visible
 if distance_visible:
  var width:float=level.get_viewport_rect().size.x
  var at:Vector2=(level.camera.position-mapping)*.5
  var zoom_value:float=level.camera.zoom.x*2.
  lens=Vector2((-650.-at.x)*zoom_value/width+.5,(-350.-at.x)*zoom_value/width+.5)
  bounds=Vector2(at.x-width/(2.*zoom_value),width/zoom_value)
 if encoder_material!=null:
  encoder_layer.visible=distance_visible
  encoder_material.set_shader_parameter("regional_lens",lens)
  decoder_layer.visible=distance_visible
  decoder_material.set_shader_parameter("regional_lens",lens)
 for mat in covered_materials:
  mat.set_shader_parameter("regional_lens",lens)
  mat.set_shader_parameter("bay_world",bounds)
  mat.set_shader_parameter("bay_active",distance_visible)
func _build_colour_transfer()->void:
 # Encode once, then let all Film taps use the encoded buffer. Encoding every
 # one of 48 optical samples multiplied high-resolution GPU cost needlessly.
 encoder_layer=CanvasLayer.new();encoder_layer.layer=98;add_child(encoder_layer)
 var quad:=ColorRect.new();quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 quad.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var shader:=Shader.new()
 shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex:hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 regional_lens=vec2(2.,3.);
void fragment(){
 vec3 c=texture(screen_tex,SCREEN_UV).rgb;
 float weight=smoothstep(regional_lens.x,regional_lens.y,SCREEN_UV.x);
 vec3 encoded=mix(c*12.92,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),c));
 COLOR=vec4(mix(c,encoded,weight),1.);
}
"""
 encoder_material=ShaderMaterial.new();encoder_material.shader=shader;quad.material=encoder_material;encoder_layer.add_child(quad)
 var copy:=BackBufferCopy.new();copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT;encoder_layer.add_child(copy)
 encoder_layer.hide()
 decoder_layer=CanvasLayer.new();decoder_layer.layer=102;add_child(decoder_layer)
 # Refresh the screen copy AFTER global Film; it otherwise still contains
 # the pre-Film encoded buffer. Both transfer layers share one lifetime.
 var finished:=BackBufferCopy.new();finished.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT;decoder_layer.add_child(finished)
 var decode_quad:=ColorRect.new();decode_quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 decode_quad.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var decode_shader:=Shader.new()
 decode_shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex:hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 regional_lens=vec2(2.,3.);
void fragment(){
 vec3 c=texture(screen_tex,SCREEN_UV).rgb;
 vec3 linear=mix(c/12.92,pow(max((c+.055)/1.055,vec3(0.)),vec3(2.4)),step(vec3(.04045),c));
 COLOR=vec4(mix(c,linear,smoothstep(regional_lens.x,regional_lens.y,SCREEN_UV.x)),1.);
}
"""
 decoder_material=ShaderMaterial.new();decoder_material.shader=decode_shader;decode_quad.material=decoder_material;decoder_layer.add_child(decode_quad)
 decoder_layer.hide()
func present_mine_camera(dt:float)->bool:
 if not initialized or active or finished or not level.bridge_to_c.active:return false
 var relay=level.bridge_to_c.mine_trial.gap.art.pair_room.relay
 if not (relay.airborne or relay.cart_landed) or relay.wrecked or relay.exit_cart_falling:return false
 if not camera_seeded:
  stage.camera.position=(level.camera.position-MINE_MAP)*.5
  stage.camera.zoom=level.camera.zoom*2.;camera_seeded=true
 var feet:Vector2=(level.player.position+Vector2(13,54)-MINE_MAP)*.5
 var frame:=Engine.get_physics_frames()
 if camera_frame!=frame:
  stage.frame_camera(dt,feet);camera_frame=frame
 level.camera.position=stage.camera.position*2.+MINE_MAP
 level.camera.zoom=stage.camera.zoom*.5
 level.camera_x=level.camera.position.x-640.;level.camera_y=level.camera.position.y-360.
 level.chapter_framing.zoom=level.camera.zoom.x
 level.camera.force_update_scroll()
 return true
func _exit_tree()->void:
 for i in covered_materials.size():
  if covered_materials[i].shader==installed_shaders[i]:covered_materials[i].shader=original_shaders[i]
 if is_instance_valid(focus_proxy):focus_proxy.queue_free()
 if saved_cull!=0 and is_instance_valid(level) and level.is_inside_tree():level.get_viewport().canvas_cull_mask=saved_cull
