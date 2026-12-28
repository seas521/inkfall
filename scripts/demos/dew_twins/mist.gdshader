shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float reveal;
void fragment() {
	vec2 p=UV*vec2(2260.,1550.)-vec2(200.,470.);
	vec2 q=p/vec2(1860.,846.);
	float side=min(q.x,1.-q.x);
	q.x=clamp(q.x,.002,.998);
	float well=1.-smoothstep(.18,.46,abs(q.x-.32));
	float above=smoothstep(.0,.47,.16-q.y);
	float y=q.y+well*.24*(1.-smoothstep(-.16,.22,q.y));
	float veil=1.-smoothstep(-.28,.13,q.y);
	y=max(y,.005);
	q.y=clamp(y,.001,.999);
	float v=texture(TEXTURE,q).r;
	float mist=.29+.25*well+.066*sin(12.*q.x+p.y*.008+clock*.19)+.048*cos(19.*q.x-p.y*.007);
	v=mix(v,mist,veil);
	float air=sin(q.x*17.+clock*.31+q.y*4.)*.013+.009*cos(13.*q.y-clock*.28);
	float fade=smoothstep(-.09,.065,side)*(1.-smoothstep(625.,974.,p.y));
	float luma=v*(.8+air-.19*smoothstep(190.,690.,p.y))*fade;
	luma+=.14*well*above*fade;
	luma*=1.-.69*above*(1.-well);
	// Narrow pools of backlight keep the two moving waterlines legible.
	vec2 slit=(p-vec2(468.,494.))/vec2(288.,207.);
	vec2 bend=(p-vec2(1430.,535.))/vec2(233.,215.);
	luma+=.075*exp(-dot(slit,slit))+.11*exp(-dot(bend,bend));
	float opacity=smoothstep(-425.,-200.,p.y)*mix(.32+.68*reveal,1.,smoothstep(-170.,0.,p.y));
	COLOR=vec4(vec3(luma),opacity);
}
