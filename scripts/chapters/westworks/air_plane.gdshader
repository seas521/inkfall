shader_type canvas_item;
render_mode unshaded;
uniform bool mist = false;

void fragment() {
	vec3 field = texture(TEXTURE, UV).rgb;
	COLOR = vec4(vec3(field.r), min(field.b,1.) * (mist ? field.g : 1.0));
}
