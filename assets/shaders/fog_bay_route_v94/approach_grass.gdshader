shader_type canvas_item;
render_mode unshaded;
varying vec4 item_tint;
void vertex(){item_tint=COLOR;}
// Reuse the approved shoal's actual curved grass, not a second triangle turf.
void fragment(){
 vec4 source=texture(TEXTURE,UV);
 vec2 p=UV*vec2(1913.,822.);
 float soil=525.+p.x*.17;
 float roots=1.-smoothstep(soil-1.5,soil+6.,p.y);
 COLOR=vec4(vec3(.006),source.a*roots*item_tint.a);
}
