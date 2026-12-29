shader_type canvas_item;
render_mode blend_mix, unshaded;

// Section 11: Cinematic Post-Processing — Linear Color Workflow, Subtle Lens Diffusion,
// Volumetric Light Scattering, and Emerald-Turquoise-Gold Cinematic Color Grading.
// Runs on CanvasLayer 5 (above 3D scene, strictly below HUD at layer 10 so UI never blooms).
// - Converts screen_texture into linear light space for physically natural optical blending
// - Selective warm-weighted multi-resolution lens diffusion preserves Lumi's facial/hair/dress detail
// - Screen-space volumetric light scattering radiates softly from upper-left canopy sunlight
// - Split-tone color grading maintains rich emerald shadows, luminous turquoise backgrounds,
//   and brilliant golden highlights with a smooth filmic knee that prevents highlight clipping.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float diffusion_strength : hint_range(0.0, 0.85) = 0.24;
uniform float scatter_strength : hint_range(0.0, 0.85) = 0.22;
uniform float volumetric_scatter_strength : hint_range(0.0, 0.45) = 0.16;
uniform float bright_threshold : hint_range(0.20, 1.2) = 0.52;
uniform vec3 diffusion_tint : source_color = vec3(1.000, 0.949, 0.749);       // #FFF2BF Luminous champagne
uniform vec3 golden_scatter_tint : source_color = vec3(1.000, 0.722, 0.302); // #FFB84D Deep honey gold
uniform vec3 amber_veil_tint : source_color = vec3(0.914, 0.604, 0.208);     // #E99A35 Amber atmospheric
uniform float golden_veil_strength : hint_range(0.0, 0.45) = 0.09;
uniform float radius_px : hint_range(4.0, 36.0) = 18.0;
uniform float grading_strength : hint_range(0.0, 1.0) = 0.90;
uniform vec2 sun_screen_pos = vec2(0.26, 0.06);
uniform int quality_tier : hint_range(0, 2) = 2;
uniform float half_res_volumetric : hint_range(0.0, 1.0) = 0.0;
uniform float nocturnal_mode : hint_range(0.0, 1.0) = 0.0;

// Exact IEC 61966-2-1 sRGB <-> Linear transfer functions (fixes dark crush & highlight shift)
vec3 srgb_to_linear(vec3 c) {
	vec3 cl = clamp(c, vec3(0.0), vec3(1.0));
	vec3 lo = cl / 12.92;
	vec3 hi = pow((cl + vec3(0.055)) / 1.055, vec3(2.4));
	return mix(lo, hi, step(vec3(0.04045), cl));
}

vec3 linear_to_srgb(vec3 c) {
	vec3 cl = max(c, vec3(0.0));
	vec3 lo = cl * 12.92;
	vec3 hi = 1.055 * pow(cl, vec3(1.0 / 2.4)) - vec3(0.055);
	return mix(lo, hi, step(vec3(0.0031308), cl));
}

