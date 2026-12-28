shader_type canvas_item;
render_mode unshaded;
uniform vec2 a;
uniform vec2 b;
varying vec2 pos;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec2 r1=pos-a,r2=pos-b;
	float d1=length(r1)-14.7;
	float d2=length(r2)-21.4;
	// A liquid bridge joins close beads, then pinches off as they roll apart.
	float h=clamp(.5+.5*(d2-d1)/8.,0.,1.);
	float d=mix(d2,d1,h)-8.*h*(1.-h);
	vec2 p=mix(r2/21.4,r1/14.7,h);
	float rim=exp(-abs(d)*.39);
	float glint=exp(-length(p-vec2(-.24,-.52))*6.);
	float foot=exp(-length((p-vec2(.11,.76))*vec2(1.,2.))*1.72);
	float scatter=exp(-abs(d)*.095);
	float alpha=.28+.48*rim+.22*scatter+glint*1.6+foot;
	COLOR=vec4(vec3(1.),mix(clamp(alpha,0.,1.),.29*scatter,smoothstep(-.7,.9,d)));
}
