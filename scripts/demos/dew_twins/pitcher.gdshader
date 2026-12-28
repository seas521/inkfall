shader_type canvas_item;
render_mode unshaded;
// Shallow side view through the translucent part of the folded petal.
// Keep the keel black and catch the light only where a ripple faces the lamp.
uniform float clock;
uniform float water_y;
uniform float jet;
uniform float sway;
uniform float spout;
uniform float level;
void fragment(){
	vec2 p = UV*vec2(250.,124.)-vec2(125.,30.);
	float x = p.x;
	float a = abs(x)/125.;
	float bed = 84.-113.*pow(a,2.17);
	float travel = abs(x-spout);
	float ring = sin(.19*travel-6.7*clock)*exp(-.034*travel);
	float bow = sway*x*.047 + jet*ring*1.8;
	float depth = p.y-water_y-bow;
	float wet = smoothstep(-1.,1.,depth);
	float basin = smoothstep(.1,6.,bed-p.y)*smoothstep(.1,4.,p.y+27.*pow(a,3.));
	float shine = exp(-pow(abs(x-15.*sin(clock*.65))*.017,2.));
	float mist = exp(-.05*max(depth,0.));
	float thread = .5+.5*sin(.13*x+clock*2.6+ring*1.4);
	float skin = exp(-depth*depth*.34);
	float rays = .7+.2*sin(.073*x+.04*p.y+clock*.32)+.1*cos(.21*x+.9*clock);
	float reflection = exp(-travel*.059)*jet*(.43+.1*thread)*mist;
	float caustic = (.095+.16*shine)*rays*mist;
	float glint = (.06+.66*shine*shine+.16*thread*jet)*skin;
	float tint = .055+caustic+reflection+glint;
	float deep = smoothstep(.01,.12,level);
	COLOR = vec4(vec3(tint),basin*max(wet*.78,skin)*deep);
}
