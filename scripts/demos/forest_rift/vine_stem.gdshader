shader_type canvas_item;

// Keep the tapered stem legible at subpixel scale as the same textured
// ribbon turns. Fade only at its actual free end.
void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float distance_to_axis = abs(UV.x - 0.5);
	float pixel = max(fwidth(UV.x), 0.0001);
	float core = 1.0 - smoothstep(0.012, 0.012 + pixel * 0.65, distance_to_axis);
	core *= 1.0 - smoothstep(0.96, 1.0, UV.y);
	COLOR = vec4(mix(vec3(0.024), art.rgb, art.a), max(core, art.a));
}
