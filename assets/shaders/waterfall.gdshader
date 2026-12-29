shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Luminous Turquoise-Cyan Waterfall Shader with Golden Sunlight Reflections (Section 10 & 11).
// Soft cyan light transmission, animated cascading normals, view-dependent golden Fresnel
// edge shimmer, sunlit foam crests, and warm golden-prismatic mist at the splash base.

global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform float speed : hint_range(0.2, 4.0) = 1.45;
uniform vec3 deep_tint : source_color = vec3(0.08, 0.58, 0.72);
uniform vec3 foam_tint : source_color = vec3(0.64, 0.97, 1.0);
uniform vec3 gold_sun_tint : source_color = vec3(1.0, 0.87, 0.48);
uniform float gold_reflect_strength : hint_range(0.0, 2.0) = 0.92;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y_scroll = UV.y - TIME * speed;
	float phase1 = UV.x * 26.0 + sin(y_scroll * 7.0) * 1.4;
	float phase2 = UV.x * 48.0 - y_scroll * 14.0;
	float phase3 = UV.x * 14.0 + y_scroll * 5.2;
	float streak1 = sin(phase1) * 0.5 + 0.5;
	float streak2 = sin(phase2) * 0.5 + 0.5;
	float streak3 = sin(phase3) * 0.5 + 0.5;
	float cascade = pow(streak1 * 0.55 + streak2 * 0.30 + streak3 * 0.15, 1.55);

	float edge_fade = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float top_bottom = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.86, UV.y);
	float mist_bottom = smoothstep(0.70, 1.0, UV.y) * 0.65;

	// Animated cascading surface normal perturbation in view space
	vec3 base_n = normalize(NORMAL);
	vec3 anim_n = normalize(base_n + vec3(
		cos(phase1) * 0.24 + cos(phase2) * 0.14,
		sin(phase3) * 0.16,
		0.0
	));
	vec3 v = normalize(VIEW);
	float ndotv = clamp(abs(dot(anim_n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.1);

	// View-dependent golden sunlight specular glints catching falling water ripples & edges
	vec3 view_sun_dir = normalize((VIEW_MATRIX * vec4(normalize(vec3(-0.42, 0.82, 0.38)), 0.0)).xyz);
	vec3 half_sun = normalize(view_sun_dir + v);
	float ndoth = clamp(abs(dot(anim_n, half_sun)), 0.0, 1.0);
	float gold_spec_soft = pow(ndoth, 6.5) * 0.42;
	float gold_spec_crisp = pow(ndoth, 24.0) * 0.88 * (0.45 + 0.55 * cascade);

	// Edge sunlight rim (strongest along upper sunlit flank, outer edges, and billowing splash mist)
	float edge_rim = clamp((1.0 - edge_fade * 0.72) + fresnel * 0.68, 0.0, 1.0);
	float sun_band = 0.55 + 0.45 * sin(v_world_pos.x * 0.35 + v_world_pos.y * 0.22 - TIME * 0.55);

	// Golden halo environmental reflection on nearby cascading mist
	float g_rad = max(fw_gold_halo_pos.w, 5.0);
	vec3 g_diff = v_world_pos - fw_gold_halo_pos.xyz;
	float g_att = exp(-dot(g_diff, g_diff) / (g_rad * g_rad * 0.65)) * clamp(fw_gold_halo_energy, 0.0, 1.5);

	float prism = sin(UV.y * 12.0 - TIME * 2.2 + UV.x * 6.0) * 0.5 + 0.5;
	vec3 prism_tint = mix(foam_tint, vec3(1.0, 0.96, 0.86), prism * 0.42);

	vec3 col = mix(deep_tint, prism_tint, clamp(cascade * 0.72 + mist_bottom + fresnel * 0.24, 0.0, 1.0));
	// Layer warm golden sunlight reflections along edges, foam crests, and splash mist
	vec3 gold_highlight = gold_sun_tint * (
		(gold_spec_soft * edge_rim + gold_spec_crisp) * (0.55 + 0.45 * sun_band)
		+ mist_bottom * (0.36 + 0.34 * fresnel) * sun_band
		+ g_att * 0.55
	) * gold_reflect_strength;

	ALBEDO = col * (0.82 + cascade * 0.50 + mist_bottom * 0.24) + gold_highlight;
	ALPHA = clamp((0.26 + cascade * 0.46 + mist_bottom * 0.36 + gold_spec_crisp * 0.14) * edge_fade * top_bottom, 0.0, 0.86);
}
