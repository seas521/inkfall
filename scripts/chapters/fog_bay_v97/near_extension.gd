extends Node2D
# Additional framing exists only left of the accepted bay's x=0 boundary.
const SOURCE=preload("res://assets/art/fog_bay_entry_v97/left-foreground.png")
func _ready()->void:
 var plate:=Sprite2D.new();plate.centered=false;plate.texture=SOURCE
 plate.position=Vector2(-1180,-10);plate.scale=Vector2(1180,832)/Vector2(SOURCE.get_size())
 var matte:=ShaderMaterial.new();var shader:=Shader.new()
 shader.code="shader_type canvas_item; render_mode unshaded; void fragment(){vec4 c=texture(TEXTURE,UV); c.rgb=vec3(.003); c.a*=1.-smoothstep(.45,.6,UV.y); c.a*=1.-smoothstep(.94,1.,UV.x)*smoothstep(.2,.35,UV.y); COLOR=c;}"
 matte.shader=shader;plate.material=matte;add_child(plate)
