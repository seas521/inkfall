uniform sampler2D shore_hollow : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shore_ridge : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 shore_view_centre = vec2(1500.0, 260.0);

float shore_landscape(float inlet_light, vec2 world_position) {
	vec2 camera_travel = shore_view_centre - vec2(1500.0, 260.0);
	vec2 hollow_position = world_position - camera_travel * vec2(0.58, 0.34);
	vec2 ridge_position = world_position - camera_travel * vec2(0.31, 0.15);
	vec2 hollow_uv = (hollow_position - vec2(720.0, -278.0)) / vec2(1280.0, 700.0);
	vec2 ridge_uv = (ridge_position - vec2(1030.0, -209.0)) / vec2(1050.0, 650.0);
	ridge_uv.x = 1.0 - ridge_uv.x;

	// Whole landforms provide tree crowns, slopes and the intervening air.
	// The soft hollows are visible through higher, nearer ground at the right.
	float hollow = texture(shore_hollow, hollow_uv).r;
	hollow = hollow * 0.50
		+ texture(shore_hollow, hollow_uv - vec2(0.009, 0.007)).r * 0.25
		+ texture(shore_hollow, hollow_uv + vec2(0.009, 0.007)).r * 0.25;
	float ridge = texture(shore_ridge, ridge_uv).r;
	float hollow_extent = smoothstep(0.0, 0.14, hollow_uv.x)
		* (1.0 - smoothstep(0.90, 1.0, hollow_uv.x));
	float ridge_extent = smoothstep(0.0, 0.15, ridge_uv.x)
		* (1.0 - smoothstep(0.81, 0.99, ridge_uv.x));
	float vertical_extent = smoothstep(-220.0, -135.0, world_position.y)
		* (1.0 - smoothstep(337.0, 460.0, world_position.y));

	// Preserve the bay's bright openings. Each plate only modulates the
	// shared light where its projected landform has depth.
	float slow_air = sin(hollow_position.x * 0.012 + hollow_position.y * 0.005 + TIME * 0.19);
	float hollow_depth = hollow_extent * (0.43 + slow_air * 0.028);
	float ridge_depth = ridge_extent * 0.44 * smoothstep(1110.0, 1550.0, world_position.x);
	float distant_air = mix(inlet_light, inlet_light * (0.65 + hollow * 0.80), hollow_depth * vertical_extent);
	return mix(distant_air, inlet_light * (0.54 + ridge * 0.96), ridge_depth * vertical_extent);
}
