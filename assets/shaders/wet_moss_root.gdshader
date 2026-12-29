shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Advanced Photorealistic Ancient Bark, Organic Moss, Wet Root & Hierarchical Branch Wind Shader.
// Features:
// - Seamless world-space triplanar Albedo, Normal, Roughness, AO, Height & Detail Normal mapping
// - Vertex bark displacement along normal on nearby hero trees (0.0 on distant trees for LOD speed)
// - Opt-in hierarchical branch vertex wind (branch_wind_strength = 0.0 keeps trunks & roots stable;
//   thick branches move very slowly via COLOR.r, thin branches gently bend via COLOR.g with unique
//   per-branch phase COLOR.b and traveling canopy gust waves)
// - Subtle moving dappled canopy shadow drift driven by coherent procedural noise & wind gusts
// - Deep crevice ambient occlusion & organic wood-grain micro-detail
// - Naturally growing velvety moss patches on upward-facing ridges & damp crevices
// - Selective moist bark reflections (matte dry bark + damp streaks, zero plastic sheen)
// - Warm golden canopy rim lighting & cool turquoise waterfall bounce

global uniform float fw_sim_time;
global uniform vec2 fw_wind_dir;
global uniform float fw_wind_strength;
global uniform float fw_gust_strength;
global uniform float fw_gust_phase;
global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform sampler2D bark_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 albedo_tint : source_color = vec3(0.84, 0.80, 0.74);
uniform vec3 moss_albedo : source_color = vec3(0.14, 0.30, 0.16);
uniform vec3 moss_highlight : source_color = vec3(0.32, 0.48, 0.22);
uniform float triplanar_scale : hint_range(0.05, 2.0) = 0.26;
uniform float detail_scale : hint_range(0.2, 6.0) = 1.12;
uniform float normal_strength : hint_range(0.0, 2.5) = 0.22;
uniform float detail_normal_strength : hint_range(0.0, 1.5) = 0.08;
uniform float displacement_strength : hint_range(0.0, 0.35) = 0.0;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.62;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.42;
uniform float wetness : hint_range(0.0, 1.0) = 0.08;
uniform float base_roughness : hint_range(0.12, 0.98) = 0.92;
uniform vec3 cyan_reflect_color : source_color = vec3(0.26, 0.86, 0.94);
uniform vec3 gold_reflect_color : source_color = vec3(1.0, 0.82, 0.42);
uniform float caustic_strength : hint_range(0.0, 0.8) = 0.06;
uniform float cyan_bounce_strength : hint_range(0.0, 1.0) = 0.10;
uniform float gold_rim_strength : hint_range(0.0, 1.2) = 0.14;
uniform float underside_cavity_ao : hint_range(0.0, 1.0) = 0.34;
uniform float humidity_moss_boost : hint_range(0.0, 1.0) = 0.25;
uniform float branch_wind_strength : hint_range(0.0, 2.0) = 0.0;
uniform float dapple_shadow_strength : hint_range(0.0, 0.5) = 0.20;
uniform float silver_bark_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec3 soil_albedo : source_color = vec3(0.26, 0.18, 0.12);
uniform float soil_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

