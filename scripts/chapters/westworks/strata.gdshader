shader_type canvas_item;
render_mode unshaded;
// The gallery supplies only depth masks. Backlight comes from the shaft.
uniform float extinction;
uniform float low;
uniform float high;
uniform float haze;
void fragment(){
 float tone=texture(TEXTURE,UV).r;
 float depth=smoothstep(low,high,tone);
 float feather=smoothstep(.0,.21,min(UV.x,1.-UV.x))*smoothstep(.0,.22,min(UV.y,1.-UV.y));
 COLOR=vec4(vec3(haze),extinction*feather*(1.-depth));
}
