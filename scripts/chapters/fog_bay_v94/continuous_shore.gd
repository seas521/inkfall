extends Node2D
func _ready()->void:
 z_index=20
 material=ShaderMaterial.new()
 material.shader=preload("res://assets/shaders/fog_bay_route_v94/continuous_shore.gdshader")
 material.set_shader_parameter("shoal",preload("res://assets/art/fog_bay_static_v90/20-left-shoal.png"))
 var contour:=PackedVector2Array()
 var profile:PackedVector2Array=get_parent().LEFT_PROFILE
 for i in range(profile.size()-1):
  if profile[i].x<=0.:contour.append(profile[i])
 material.set_shader_parameter("ground_count",contour.size())
 contour.resize(32)
 material.set_shader_parameter("left_ground",contour)
 queue_redraw()
func _draw()->void:
 draw_rect(Rect2(-900,0,900,1450),Color.WHITE)
