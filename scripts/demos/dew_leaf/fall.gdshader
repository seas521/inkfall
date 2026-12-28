shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float seed;

float hash(vec2 v) {
	vec3 p=fract(v.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 q) {
	vec2 p=floor(q),f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+1.),f.x),f.y);
}
void fragment() {
	float x=UV.y*2.-1.;
	float age=UV.x;
	float feed=clock-age;
	float fold=smoothstep(-.01,.09,-age);
	float head=1.-smoothstep(-.12,-.058,age);
	float t=feed*22.+seed*47.;
	float warp=noise(vec2(t*.41,seed+clock*.83))-.5;
	float stretch=smoothstep(.07,.44,age);
	float lump=noise(vec2(t*1.92,seed+6.));
	float q=x+warp*.28+stretch*.32*(lump-.5);
	float billow=noise(vec2(q*3.2,t*.75));
	float flecks=noise(vec2(x*7.+billow,t*1.8));
	float air=noise(vec2(q*13.,t*3.57));
	float rim=abs(q)+.21*(billow-.5)+.12*(flecks-.5);
	float width=.68+.09*sin(t*.7)+.12*fold+stretch*.45*(lump-.5);
	float film=1.-smoothstep(width-.26,width+.11,rim);
	float breakage=stretch*smoothstep(.36,.74,1.-billow*.74-lump*.26)*.66;
	float glint=smoothstep(.53,.93,.46*billow+.33*flecks+.21*air);
	float edge=exp(-abs(rim-width+.15)*14.);
	float body=.36+.31*billow+.18*flecks+.12*fold;
	// Air bubbles accumulate at the turn and travel with the falling sheet.
	float bubbles=smoothstep(.61,.84,air*.6+flecks*.4);
	body+=bubbles*(fold*.29+.5*smoothstep(.14,.42,age));
	float alpha=(body+glint*.64+edge*.53-breakage)*film;
	alpha+=(1.-film)*smoothstep(.72,.92,air)*.64;
	float reflectance=.74+.25*smoothstep(.17,.65,flecks+edge*.6);
	COLOR=vec4(vec3(reflectance),clamp(alpha,0.,1.)*(1.-head));
}
