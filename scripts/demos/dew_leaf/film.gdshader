shader_type canvas_item;
render_mode unshaded;
uniform float frame_scale = 1.;
uniform float cavern_brightness = 1.;
void fragment(){
	// Preserve the reference crop in the centre and extend the dark periphery
	// into the taller viewport without stretching the ledges or moving the source.
	vec2 uv=(UV-.5)*vec2(1.,1.24)*frame_scale+.5;
	float periphery=1.;
	if(frame_scale>1.){
		// Keep both landing ledges and the spring registered to world space.
		// Roll off only the outer cave walls and extend the distant canopy.
		float margin=min(uv.x,1.-uv.x);
		periphery=smoothstep(-.08,.045,margin);
		float wall=.035*exp(min(0.,margin/.035-1.));
		if(margin<.035) uv.x=uv.x<.5?wall:1.-wall;
		float extra=frame_scale-1.;
		uv.y+=extra*(.54*smoothstep(.0,.36,.12-uv.y)
			-.66*smoothstep(.0,.48,uv.y-.64));
	}
	float edge=smoothstep(.0,.071,uv.y)*(1.-smoothstep(.936,1.07,uv.y));
	vec2 sample_uv=vec2(uv.x,clamp(uv.y,.001,.999));
	float mist=.012*sin(uv.x*14.+TIME*.39+uv.y*3.)+.01*sin(uv.y*11.+uv.x*8.-TIME*.27);
	vec3 base=texture(TEXTURE,sample_uv).rgb;
	float depth=smoothstep(.1,.94,uv.y);
	float shaft=exp(-pow(abs(uv.x-.43)*6.,2.)-pow(abs(uv.y-.45)*5.,2.));
	float v=dot(base,vec3(.299,.587,.114))*(1.+mist-.34*depth+.048*shaft);
	COLOR=vec4(vec3(v*edge*periphery*cavern_brightness),1.);
}
