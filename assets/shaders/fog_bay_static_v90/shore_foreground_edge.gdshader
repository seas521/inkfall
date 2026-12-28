shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 source_position = UV * vec2(1914.0, 822.0);
	float bank = smoothstep(1270.0, 1570.0, source_position.x);
	float top = smoothstep(0.0, 48.0, source_position.y);
	float right = 1.0 - smoothstep(1835.0, 1912.0, source_position.x);
	COLOR.a *= mix(1.0, top, bank) * right;
}
