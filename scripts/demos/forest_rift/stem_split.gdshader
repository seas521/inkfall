shader_type canvas_item;

uniform bool root_cut = false;
uniform bool fixed_collar = false;
uniform float flex = 0.0;
uniform float strain = 0.0;
uniform float bow = 17.0;
uniform vec2 taper = vec2(1.31, 0.68);
uniform float deck_y = -12.0;

void fragment() {
	float wood_x = UV.x * 330.0 - (fixed_collar ? 19.0 : 3.0);
	float along = max(0.0, (wood_x + 3.0) / 330.0);
	float from_joint = smoothstep(0.04, 0.29, along);
	float span = UV.y * 100.0 - 48.0;
	float wave = sin(PI * along) * from_joint;
	float thickness = mix(1.0, mix(taper.x, taper.y, along), from_joint) + bow * wave / 42.0;
	float grain_y = deck_y + (span - deck_y - 3.0 * wave - 5.0 * flex * along * along) / thickness;
	float fiber = 3.0 * sin(grain_y * 0.49) + 1.6 * sin(grain_y * 1.31 + 2.1);
	float fissure = 6.0 + fiber;
	vec2 sample_uv = vec2(along, (grain_y + 26.0) / 69.6);
	if (fixed_collar) {
		// Both faces borrow the same continuous cross section at the joint.
		sample_uv.x = 0.072;
	} else if (root_cut) {
		sample_uv.x = mix(0.072, along, smoothstep(0.06, 0.11, along));
	}
	COLOR = texture(TEXTURE, sample_uv);
	if (fixed_collar) {
		COLOR.a *= 1.0 - smoothstep(fissure - 0.5, fissure + 0.5, wood_x);
	} else if (root_cut) {
		// The outside opens first, exposing uneven fibers as the load rises.
		float tension = 1.0 - smoothstep(-12.0, 8.0, grain_y);
		float tear = fissure + tension * (0.8 + 13.0 * strain * strain);
		COLOR.a *= smoothstep(tear - 0.45, tear + 0.45, wood_x);
	}
}
