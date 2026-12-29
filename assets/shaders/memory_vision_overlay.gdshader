shader_type canvas_item;
render_mode unshaded;

// Section 10: Memory Vision full-screen spiritual transition shader.
// Smooth desaturation, golden edge illumination, soft glass distortion,
// and an expanding golden-silver spherical wave transition from Lumi's screen position.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float vision_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wave_radius : hint_range(0.0, 2.5) = 0.0;
uniform float wave_width : hint_range(0.02, 0.35) = 0.14;
uniform vec2 wave_center = vec2(0.5, 0.5);
uniform float distortion_scale : hint_range(0.0, 1.0) = 1.0;
uniform float flash_scale : hint_range(0.0, 1.0) = 1.0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	if (vision_amount <= 0.002 && wave_radius <= 0.002) {
		discard;
	}

	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	float aspect = px.y / max(px.x, 0.00001);

	vec2 centered = (uv - wave_center) * vec2(aspect, 1.0);
	float dist = length(centered);

	// Expanding spherical wave mask so the world smoothly transforms outward from Lumi
	float inside_wave = 1.0 - smoothstep(wave_radius - wave_width * 0.65, wave_radius + wave_width * 0.35, dist);
	float local_vision = clamp(vision_amount * mix(0.25, 1.0, inside_wave), 0.0, 1.0);

	// Bright golden-silver leading edge of the expanding spherical wave
	float wave_band = exp(-pow((dist - wave_radius) / max(wave_width * 0.45, 0.01), 2.0));
	float wave_fade = smoothstep(2.2, 0.35, wave_radius) * step(0.005, wave_radius);
	float wave_ring = wave_band * wave_fade * flash_scale;

	// Soft glass refraction distortion (gentle organic glass ripples)
	float t = TIME;
	float rip_x = sin(uv.y * 22.0 + t * 1.45) * cos(uv.x * 16.0 - t * 1.1);
	float rip_y = cos(uv.x * 20.0 + t * 1.25) * sin(uv.y * 14.0 + t * 0.95);
	float edge_dist = length(uv - vec2(0.5));
	float glass_amp = (0.0024 * local_vision + 0.0045 * wave_ring) * distortion_scale * (0.45 + edge_dist * 1.1);
	vec2 glass_uv = clamp(uv + vec2(rip_x, rip_y) * glass_amp, vec2(0.001), vec2(0.999));

	// Subtle glass chromatic prism whisper
	vec2 chrom_off = (uv - vec2(0.5)) * (0.0028 * local_vision + 0.004 * wave_ring) * distortion_scale;
	float cr = texture(screen_tex, clamp(glass_uv + chrom_off, vec2(0.001), vec2(0.999))).r;
	float cg = texture(screen_tex, glass_uv).g;
	float cb = texture(screen_tex, clamp(glass_uv - chrom_off, vec2(0.001), vec2(0.999))).b;
	vec3 base_col = vec3(cr, cg, cb);

	// Smooth desaturation into a translucent spiritual silver-blue-pearl palette
	float lum = luma(base_col);
	vec3 spiritual_tint = mix(vec3(0.68, 0.78, 0.94), vec3(0.96, 0.93, 0.84), smoothstep(0.18, 0.82, lum));
	vec3 desat = vec3(lum) * spiritual_tint;
	// Preserve slight translucent luminous lift
	vec3 spirit_col = mix(base_col, desat * 1.06 + vec3(0.025, 0.035, 0.065), local_vision * 0.78);

	// Golden edge illumination (4-tap luminance gradient for fast WebGL2 performance)
	vec2 step_uv = px * 1.85;
	float l_l = luma(texture(screen_tex, clamp(glass_uv - vec2(step_uv.x, 0.0), vec2(0.001), vec2(0.999))).rgb);
	float l_r = luma(texture(screen_tex, clamp(glass_uv + vec2(step_uv.x, 0.0), vec2(0.001), vec2(0.999))).rgb);
	float l_u = luma(texture(screen_tex, clamp(glass_uv - vec2(0.0, step_uv.y), vec2(0.001), vec2(0.999))).rgb);
	float l_d = luma(texture(screen_tex, clamp(glass_uv + vec2(0.0, step_uv.y), vec2(0.001), vec2(0.999))).rgb);
	float edge = clamp(length(vec2(l_r - l_l, l_d - l_u)) * 3.8, 0.0, 1.0);
	float edge_shimmer = 0.82 + 0.18 * sin(t * 2.4 + uv.x * 10.0 + uv.y * 8.0);
	vec3 gold_edge_col = mix(vec3(0.84, 0.90, 1.0), vec3(1.0, 0.88, 0.54), 0.68) * edge_shimmer;
	spirit_col += gold_edge_col * edge * local_vision * 0.62 * flash_scale;

	// Golden-silver spherical wave rim glow
	vec3 wave_col = mix(vec3(0.84, 0.92, 1.0), vec3(1.0, 0.90, 0.56), 0.55);
	spirit_col += wave_col * wave_ring * 0.52;

	// Soft pearl-gold spiritual vignette around screen borders
	float vig = smoothstep(0.36, 0.88, edge_dist);
	spirit_col = mix(spirit_col, spirit_col * vec3(0.76, 0.84, 0.98) + vec3(0.06, 0.055, 0.03), vig * local_vision * 0.38);

	float out_alpha = clamp(max(local_vision, wave_ring * 0.9), 0.0, 1.0);
	COLOR = vec4(spirit_col, out_alpha);
}
