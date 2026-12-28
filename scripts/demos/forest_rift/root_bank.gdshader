shader_type canvas_item;
void fragment() {
	vec4 s=texture(TEXTURE,UV);
	// Retain the inked roots and grass; the distant rock painted into the plate stays in shadow.
	float front=1.0-smoothstep(.06,.16,s.r);
	COLOR=vec4(vec3(.012+s.r*.12),s.a*front);
}
