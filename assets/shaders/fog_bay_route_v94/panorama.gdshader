shader_type canvas_item;
render_mode unshaded;
uniform sampler2D landscape:source_color,filter_linear_mipmap;
uniform sampler2D left_extension:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D bay_original:source_color,filter_linear_mipmap,repeat_disable;
uniform vec2 camera=vec2(0.);
uniform vec2 screen_size=vec2(1280.,720.);
uniform float zoom=1.;
uniform bool screen_projection=false;
uniform bool cover_only=false;
uniform bool shore_depth=false;
#include "res://assets/shaders/fog_bay_route_v94/shore_landscape.gdshaderinc"
varying vec2 point;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
void fragment(){
 vec2 p=screen_projection?(UV-.5)*screen_size/zoom+camera:point;
 vec2 bay_uv=clamp(p/vec2(1914.,822.),vec2(0.),vec2(1.));
 vec3 original=texture(bay_original,bay_uv).rgb;
 vec3 c=original;
 if(p.x<0.){
  float x=p.x;
  if(x< -1000.)x=-1000.-170.*(1.-exp((x+1000.)/170.));
  vec2 uv=clamp(vec2((x+1200.)/1600.,p.y/822.),vec2(.001),vec2(.999));
  vec3 ext=texture(left_extension,uv).rgb;
  // The extension includes shore reeds at its lower edge. In the mine's
  // negative-X air column use the accepted edge fog below the distant trees,
  // keeping foreground planting on the actual bank instead of in the abyss.
  ext=mix(ext,texture(bay_original,vec2(0.,bay_uv.y)).rgb,smoothstep(.70,.82,uv.y));
  // Match the actual edge's vertical luminance structure, only OUTSIDE
  // the approved canvas. This never blends a new forest across the bay.
  // Crossfade radiance, never subtract a sampled tree column: that
  // projects branches into long horizontal dark streaks across the fog.
  ext=mix(ext,texture(bay_original,vec2(0.,bay_uv.y)).rgb,smoothstep(-320.,0.,p.x));
  c=max(ext,vec3(0.));
 }else if(p.x>1914.){
  float x=1914.+400.*(1.-exp(-(p.x-1914.)/400.));
  vec2 uv=clamp((vec2(x,p.y)-vec2(-650.,-270.))/vec2(3000.,1200.),vec2(.001),vec2(.999));
  c=mix(original,texture(landscape,uv).rgb,smoothstep(1914.,2214.,p.x));
 }
 float outside_y=max(-p.y,p.y-822.);
 c=mix(c,vec3(.15),smoothstep(0.,650.,outside_y));
 if(shore_depth)c=vec3(shore_landscape(c.r,p));
 // Only the distant atmosphere overlaps. Never clip live silhouettes.
 float coverage=cover_only?step(0.,p.x):1.;
 COLOR=vec4(c,coverage);
}
