shader_type canvas_item;
render_mode unshaded;
uniform vec2 camera=vec2(0.);
uniform vec2 screen_size=vec2(1280.,720.);
uniform float zoom=1.;
uniform int port=0;
void fragment(){
 vec4 c=texture(TEXTURE,UV);
 float x=(UV.x-.5)*screen_size.x/zoom+camera.x;
 // Spatial overlap of matched ground and a shared panorama, never a timed fade.
 if(port==1)c.a*=smoothstep(-125.,-95.,x);
 if(port==2)c.a*=1.-smoothstep(2580.,2640.,x);
 COLOR=c;
}
