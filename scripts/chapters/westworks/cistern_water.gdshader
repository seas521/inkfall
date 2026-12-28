shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform vec2 extent;
uniform float origin_x;
uniform float level;
uniform float surge;
uniform sampler2D waves:filter_linear,repeat_disable;
uniform float raft;
uniform float gate_age;

float gray(vec2 uv){return dot(texture(scene,uv).rgb,vec3(.299,.587,.114));}
void fragment(){
 vec2 p=UV*extent;
 float x=p.x+origin_x;
 float t=gate_age;
 float swell_h=step(1.,origin_x)*texture(waves,vec2((p.x/5.+.5)/79.,.5)).r;
 float gate=abs(x-290.);
 float travel=max(gate_age-gate/186.,0.);
 float energy=surge*exp(-gate*.003)*smoothstep(0.,.47,travel);
 float front=travel*exp(-travel*3.4);
 float impulse=26.*front*(1.-1.8*travel);

 float wave=impulse+energy*(.36*sin(gate*.048-t*4.1)+.13*sin(gate*.087-5.6*t)) + swell_h;
 float z=p.y-level-wave;
 vec2 step_uv=SCREEN_PIXEL_SIZE/vec2(length(dFdx(p)),length(dFdy(p)));
 if(z<0.) discard;
 // Only displaced water distorts the reflection. No painted line at the surface.
 float strength=energy*.78+abs(swell_h)*.21;
 float swell=sin(.037*x+.34*z-t*.73+sin(.11*z+t*.86));
 float small=sin(x*.083+.73*z+t*1.8+.77*swell);
 vec2 bend=vec2(small+swell,1.9*swell+.79*small)*strength;
 float edge=smoothstep(0.,7.,min(p.x,extent.x-p.x));
 bend*=edge;
 // Refraction shortens the visible depth of submerged brackets and pipe.
 float apparent=z*(.82+.1*smoothstep(0.,240.,z));
 vec2 offset=vec2((1.-exp(-z*.08))*2.3*edge,apparent-z);
 float submerged=gray(SCREEN_UV+step_uv*(offset+bend*.55));
 float reflectedDepth=min(level-1.,z*1.3+1.8+bend.y*2.);
 float reflected=gray(SCREEN_UV+step_uv*(vec2(bend.x*2.,-z-reflectedDepth)));
 // Transmit the illuminated back wall. Water has no light source of its own.
 float transmitted=submerged*(.36+.54*exp(-z*.005));
 float glancing=exp(-z*.096);
 float fresnel=.075*exp(-z*.022)+.34*glancing;
 float value=mix(transmitted,reflected,fresnel)+reflected*.19*exp(-z*.047);
 value+=reflected*exp(-z*.48)*.46;
 // Ripple slopes briefly catch the same light that hits the wall above.
 value+=reflected*strength*smoothstep(.38,1.85,swell+small)*glancing*.29;
 float hull=raft*smoothstep(148.,152.,p.x);
 value=mix(value,submerged*.66,hull*(1.-smoothstep(0.,3.,z))*(1.-smoothstep(.002,.022,submerged)));
 COLOR=vec4(vec3(value),.91);
}