vec3 triplanar_weights(vec3 wn) {
	vec3 b = pow(abs(wn), vec3(4.0));
	return b / max(b.x + b.y + b.z, 0.0001);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);

	// Hero-tree vertex bark displacement (deep vertical fissures & organic bark plates)
	if (displacement_strength > 0.001) {
		vec3 bw = triplanar_weights(wn);
		vec2 uv_x = vec2(wp.z, wp.y) * triplanar_scale;
		vec2 uv_y = vec2(wp.x, wp.z) * triplanar_scale;
		vec2 uv_z = vec2(wp.x, wp.y) * triplanar_scale;
		float hx = textureLod(height_texture, uv_x, 1.0).r;
		float hy = textureLod(height_texture, uv_y, 1.0).r;
		float hz = textureLod(height_texture, uv_z, 1.0).r;
		float h = hx * bw.x + hy * bw.y + hz * bw.z;
		VERTEX += NORMAL * ((h - 0.48) * displacement_strength);
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}

	// Hierarchical physically-inspired branch wind (large trunks have branch_wind_strength = 0.0)
	// Vertex COLOR encodes: r = thick-branch weight, g = thin-branch weight, b = per-branch seed
	if (branch_wind_strength > 0.001) {
		float thick_w = COLOR.r;
		float thin_w = COLOR.g;
		float b_seed = COLOR.b * 17.3;

		// Traveling forest canopy gust wave
		float g_crest = 0.5 + 0.5 * sin(fw_gust_phase - wp.x * 0.068 - wp.z * 0.025);
		float gust_local = g_crest * g_crest * g_crest * fw_gust_strength;

		// Thick branches move very slowly with heavy inertia (low-frequency coherent noise)
		float thick_n = (value_noise2(vec2(wp.x * 0.045 - fw_sim_time * 0.17 + b_seed * 0.15, wp.y * 0.04 + wp.z * 0.06)) - 0.5) * 2.0;
		float thick_sway = (thick_n * 0.65 + gust_local * 0.55) * fw_wind_strength * thick_w * 0.15 * branch_wind_strength;

		// Thin branches gently bend with independent per-branch phase & faster coherent response
		float thin_n1 = (value_noise2(vec2(wp.x * 0.11 - fw_sim_time * 0.48 + b_seed, wp.y * 0.09 + b_seed * 0.4)) - 0.5) * 2.0;
		float thin_n2 = (value_noise2(vec2(wp.x * 0.24 - fw_sim_time * 0.92 + b_seed * 1.7, wp.z * 0.18 + 3.1)) - 0.5) * 0.55;
		float thin_bend = (thin_n1 * 0.72 + thin_n2 + gust_local * 0.95) * fw_wind_strength * thin_w * 0.34 * branch_wind_strength;

		float total_x = (thick_sway + thin_bend) * fw_wind_dir.x;
		float total_z = (thick_sway * 0.32 + thin_bend * 0.48) * (value_noise2(vec2(fw_sim_time * 0.28 + b_seed, wp.x * 0.08)) - 0.5) * 2.0;
		// Subtle gravity-respecting arc droop as thin branches bend
		float total_y = (thick_sway + thin_bend) * fw_wind_dir.y * 0.35 - abs(thin_bend) * 0.14;

		mat3 inv_basis = inverse(mat3(MODEL_MATRIX));
		VERTEX += inv_basis * vec3(total_x, total_y, total_z);
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}

	v_world_pos = wp;
	v_world_normal = wn;
}

vec3 unpack_normal_ts(vec3 enc, float strength) {
	vec3 n = enc * 2.0 - 1.0;
	n.xy *= strength;
	return normalize(n);
}

vec3 sample_triplanar_rgb(sampler2D tex, vec3 wp, vec3 bw, float sc) {
	vec3 cx = texture(tex, vec2(wp.z, wp.y) * sc).rgb;
	vec3 cy = texture(tex, vec2(wp.x, wp.z) * sc).rgb;
	vec3 cz = texture(tex, vec2(wp.x, wp.y) * sc).rgb;
	return cx * bw.x + cy * bw.y + cz * bw.z;
}

float sample_triplanar_r(sampler2D tex, vec3 wp, vec3 bw, float sc) {
	float cx = texture(tex, vec2(wp.z, wp.y) * sc).r;
	float cy = texture(tex, vec2(wp.x, wp.z) * sc).r;
	float cz = texture(tex, vec2(wp.x, wp.y) * sc).r;
	return cx * bw.x + cy * bw.y + cz * bw.z;
}

