shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 boot;
uniform vec2 stone;
uniform float boot_speed;
uniform float roll_speed;
uniform float clock;
uniform float light;
varying vec2 pos;
uniform sampler2D field : filter_linear, repeat_disable;
uniform bool lower;
varying float stir;
void vertex() {
	float x=VERTEX.x;
	float cell=clamp((x-(lower?1040.:782.))/(lower?10.:12.),0.,48.);
	vec4 water=textureLod(field,vec2((cell+.5)/161.,6.5/12.),0.);
	float u=lower?(x-1014.)/596.:(x-686.)/839.;
	float lip=textureLod(field,vec2((u*160.+.5)/161.,.5/12.),0.).r;
	stir=smoothstep(.25,3.,length(water.gb)/max(7.,water.r));
	if (UV.y<.5 && VERTEX.y<lip-1.) {
		float offset=abs(x-stone.x)<42.?6.:1.;
		VERTEX.y=mix(VERTEX.y,min(lip,water.a+offset),.76);
	}
	pos=VERTEX;
}
float wake(float x,float r,float v,float t) {
	float d=abs(x)-r;
	float aft=1.0-smoothstep(-6.,9.,x*sign(v));
	return sin(d*.41-t*10.)*exp(-abs(d)*.053)*(min(1.,abs(v)*.008)*(.51+aft));
}
void fragment(){
	float t=clock;
	float dx=pos.x-stone.x;
	float px=pos.x-boot.x;
	float fruit=exp(-pow(abs(dx)/47.,2.));
	float shoe=exp(-pow(abs(px)/25.,2.));
	float body=max(fruit,shoe);
	float ripple=wake(dx,28.,roll_speed,t)+wake(px,9.,boot_speed,t);
	float chop=stir*(sin(pos.x*.16-t*3.)+.38*cos(pos.x*.27+t*3.4))+.13*sin(pos.x*.21);
	float y=UV.y;
	float level=y-.10+.026*chop+.04*ripple;
	float submerged=smoothstep(.0,.075,level);
	float q=smoothstep(.0,.65,level);
	vec2 slope=vec2(1.45*chop+1.25*ripple,sin(pos.x*.24+t*2.)*.85*stir);
	// Keep the refracted image on the lit side of the leaf lip. At this
	// scale the apparent lift under the surface is only a few world pixels.
	vec2 shift=(slope+vec2(0.,-2.25))*submerged*(.48+q);
	vec2 scale=vec2(1./max(.1,length(dFdx(pos))),1./max(.1,length(dFdy(pos))));
	vec3 under=texture(scene,SCREEN_UV+SCREEN_PIXEL_SIZE*scale*shift).rgb;
	float glint=pow(.5+.5*cos(pos.x*.19+chop+ripple),6.)*.13;
	float fresnel=exp(-abs(level-.058)*20.)*(.21+glint+.05*chop+.1*abs(ripple));
	vec3 wet=under*(1.-.095*q)+vec3(.021+.016*light+fresnel);
	COLOR=vec4(wet,body*submerged*(1.-smoothstep(.81,1.,y)));
}
