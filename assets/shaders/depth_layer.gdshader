shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

global uniform float fw_sim_time;
global uniform float fw_gust_strength;
global uniform float fw_gust_phase;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 fog_color : source_color = vec3(0.06, 0.27, 0.33);
uniform float fog_mix : hint_range(0.0, 0.92) = 0.0;
uniform float desaturation : hint_range(0.0, 0.95) = 0.0;
uniform float contrast : hint_range(0.25, 1.45) = 1.0;
uniform float blur_radius : hint_range(0.0, 0.022) = 0.0;
uniform float uv_scale_x : hint_range(0.25, 8.0) = 1.0;
uniform float uv_offset_x = 0.0;
uniform float sway_strength : hint_range(0.0, 0.04) = 0.0;
uniform float sway_speed : hint_range(0.1, 4.0) = 1.1;
uniform float sway_phase = 0.0;
uniform float noise_scale : hint_range(0.5, 8.0) = 2.4;
uniform float alpha_scale : hint_range(0.0, 1.0) = 1.0;
uniform float edge_softness : hint_range(0.0, 0.35) = 0.0;

// Section 12: Atmospheric Depth Band Controls
// 1. Foreground edge-framing clearance (keeps playable center unobstructed)
uniform float center_clear_radius : hint_range(0.0, 1.2) = 0.0;
uniform float center_clear_softness : hint_range(0.05, 0.8) = 0.28;
uniform float center_clear_strength : hint_range(0.0, 1.0) = 0.0;

// 2. Midground scattered golden sunlight illumination
uniform vec3 sunlight_color : source_color = vec3(1.000, 0.855, 0.480);
uniform float sunlight_strength : hint_range(0.0, 1.2) = 0.0;
uniform float sunlight_scale : hint_range(1.0, 12.0) = 3.6;

// 3. Background turquoise-to-warm-golden atmospheric mist fade
uniform vec3 warm_mist_color : source_color = vec3(0.94, 0.78, 0.44);
uniform float warm_mist_strength : hint_range(0.0, 0.85) = 0.0;
uniform float warm_mist_height : hint_range(0.0, 1.0) = 0.45;

// 4. Subtle backlit silhouette rim for dark foreground vegetation
uniform vec3 rim_tint : source_color = vec3(0.16, 0.44, 0.40);
uniform float rim_strength : hint_range(0.0, 0.6) = 0.0;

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

vec4 sample_soft(vec2 uv) {
	if (blur_radius <= 0.0001) {
		return texture(albedo_texture, uv);
	}
	// Fast mip-biased 5-tap optical defocus: smoother creamy blur at less than half the GPU cost
	float lod = clamp(blur_radius * 210.0, 0.0, 3.2);
	vec4 c0 = textureLod(albedo_texture, uv, lod);
	float a_sum = c0.a * 0.36;
	vec3 rgb_sum = c0.rgb * c0.a * 0.36;

	vec2 r_uv = vec2(blur_radius * 0.85, blur_radius * 0.62);
	const float w = 0.16;
	vec4 c1 = textureLod(albedo_texture, uv + vec2(r_uv.x, r_uv.y), lod);
	vec4 c2 = textureLod(albedo_texture, uv + vec2(-r_uv.x, r_uv.y), lod);
	vec4 c3 = textureLod(albedo_texture, uv + vec2(r_uv.x, -r_uv.y), lod);
	vec4 c4 = textureLod(albedo_texture, uv + vec2(-r_uv.x, -r_uv.y), lod);

	a_sum += (c1.a + c2.a + c3.a + c4.a) * w;
	rgb_sum += (c1.rgb * c1.a + c2.rgb * c2.a + c3.rgb * c3.a + c4.rgb * c4.a) * w;

	vec3 rgb = a_sum > 0.001 ? (rgb_sum / a_sum) : c0.rgb;
	return vec4(rgb, a_sum);
}

