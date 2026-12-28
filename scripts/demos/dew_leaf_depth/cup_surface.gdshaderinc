uniform sampler2D field : filter_linear, repeat_disable;
uniform bool lower;

uniform float clock;
uniform vec4 impacts;
uniform float fruit;
uniform float boot;
uniform vec2 motion;
varying vec2 plane;
varying vec2 gradient;
varying float bank_clearance;
varying vec4 hydraulic;
const float S = .34;
const float C = .940425;
float hash(vec2 v) {
	vec3 p=fract(v.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float ring(vec2 p,vec2 strike){
	float d=length(p-vec2(strike.x,0.));
	return min(strike.y,1.4)*exp(-d*.045)*sin(d*.19-clock*6.);
}
void vertex(){
	float x=lower?mix(1014.,1610.,UV.x):mix(686.,1525.,UV.x);
	float t=UV.y*2.-1.;
	float z=t*60.;
	vec2 edge=textureLod(field,vec2((UV.x*160.+.5)/161.,.5/12.),0.).rg;
	float height=max(0.,edge.x-edge.y);
	// The bed and free surface use the same cross section as the solver.
	// The high back rim curls up behind the wetted portion of the basin.
	float bank=t*t*((lower?9.:18.)+19.*t*t);
	float lip=20.4+.64*((lower?9.:18.)+19.);
	float y=edge.x+z*S-bank*.64;
	#ifndef LIQUID
		if(t<0.) y-=(height-lip)*smoothstep(.55,1.,-t);
		y=mix(edge.x,y,smoothstep(0.,12.,height));
	#endif
	float cell=(x-(lower?1040.:782.))/(lower?10.:12.);
	hydraulic=textureLod(field,vec2(clamp(cell,0.,48.)+.5,UV.y*10.+1.5)/vec2(161.,12.),0.);
	hydraulic.r*=smoothstep(-.2,1.25,min(cell,48.-cell));
	plane=vec2(x,z);
	#ifdef LIQUID
		// Elevation is in world coordinates. Sloping ground affects the
		// depth and wet footprint but does not tilt a resting free surface.
		float wave=ring(plane,impacts.xy)+ring(plane,impacts.zw);
		y=hydraulic.a+z*S-wave*smoothstep(.2,3.,hydraulic.r);
		// The near half continues up to the rolled front lip. Only its
		// projection toward the camera widens in the deep part of the cup.
		y+=smoothstep(.0,1.,t)*max(0.,edge.x-hydraulic.a-17.);
		bank_clearance=y-edge.y;
		// Smooth vertex normals from the height field avoid triangle glints.
		vec2 texel=1./vec2(161.,12.);
		vec2 c=vec2(clamp(cell,1.,47.)+.5,clamp(UV.y*10.+1.5,2.5,10.5))*texel;
		float sx=textureLod(field,c+vec2(texel.x,0.),0.).a-textureLod(field,c-vec2(texel.x,0.),0.).a;
		float sz=textureLod(field,c+vec2(0.,texel.y),0.).a-textureLod(field,c-vec2(0.,texel.y),0.).a;
		gradient=clamp(vec2(sx/(lower?20.:24.),sz/24.),vec2(-.45),vec2(.45));
	#endif
	VERTEX=vec3(x,(S*z-y)/C,z);
}
