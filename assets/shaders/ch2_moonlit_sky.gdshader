shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Chapter 02 ("The Garden of Silver Threads") Nocturnal Moonlit Sky Shader.
// Renders a dreamlike nocturnal sky with:
// - Midnight violet (#17132D) zenith -> Dark ocean blue (#10263C) mid -> misty lavender-silver horizon
// - Enormous luminous moon with subtle lunar maria, silver-lavender corona, and soft diagonal moonbeams
// - Multi-layer star-filled sky with gentle twinkling stars & faint celestial dust band
// - Deep valley distant mountain-mist undulation along the lower horizon

uniform vec3 zenith_color : source_color = vec3(0.035, 0.031, 0.071);      // #090812 Corrupted darkness / deep night
uniform vec3 mid_sky_color : source_color = vec3(0.090, 0.075, 0.176);     // #17132D Midnight violet
uniform vec3 ocean_sky_color : source_color = vec3(0.063, 0.149, 0.235);   // #10263C Dark ocean blue
uniform vec3 horizon_color : source_color = vec3(0.22, 0.26, 0.42);        // Misty lavender-blue horizon
uniform vec3 moon_color : source_color = vec3(0.863, 0.906, 0.949);        // #DCE7F2 Moonlit silver
uniform vec3 lavender_glow : source_color = vec3(0.737, 0.651, 0.937);     // #BCA6EF Dreamlike lavender
uniform vec3 cyan_glow : source_color = vec3(0.514, 0.863, 0.922);         // #83DCEB Glass cyan
uniform float altitude_factor : hint_range(0.0, 1.0) = 0.0;
uniform float scroll_phase = 0.0;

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

float fbm_moon(vec2 p) {
	float v = vnoise2(p) * 0.55;
	v += vnoise2(p * 2.13 + vec2(4.2, 1.7)) * 0.30;
	v += vnoise2(p * 4.41 + vec2(9.1, 6.3)) * 0.15;
	return v;
}

float star_layer(vec2 uv, float scale, float density_thresh, float t_speed) {
	vec2 g = uv * scale;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash21(id);
	if (h < density_thresh) {
		return 0.0;
	}
	vec2 jitter = vec2(hash21(id + 17.3) - 0.5, hash21(id + 41.9) - 0.5) * 0.64;
	float d = length(f - jitter);
	float size = mix(0.025, 0.085, fract(h * 37.1));
	float core = smoothstep(size, 0.0, d);
	float twinkle = 0.62 + 0.38 * sin(TIME * (t_speed + fract(h * 19.7) * 2.4) + h * 62.83);
	return core * twinkle;
}

