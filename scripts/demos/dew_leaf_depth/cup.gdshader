shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#define LIQUID
#include "cup_surface.gdshaderinc"
uniform sampler2D rim : filter_linear, repeat_disable;
uniform sampler2D leaf : hint_screen_texture, repeat_disable, filter_linear;

// Concentric capillary ripples are confined to the active impact patch.
vec2 impact(vec2 p,vec2 strike) {
	float d=length(p-vec2(strike.x,0.));
	float energy=min(1.35,strike.y)*exp(-d*.041);
	float phase=d*.23-clock*5.4;
	return energy*vec2(cos(phase),pow(.5+.5*sin(phase),5.)*.61+exp(-d*.064));
}

void fragment(){
	float depth=hydraulic.r;
	if(depth<.025 || bank_clearance<0.) discard;
	float path=1.-exp(-.054*depth);
	vec2 flow=hydraulic.gb;
	float velocity=length(flow)/max(6.,depth);
	float running=smoothstep(.22,3.8,velocity)*smoothstep(.4,4.,depth);
	vec2 drop=impact(plane,impacts.xy)+impact(plane,impacts.zw);
	float x=plane.x, z=plane.y;
	vec2 fruit_delta=plane-vec2(fruit,0.);
	vec2 foot_delta=plane-vec2(boot,0.);
	float stone=exp(-abs(length(fruit_delta)-32.)*.11);
	float shoe=exp(-length(foot_delta)*.077);
	float movement=min(1.,dot(abs(motion),vec2(stone,shoe))*.009);

	// Two local flow phases have different origins around the pool.
	// With no velocity both converge to the same, stationary sample.
	vec2 q=plane*vec2(.034,.071);
	float a=fract(clock*.31+noise(q*.4));
	float b=fract(a+.5);
	vec2 drift=flow*.012*running;
	float detail=mix(noise(q-drift*a),noise(q-drift*b),abs(2.*a-1.))-.5;
	vec2 slope=gradient+vec2(.04,.12)*drop.x+detail*vec2(.085,.2)*(running+movement);
	vec3 normal=normalize(vec3(slope.x,C,slope.y));
	float cosine=clamp(dot(normal,vec3(0.,S,C)),0.,1.);
	float fresnel=.02+.98*pow(1.-cosine,5.);
	float occlusion=exp(-pow(abs(fruit_delta.x+detail*5.)/31.,2.))
		+exp(-pow(abs(foot_delta.x+detail*4.)/13.,2.));
	float light=1.-.84*min(1.,occlusion)*smoothstep(-24.,22.,z);

	// Refract the opaque bed. Absorption depends on the path through water.
	vec2 shift=(vec2(0.,-4.3)-slope*vec2(10.,7.))*path;
	float bed=textureLod(leaf,SCREEN_UV+shift/VIEWPORT_SIZE,0.).r;
	float through=bed*exp(-.011*depth)*(1.-fresnel)*light;
	// Project the luminous rim into the local reflection direction.
	float span=lower?596.:839.;
	float u=UV.x+(slope.x*15.+detail*2.)/span;
	float bulbs=textureLod(rim,vec2(u,.5),0.).r*.4+
		(textureLod(rim,vec2(u-.0014,.5),0.).r+textureLod(rim,vec2(u+.0014,.5),0.).r)*.3;
	// Reflect individual luminous tips at different heights. Only a
	// moving patch wrinkles their image. No travelling pattern at rest.
	float jitter=noise(vec2(x*.052,z*.043));
	float arc=z+slope.y*26.+detail*4.+5.*sin(x*.021);
	float band=arc+24.+(noise(vec2(x*.047,1.))-.5)*36.;
	float mirror=exp(-abs(band)*.33)*smoothstep(.30,.73,bulbs)*.68;
	float opening=exp(-pow(abs(arc+9.)*.037,2.))*(.22+.28*jitter);
	float shore=exp(-abs(depth-1.6)*.77)*smoothstep(.9,6.,bank_clearance);
	// Narrow grazing reflection at the far contact. It follows the wet
	// contour as the leaf bends and fades where the back rim occludes it.
	float back=1.-smoothstep(-26.,-7.,z);
	float boundary=min(depth-2.4,(60.+z)*.85-3.);
	float meniscus=back*exp(-abs(boundary)*.66)*smoothstep(2.,10.,bank_clearance);
	float shine=(mirror+sqrt(fresnel)*opening+.036+meniscus*(.16+.38*jitter))*light;
	// Small broken highlights in the current, a soft caustic underneath.
	float rake=arc*.28+detail*3.+(jitter-.5)*3.+.38*drop.x;
	float line=pow(.5+.5*cos(rake),10.);
	float lit_ridge=smoothstep(.05,.46,detail+.24*jitter);
	float ripple=line*lit_ridge*(.16+.43*running+.4*movement);
	float edge=.36*shore*(.55+.75*jitter);
	shine+=edge+drop.y+ripple*light+(.15*stone+.15*shoe)*(.73+detail);
	shine+=smoothstep(.06,.39,detail)*(.25*running+.32*movement);
	// Light converges just inside the curved bank. Keep the dark
	// rib visible through the bright crescent.
	float focus=exp(-abs(arc-30.-6.*jitter)*.22)*path;
	through*=.94+path*(line*.48+.2*jitter)+focus*(.36+1.65*jitter);
	shine+=focus*.16*light;
	ALBEDO=vec3(through+pow(clamp(shine,0.,1.),2.2));
	ALPHA=smoothstep(0.,1.6,depth)*smoothstep(0.,2.5,bank_clearance)*mix(.68,1.,smoothstep(.05,.55,shine));
}
