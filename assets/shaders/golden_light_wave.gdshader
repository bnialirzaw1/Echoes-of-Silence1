shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Section 09: Expanding Translucent Golden Light Wave for Lumi's Spiritual Power (Light Burst).
// Renders a gossamer translucent golden sphere/wave with a bright champagne-gold Fresnel crest,
// delicate harmonic ripples, and soft pearl-gold falloff.

uniform float wave_alpha : hint_range(0.0, 1.5) = 0.0;
uniform float wave_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 core_color : source_color = vec3(1.000, 0.976, 0.880);
uniform vec3 mid_color : source_color = vec3(1.000, 0.895, 0.580);
uniform vec3 edge_color : source_color = vec3(1.000, 0.765, 0.340);

void fragment() {
	if (wave_alpha <= 0.005) {
		discard;
	}
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 1.75);
	float rim_crest = pow(1.0 - ndotv, 3.6);

	// Delicate expanding harmonic ripple bands across the translucent shell
	float ripple = sin(UV.y * 28.0 - wave_progress * 18.0 + TIME * 6.0) * 0.5 + 0.5;
	float ripple_fine = cos(UV.x * 24.0 + UV.y * 16.0 - TIME * 4.5) * 0.5 + 0.5;
	float caustic = mix(ripple, ripple_fine, 0.42);

	vec3 col = mix(edge_color, mid_color, clamp(fresnel * 0.75 + caustic * 0.35, 0.0, 1.0));
	col = mix(col, core_color, clamp(rim_crest * 0.85, 0.0, 1.0));

	float shell_alpha = (0.06 + fresnel * 0.62 + rim_crest * 0.55 + caustic * fresnel * 0.24) * wave_alpha;
	ALBEDO = col * (0.95 + rim_crest * 0.45);
	ALPHA = clamp(shell_alpha, 0.0, 0.88);
}
