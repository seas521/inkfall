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
// Each parcel retains its time of emission. Stretch the ripples with it,
// filtering details smaller than a pixel or a frame of motion.
void fragment(){
	float x=UV.y*2.-1.;
	float age=UV.x;
	float feed=(clock-age)*9.4+seed*23.;
	float lip=1.-smoothstep(-.08,.04,age);
	float free=smoothstep(.035,.37,age);
	float twist=noise(vec2(feed*.36,seed+clock*.47))-.5;
	float bulge=noise(vec2(feed*1.1,seed))-.5;
	float q=x+.22*twist+.27*free*bulge;
	float fold=noise(vec2(q*2.5,feed*.63));
	float streak=noise(vec2(q*5.+fold*.55,feed*.32));
	float fade=1.-smoothstep(.4,1.6,fwidth(q)*5.);
	float air=mix(.5,noise(vec2(q*6.,feed*1.43)),fade);
	float width=.69+.10*lip+.35*free*bulge;
	float side=abs(q)+.13*(fold-.5)+.07*(air-.5);
	float coverage=1.-smoothstep(width-.22,width+.105,side);
	float fringe=exp(-abs(side-width+.115)*10.);
	float tear=free*smoothstep(.58,.91,1.-.73*fold-.27*bulge);
	float thread=smoothstep(.49,.87,streak*.6+fold*.4);
	// Light concentrates on the turning edges. Leave a clear window
	// down the centre of the sheet where the leaf crosses behind it.
	float lens=exp(-abs(side-width+.19)*15.);
	float core=coverage*(.115+.16*fold+.21*thread+.06*lip-.15*tear);
	float fine=smoothstep(.54,.88,streak*.72+air*.28);
	float filament=noise(vec2(q*4.1+twist,feed*.78+q));
	float twist_light=noise(vec2(q*2.2+bulge,feed*1.04));
	float rim=(.37*fringe+.14*lens)*(.13+smoothstep(.32,.72,twist_light));
	float ribbon=pow(.5+.5*sin(12.*q+3.6*twist_light+3.*fold),5.)*coverage;
	float bright=.22*ribbon+.13*coverage*fold;
	float sparkle=coverage*smoothstep(.57,.88,filament*.68+air*.32);
	float alpha=bright+core+coverage*fine*.34+.33*sparkle+rim+.21*free*smoothstep(.7,.94,air);
	float shine=clamp(alpha,0.,1.);
	vec3 light=vec3(.91+.09*streak);
	float sheet=smoothstep(-.12,-.048,age);
#ifdef SPILL
	// The front fall and the immersion pass share a screen copy taken
	// after the actor. Bend the dark leaf edge behind the transparent film.
	vec2 offset=vec2(-3.7*q+1.35*(twist_light-.5),2.9*(fold-.5)-2.6*lip);
	vec3 through=texture(backdrop,SCREEN_UV+SCREEN_PIXEL_SIZE*offset*coverage).rgb;
	float opacity=max(shine,coverage*.79);
	COLOR=vec4(mix(through,light,shine/max(.001,opacity)),opacity*sheet);
#else
	COLOR=vec4(light,shine*sheet);
#endif
}
