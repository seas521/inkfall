shader_type canvas_item;
render_mode unshaded;
float rand(vec2 p) {
	vec3 a = fract(p.xyx * .1031);
	a += dot(a, a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
	vec2 i=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(rand(i),rand(i+vec2(1,0)),t.x),mix(rand(i+vec2(0,1)),rand(i+1.),t.x),t.y);
}
void fragment(){
	vec2 p=UV*vec2(6400.,3600.)-vec2(3200.,1800.);
	float fog=noise(p/320.+vec2(TIME*.023,0.))*.16+noise(p/94.-vec2(TIME*.017,0.))*.055;
	float x=mod(p.x+154.,530.)-265.;
	float y=mod(p.y+372.,580.)-258.;
	float arch=smoothstep(205.,173.,length(vec2(x,min(y,0.))));
	float opening=arch*smoothstep(275.,164.,y);
	float shaft=sin(p.x*.006+p.y*.001)*.055;
	float value=.25+fog+opening*.13+shaft+.14*exp(-abs(p.y-90.)/420.);
	value*=1.-.44*smoothstep(.25,.73,length(SCREEN_UV-.5));
	value+=.024*(rand(floor(FRAGCOORD.xy))-.5);
	COLOR=vec4(vec3(value),1.);
}
