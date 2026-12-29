shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec3 zenith_color : source_color = vec3(0.015, 0.075, 0.115);
uniform vec3 mid_sky_color : source_color = vec3(0.055, 0.25, 0.30);
uniform vec3 horizon_color : source_color = vec3(0.18, 0.58, 0.56);
uniform vec3 sun_glow_color : source_color = vec3(1.000, 0.820, 0.400); // #FFD166 Rich sunlight gold
uniform float altitude_factor : hint_range(0.0, 1.0) = 0.0;
uniform float scroll_phase = 0.0;

void fragment() {
	vec2 uv = UV;
	float h = 1.0 - uv.y;

	// Smooth 3-stop emerald-turquoise luminous atmospheric sky gradient
	vec3 sky = mix(horizon_color, mid_sky_color, smoothstep(0.06, 0.54, h));
	sky = mix(sky, zenith_color, smoothstep(0.50, 0.96, h));

	// Warm golden-hour canopy lift as Lumi ascends toward the upper forest
	vec3 canopy_lift = vec3(0.13, 0.11, 0.045) * altitude_factor * smoothstep(0.15, 0.85, h);
	sky += canopy_lift;

	// Diffused warm champagne-gold sunlight pouring softly through the emerald-turquoise canopy
	vec2 sun_center = vec2(0.40 - scroll_phase * 0.05, 0.28);
	float sun_dist = length((uv - sun_center) * vec2(1.25, 1.0));
	float sun_core = exp(-sun_dist * 3.5) * (0.24 + 0.10 * altitude_factor);
	float sun_halo = exp(-sun_dist * 1.42) * (0.26 + 0.10 * altitude_factor);

	// Softly diffused diagonal sunbeams in the extreme background sky
	float beam_coord = (uv.x - sun_center.x) * 6.5 - (uv.y - sun_center.y) * 3.2;
	float far_beams = (0.5 + 0.5 * sin(beam_coord + TIME * 0.04 + scroll_phase * 1.2))
		* (0.5 + 0.5 * sin(beam_coord * 1.85 - TIME * 0.025 + 1.4));
	far_beams *= exp(-sun_dist * 1.20) * smoothstep(0.04, 0.62, h);

	float veil = sin(uv.x * 4.5 + TIME * 0.07 + scroll_phase) * 0.5 + 0.5;
	float horizon_haze = smoothstep(0.62, 0.0, h) * (0.13 + 0.06 * veil);

	// Ultra-distant hazy tree-line silhouette undulation along the far lower horizon
	float ridge_h = 0.24 + 0.055 * sin(uv.x * 11.0 + scroll_phase * 1.6)
		+ 0.030 * sin(uv.x * 23.0 - scroll_phase * 2.4 + 1.2)
		+ 0.016 * cos(uv.x * 41.0 + scroll_phase * 3.1);
	float far_treeline = smoothstep(ridge_h + 0.045, ridge_h - 0.035, h);
	vec3 far_sil_col = mix(mid_sky_color, horizon_color, 0.42) * 0.72;

	vec3 honey_gold = vec3(0.96, 0.76, 0.38);       // Soft honey-gold diffusion
	vec3 champagne = vec3(0.98, 0.91, 0.72);        // Warm champagne-gold core (never pure white)
	vec3 final_col = sky
		+ mix(honey_gold, sun_glow_color, 0.52) * (sun_halo + horizon_haze * 0.46 + far_beams * 0.16)
		+ champagne * sun_core * 0.48;

	// Blend ultra-soft distant tree silhouette softly into the luminous golden-turquoise haze
	final_col = mix(final_col, mix(far_sil_col, final_col, 0.62), far_treeline * 0.42);
	// Soft-rolloff keeps sky strictly below 0.92 (well under 1.25 bloom threshold, zero white clipping)
	final_col = final_col / (vec3(1.0) + max(final_col - vec3(0.68), vec3(0.0)) * 0.85);

	ALBEDO = min(final_col, vec3(0.92));
	ALPHA = 1.0;
}
