shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "cup_surface.gdshaderinc"

void fragment(){
	float fan=UV.x/(1.02-.27*UV.y);
	float veins=noise(vec2(fan*82.,UV.y*2.1))*.6+noise(vec2(fan*155.,UV.y*3.))*.4;
	float glow=exp(-pow(abs(UV.x-.43)*3.7,2.));
	float v=.038+(.27*glow+.08)*(.55+.65*veins)*(1.-smoothstep(0.,.7,UV.y));
	ALBEDO=vec3(pow(v,2.2));
}