void fragment() {
	vec2 uv = vec2(UV.x * uv_scale_x + uv_offset_x, UV.y);

	if (sway_strength > 0.0001) {
		// Coherent procedural 2D wind noise + traveling gust wave with independent layer phase/scale
		vec2 np = vec2(uv.x * noise_scale - fw_sim_time * sway_speed * 0.42 + sway_phase, UV.y * (noise_scale * 0.85) + sway_phase * 0.6);
		float n_base = (vnoise2(np) - 0.5) * 2.0;
		float n_fine = (vnoise2(np * 2.25 + vec2(7.3, -fw_sim_time * sway_speed * 0.25)) - 0.5) * 0.55;
		float g_crest = 0.5 + 0.5 * sin(fw_gust_phase - uv.x * 2.6 - sway_phase);
		float gust_push = g_crest * g_crest * g_crest * fw_gust_strength * 0.72;
		float sway_wave = (n_base * 0.70 + n_fine * 0.30) * (1.0 + gust_push) + gust_push * 0.45;
		float height_mask = 0.25 + 0.75 * sin(UV.y * 3.14159);
		uv.x += sway_wave * sway_strength * height_mask;
	}

	vec4 tex = sample_soft(uv);
	vec3 col = tex.rgb * tint_color.rgb;
	float h_up = 1.0 - UV.y;

	// Midground scattered golden sunlight filtering across enormous ancient trees
	if (sunlight_strength > 0.001) {
		float diag = uv.x * sunlight_scale - UV.y * (sunlight_scale * 0.55);
		float shaft_a = 0.5 + 0.5 * sin(diag * 2.1 + fw_sim_time * 0.12 + sway_phase);
		float shaft_b = vnoise2(vec2(diag * 0.85 - fw_sim_time * 0.05, UV.y * 2.4 + sway_phase));
		float dapple = smoothstep(0.32, 0.88, shaft_a * 0.52 + shaft_b * 0.48);
		float canopy_top = smoothstep(0.08, 0.88, h_up);
		float lum_catch = smoothstep(0.10, 0.68, dot(tex.rgb, vec3(0.299, 0.587, 0.114)));
		float sun_mask = dapple * (0.35 + 0.65 * canopy_top) * (0.42 + 0.58 * lum_catch);
		col += sunlight_color * sun_mask * sunlight_strength * 0.48;
	}

	// Atmospheric perspective: gradually lose contrast, saturation, and blend into mist
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(luma), desaturation);
	col = (col - vec3(0.5)) * clamp(contrast, 0.35, 1.15) + vec3(0.5);
	col = clamp(col, vec3(0.0), vec3(1.5));
	col = mix(col, fog_color, fog_mix);

	// Background & extreme background: gradual fade of turquoise silhouettes into warm golden mist
	if (warm_mist_strength > 0.001) {
		float mist_band = smoothstep(0.0, 0.85, 1.0 - abs(h_up - warm_mist_height) * 1.45);
		float mist_wave = 0.78 + 0.22 * sin(uv.x * 2.4 + fw_sim_time * 0.07 + sway_phase);
		float warm_t = clamp(mist_band * mist_wave * warm_mist_strength, 0.0, 0.82);
		col = mix(col, warm_mist_color, warm_t);
	}

	// Subtle backlit silhouette edge highlight for dark foreground vegetation
	if (rim_strength > 0.001) {
		float edge_rim = smoothstep(0.18, 0.56, tex.a) * (1.0 - smoothstep(0.58, 0.94, tex.a));
		col += rim_tint * edge_rim * rim_strength;
	}

	float alpha = tex.a * tint_color.a * alpha_scale;
	if (edge_softness > 0.001) {
		float fade_x = smoothstep(0.0, edge_softness, UV.x) * smoothstep(1.0, 1.0 - edge_softness, UV.x);
		float fade_y = smoothstep(0.0, edge_softness, UV.y) * smoothstep(1.0, 1.0 - edge_softness, UV.y);
		alpha *= fade_x * fade_y;
	}

	// Keep playable center unobstructed while richly framing the camera edges
	if (center_clear_strength > 0.001 && center_clear_radius > 0.001) {
		vec2 centered = (UV - vec2(0.5, 0.52)) * vec2(1.05, 1.28);
		float dist = length(centered);
		float frame_mask = smoothstep(center_clear_radius, center_clear_radius + center_clear_softness, dist);
		alpha *= mix(1.0, frame_mask, center_clear_strength);
	}

	ALBEDO = min(col, vec3(0.90));
	ALPHA = clamp(alpha, 0.0, 1.0);
}
