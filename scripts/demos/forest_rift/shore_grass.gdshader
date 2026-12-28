shader_type canvas_item;

void fragment() {
	float coverage = COLOR.a;
	COLOR = vec4(vec3(0.012), smoothstep(0.14,0.82,coverage));
}