// Lightweight edge-selective FXAA (gl_compatibility / WebGL2 safe).
// Smooths jagged diagonal & alpha-cutout edges while leaving flat regions, Lumi's
// face/eyes, and 2D CanvasLayer 10 UI completely sharp (zero Gaussian blur).
vec3 sample_fxaa_srgb(vec2 uv, vec2 texel) {
	vec3 rgb_m = texture(screen_texture, uv).rgb;
	vec3 rgb_nw = texture(screen_texture, clamp(uv + vec2(-texel.x, -texel.y), vec2(0.001), vec2(0.999))).rgb;
	vec3 rgb_ne = texture(screen_texture, clamp(uv + vec2(texel.x, -texel.y), vec2(0.001), vec2(0.999))).rgb;
	vec3 rgb_sw = texture(screen_texture, clamp(uv + vec2(-texel.x, texel.y), vec2(0.001), vec2(0.999))).rgb;
	vec3 rgb_se = texture(screen_texture, clamp(uv + vec2(texel.x, texel.y), vec2(0.001), vec2(0.999))).rgb;

	const vec3 LUMA = vec3(0.299, 0.587, 0.114);
	float luma_m = dot(rgb_m, LUMA);
	float luma_nw = dot(rgb_nw, LUMA);
	float luma_ne = dot(rgb_ne, LUMA);
	float luma_sw = dot(rgb_sw, LUMA);
	float luma_se = dot(rgb_se, LUMA);

	float luma_min = min(luma_m, min(min(luma_nw, luma_ne), min(luma_sw, luma_se)));
	float luma_max = max(luma_m, max(max(luma_nw, luma_ne), max(luma_sw, luma_se)));
	float luma_range = luma_max - luma_min;
	if (luma_range < max(0.042, luma_max * 0.125)) {
		return rgb_m;
	}

	vec2 dir;
	dir.x = -((luma_nw + luma_ne) - (luma_sw + luma_se));
	dir.y = ((luma_nw + luma_sw) - (luma_ne + luma_se));
	float dir_reduce = max((luma_nw + luma_ne + luma_sw + luma_se) * 0.03125, 0.0078125);
	float rcp_dir_min = 1.0 / (min(abs(dir.x), abs(dir.y)) + dir_reduce);
	dir = clamp(dir * rcp_dir_min, vec2(-3.5), vec2(3.5)) * texel;

	vec3 rgb_a = 0.5 * (
		texture(screen_texture, clamp(uv + dir * (1.0 / 3.0 - 0.5), vec2(0.001), vec2(0.999))).rgb +
		texture(screen_texture, clamp(uv + dir * (2.0 / 3.0 - 0.5), vec2(0.001), vec2(0.999))).rgb
	);
	vec3 rgb_b = rgb_a * 0.5 + 0.25 * (
		texture(screen_texture, clamp(uv + dir * -0.5, vec2(0.001), vec2(0.999))).rgb +
		texture(screen_texture, clamp(uv + dir * 0.5, vec2(0.001), vec2(0.999))).rgb
	);
	float luma_b = dot(rgb_b, LUMA);
	vec3 fxaa_col = (luma_b < luma_min || luma_b > luma_max) ? rgb_a : rgb_b;
	return mix(rgb_m, fxaa_col, 0.78);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 texel = SCREEN_PIXEL_SIZE;
	vec3 base_srgb = sample_fxaa_srgb(uv, texel);
	vec3 col_lin = srgb_to_linear(base_srgb);

	// Duplicate screen-space bloom/halation passes are intentionally disabled here:
	// WorldEnvironment handles the single selective HDR bloom pass (threshold 1.25).
	// Keep only a very subtle atmospheric tint veil at the extreme upper corner.
	if (golden_veil_strength > 0.001) {
		float canopy_diag = clamp(1.0 - (uv.x * 0.46 + uv.y * 0.88), 0.0, 1.0);
		float upper_sun = pow(clamp(1.0 - uv.y * 1.15, 0.0, 1.0), 2.2) * smoothstep(0.0, 0.78, 1.0 - abs(uv.x - mix(0.34, 0.62, nocturnal_mode)));
		vec3 veil_hi = mix(vec3(0.96, 0.84, 0.52), vec3(0.76, 0.78, 0.94), nocturnal_mode);
		vec3 veil_lin = srgb_to_linear(mix(amber_veil_tint, veil_hi, canopy_diag));
		float center_protect = smoothstep(0.18, 0.54, length((uv - vec2(0.45, 0.56)) * vec2(1.1, 1.3)));
		// Soft screen-like attenuation so bright sky/moon never clips to white
		col_lin += veil_lin * upper_sun * (golden_veil_strength * 0.35) * mix(0.20, 1.0, center_protect) * clamp(vec3(1.0) - col_lin * 1.15, vec3(0.0), vec3(1.0));
	}

	// Cinematic split-tone color grading in exact linear light space
	if (grading_strength > 0.01) {
		float luma = dot(col_lin, vec3(0.2126, 0.7152, 0.0722));

		// 1. Shadow depth: rich emerald-turquoise in Ch01, soft midnight violet-lavender in Ch02
		vec3 shadow_tint = mix(vec3(0.86, 1.04, 1.00), vec3(0.96, 0.88, 1.14), nocturnal_mode);
		float shadow_w = 1.0 - smoothstep(0.012, 0.18, luma);
		col_lin = mix(col_lin, col_lin * shadow_tint * 0.98, shadow_w * 0.38 * grading_strength);

		// 2. Midtone harmony: soft turquoise fill in Ch01, dreamlike lavender-silver in Ch02
		float cool_chroma = clamp((col_lin.g + col_lin.b) * 0.5 - col_lin.r, 0.0, 0.5) * 2.0;
		float mid_w = smoothstep(0.04, 0.22, luma) * (1.0 - smoothstep(0.36, 0.72, luma));
		vec3 mid_lift = mix(vec3(0.91, 1.05, 1.06), vec3(0.95, 0.96, 1.10), nocturnal_mode);
		col_lin = mix(col_lin, col_lin * mid_lift, cool_chroma * mid_w * 0.34 * grading_strength);

		// 3. Highlights: warm champagne-gold in Ch01, soft silver-lavender in Ch02 (preserving Lumi's warm gold)
		float hi_w = smoothstep(0.26, 0.76, luma);
		float warm_hi = smoothstep(-0.04, 0.18, col_lin.r - col_lin.b);
		vec3 hi_tint_ch01 = vec3(1.04, 0.97, 0.84);
		vec3 hi_tint_ch02 = mix(vec3(0.95, 0.97, 1.05), vec3(1.03, 0.98, 0.89), warm_hi);
		vec3 final_hi_tint = mix(hi_tint_ch01, hi_tint_ch02, nocturnal_mode);
		col_lin = mix(col_lin, col_lin * final_hi_tint, hi_w * mix(0.40, 0.85, mix(warm_hi, 0.70, nocturnal_mode)) * 0.28 * grading_strength);

		// 4. Gentle filmic highlight rolloff shoulder (prevents harsh white clipping)
		col_lin = col_lin / (vec3(1.0) + max(col_lin - vec3(0.72), vec3(0.0)) * 0.65 * grading_strength);

		// 5. Gentle optical cinema vignette framing the forest depth
		vec2 vig_uv = uv * 2.0 - 1.0;
		float vig = 1.0 - smoothstep(0.76, 1.56, length(vig_uv)) * (0.14 * grading_strength);
		col_lin *= vig;
	}

	COLOR = vec4(clamp(linear_to_srgb(col_lin), vec3(0.0), vec3(1.0)), 1.0);
}
