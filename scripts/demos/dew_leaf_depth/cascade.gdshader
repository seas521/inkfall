shader_type canvas_item;
render_mode unshaded;
#define SPILL
uniform sampler2D backdrop : hint_screen_texture, repeat_disable, filter_linear;
#include "flow.gdshaderinc"
