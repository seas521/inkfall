shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;
uniform float surface;
uniform float leak;
uniform float footsteps;
uniform float bank;
varying vec2 p;
void vertex(){p=VERTEX;}
float wave(vec2 d, float amount) {
	float r=length(d*vec2(.54,2.5));
	return amount*sin(.23*r-6.1*clock)*exp(-r*.012);
}
void fragment(){
	float x=p.x;
	float y=p.y-surface;
	float t=clock;
	float ripple=wave(vec2(x-468.,y),leak)+wave(vec2(x-bank,y),footsteps);
	float swash=sin(.022*x+t*.62)*.43+.46*sin(.041*x-t*.92)+ripple*2.;
	float z=y-swash;
	if(z<0.) discard;
	float s=sin(z*.39+sin(.018*x+z*.27+1.3*t)+t)
		+.6*sin(z*.93+x*.036-t*.83)+ripple;
	vec2 unit=vec2(1.)/max(vec2(.001),vec2(abs(dFdx(p.x)),abs(dFdy(p.y))));
	vec2 delta=vec2(s*3.,-z*2.+s*(2.+min(z*.24,31.)));
	vec2 px=SCREEN_PIXEL_SIZE*unit;
	vec3 reflected=texture(scene,SCREEN_UV+px*delta).rgb;
	float behind=texture(scene,SCREEN_UV+px*vec2(.7*s,s)).r;
	float edge=texture(scene,SCREEN_UV+px*vec2(0.,-z-6.)).r;
	float light=texture(scene,SCREEN_UV+px*vec2(0.,-z-126.)).r;
	float falloff=exp(-z*.023);
	float speck=pow(max(0.,s*.62),6.)*.11;
	float gleam=exp(-.15*z*z)*(.075+.62*smoothstep(.09,.49,light))*(1.-smoothstep(.02,.36,edge));
	gleam*=1.-.84*smoothstep(1860.,1920.,surface);
	float submerged=behind*.48*exp(-z*.011);
	float v=reflected.r*.23+min(.2,speck)+.025*exp(-z*.6);
	float luminance=mix(submerged,.022,.26)+v*falloff+.013+gleam;
	COLOR=vec4(vec3(luminance),smoothstep(-1.,.65,z));
}
