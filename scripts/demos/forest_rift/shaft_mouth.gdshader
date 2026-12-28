shader_type canvas_item;
void fragment(){
	// The shaft receives very little sky light. Only its distant opening shapes the shadow.
	float back = smoothstep(.11,.19,UV.y+.022*sin(UV.x*10.));
	float ink = .009+.032*(1.-smoothstep(.12,.28,UV.y));
	COLOR=vec4(vec3(ink),max(texture(TEXTURE,UV).a,back));
}
