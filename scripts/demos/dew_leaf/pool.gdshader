shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float hit;
uniform float force;
uniform float span;
uniform float drift;
uniform float contact;
uniform float current[49];
uniform vec2 secondary;
uniform vec4 runback;
float hash(vec2 q){
	vec3 p=fract(q.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float n(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
// Ripples are local to the surface mesh. A spent, dry cell has zero area.
float splash(float x, float energy, float y, float chop) {
	float d=length(vec2(x,(y-contact)*86.));
	float fade=exp(-abs(x)*.011)*min(1.3,energy);
	float phase=d*.283-clock*13.+chop*2.63;
	float ring=pow(.5+.5*sin(phase),7.);
	float foam=exp(-d*.043)*(.7+.51*chop);
	return fade*(.06+ring*(.29+.45*chop)+foam*.88);
}
void fragment(){
	float x=UV.x*span;
	float y=UV.y;
	float t=clock;
	vec2 uv=vec2((x-drift)*.057,y*16.);
	float chop=n(uv*1.4+vec2(.9*t,t*1.8))+.47*n(uv*3.+vec2(t*3.,-t*4.));
	float v=.18+.13*chop+.44*smoothstep(.91,1.28,chop);
	// Advect two sets of reflections. Blend locally rather than reversing
	// the entire sheet whenever the leaf changes direction.
	float cell=UV.x*48.;
	int i=clamp(int(cell),0,47);
	float flux=mix(current[i],current[i+1],fract(cell));
	vec2 eddy=vec2(x*.039+chop*.26,y*8.+.45*sin(x*.065+t));
	float runs=n(eddy-vec2(t*5.5,0.))*max(0.,flux)
	          +n(eddy+vec2(t*5.5,0.))*max(0.,-flux);
	v+=.038*abs(flux)+.46*smoothstep(.53,1.02,runs+.11*chop);
	v+=splash(x-hit,force,y,chop);
	v+=splash(x-secondary.x,secondary.y,y,chop);
	if(runback.y+runback.w>.005){
		v+=splash((x-runback.x)*1.9,runback.y,y,chop);
		v+=splash((x-runback.z)*1.9,runback.w,y,chop);
	}
	COLOR=vec4(vec3(v),.37+.63*smoothstep(.0,.25,y));
}
