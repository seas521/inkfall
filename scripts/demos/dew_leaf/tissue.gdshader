shader_type canvas_item;
render_mode unshaded;
uniform bool interior;
uniform bool small;
float hash(vec2 p) {
	vec3 a = fract(p.xyx*vec3(.103,.113,.097));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment(){
	float x=UV.x;
	float y=UV.y;
	float root=small?.51:.36;
	float fan=(x-root)/(interior?1.28-y*.42:1.0-y*.51);
	vec2 p=vec2(72.*fan+1.4*sin(x*15.+y*2.),y*1.32);
	float veins=.55*noise(p)+.32*noise(p*2.7)+.13*noise(p*7.);
	float light=exp(-pow(abs(x-.43)*3.8,2.0));
	float v;
	if (interior) {
		v=.055 + (.28*light+.09)*(1.0-.46*y)*(.64+veins*.64);
		v+=.065*(1.-smoothstep(0.,.23,y));
		v+=.06*light*noise(p*.19);
	} else {
		v=.025+.045*y*y*(.62+veins)+.02*veins;
		v+=.033*(1.-smoothstep(.0,.085,y))*light;
	}
	COLOR=vec4(vec3(v),1.);
}