void fragment() {
	vec2 uv = UV;
	float h = 1.0 - uv.y; // 0 = bottom, 1 = top

	// 1. Nocturnal gradient: dark ocean blue & misty lavender horizon -> midnight violet -> deep night zenith
	vec3 sky = mix(horizon_color, ocean_sky_color, smoothstep(0.04, 0.42, h));
	sky = mix(sky, mid_sky_color, smoothstep(0.36, 0.72, h));
	sky = mix(sky, zenith_color, smoothstep(0.68, 0.98, h));

	// Subtle high-altitude celestial lavender-cyan veil
	float nebula_n = fbm_moon(vec2(uv.x * 3.4 + scroll_phase * 0.18, uv.y * 2.6 - 0.4));
	float nebula_band = smoothstep(0.35, 0.85, h) * smoothstep(0.42, 0.82, nebula_n);
	sky += mix(lavender_glow, cyan_glow, 0.35) * nebula_band * (0.085 + 0.05 * altitude_factor);

	// 2. Star-filled sky (2 crisp layers of twinkling silver, lavender & pale cyan stars)
	float star_mask = smoothstep(0.24, 0.66, h);
	vec2 star_uv = vec2(uv.x * 1.65 + scroll_phase * 0.03, uv.y);
	float s1 = star_layer(star_uv, 46.0, 0.84, 1.35);
	float s2 = star_layer(star_uv + vec2(3.7, 1.9), 92.0, 0.87, 2.15) * 0.68;
	vec3 star_tint = mix(moon_color, mix(lavender_glow, cyan_glow, 0.5), hash21(floor(star_uv * 46.0)));

	// 3. Enormous luminous moon (upper-right-center sky, slowly parallaxing)
	// Aspect ratio of SkyGradientQuad is 56 x 34 (~1.647)
	vec2 moon_center = vec2(0.64 - scroll_phase * 0.018, 0.27);
	vec2 moon_delta = (uv - moon_center) * vec2(1.647, 1.0);
	float moon_dist = length(moon_delta);
	float moon_radius = 0.155; // Enormous dreamlike moon

	// Soft multi-layered lunar corona & lavender atmospheric scattering (never blows out white)
	float inner_halo = exp(-moon_dist * 3.6) * 0.24;
	float outer_halo = exp(-moon_dist * 1.45) * 0.20;
	float wide_veil = exp(-moon_dist * 0.78) * 0.12;

	// Crisp luminous moon disc with soft limb glow and clearly visible lunar maria craters
	float disc_mask = smoothstep(moon_radius + 0.008, moon_radius - 0.004, moon_dist);
	float limb = smoothstep(moon_radius, moon_radius * 0.60, moon_dist);
	vec2 m_uv = moon_delta / max(moon_radius, 0.001);
	float maria = fbm_moon(m_uv * 2.6 + vec2(2.4, 1.3));
	float maria_shade = mix(0.76, 0.96, smoothstep(0.30, 0.74, maria));
	vec3 moon_surface = mix(lavender_glow * 0.72, moon_color * 0.94, maria_shade * (0.74 + 0.26 * limb));
	// Soft silver rim on moon disc
	moon_surface += moon_color * (1.0 - limb) * 0.10;

	// Suppress stars behind moon disc and very close corona
	float star_clear = 1.0 - smoothstep(moon_radius * 2.1, moon_radius * 0.9, moon_dist);
	sky += star_tint * (s1 + s2) * star_mask * star_clear * 0.95;

	// Soft diagonal moonbeams radiating through the distant night sky
	float beam_coord = (uv.x - moon_center.x) * 6.8 + (uv.y - moon_center.y) * 3.1;
	float moon_beams = (0.5 + 0.5 * sin(beam_coord + TIME * 0.03 + scroll_phase))
		* (0.5 + 0.5 * sin(beam_coord * 1.75 - TIME * 0.02 + 1.2));
	moon_beams *= exp(-moon_dist * 1.15) * smoothstep(0.06, 0.65, h);

	// 4. Moving valley mist along lower horizon
	float mist_wave = sin(uv.x * 5.2 + TIME * 0.06 + scroll_phase * 1.4) * 0.5 + 0.5;
	float horizon_mist = smoothstep(0.54, 0.0, h) * (0.18 + 0.07 * mist_wave);

	// Distant hazy nocturnal valley ridge silhouette
	float ridge_h = 0.22 + 0.055 * sin(uv.x * 10.5 + scroll_phase * 1.5)
		+ 0.028 * sin(uv.x * 22.0 - scroll_phase * 2.2 + 1.1)
		+ 0.015 * cos(uv.x * 39.0 + scroll_phase * 2.8);
	float far_ridge = smoothstep(ridge_h + 0.04, ridge_h - 0.03, h);
	vec3 far_ridge_col = mix(mid_sky_color, ocean_sky_color, 0.45) * 0.68;

	vec3 final_col = sky
		+ mix(lavender_glow, moon_color, 0.46) * (inner_halo + moon_beams * 0.13)
		+ mix(ocean_sky_color, lavender_glow, 0.66) * outer_halo
		+ mix(lavender_glow, cyan_glow, 0.34) * (wide_veil + horizon_mist * 0.38);

	final_col = mix(final_col, moon_surface, disc_mask);
	final_col = mix(final_col, mix(far_ridge_col, final_col, 0.55), far_ridge * 0.46);
	// Soft-rolloff keeps moon & sky smoothly below 0.94 (zero white clipping, zero unwanted bloom)
	final_col = final_col / (vec3(1.0) + max(final_col - vec3(0.68), vec3(0.0)) * 0.80);

	ALBEDO = min(final_col, vec3(0.94));
	ALPHA = 1.0;
}
