shader_type canvas_item;
// UV follows the material through its turn: dense and open patches travel with it.
uniform bool underside=false;
void fragment(){
	float u=UV.x, v=UV.y;
	float warp=v+.12*sin(5.2*u+2.8*v)+.027*sin(22.*u-4.*v);
	float weft=u+.14*sin(7.*v+3.*u);
	float fine=.5+.5*sin(241.*warp+2.*sin(47.*weft));
	float slubs=.5+.5*sin(87.*weft+9.*warp);
	float density=.45+.26*fine+.18*slubs+.11*sin(15.*warp);
	float compact=smoothstep(.37,.94,COLOR.a);
	float ragged=min(min(u,1.-u),min(v,1.-v))+.012*sin(39.*v+11.*u);
	// Torn panels wind diagonally around the load. Large openings expose
	// insect bodies between the folds even in the final, compact shape.
	float course=3.4*u+1.6*v+.20*sin(11.*v)+.09*sin(19.*u);
	float band=1.-smoothstep(.022,.074,abs(fract(course)-.5));
	COLOR.rgb*=.69+.19*fine+.07*slubs;
	if(underside){
		float fray=smoothstep(.0,.15,sin(10.*u+3.*v)+.48*sin(19.*v)+.52);
		COLOR.a*=mix(.35,.38*fray,compact);
		COLOR.rgb=vec3(.46+.19*fine);
	}else{
		COLOR.a*=mix(1.,.006+.52*band,compact);
	}
	COLOR.a*=mix(pow(density,3.),.73+.25*density,compact)*smoothstep(-.01,.045,ragged);
}
