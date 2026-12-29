shader_type spatial;
render_mode blend_mix, unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

// Section 08: Dedicated Depth-of-Field & Natural Out-of-Focus Optical Bokeh Pass.
// Rendered right after opaque pass at render_priority = -25.
// - Uses 3D depth buffer to keep Lumi, enemies, interactive objects, and playable platform
//   edges (focal plane) 100% untouched & razor-sharp (immediate discard inside focal deadzone).
// - Progressively blurs distant backgrounds (delicate smaller bokeh) and nearby foreground
//   elements (larger, softer bokeh) using a golden-angle Vogel spiral aperture disc.
// - Naturally blooms bright out-of-focus water droplets, magical flowers, fireflies, and
//   reflective leaves into creamy optical highlights with subtle iridescent edge tint.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

uniform float focal_distance : hint_range(2.0, 60.0) = 22.0;
uniform float focal_range : hint_range(0.5, 8.0) = 2.20;
uniform float bg_blur_range : hint_range(2.0, 35.0) = 11.5;
uniform float fg_blur_range : hint_range(1.0, 15.0) = 3.8;
uniform float max_blur_radius : hint_range(0.0, 18.0) = 9.2;
uniform float fg_radius_scale : hint_range(0.8, 1.6) = 1.24;
uniform float bokeh_threshold : hint_range(0.35, 1.6) = 0.88;
uniform float bokeh_highlight_gain : hint_range(0.0, 4.5) = 0.65;
uniform int sample_count : hint_range(4, 12) = 12;

// Section 11: Depth-aware Soft Screen-Space Ambient Occlusion (gl_compatibility safe)
uniform float ao_strength : hint_range(0.0, 0.85) = 0.34;
uniform float ao_radius_px : hint_range(4.0, 28.0) = 14.0;
uniform float ao_depth_range : hint_range(0.2, 4.0) = 1.35;
uniform vec3 ao_shadow_tint : source_color = vec3(0.03, 0.17, 0.19);
uniform int ao_samples : hint_range(0, 8) = 6;
uniform float half_res_volumetric : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Fullscreen clip-space quad at mid-depth (safe in OpenGL ES 3.0 & Vulkan)
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

float get_linear_depth(vec2 uv, mat4 inv_proj, out bool is_sky) {
	float raw_d = texture(depth_texture, uv).r;
	if (raw_d >= 0.9998) {
		is_sky = true;
		return 120.0;
	}
	is_sky = false;
	vec3 ndc = vec3(uv * 2.0 - 1.0, raw_d * 2.0 - 1.0);
	vec4 vp = inv_proj * vec4(ndc, 1.0);
	return -vp.z / max(vp.w, 0.0001);
}

float compute_coc(float lin_depth) {
	float signed_dist = lin_depth - focal_distance;
	if (abs(signed_dist) <= focal_range) {
		return 0.0;
	}
	if (signed_dist > 0.0) {
		return clamp((signed_dist - focal_range) / max(bg_blur_range, 0.1), 0.0, 1.0);
	}
	return clamp((-signed_dist - focal_range) / max(fg_blur_range, 0.1), 0.0, 1.0);
}

