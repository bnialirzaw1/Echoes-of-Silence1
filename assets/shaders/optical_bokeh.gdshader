shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Visual Update 08/10: Optimized Precomputed Optical Bokeh Shader.
// Samples a precomputed soft feathered circular bokeh sprite (bokeh_disc_soft.png)
// for ultra-smooth, zero-hard-edge optical highlights at full rendering resolution & 60 FPS:
// - Large soft golden circles, champagne highlights, pale turquoise illumination & subtle silver reflections
// - Smooth feathered boundaries with controlled transparency (no screen-space DoF pass needed)
// - Gentle breathing shimmer & subtle parallax sparkle without visual clutter

uniform sampler2D bokeh_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float global_intensity : hint_range(0.0, 3.0) = 1.12;
uniform float pulse_speed : hint_range(0.1, 3.0) = 0.62;
uniform float camera_shimmer : hint_range(0.0, 0.5) = 0.0;
uniform float iridescence_strength : hint_range(0.0, 0.8) = 0.16;
uniform float canopy_dapple_strength : hint_range(0.0, 0.8) = 0.14;
uniform float overlap_softness : hint_range(0.0, 1.0) = 0.52;
uniform float nocturnal_mode : hint_range(0.0, 1.0) = 0.0;
uniform float particle_mode : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_custom;
varying vec4 v_color;

void vertex() {
	// INSTANCE_CUSTOM: r = softness, g = phase, b = ring_bias, a = brightness
	v_custom = INSTANCE_CUSTOM;
	v_color = COLOR;
}

void fragment() {
	// Fast radial cull outside circle to avoid wasting fillrate on corners
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 >= 0.98) {
		discard;
	}

	float softness = clamp(v_custom.r, 0.18, 0.96);
	float phase = v_custom.g;
	float ring_bias = clamp(v_custom.b, 0.0, 0.50);
	float brightness = clamp(v_custom.a, 0.20, 1.65);

	// Precomputed soft circular bokeh sprite sampled with softness-driven mip bias
	float lod_bias = softness * 1.65;
	vec4 tex = textureLod(bokeh_texture, UV, lod_bias);
	if (tex.a <= 0.004) {
		discard;
	}

	float r = sqrt(r2);

	// Extra smooth outer feathering so boundaries dissolve imperceptibly into atmosphere
	float outer_feather = smoothstep(0.98, mix(0.62, 0.34, softness), r);
	// Subtle optical aperture rim accent controlled by ring_bias
	float rim_accent = 1.0 + ring_bias * smoothstep(0.32, 0.66, r) * smoothstep(0.92, 0.68, r) * 0.42;
	float shape = tex.a * outer_feather * rim_accent;

	// Subtle canopy dapple modulation for background sun-filtered discs
	if (canopy_dapple_strength > 0.02) {
		float dapple = 0.84 + 0.16 * sin(p.x * 2.6 + p.y * 1.9 + phase + TIME * 0.32);
		shape *= mix(1.0, dapple, canopy_dapple_strength);
	}

	// Preserve pure, delicate optical tint from instance color with a soft luminous core
	vec3 core_tint = mix(vec3(1.0, 0.985, 0.935), vec3(0.94, 0.97, 1.0), nocturnal_mode);
	vec3 col = mix(v_color.rgb, core_tint, smoothstep(0.55, 0.0, r) * 0.26);

	// Subtle silver-opal / pale-turquoise optical edge reflection along outer feather
	if (iridescence_strength > 0.01) {
		float rim_band = smoothstep(0.46, 0.78, r) * smoothstep(0.98, 0.76, r);
		vec3 edge_tint = mix(vec3(0.76, 0.96, 0.95), vec3(0.84, 0.88, 0.98), nocturnal_mode);
		col = mix(col, edge_tint, rim_band * iridescence_strength * 0.42);
	}

	// Gentle peaceful breathing & subtle parallax sparkle
	float breath = 0.88 + 0.12 * sin(TIME * pulse_speed + phase);
	float motion_sparkle = camera_shimmer * 0.10 * (0.5 + 0.5 * cos(phase * 2.1 + TIME * 1.8));
	float shimmer = breath + motion_sparkle;

	// Controlled transparency with soft screen-like shoulder so overlapping bokeh never clips white
	float raw_alpha = shape * v_color.a * shimmer;
	float soft_alpha = raw_alpha / (1.0 + raw_alpha * (0.65 + overlap_softness));
	float alpha = clamp(soft_alpha, 0.0, 0.62);

	float energy = mix(0.78, 1.16, clamp(brightness * 0.62, 0.0, 1.0)) * global_intensity * shimmer;
	ALBEDO = col * energy;
	ALPHA = alpha;
}
