shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

// Living Forest Foliage Shader (Sections 04 & 12).
// Drives GPU-instanced grass blades, swaying ferns, gently moving moss strands,
// and hanging roots using coherent 2D procedural noise, traveling canopy wind waves,
// independent per-layer & per-instance phase/stiffness/bend, and interactive Lumi parting.

global uniform float fw_gust_strength;
global uniform float fw_gust_phase;
global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform float sim_time = 0.0;
uniform vec2 wind_dir = vec2(0.96, 0.14);
uniform float wind_strength = 0.65;
uniform float wave_speed = 2.15;
uniform float spatial_freq = 0.14;

uniform vec3 lumi_world_pos = vec3(-999.0, 0.0, 0.0);
uniform vec3 lumi_world_vel = vec3(0.0);
uniform float lumi_light_intensity = 0.45;
uniform float lumi_interact_radius = 2.25;

uniform sampler2D foliage_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float use_texture : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_scissor : hint_range(0.1, 0.8) = 0.36;

uniform vec3 root_tint : source_color = vec3(0.05, 0.20, 0.17);
uniform vec3 tip_tint : source_color = vec3(0.24, 0.62, 0.46);
uniform vec3 lumi_glow_color : source_color = vec3(1.000, 0.865, 0.480);
uniform float subsurface_glow : hint_range(0.0, 1.0) = 0.24;