float compute_soft_ao(vec2 uv, vec2 texel, vec2 vp_size, float center_depth, mat4 inv_proj) {
	if (ao_strength <= 0.005 || ao_samples <= 0) {
		return 0.0;
	}
	// Deterministic per-pixel rotation removes banding without temporal flicker
	float rot = fract(sin(dot(floor(uv * vp_size), vec2(12.9898, 78.233))) * 43758.5453) * 6.2831853;
	float occ = 0.0;
	float count_f = float(ao_samples);
	for (int i = 0; i < 8; i++) {
		if (i >= ao_samples) {
			break;
		}
		float fi = float(i);
		float r = sqrt((fi + 0.5) / count_f);
		float ang = fi * 2.39996323 + rot;
		vec2 off = vec2(cos(ang), sin(ang)) * r * ao_radius_px * texel;
		vec2 suv = clamp(uv + off, vec2(0.002), vec2(0.998));

		bool s_sky = false;
		float s_depth = get_linear_depth(suv, inv_proj, s_sky);
		if (s_sky) {
			continue;
		}
		// Positive delta means neighbor is closer to camera (occluding this crease/ledge)
		float delta = center_depth - s_depth;
		if (delta > 0.045 && delta < ao_depth_range) {
			float range_fade = 1.0 - smoothstep(ao_depth_range * 0.42, ao_depth_range, delta);
			float contrib = smoothstep(0.045, 0.34, delta) * range_fade;
			occ += contrib;
		}
	}
	occ = clamp((occ / max(count_f, 1.0)) * 1.45, 0.0, 1.0);
	return occ * ao_strength;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	bool center_sky = false;
	float center_depth = get_linear_depth(uv, INV_PROJECTION_MATRIX, center_sky);

	// Do not overwrite empty sky (transparent parallax layers render after this pass)
	if (center_sky) {
		discard;
	}

	vec2 texel = 1.0 / VIEWPORT_SIZE;
	float center_coc = compute_coc(center_depth);
	vec3 sharp_col = texture(screen_texture, uv).rgb;
	float sharp_luma = dot(sharp_col, vec3(0.2126, 0.7152, 0.0722));

	// Soft emerald-tinted Ambient Occlusion (luminance-masked so Lumi's face/hair & emissives stay pristine)
	float ao_luma_protect = 1.0 - smoothstep(0.50, 0.98, sharp_luma);
	float ao_amount = compute_soft_ao(uv, texel, VIEWPORT_SIZE, center_depth, INV_PROJECTION_MATRIX) * ao_luma_protect;

	// Strictly keep gameplay plane (Lumi, enemies, interactive objects, playable platforms) 100% sharp
	if (center_coc <= 0.012 || max_blur_radius <= 0.1) {
		if (ao_amount <= 0.006) {
			discard;
		}
		ALBEDO = mix(sharp_col, sharp_col * ao_shadow_tint, ao_amount);
		ALPHA = 1.0;
	} else {
		bool fast_half = half_res_volumetric > 0.5;
		bool is_bg = center_depth > focal_distance;
		// Foreground out-of-focus geometry blurs slightly larger & softer than distant background
		float depth_radius_mult = is_bg ? 0.95 : fg_radius_scale;
		float blur_px = center_coc * max_blur_radius * depth_radius_mult;
		vec2 radius_uv = texel * blur_px;
		// Half-res mode biases mip LOD upward for fast pre-filtered mobile cache reads
		float mip_lod = center_coc * (is_bg ? 1.05 : 1.35) + (fast_half ? 0.85 : 0.0);

		vec3 acc_col = sharp_col * 0.42;
		float acc_w = 0.42;

		int eff_samples = fast_half ? min(sample_count, 5) : sample_count;
		float count_f = float(eff_samples);
		for (int i = 0; i < 12; i++) {
			if (i >= eff_samples) {
				break;
			}
			float fi = float(i);
			// Golden-angle Vogel spiral disc for smooth circular optical bokeh
			float r = sqrt((fi + 0.5) / count_f);
			float theta = fi * 2.39996323;
			vec2 offset = vec2(cos(theta), sin(theta)) * r * radius_uv;
			vec2 suv = clamp(uv + offset, vec2(0.002), vec2(0.998));

			bool tap_sky = false;
			float tap_depth = get_linear_depth(suv, INV_PROJECTION_MATRIX, tap_sky);
			float tap_coc = compute_coc(tap_depth);

			// Strictly reject sharp gameplay-plane taps and mismatched depth bleeding so silhouettes stay crisp
			float depth_weight = 1.0;
			if (tap_sky) {
				depth_weight = 0.06;
			} else if (is_bg && tap_depth < focal_distance + focal_range && tap_coc < 0.14) {
				depth_weight = 0.03;
			} else if (!is_bg && tap_depth > focal_distance - focal_range && tap_coc < 0.14) {
				depth_weight = 0.04;
			}

			vec3 tap_col = textureLod(screen_texture, suv, mip_lod).rgb;
			float tap_luma = dot(tap_col, vec3(0.2126, 0.7152, 0.0722));

			// Natural optical bokeh highlight weighting for bright water droplets, flowers, fireflies & reflective leaves
			float bright_excess = max(tap_luma - bokeh_threshold, 0.0);
			float highlight_w = 1.0 + pow(bright_excess, 1.48) * bokeh_highlight_gain * center_coc;

			// Subtle optical chromatic/iridescent rim tint on bright out-of-focus outer taps (Cinematic tier)
			if (sample_count >= 10 && r > 0.72 && bright_excess > 0.10) {
				vec3 prism_tint = mix(vec3(1.04, 0.99, 0.92), vec3(0.90, 1.02, 1.04), 0.5 + 0.5 * sin(theta * 2.0));
				tap_col *= mix(vec3(1.0), prism_tint, clamp(bright_excess * 0.45, 0.0, 0.24));
			}

			float w = depth_weight * highlight_w;
			acc_col += tap_col * w;
			acc_w += w;
		}

		vec3 dof_col = acc_col / max(acc_w, 0.0001);
		// Blend subtle AO into near-focal defocused crevices too
		dof_col = mix(dof_col, dof_col * ao_shadow_tint, ao_amount * 0.75);
		float blend_t = max(smoothstep(0.012, 0.085, center_coc), step(0.006, ao_amount));

		ALBEDO = dof_col;
		ALPHA = blend_t;
	}
}
