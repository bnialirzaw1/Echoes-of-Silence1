shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform vec3 silk_color : source_color = vec3(0.90, 0.95, 0.98);
uniform vec3 cyan_tint : source_color = vec3(0.48, 0.90, 0.98);
uniform vec3 rim_color : source_color = vec3(0.96, 0.99, 1.0);
uniform float base_alpha : hint_range(0.2, 1.0) = 0.84;
uniform float dissolve_start : hint_range(0.2, 0.95) = 0.60;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.48;
uniform float wind_speed : hint_range(0.0, 8.0) = 2.6;
uniform float sway_amount : hint_range(0.0, 0.15) = 0.035;
uniform float fall_expand : hint_range(0.0, 1.0) = 0.0;
uniform float wind_dir_x : hint_range(-1.5, 1.5) = 0.0;
uniform float dissolve_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 gold_rim_color : source_color = vec3(1.000, 0.900, 0.560);
uniform float gold_rim_strength : hint_range(0.0, 2.0) = 0.56;
uniform float aura_breath : hint_range(0.5, 2.0) = 1.0;
uniform float darkness_hem : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

void vertex() {
	// Gentle moonlit silk flutter increasing toward the lower hem (UV.y -> 1.0)
	float hem_weight = smoothstep(0.20, 1.0, UV.y);
	float wave1 = sin(TIME * wind_speed + VERTEX.x * 8.0 + VERTEX.y * 5.0);
	float wave2 = cos(TIME * (wind_speed * 1.35) + VERTEX.z * 9.0 - VERTEX.y * 4.0);
	VERTEX.x += (wave1 * sway_amount + wind_dir_x * 0.09) * hem_weight;
	VERTEX.z += wave2 * (sway_amount * 0.75) * hem_weight;

	// Dress gently expands radially during falling and gliding
	vec2 radial = vec2(VERTEX.x, VERTEX.z);
	float r_len = length(radial);
	if (r_len > 0.001) {
		vec2 r_dir = radial / r_len;
		float bell = fall_expand * hem_weight * (0.11 + 0.025 * wave1);
		VERTEX.x += r_dir.x * bell;
		VERTEX.z += r_dir.y * bell;
		VERTEX.y += fall_expand * hem_weight * 0.045;
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);
	float thin_gold_fresnel = pow(1.0 - ndotv, 3.0);
	float glass_sheen = pow(1.0 - ndotv, 5.0);

	// Soft wispy noise pattern for dissolving lower silk hem into spirit particles
	float wisp = sin(UV.x * 31.4159 + TIME * 1.8) * 0.5 + 0.5;
	float wisp2 = sin(UV.x * 50.265 - TIME * 2.4 + UV.y * 10.0) * 0.5 + 0.5;
	float edge_noise = mix(wisp, wisp2, 0.45) * 0.18;

	float eff_dissolve = mix(dissolve_start, 0.05, dissolve_progress);
	float hem_fade = 1.0 - smoothstep(eff_dissolve - edge_noise, mix(0.99, 0.15, dissolve_progress) - edge_noise * 0.4, UV.y);
	hem_fade *= (1.0 - smoothstep(0.75, 1.0, dissolve_progress));
	// Subtle moonlit sheen along folds
	float silk_sheen = mix(0.85, 1.05, fresnel);

	// Section 09: Permanent thin warm golden silhouette rim & glass-like champagne silk sheen
	vec3 champagne = mix(vec3(1.000, 0.955, 0.780), gold_rim_color, darkness_hem);
	vec3 perm_gold_rim = mix(champagne, gold_rim_color, 0.55) * thin_gold_fresnel * gold_rim_strength * aura_breath;
	vec3 hem_gold = gold_rim_color * (1.0 - hem_fade) * 0.26 * aura_breath;
	vec3 silk_glass = champagne * glass_sheen * 0.24 * aura_breath;

	// Section 06 Layer 5: Warm golden silk rim & translucent bounce from nearby golden halos
	float halo_r = max(fw_gold_halo_pos.w, 4.0);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float halo_d2 = dot(to_halo, to_halo);
	float gold_att = exp(-halo_d2 / (halo_r * halo_r * 0.52)) * clamp(fw_gold_halo_energy, 0.0, 1.5);
	vec3 gold_silk = vec3(1.000, 0.875, 0.520) * gold_att * (0.12 + thin_gold_fresnel * 0.38) * (1.0 - darkness_hem * 0.85);

	// Section 25: Lower edges of Lumi's white dress briefly darken to black
	float dark_hem_mask = clamp(smoothstep(0.26 - edge_noise * 0.5, 0.86, UV.y) * darkness_hem, 0.0, 1.0);
	vec3 base_albedo = mix(silk_color, cyan_tint, (1.0 - ndotv) * 0.16) * silk_sheen * 0.90;
	ALBEDO = mix(base_albedo, vec3(0.014, 0.008, 0.026), dark_hem_mask * 0.96);
	ROUGHNESS = mix(0.38, 0.65, dark_hem_mask);
	METALLIC = 0.0;
	SPECULAR = 0.22 * (1.0 - dark_hem_mask * 0.75);
	vec3 base_em = cyan_tint * (0.09 + (1.0 - hem_fade) * 0.12 + dissolve_progress * 0.75) * (1.0 - darkness_hem * 0.85)
		+ rim_color * (fresnel * rim_strength * 0.44) * (1.0 - dark_hem_mask * 0.75)
		+ perm_gold_rim * 0.62 * (1.0 - dark_hem_mask * 0.45)
		+ hem_gold * 0.72 * (1.0 - dark_hem_mask * 0.65)
		+ silk_glass * 0.55 * (1.0 - dark_hem_mask * 0.85)
		+ gold_silk * 0.60;
	EMISSION = min(mix(base_em, vec3(0.07, 0.02, 0.12) * fresnel, dark_hem_mask * 0.88), vec3(0.68) + vec3(dissolve_progress * 0.55));
	ALPHA = clamp(base_alpha * hem_fade * mix(0.82, 1.0, fresnel), 0.0, 0.95);
}
