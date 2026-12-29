shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform vec3 base_color : source_color = vec3(0.95, 0.97, 0.99);
uniform vec3 cyan_subsurface : source_color = vec3(0.45, 0.90, 0.98);
uniform vec3 rim_color : source_color = vec3(0.98, 1.0, 1.0);
uniform float pearl_lift : hint_range(0.0, 0.6) = 0.24;
uniform float cyan_glow_strength : hint_range(0.0, 1.0) = 0.20;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.45;
uniform float rim_power : hint_range(1.0, 6.0) = 2.5;
uniform float alpha_val : hint_range(0.2, 1.0) = 0.98;
uniform float roughness_val : hint_range(0.05, 1.0) = 0.40;
uniform float dissolve_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 gold_rim_color : source_color = vec3(1.000, 0.915, 0.620);
uniform float gold_rim_strength : hint_range(0.0, 2.0) = 0.58;
uniform float gold_rim_power : hint_range(1.5, 6.5) = 3.6;
uniform float glass_spec_strength : hint_range(0.0, 1.0) = 0.24;
uniform float aura_breath : hint_range(0.5, 2.0) = 1.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n_view = normalize(NORMAL);
	vec3 v_view = normalize(VIEW);
	float ndotv = clamp(dot(n_view, v_view), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float inner_glow = mix(0.35, 1.0, ndotv);

	// Section 09: Permanent thin warm golden rim lighting around Lumi's silhouette.
	// Tight high-power Fresnel keeps the champagne-gold edge strictly on her outline
	// so her pearl-white face, obsidian eyes, and expressions stay crisp and unwashed.
	float tight_gold_fresnel = pow(1.0 - ndotv, gold_rim_power);
	float champagne_edge = pow(1.0 - ndotv, max(gold_rim_power - 0.9, 1.6));
	vec3 perm_gold_rim = mix(vec3(1.000, 0.955, 0.780), gold_rim_color, 0.58)
		* (tight_gold_fresnel * 0.78 + champagne_edge * 0.22)
		* gold_rim_strength * aura_breath;

	// Subtle glass-like specular reflections along grazing contours
	vec3 refl_dir = normalize(vec3(0.35, 0.72, 0.58));
	float glass_catch = pow(clamp(dot(reflect(-refl_dir, n_view), v_view), 0.0, 1.0), 14.0);
	float glass_fresnel = pow(1.0 - ndotv, 5.2);
	vec3 glass_refl = vec3(1.000, 0.975, 0.875) * (glass_fresnel * 0.65 + glass_catch * (1.0 - ndotv) * 0.85) * glass_spec_strength * aura_breath;

	// Section 06 Layer 5: Soft champagne-gold rim response from nearby golden halos
	float halo_r = max(fw_gold_halo_pos.w, 4.0);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float halo_d2 = dot(to_halo, to_halo);
	float gold_att = exp(-halo_d2 / (halo_r * halo_r * 0.48)) * clamp(fw_gold_halo_energy, 0.0, 1.5);
	vec3 gold_rim = vec3(1.000, 0.890, 0.560) * tight_gold_fresnel * gold_att * 0.34;

	// Soft sparkling light dissolve wave for disappear/reassemble animations
	float sparkle = sin(UV.x * 28.0 + TIME * 5.0) * cos(UV.y * 28.0 - TIME * 4.2) * 0.5 + 0.5;
	float dissolve_band = smoothstep(dissolve_progress - 0.18, dissolve_progress + 0.12, UV.y * 0.72 + sparkle * 0.28);
	float dissolve_edge = (1.0 - abs(dissolve_band * 2.0 - 1.0)) * step(0.01, dissolve_progress);
	float final_alpha = alpha_val * mix(1.0, dissolve_band, step(0.005, dissolve_progress));

	ALBEDO = base_color * 0.92;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	SPECULAR = 0.18;
	// Controlled pearl lift keeps snow-white hair and pearl-white face luminous and readable
	// while staying strictly below the selective bloom threshold (no white blow-out).
	vec3 total_em = base_color * (pearl_lift * 0.65 + dissolve_progress * 0.45)
		+ cyan_subsurface * (cyan_glow_strength * inner_glow * 0.62 + dissolve_edge * 1.15)
		+ rim_color * (fresnel * rim_strength * 0.48 + dissolve_edge * 0.72)
		+ perm_gold_rim * 0.68
		+ glass_refl * 0.52
		+ gold_rim * 0.55;
	EMISSION = min(total_em, vec3(0.72) + vec3(dissolve_progress * 0.55));
	ALPHA = clamp(final_alpha, 0.0, 1.0);
}
