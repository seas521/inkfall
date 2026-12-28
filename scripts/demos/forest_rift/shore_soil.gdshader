shader_type canvas_item;
varying float world_x;

void vertex() {
	world_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	COLOR.a *= smoothstep(1814.0, 1864.0, world_x);
}
