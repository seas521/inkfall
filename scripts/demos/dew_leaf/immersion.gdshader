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
void vertex() { pos=VERTEX; }
float wake(float x,float r,float v,float t) {
	float d=abs(x)-r;
	float aft=1.0-smoothstep(-6.,9.,x*sign(v));
	return sin(d*.41-t*17.)*exp(-abs(d)*.053)*(.22+abs(v)*.008*(.51+aft));
}
void fragment(){
	float t=clock;
	float dx=pos.x-stone.x;
	float px=pos.x-boot.x;
	float fruit=exp(-pow(abs(dx)/47.,2.));
	float shoe=exp(-pow(abs(px)/25.,2.));
	float body=max(fruit,shoe);
	float ripple=wake(dx,28.,roll_speed,t)+wake(px,9.,boot_speed,t);
	float chop=sin(pos.x*.22-t*4.1)+.55*cos(pos.x*.39+t*6.4);
	float y=UV.y;
	float level=y-.18+.035*chop+.054*ripple;
	float submerged=smoothstep(0.,.11,level);
	vec2 offset=vec2(1.8*chop+2.4*ripple,sin(pos.x*.24+t*2.)*1.4-3.4);
	vec3 under=texture(scene,SCREEN_UV+SCREEN_PIXEL_SIZE*offset*submerged).rgb;
	float reflections=sin(y*23.+chop+2.3*ripple+t*3.)*.5+.5;
	float caustic=pow(reflections,9.)*(.19+abs(ripple)*.15);
	float fringe=exp(-abs(level-.084)*15.)*(.58+.25*chop+.32*abs(ripple));
	vec3 water=mix(under,vec3(.38+.14*light),.42)+vec3(caustic+fringe);
	COLOR=vec4(water,submerged*body*(1.-smoothstep(.88,1.,y)));
}
