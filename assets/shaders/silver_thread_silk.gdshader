shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

// Section 06: Magical Silver Thread & Moonlit Glass-Silk Web Shader.
// Features:
// - Soft translucent gossamer edges (Fresnel + radial UV feathering)
// - Thin-film iridescent reflections & subtle rainbow prism dispersion
// - Crisp glass-like Fresnel highlights & backlit moonlight transmission
// - Animated tiny sliding water droplets glinting along silk strands
// - Wind-driven organic sway & elastic pluck secondary motion
// - Light-dependent visibility (hidden/ethereal threads shimmer into view near Lumi's golden aura)
// - Warm golden spiritual illumination response (fw_gold_halo_pos / fw_gold_halo_energy)
// - Corrupted thread tension mode (indigo-violet pulse before shattering)

global uniform float fw_sim_time;
global uniform vec2 fw_wind_dir;
global uniform float fw_wind_strength;
global uniform float fw_gust_strength;
global uniform float fw_gust_phase;
global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform vec3 silk_base_color : source_color = vec3(0.84, 0.91, 0.98);
uniform vec3 moonlight_tint : source_color = vec3(0.80, 0.90, 1.00);
uniform vec3 gold_aura_tint : source_color = vec3(1.00, 0.89, 0.58);
uniform vec3 corrupted_tint : source_color = vec3(0.46, 0.24, 0.68);

uniform float base_alpha : hint_range(0.02, 1.0) = 0.62;
uniform float edge_softness : hint_range(0.5, 4.0) = 1.8;
uniform float fresnel_power : hint_range(1.0, 5.0) = 2.2;
uniform float fresnel_strength : hint_range(0.0, 2.5) = 1.35;
uniform float iridescence_strength : hint_range(0.0, 1.5) = 0.72;
uniform float dispersion_strength : hint_range(0.0, 1.0) = 0.42;
uniform float transmission_strength : hint_range(0.0, 2.0) = 0.95;

// Tiny animated water droplets sliding down silk strands
uniform float droplet_density : hint_range(0.0, 12.0) = 3.5;
uniform float droplet_speed : hint_range(0.0, 3.0) = 0.42;
uniform float droplet_glow : hint_range(0.0, 3.0) = 1.45;

// Wind & elastic deformation
uniform float wind_sway_amp : hint_range(0.0, 0.5) = 0.045;
uniform float pluck_amp : hint_range(0.0, 1.0) = 0.0;
uniform float pluck_phase : hint_range(0.0, 62.83) = 0.0;
// 0 = catenary (pinned both ends UV.y=0 and UV.y=1), 1 = hanging (pinned top UV.y=0)
uniform float anchor_mode : hint_range(0.0, 1.0) = 0.0;

// Light-dependent visibility (ethereal/hidden threads revealed by Lumi's spiritual light)
uniform float light_reveal_mode : hint_range(0.0, 1.0) = 0.0;
uniform float reveal_radius : hint_range(2.0, 20.0) = 9.5;
uniform float external_reveal : hint_range(0.0, 1.0) = 0.0;

// Corrupted silk thread visual state
uniform float corruption_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_strand_t;

