shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec3 mist_color : source_color = vec3(0.14, 0.52, 0.56);
uniform vec3 warm_gold_color : source_color = vec3(0.95, 0.80, 0.46);
uniform float gold_mix : hint_range(0.0, 1.0) = 0.0;
uniform float drift_speed : hint_range(0.02, 1.0) = 0.14;
uniform float density : hint_range(0.02, 0.6) = 0.20;

void fragment() {
	vec2 uv = UV;
	float t = TIME * drift_speed;

	float n1 = sin(uv.x * 5.5 + t * 1.6 + sin(uv.y * 3.2 - t * 0.7)) * 0.5 + 0.5;
	float n2 = cos(uv.x * 9.0 - t * 1.1 + uv.y * 4.5) * 0.5 + 0.5;
	float cloud = smoothstep(0.20, 0.86, n1 * 0.62 + n2 * 0.38);

	float edge_x = smoothstep(0.0, 0.20, uv.x) * smoothstep(1.0, 0.80, uv.x);
	float edge_y = smoothstep(0.0, 0.26, uv.y) * smoothstep(1.0, 0.66, uv.y);

	// Smooth vertical & sunlit transition from turquoise forest mist into warm golden atmospheric mist
	float h_up = 1.0 - uv.y;
	float warm_band = smoothstep(0.18, 0.86, h_up) * (0.65 + 0.35 * n1);
	vec3 final_mist = mix(mist_color, warm_gold_color, clamp(warm_band * gold_mix, 0.0, 0.85));

	ALBEDO = final_mist * (0.85 + cloud * 0.35);
	ALPHA = cloud * edge_x * edge_y * density;
}
