shader_type canvas_item;
render_mode unshaded;
uniform sampler2D shoal : source_color,filter_linear_mipmap,repeat_disable;
varying vec2 world_point;
void vertex(){world_point=VERTEX;}
uniform vec2 left_ground[32];
uniform int ground_count=2;
uniform vec2 landing_face[64];
uniform int face_count=0;
float cliff_x(float y){
 float x=-320.;
 for(int i=0;i<63;i++){
  if(i>=face_count-1)break;
  vec2 a=landing_face[i];vec2 b=landing_face[i+1];
  x=mix(a.x,b.x,clamp((y-a.y)/max(.001,b.y-a.y),0.,1.));
  if(y<=b.y)break;
 }
 return x;
}
float ground(float x){
 for(int i=0;i<31;i++){
  if(i>=ground_count-1)break;
  vec2 a=left_ground[i];vec2 b=left_ground[i+1];
  if(x<=b.x)return mix(a.y,b.y,clamp((x-a.x)/max(b.x-a.x,.001),0.,1.));
 }
 return 525.;
}
void fragment(){
 vec2 p=world_point;
 float surface=ground(min(p.x,0.));
 // Extend the approved shoal's own soil section, registered to the walking
 // slope, rather than putting a black rectangle beside its gray volume.
 vec2 sample_point=vec2(max(p.x,0.),p.y);
 if(p.x<0.)sample_point=vec2(-p.x*.12,p.y-surface+525.);
 vec4 c=texture(shoal,clamp(sample_point/vec2(1914.,822.),vec2(0.),vec2(1.)));
 float below_bank=sample_point.y-(525.+.17*sample_point.x);
 float dry=(1.-smoothstep(8.,85.,below_bank))*(1.-smoothstep(190.,440.,sample_point.x));
 c.rgb=mix(c.rgb,vec3(.006),dry*.97);
 if(p.x<0.){
  float deep=max(0.,p.y-surface);
  float joins=smoothstep(-340.,0.,p.x);
  // Exposed surface stays silhouette-dark; the broad subsurface volume
  // gradually acquires the same gray as the lake plate, without a join line.
  c.rgb=mix(vec3(.005),c.rgb,joins);
  c.a=smoothstep(-1.1,1.1,p.y-surface);
 }
 // The art's final row is already submerged soil; finish below the widest
 // camera's view with continuous absorption, never a rectangular cutoff.
 c.a*=1.-step(0.,p.x);
 c.a*=smoothstep(-.7,.7,p.x-cliff_x(p.y));
 COLOR=c;
}
