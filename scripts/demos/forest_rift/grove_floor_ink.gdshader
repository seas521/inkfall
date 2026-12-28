shader_type canvas_item;
uniform bool shore_overlap = false;
#include "res://assets/shaders/fog_bay_route_v94/shore_landscape.gdshaderinc"
varying vec2 local;
uniform sampler2D shore_air : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 world;
void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
// Keep the built-in canvas sampler in fragment scope on Godot 4.8.
#define GROVE_SAMPLE(uv) grove_shade(texture(TEXTURE, clamp((uv), vec2(0.0), vec2(1.0))).r)
float grove_shade(float value) {
	return value * mix(0.32, 1.0, smoothstep(0.065, 0.33, value));
}

void fragment() {
	float floor_y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float x = (local.x + 1100.0) / 2850.0;
	// The painted floor is almost level on the left, then rises under the right oak.
	float base = 0.913 - 0.31 * max(x - 0.44, 0.0);
	float depth = local.y - floor_y;
	// A gap in the understory behind the silk lets the moving black workers read.
	base -= .058*(1.0-smoothstep(60.0,210.0,abs(local.x-820.0)));
	float y = base + (depth - 23.0) / 1490.0;
	vec2 grove_uv = vec2(x,y);
	float ink = GROVE_SAMPLE(grove_uv);
	if (shore_overlap && world.x < 2020.0) {
		if (world.x < 1480.0) {
			discard;
		}
		vec2 bay_uv = clamp(world / vec2(1914.0, 822.0), vec2(0.0), vec2(1.0));
		float bay_light = texture(shore_air, bay_uv).r;
		float outside_y = max(-world.y, world.y - 822.0);
		bay_light = mix(bay_light, 0.15, smoothstep(0.0, 650.0, outside_y));

		bay_light = shore_landscape(bay_light, world);

		// Read a broad field above the ground, with more weight towards the
		// open inlet on the left. Averaging keeps individual branches out of
		// the light field, while the unfiltered plate supplies their shadows.
		float reflected_light =
			0.40 * GROVE_SAMPLE(grove_uv + vec2(-0.07, -0.060)) +
			0.25 * GROVE_SAMPLE(grove_uv + vec2(-0.11, -0.105)) +
			0.21 * GROVE_SAMPLE(grove_uv + vec2(0.045, -0.070)) +
			0.14 * GROVE_SAMPLE(grove_uv + vec2(0.10, -0.035));
		float grove_light = 0.16 + reflected_light * 0.72;
		float height = clamp(-depth, 0.0, 420.0);
		float bank_reach = world.x + height * 0.11;
		float depth_into_grove = smoothstep(1490.0, 1890.0, bank_reach)
			* smoothstep(1480.0, 1555.0, world.x);
		float air_mix = smoothstep(1615.0, 1960.0, world.x);
		float lit_air = mix(bay_light, grove_light, air_mix);

		// Distance suppresses contrast smoothly. The far trunks recede in
		// the inlet light and the ground behind the player stays readable.
		float shade = max(log(grove_light / max(ink, 0.009)), 0.0);
		float lower_air = exp(-height / 190.0);
		float separation = 1.0 - 0.25 * lower_air;
		float optical_depth = depth_into_grove * separation * shade / (1.0 + 0.55 * shade);
		float inlet = lit_air * exp(-optical_depth);
		ink = mix(inlet, ink, smoothstep(1880.0, 2020.0, world.x));
	}
	COLOR = vec4(vec3(ink),1.0);
}