void vertex() {
	float sim_t = fw_sim_time > 0.001 ? fw_sim_time : TIME;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_strand_t = UV.y;

	// Pinning weight: 0 at anchors, max in middle (catenary) or tip (hanging)
	float pin_catenary = sin(clamp(UV.y, 0.0, 1.0) * 3.14159265);
	float pin_hanging = pow(clamp(UV.y, 0.0, 1.0), 1.45);
	float flex = mix(pin_catenary, pin_hanging, anchor_mode);

	// Coherent forest wind + traveling gust wave along strand
	float gust = sin(fw_gust_phase - wp.x * 0.08 + wp.y * 0.14) * 0.5 + 0.5;
	float w_wave = sin(sim_t * 1.9 + wp.x * 0.7 + UV.y * 3.6) * (0.65 + 0.35 * fw_wind_strength)
		+ sin(sim_t * 3.4 - wp.y * 1.1) * 0.28 * fw_gust_strength;
	float sway_x = (w_wave + gust * 0.35 * fw_gust_strength) * wind_sway_amp * flex;
	float sway_z = cos(sim_t * 1.5 + wp.x * 0.5 + UV.y * 2.8) * wind_sway_amp * 0.45 * flex;

	// Elastic secondary pluck oscillation (from attacks, weight, enemies, falling droplets)
	float pluck = sin(UV.y * 6.28318 + pluck_phase) * pluck_amp * flex;

	VERTEX.x += sway_x * fw_wind_dir.x + pluck * 0.16;
	VERTEX.y -= abs(pluck) * 0.08;
	VERTEX.z += sway_z + pluck * 0.10;

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float sim_t = fw_sim_time > 0.001 ? fw_sim_time : TIME;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(abs(dot(n, v)), 0.0, 1.0);

	// Soft gossamer edges: bright crystalline core + soft feathered Fresnel rim
	float fresnel = pow(1.0 - ndotv, fresnel_power);
	float soft_edge = pow(clamp(ndotv, 0.0, 1.0), 1.0 / max(edge_softness, 0.5));
	float glass_rim = pow(1.0 - ndotv, 3.6);

	// Directional cold moonlight specular & transmission (upper-right moon vector)
	vec3 view_moon_dir = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.36, 0.84, 0.40)), 0.0)).xyz);
	vec3 half_moon = normalize(view_moon_dir + v);
	float ndoth = clamp(abs(dot(n, half_moon)), 0.0, 1.0);
	float moon_spec = pow(ndoth, 22.0) * 1.05 + pow(ndoth, 9.0) * 0.30;
	float moon_trans = pow(clamp(dot(-v, view_moon_dir) * 0.5 + 0.5, 0.0, 1.0), 1.8) * transmission_strength;

	// Thin-film iridescent reflections + subtle rainbow dispersion along strand
	float irid_phase = fresnel * 3.8 + (v_world_pos.x * 0.42 + v_world_pos.y * 0.58) - sim_t * 0.35;
	vec3 thin_film = 0.5 + 0.5 * cos(6.28318 * (irid_phase * 0.28 + vec3(0.0, 0.33, 0.67)));
	// Subtle prismatic dispersion split (cool cyan -> silver -> lavender -> warm champagne)
	vec3 prism = vec3(
		0.5 + 0.5 * sin(irid_phase * 1.6 + 0.0),
		0.5 + 0.5 * sin(irid_phase * 1.6 + 1.9),
		0.5 + 0.5 * sin(irid_phase * 1.6 + 3.8)
	);
	vec3 irid_col = mix(moonlight_tint, mix(thin_film, prism, dispersion_strength), iridescence_strength);

	// Warm golden spiritual illumination from Lumi's golden aura & nearby golden halos
	float halo_r = max(fw_gold_halo_pos.w, reveal_radius);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float halo_dist = length(to_halo);
	float gold_att = exp(-(halo_dist * halo_dist) / (halo_r * halo_r * 0.48)) * clamp(fw_gold_halo_energy, 0.0, 1.6);
	float gold_reveal = clamp(smoothstep(reveal_radius * 1.05, reveal_radius * 0.22, halo_dist) * clamp(fw_gold_halo_energy, 0.35, 1.5), 0.0, 1.0);

	// Tiny animated water droplets sliding smoothly along the silk strand
	float droplet_sparkle = 0.0;
	if (droplet_density > 0.05) {
		float slide_coord = v_strand_t * droplet_density - sim_t * droplet_speed + fract(sin(v_world_pos.x * 12.9898) * 43758.5453) * 6.0;
		float cell_f = fract(slide_coord);
		// Tight glossy tear-shaped bead sliding along the thread
		float bead = exp(-pow((cell_f - 0.5) * 11.5, 2.0));
		float bead_twinkle = 0.62 + 0.38 * sin(sim_t * 4.8 + v_world_pos.x * 3.1 + floor(slide_coord) * 2.7);
		droplet_sparkle = bead * bead_twinkle * droplet_glow;
	}

	// Light-dependent visibility: ethereal strands stay nearly invisible until Lumi illuminates them
	float light_vis = mix(1.0, clamp(0.03 + max(gold_reveal, external_reveal) * 0.97, 0.03, 1.0), light_reveal_mode);

	// Corrupted silk thread dark-violet tension pulse
	float corrupt_pulse = 0.72 + 0.28 * sin(sim_t * 4.2 + v_strand_t * 9.0 + v_world_pos.x * 1.3);
	vec3 body_col = mix(silk_base_color, corrupted_tint * corrupt_pulse, corruption_amount);
	vec3 rim_col = mix(irid_col, mix(corrupted_tint, vec3(0.90, 0.64, 1.0), 0.55), corruption_amount * 0.72);

	// Blend warm golden spiritual light transmission onto strands when Lumi is near
	vec3 warm_trans = gold_aura_tint * gold_att * (0.48 + 0.58 * fresnel + 0.42 * droplet_sparkle);
	vec3 droplet_col = mix(vec3(0.86, 0.96, 1.0), gold_aura_tint, clamp(gold_att * 0.75, 0.0, 0.85)) * droplet_sparkle;

	vec3 final_albedo = mix(body_col, rim_col, clamp(fresnel * 0.65, 0.0, 0.85)) + warm_trans * 0.35;
	vec3 final_emission = (
		body_col * (0.28 + moon_trans * 0.36)
		+ rim_col * (fresnel * fresnel_strength * 0.75 + glass_rim * 0.65)
		+ moonlight_tint * moon_spec * (1.0 - corruption_amount * 0.45)
		+ warm_trans * 0.92
		+ droplet_col * 0.85
	) * light_vis;

	// Subtle shimmer boost when an ethereal thread is freshly revealed
	if (light_reveal_mode > 0.5) {
		final_emission += mix(moonlight_tint, gold_aura_tint, 0.55) * max(gold_reveal, external_reveal) * 0.38;
	}

	ALBEDO = final_albedo;
	ROUGHNESS = mix(0.08, 0.24, corruption_amount);
	METALLIC = 0.12;
	SPECULAR = 0.92;
	EMISSION = final_emission;

	float alpha_core = mix(base_alpha * 0.68, min(base_alpha * 1.28, 0.95), clamp(fresnel * 0.75 + droplet_sparkle * 0.32, 0.0, 1.0));
	ALPHA = clamp(alpha_core * (0.45 + 0.55 * soft_edge) * light_vis, 0.0, 0.96);
}
