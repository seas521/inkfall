shader_type canvas_item;
render_mode unshaded;
uniform sampler2D air_field : filter_linear, repeat_disable;
uniform vec2 origin;
uniform vec2 span;
void fragment() {
	vec2 p=origin+UV*span;
	float density=max(0.,texture(air_field,UV).b-1.);
	float height=smoothstep(2170.,2290.,p.y)*(1.-smoothstep(2840.,2876.,p.y));
	// Haze crossing the optical axis, shared by player, iron and walls.
	COLOR=vec4(vec3(.22),height*density*.19);
}
