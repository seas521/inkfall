shader_type canvas_item;
render_mode unshaded;
uniform sampler2D field : filter_linear, repeat_disable;
uniform float clock;
uniform bool lower;
varying vec2 offset;
varying vec4 shape;
void vertex(){
	float u=lower ? (VERTEX.x-1014.)/596. : (VERTEX.x-686.)/839.;
	float base=textureLod(field,vec2((u*160.+.5)/161.,.5/12.),0.).g+1.;
	float h=COLOR.r*72.;
	float radius=COLOR.g*2.;
	float phase=COLOR.b*6.283185;
	float sway=h*(.32*cos(phase)+.065*sin(clock*2.+phase));
	float halo=h>24.?19.:4.;
	offset=vec2((UV.x-.5)*(abs(sway)+halo*2.)+sway*.5,mix(-halo,h+1.,UV.y));
	VERTEX+=vec2(sway,base-h-550.)+offset;
	shape=vec4(sway,h,radius*(h>18.?1.75:1.),.65+.23*sin(clock*1.74+phase));
	COLOR=vec4(1.);
}
void fragment(){
	float d=length(offset);
	float stem=abs(offset.x+shape.x*clamp(offset.y/max(.01,shape.y),0.,1.));
	float stalk=shape.y>6. && offset.y>0. ? .6*(1.-smoothstep(.05,.76,stem)) : 0.;
	float bloom=shape.y>24. ? .44*exp(-d*.22) : 0.;
	float disk=1.-smoothstep(shape.z-.55,shape.z+.55,d);
	COLOR=vec4(1.,1.,1.,max(stalk,disk)*shape.w+bloom);
}
