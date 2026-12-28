shader_type canvas_item;
render_mode unshaded;
uniform float density;
uniform bool intake_wall;
uniform bool rail_bank;
uniform float softness;
uniform float origin;
uniform vec4 ramps[4];
uniform vec4 widths;
uniform float blur_radius;

// Resolve long rail edges directly at the display sample. The cached layer
// contains only the large masses, so subpixel camera motion cannot reveal its grid.
float walkway(vec2 p,vec4 ends,float width){
 vec2 v=ends.zw-ends.xy;
 float run=length(v);
 vec2 dir=v/run;
 vec2 q=p-ends.xy;
 float x=q.x/dir.x;
 float y=dot(q,vec2(-dir.y,dir.x));
 float h=width*.5;
 float rail=h+38.;
 float pitch=run/ceil(run/86.);
 float post=abs(mod(x+pitch*.5,pitch)-pitch*.5)*dir.x;
 float d=min(abs(y)-h,abs(y+rail)-2.);
 d=min(d,max(post-2.4,max(-y-rail,y)));
 d=max(d,max(x-run,-x));
 return 1.-smoothstep(-blur_radius,blur_radius,d);
}
void fragment(){
 vec2 d=TEXTURE_PIXEL_SIZE*softness;
 float mask=texture(TEXTURE,UV).a*.24;
 mask+=.13*(texture(TEXTURE,UV+vec2(d.x,0.)).a+texture(TEXTURE,UV-vec2(d.x,0.)).a+
             texture(TEXTURE,UV+vec2(0.,d.y)).a+texture(TEXTURE,UV-vec2(0.,d.y)).a);
 mask+=.06*(texture(TEXTURE,UV+d).a+texture(TEXTURE,UV-d).a+
             texture(TEXTURE,UV+vec2(d.x,-d.y)).a+texture(TEXTURE,UV+vec2(-d.x,d.y)).a);
 vec2 p=UV*vec2(7800.,4200.)-vec2(4200.,600.);
 for(int i=0;i<4;i++){
  vec4 r=ramps[i];
  if(widths[i]>0. && p.x>r.x-80. && p.x<r.z+80. && p.y>min(r.y,r.w)-100. && p.y<max(r.y,r.w)+45.){
   mask=max(mask,walkway(p,r,widths[i]));
  }
 }
 float floor_mist=smoothstep(.28,.87,UV.y)*.24;
 float edge=smoothstep(0.,.07,UV.y)*(1.-smoothstep(.92,1.,UV.y));
 // Let the upper bank and the intake crown vanish separately into the
 // shaft air. Their cached silhouettes have different parallax offsets.
 if(p.x< -1100.){
  float well=1.-smoothstep(-1630.,-1100.,p.x);
  if(intake_wall){
   float lower=smoothstep(1790.,2060.,p.y);
   float upper=1.-smoothstep(1670.,1860.,p.y);
   mask*=mix(1.,max(upper,lower),well);
  }
  if(rail_bank)mask*=1.-well*smoothstep(1780.,2020.,p.y);
 }
 COLOR=vec4(0.,0.,0.,mask*density*edge*(1.-floor_mist)*smoothstep(origin,origin+.05,UV.y));
}