varying float v_tip_factor;
varying float v_lumi_proximity;
varying vec3 v_inst_color;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	// UV.y = 0 at anchored base, 1 at free tip
	float tip = clamp(UV.y, 0.0, 1.0);
	v_tip_factor = tip;
	v_inst_color = COLOR.rgb;

	// Per-instance biome/plant parameters packed in INSTANCE_CUSTOM:
	// r = phase_delay, g = stiffness, b = bend_strength,
	// a = plant_type: 0.0 = grass, 0.45 = fern, 0.78 = hanging moss strand, 1.0 = hanging root
	float phase_delay = INSTANCE_CUSTOM.r;
	float stiffness = max(INSTANCE_CUSTOM.g, 0.2);
	float bend_strength = INSTANCE_CUSTOM.b;
	float plant_type = INSTANCE_CUSTOM.a;

	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;

	// Traveling canopy wind wave (gust front)
	float g_crest = 0.5 + 0.5 * sin(fw_gust_phase - world_origin.x * 0.068 - world_origin.z * 0.025);
	float gust_local = g_crest * g_crest * g_crest * fw_gust_strength;

	// Distinct natural wind frequencies per vegetation layer (major trunks remain 100% stable)
	float freq_mult = 1.0;
	float tip_lag = 0.0;
	if (plant_type > 0.90) {
		// Heavy hanging roots: slow, weighted pendulum drift
		freq_mult = 0.36;
		tip_lag = tip * 0.95;
	} else if (plant_type > 0.65) {
		// Delicate hanging moss strands: soft gravity-draped trailing wave
		freq_mult = 0.56;
		tip_lag = tip * 1.85;
	} else if (plant_type > 0.25) {
		// Delicate ferns: graceful medium-frequency arching frond undulation
		freq_mult = 0.72;
		tip_lag = tip * 1.50;
	} else {
		// Nimble small grass blades: livelier breeze ripple
		freq_mult = 1.28;
		tip_lag = tip * 0.55;
	}

	vec2 np = vec2(
		world_origin.x * spatial_freq - sim_time * (0.58 * freq_mult) - tip_lag * 0.35 + phase_delay * 1.7,
		world_origin.y * 0.09 + world_origin.z * 0.22 + phase_delay * 0.93
	);
	float n_primary = (vnoise2(np) - 0.5) * 2.0;
	float n_detail = (vnoise2(np * 2.45 + vec2(9.1, sim_time * 0.42 * freq_mult)) - 0.5) * 0.65;
	float n_flutter = (vnoise2(vec2(sim_time * 2.8 * freq_mult + phase_delay * 3.1 + VERTEX.x * 4.0, tip * 2.2 + world_origin.z)) - 0.5) * 0.34;

	float wind_val = (0.28 * wind_strength + gust_local * 0.68 + (n_primary * 0.66 + n_detail * 0.24 + n_flutter * 0.16) * (wind_strength + gust_local * 0.75)) * (bend_strength / stiffness);

	float bend_curve = pow(tip, 1.55);
	vec3 world_disp = vec3(0.0);

	if (plant_type > 0.90) {
		// Heavy hanging roots: smooth pendulum swing with gravity arc lift
		world_disp.x += wind_dir.x * wind_val * bend_curve * 0.40;
		world_disp.z += (vnoise2(vec2(sim_time * 0.32 + phase_delay, world_origin.x * 0.15)) - 0.5) * 2.0 * bend_curve * 0.16 * wind_strength;
		world_disp.y += abs(wind_val) * bend_curve * 0.08;
	} else if (plant_type > 0.65) {
		// Gently moving moss strands: soft catenary curtain responding to gravity & breeze
		float strand_curve = pow(tip, 1.35);
		float trail_wave = (vnoise2(vec2(sim_time * 0.85 - tip * 1.2 + phase_delay * 2.3, world_origin.x * 0.3)) - 0.5) * 2.0;
		world_disp.x += wind_dir.x * (wind_val * 0.48 + trail_wave * 0.15 * wind_strength) * strand_curve;
		world_disp.z += (vnoise2(vec2(sim_time * 0.54 + phase_delay * 1.7, tip * 1.4)) - 0.5) * 2.0 * strand_curve * 0.20 * (0.4 + wind_strength * 0.6);
		world_disp.y += abs(wind_val) * strand_curve * 0.10;
	} else if (plant_type > 0.25) {
		// Swaying ferns: expressive arching frond bend & subtle tip ripple
		world_disp.x += wind_dir.x * wind_val * bend_curve * 0.38;
		world_disp.y += (n_detail * 0.14 * wind_strength - abs(wind_val) * 0.09) * bend_curve;
		world_disp.z += (wind_dir.y * 0.45 + (vnoise2(vec2(sim_time * 0.62 + phase_delay, tip)) - 0.5) * 0.7) * wind_val * bend_curve * 0.16;
	} else {
		// Grass blades
		world_disp.x += wind_dir.x * wind_val * bend_curve * 0.32;
		world_disp.y -= abs(wind_val) * bend_curve * 0.08;
		world_disp.z += (wind_dir.y * 0.5 + n_detail * 0.32) * wind_val * bend_curve * 0.13;
	}

	// Interactive Lumi bending (grass, ferns & low moss strands part smoothly when Lumi moves through them)
	vec3 lumi_body = lumi_world_pos + vec3(0.0, 0.15, 0.0);
	vec3 to_blade = world_origin - lumi_body;
	float dist_xy = length(vec2(to_blade.x, to_blade.y * 1.35));
	float prox = clamp(1.0 - dist_xy / max(lumi_interact_radius, 0.5), 0.0, 1.0);
	v_lumi_proximity = prox * prox;

	if (plant_type < 0.90 && prox > 0.001) {
		float push_curve = prox * prox * pow(tip, 1.45);
		float side_sign = to_blade.x >= 0.0 ? 1.0 : -1.0;
		float vel_push = clamp(lumi_world_vel.x * 0.12, -0.55, 0.55);
		float bend_dir_x = side_sign * 0.72 + vel_push;
		float flex = clamp(bend_strength / stiffness, 0.45, 1.65);
		world_disp.x += bend_dir_x * push_curve * 0.54 * flex;
		world_disp.y += (plant_type > 0.65 ? 0.18 : -0.32) * push_curve * flex;
		world_disp.z += (to_blade.z >= 0.0 ? 1.0 : -1.0) * push_curve * 0.20 * flex;
	}

	// Transform world displacement back into local vertex space
	mat3 inv_basis = inverse(mat3(MODEL_MATRIX));
	VERTEX += inv_basis * world_disp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 grad_col = mix(root_tint, tip_tint, smoothstep(0.04, 0.94, v_tip_factor));
	vec3 base_col = grad_col * v_inst_color;

	if (use_texture > 0.5) {
		// Sample alpha-padded painterly botanical texture (stem at v=1, tip at v=0)
		vec4 tex = texture(foliage_texture, vec2(UV.x, 1.0 - UV.y));
		float aa_w = clamp(fwidth(tex.a) * 0.75, 0.015, 0.14);
		ALPHA = smoothstep(alpha_scissor - aa_w, alpha_scissor + aa_w, tex.a);
		ALPHA_SCISSOR_THRESHOLD = 0.5;
		// Blend painted texture detail with chapter-harmonized gradient tint
		float tex_luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		base_col = mix(tex.rgb * v_inst_color, grad_col * v_inst_color * (0.68 + 0.62 * tex_luma), 0.42);
	}

	// Soft backlit translucency at leaf/blade/moss tips (strictly matte, zero specular glare)
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float soft_edge = pow(1.0 - ndotv, 2.8) * v_tip_factor;

	vec3 sun_trans = tip_tint * subsurface_glow * (0.24 + 0.46 * v_tip_factor);
	vec3 lumi_bounce = lumi_glow_color * v_lumi_proximity * lumi_light_intensity * (0.22 + 0.56 * v_tip_factor) * 0.42;

	// Soft golden environmental illumination from nearby golden halos
	float halo_r = max(fw_gold_halo_pos.w, 4.0);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float halo_att = exp(-dot(to_halo, to_halo) / (halo_r * halo_r * 0.45)) * clamp(fw_gold_halo_energy, 0.0, 1.5);
	vec3 gold_bounce = vec3(1.000, 0.855, 0.440) * halo_att * (0.20 + 0.54 * v_tip_factor) * (0.22 + soft_edge * 0.18);

	ALBEDO = min(base_col + vec3(0.14, 0.12, 0.04) * halo_att * v_tip_factor, vec3(0.84));
	METALLIC = 0.0;
	ROUGHNESS = mix(0.95, 0.88, v_tip_factor);
	SPECULAR = 0.025;
	EMISSION = min(sun_trans * (0.18 + soft_edge * 0.12) + lumi_bounce * 0.72 + gold_bounce * 0.42, vec3(0.24));
}