vec3 sample_triplanar_world_normal(sampler2D tex, vec3 wp, vec3 wn, vec3 bw, float sc, float strength) {
	vec3 tnx = unpack_normal_ts(texture(tex, vec2(wp.z, wp.y) * sc).rgb, strength);
	vec3 tny = unpack_normal_ts(texture(tex, vec2(wp.x, wp.z) * sc).rgb, strength);
	vec3 tnz = unpack_normal_ts(texture(tex, vec2(wp.x, wp.y) * sc).rgb, strength);

	// UDN-style world-space triplanar normal blend
	vec3 nx = vec3(wn.x, wn.y + tnx.y, wn.z + tnx.x);
	vec3 ny = vec3(wn.x + tny.x, wn.y, wn.z + tny.y);
	vec3 nz = vec3(wn.x + tnz.x, wn.y + tnz.y, wn.z);
	return normalize(nx * bw.x + ny * bw.y + nz * bw.z);
}

float water_caustic_pattern(vec2 p, float t) {
	float a = sin(p.x * 2.1 + t * 1.15 + sin(p.y * 1.7 - t * 0.85) * 1.2);
	float b = cos(p.y * 2.4 - t * 0.95 + sin(p.x * 1.9 + t * 0.75) * 1.1);
	float c = (a * 0.5 + b * 0.5) * 0.5 + 0.5;
	return pow(clamp(c, 0.0, 1.0), 4.2);
}

