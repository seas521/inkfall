shader_type canvas_item;
uniform vec4 ink : source_color;
uniform bool soil = false;
void fragment() {
	vec4 sample_color = texture(TEXTURE, UV);
	float shadow = soil ? mix(1.0, 0.36, smoothstep(0.18, 0.96, UV.y)) : 1.0;
	COLOR = vec4(ink.rgb * shadow + sample_color.rgb * 0.14, sample_color.a * ink.a);
}
