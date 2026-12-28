shader_type canvas_item;

void fragment() {
	vec4 stone = texture(TEXTURE, UV);
	float edge = smoothstep(0.32, 0.68, stone.a);
	COLOR = vec4(stone.rgb * 0.49, edge);
}
