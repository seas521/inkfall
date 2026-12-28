shader_type canvas_item;
render_mode unshaded;
varying vec2 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
float h(vec2 p){vec3 a=fract(p.xyx*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float f(vec2 p){
 vec2 i=floor(p),t=fract(p);t=t*t*(3.-2.*t);
 return mix(mix(h(i),h(i+vec2(1,0)),t.x),mix(h(i+vec2(0,1)),h(i+1.),t.x),t.y);
}
void fragment(){
 vec2 p=world;
 float cave=smoothstep(800.,2600.,p.y);
 float x=mod(p.x+160.,598.)-299.;
 float y=mod(p.y+426.,730.)-318.;
 float arch=(1.-smoothstep(205.,235.,length(vec2(x,min(y,0.)))))*(1.-smoothstep(150.,340.,y));
 float shade=.285+.23*f(p/320.+vec2(TIME*.018,0))+.08*f(p/94.)+(1.-cave)*arch*.125;
 shade+=cave*(.16*f(vec2(p.x/430.,p.y/980.))-.06);
 float nest = 1.-smoothstep(430.,1020.,length((p-vec2(-370.,-3060.))*vec2(1.,1.8)));
 shade=mix(shade,.09+.15*f(p/245.+vec2(TIME*.02,0.)),nest);
 shade*=1.-.56*smoothstep(.22,.78,length(SCREEN_UV-.5));
 COLOR=vec4(vec3(shade+.018*(h(floor(FRAGCOORD.xy))-.5)),1);
}