void fragment() {
	vec3 wn = normalize(v_world_normal);
	vec3 bw = triplanar_weights(wn);

	// 1. Subtle organic world-space UV macro-warp & dual-scale anti-repetition sampling
	float warp_a = value_noise3(v_world_pos * 0.16);
	float warp_b = value_noise3(v_world_pos * 0.16 + vec3(11.3, 5.7, 8.9));
	vec3 warped_wp = v_world_pos + vec3(warp_a - 0.5, (warp_b - 0.5) * 0.65, warp_b - 0.5) * 0.55;
	float macro_blend = smoothstep(0.28, 0.72, value_noise3(v_world_pos * 0.11 + vec3(3.1, 9.4, 2.2)));
	float eff_scale = clamp(triplanar_scale, 0.18, 0.40);

	vec3 bark_albedo_a = sample_triplanar_rgb(bark_texture, warped_wp, bw, eff_scale);
	vec3 bark_albedo_b = sample_triplanar_rgb(bark_texture, warped_wp * 0.54 + vec3(4.3, 2.1, 6.7), bw, eff_scale);
	vec3 bark_albedo = mix(bark_albedo_a, bark_albedo_b, macro_blend * 0.42);
	float bark_height = mix(
		sample_triplanar_r(height_texture, warped_wp, bw, eff_scale),
		sample_triplanar_r(height_texture, warped_wp * 0.54 + vec3(4.3, 2.1, 6.7), bw, eff_scale),
		macro_blend * 0.35
	);
	float bark_ao = mix(
		sample_triplanar_r(ao_texture, warped_wp, bw, eff_scale),
		sample_triplanar_r(ao_texture, warped_wp * 0.54 + vec3(4.3, 2.1, 6.7), bw, eff_scale),
		macro_blend * 0.35
	);
	float bark_rough = sample_triplanar_r(roughness_texture, warped_wp, bw, eff_scale);

	// Soft painterly normal-map detail (prevents harsh noisy shading & camera-movement shimmering)
	float eff_normal_str = clamp(normal_strength, 0.0, 0.26);
	float eff_detail_str = clamp(detail_normal_strength, 0.0, 0.10);
	vec3 n_macro = sample_triplanar_world_normal(normal_texture, warped_wp, wn, bw, eff_scale, eff_normal_str);
	vec3 n_detail = sample_triplanar_world_normal(detail_normal_texture, warped_wp, wn, bw, eff_scale * min(detail_scale, 1.25), eff_detail_str);
	vec3 perturbed_wn = normalize(mix(n_macro, n_detail, 0.22));

	// 2. Multi-scale organic noise for natural moss growth & soft bark color transitions
	float macro_noise = value_noise3(v_world_pos * 0.32);
	float mid_noise = value_noise3(v_world_pos * 1.05 + vec3(7.1, 3.4, 2.8));
	float fine_noise = value_noise3(v_world_pos * 2.4);
	float organic_pat = macro_noise * 0.60 + mid_noise * 0.30 + fine_noise * 0.10;

	// Soft natural macro bark color variation (harmonized warm umber & weathered lichen transitions)
	vec3 wood_var = mix(vec3(0.86, 0.82, 0.77), vec3(1.06, 1.03, 0.98), macro_noise);
	float raw_luma = dot(bark_albedo, vec3(0.299, 0.587, 0.114));
	vec3 soft_bark_albedo = mix(vec3(raw_luma), bark_albedo, 0.88);
	vec3 bark_col = soft_bark_albedo * mix(vec3(1.0), albedo_tint, 0.44) * wood_var;
	if (silver_bark_mix > 0.001) {
		// Soft painterly moonlit silver-lavender ancient bark with gentle nocturnal grooves
		float weathered_val = clamp(pow(raw_luma * 1.15, 0.90) * mix(0.82, 1.06, bark_height), 0.22, 0.96);
		vec3 groove_col = vec3(0.20, 0.22, 0.31);
		vec3 ridge_col = vec3(0.48, 0.53, 0.62) * mix(vec3(0.94, 0.93, 0.98), vec3(1.02, 1.03, 1.05), macro_noise);
		vec3 silver_bark = mix(groove_col, ridge_col, smoothstep(0.08, 0.94, weathered_val)) * mix(vec3(1.0), albedo_tint, 0.45);
		bark_col = mix(bark_col, silver_bark, silver_bark_mix);
	}

	// 3. Thick velvety natural moss cap + painted surface gradients + natural soil transition
	float upward_mask = smoothstep(0.02, 0.64, perturbed_wn.y);
	float lip_mask = smoothstep(-0.18, 0.34, perturbed_wn.y);
	float groove_moss = smoothstep(0.62, 0.22, bark_height) * (0.46 + humidity_moss_boost * 0.36);
	float eff_moss = clamp(moss_amount + humidity_moss_boost * 0.28 * upward_mask, 0.0, 1.0);
	float patch_mask = smoothstep(0.40 - eff_moss * 0.28, 0.72 - eff_moss * 0.22, organic_pat + upward_mask * 0.56 + groove_moss * 0.28);
	float moss_mask = clamp(patch_mask * eff_moss * (0.42 + 0.96 * upward_mask + groove_moss * 0.52), 0.0, 0.96);

	// Soften normal perturbation over thick velvety moss for a plush rounded painterly feel
	perturbed_wn = normalize(mix(perturbed_wn, wn, moss_mask * 0.68));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(perturbed_wn, 0.0)).xyz);
	NORMAL = view_n;
	vec3 v = normalize(VIEW);

	// Beautifully painted 3-tone moss surface gradient: deep shaded emerald/slate -> rich mid moss -> warm sunlit crest
	vec3 moss_deep = moss_albedo * mix(vec3(0.76, 0.84, 0.80), vec3(0.78, 0.80, 0.90), silver_bark_mix);
	float moss_grad_t = clamp(upward_mask * 0.62 + macro_noise * 0.24 + mid_noise * 0.14, 0.0, 1.0);
	vec3 moss_col = mix(moss_deep, moss_albedo, smoothstep(0.0, 0.45, moss_grad_t));
	moss_col = mix(moss_col, moss_highlight, smoothstep(0.38, 0.95, moss_grad_t));
	moss_col *= mix(0.84, 1.06, bark_ao);

	// Natural soil & earthy loam details tucked below the moss overhang on platforms
	vec3 foundation_col = bark_col;
	if (soil_amount > 0.001) {
		float side_soil_band = smoothstep(0.48, -0.06, perturbed_wn.y) * smoothstep(-0.88, -0.14, perturbed_wn.y);
		float soil_grain = value_noise3(v_world_pos * 2.8) * 0.6 + fine_noise * 0.4;
		float soil_mask = clamp(side_soil_band * soil_amount * (0.52 + 0.48 * organic_pat) * (1.0 - moss_mask * 0.82), 0.0, 0.86);
		vec3 painted_soil = soil_albedo * mix(0.80, 1.16, soil_grain) * mix(0.82, 1.04, bark_ao);
		foundation_col = mix(bark_col, painted_soil, soil_mask);
	}

	// Soft contact shadow directly underneath the thick moss lip onto the soil/wood foundation
	float moss_overhang_shadow = smoothstep(0.32, 0.02, perturbed_wn.y) * smoothstep(-0.55, -0.04, perturbed_wn.y) * eff_moss * (1.0 - moss_mask) * 0.30;

	// 4. Soft painterly crevice & underside Ambient Occlusion (never crushed pure-black)
	float eff_ao_str = clamp(ao_strength, 0.0, 0.62);
	float crevice_ao = mix(1.0, clamp(bark_ao * 1.08, 0.56, 1.0), eff_ao_str);
	float deep_crack = smoothstep(0.26, 0.08, bark_height);
	crevice_ao *= mix(1.0, 0.82, deep_crack * eff_ao_str);
	float underside_mask = smoothstep(0.05, -0.78, perturbed_wn.y);
	crevice_ao *= mix(1.0, 0.66, underside_mask * clamp(underside_cavity_ao, 0.0, 0.48));
	crevice_ao *= (1.0 - moss_overhang_shadow);

	vec3 base_col = mix(foundation_col, moss_col, moss_mask) * crevice_ao;

	// 4b. Moving dappled canopy shadows drifting organically with wind & gust waves
	float dapple_sun = 1.0;
	if (dapple_shadow_strength > 0.001) {
		float sun_catch = clamp(perturbed_wn.y * 0.62 + 0.48, 0.0, 1.0);
		float gust_shift = sin(fw_gust_phase - v_world_pos.x * 0.068) * 0.16 * fw_gust_strength;
		vec2 dapple_uv = vec2(
			v_world_pos.x * 0.22 + v_world_pos.y * 0.10 - fw_sim_time * (0.09 + fw_wind_strength * 0.05) * fw_wind_dir.x - gust_shift,
			v_world_pos.z * 0.24 - v_world_pos.y * 0.07 + fw_sim_time * 0.045
		);
		float d1 = value_noise2(dapple_uv);
		float d2 = value_noise2(dapple_uv * 2.15 + vec2(4.7, -fw_sim_time * 0.11));
		float canopy_gap = smoothstep(0.32, 0.74, d1 * 0.66 + d2 * 0.34);
		dapple_sun = mix(1.0 - dapple_shadow_strength * sun_catch, 1.0 + dapple_shadow_strength * 0.26 * sun_catch, canopy_gap);
		base_col *= dapple_sun;
	}

	// 5. Subtle matte organic dampness darkening (never glossy or specular)
	float vertical_streak = value_noise3(vec3(v_world_pos.x * 1.4, v_world_pos.y * 0.28, v_world_pos.z * 1.4));
	float damp_mask = smoothstep(0.46, 0.82, vertical_streak * 0.72 + mid_noise * 0.28);
	float local_wet = clamp(wetness * damp_mask * (1.0 - moss_mask * 0.85) * smoothstep(0.18, 0.55, bark_height), 0.0, 0.40);
	base_col *= mix(1.0, 0.90, local_wet * 0.40);

	// 6. Strictly matte hand-painted PBR roughness (Bark ~ 0.90-0.96, Moss ~ 0.98, Metalness = 0)
	float dry_bark_r = clamp(mix(max(base_roughness, 0.88), bark_rough * 0.12 + 0.86, 0.35), 0.88, 0.97);
	float moss_r = 0.98;
	float final_roughness = clamp(mix(dry_bark_r, moss_r, moss_mask), 0.88, 0.98);

	// 7. Gentle diffuse atmospheric bounce (zero metallic sheen, zero bright white specular glare)
	float ndotv = clamp(dot(view_n, v), 0.0, 1.0);
	float soft_rim = pow(1.0 - ndotv, 3.2);

	vec3 gold_dir = normalize(mix(vec3(-0.42, 0.82, 0.38), vec3(0.36, 0.84, 0.40), silver_bark_mix));
	float gold_face = clamp(dot(perturbed_wn, gold_dir) * 0.65 + 0.35, 0.0, 1.0);
	float ridge_catch = smoothstep(0.24, 0.74, bark_height);

	float soft_canopy_bounce = soft_rim * gold_face * (0.26 + 0.32 * ridge_catch) * clamp(gold_rim_strength, 0.0, 0.35) * 0.30 * dapple_sun;
	float moss_sun_glow = moss_mask * pow(gold_face, 1.8) * 0.13 * clamp(gold_rim_strength, 0.0, 0.35) * dapple_sun;

	vec3 honey_gold = vec3(0.95, 0.74, 0.36);
	vec3 sunlight_gold = vec3(0.96, 0.84, 0.48);
	vec3 rim_primary = mix(honey_gold, vec3(0.62, 0.60, 0.86), silver_bark_mix);
	vec3 rim_secondary = mix(sunlight_gold, vec3(0.74, 0.80, 0.92), silver_bark_mix);

	// Soft cool ambient lift on shadowed undersides so wooden foundations stay warm & legible
	vec3 bounce_col = mix(cyan_reflect_color, vec3(0.46, 0.68, 0.84), silver_bark_mix);
	float cyan_face = clamp(0.48 - perturbed_wn.y * 0.45 + abs(perturbed_wn.x) * 0.28, 0.0, 1.0);
	float cyan_bounce = (soft_rim * 0.65 + 0.35 * underside_mask) * cyan_face * clamp(cyan_bounce_strength, 0.0, 0.25) * 0.30;

	// Subtle water caustics reflected onto lower roots near streams
	float caustic = water_caustic_pattern(v_world_pos.xy * 0.85 + vec2(v_world_pos.z * 0.4, 0.0), TIME * 0.85);
	float caustic_mask = clamp(0.38 - perturbed_wn.y * 0.55, 0.0, 1.0) * clamp(caustic_strength, 0.0, 0.16);
	vec3 caustic_light = bounce_col * caustic * caustic_mask * 0.50;

	// Soft golden environmental light response from Lumi's warm spiritual aura (#FFE29A)
	float halo_r = max(fw_gold_halo_pos.w, 5.0);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float halo_att = exp(-dot(to_halo, to_halo) / (halo_r * halo_r * 0.52)) * clamp(fw_gold_halo_energy, 0.0, 1.5);
	vec3 halo_dir = normalize(to_halo + vec3(0.0001));
	float halo_ndotl = clamp(dot(perturbed_wn, halo_dir) * 0.65 + 0.35, 0.0, 1.0);
	vec3 gold_halo_bounce = mix(honey_gold, vec3(0.96, 0.84, 0.56), 0.45 + 0.55 * ridge_catch) * halo_att * halo_ndotl * (0.18 + 0.14 * moss_mask);

	ALBEDO = min(base_col + gold_halo_bounce * 0.08, vec3(0.84));
	AO = crevice_ao;
	AO_LIGHT_AFFECT = 0.62;
	ROUGHNESS = final_roughness;
	METALLIC = 0.0;
	SPECULAR = mix(0.03, 0.012, moss_mask);
	vec3 indirect_em = mix(rim_primary, rim_secondary, ridge_catch) * soft_canopy_bounce * 0.78
		+ rim_secondary * moss_sun_glow * 0.78
		+ bounce_col * cyan_bounce * 0.85
		+ caustic_light * 0.78
		+ gold_halo_bounce * 0.12;
	EMISSION = min(indirect_em, vec3(0.18));
}
