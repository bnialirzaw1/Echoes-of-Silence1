shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

// Ethereal Glass Wings — inspired by delicate transparent glass, moonlight, water, and spiritual energy.
uniform float unfold_amount : hint_range(0.0, 1.0) = 0.0;
uniform float shimmer_boost : hint_range(0.0, 3.0) = 1.0;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.24;
uniform float wing_dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve_progress : hint_range(0.0, 1.0) = 0.0;

// Dynamic air resistance & gentle membrane deformation parameters
uniform float air_drag : hint_range(-1.5, 1.5) = 0.0;
uniform float airflow_x : hint_range(-1.5, 1.5) = 0.0;
uniform float flutter_amp : hint_range(0.0, 0.25) = 0.03;
uniform float flutter_freq : hint_range(1.0, 20.0) = 6.5;

varying vec2 v_wing_uv;
varying float v_span;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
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
	v_wing_uv = UV;
	float span = clamp(UV.x / 0.96, 0.0, 1.0);
	float chord = UV.y - 0.57;
	v_span = span;

	float tip_weight = span * span;
	float unfurl_curl = (1.0 - unfold_amount) * tip_weight;

	// Gentle organic membrane ripple traveling from shoulder root to outer glass tip
	float wave = sin(TIME * flutter_freq - span * 5.2 + chord * 4.0) * flutter_amp * tip_weight;
	float micro_ripple = cos(TIME * (flutter_freq * 1.65) - span * 8.5 - chord * 6.0) * (flutter_amp * 0.28) * tip_weight;

	// Air resistance flex: falling/gliding air pressure lifts & trails outer membrane softly
	float bend_z = (-air_drag * 0.14 - abs(airflow_x) * 0.055 + wave + micro_ripple) * tip_weight;
	float bend_y = (air_drag * 0.11 + wing_dissolve * 0.07) * tip_weight;

	// Unfurling petal-like curve as the wings smoothly unfold
	bend_z -= unfurl_curl * 0.18;
	bend_y -= unfurl_curl * 0.06;

	VERTEX.z += bend_z;
	VERTEX.y += bend_y;
	VERTEX.x *= mix(0.32, 1.0, unfold_amount);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float total_dissolve = clamp(max(wing_dissolve, dissolve_progress), 0.0, 1.0);
	if (unfold_amount <= 0.005 || total_dissolve >= 0.995) {
		discard;
	}

	vec2 uv = v_wing_uv;
	float span = v_span;
	float chord = uv.y - 0.57;

	// Animated glass membrane surface normal perturbation from live flutter waves
	float wave_slope_x = cos(TIME * flutter_freq - span * 5.2 + chord * 4.0) * 0.18 * (0.3 + 0.7 * span);
	float wave_slope_y = sin(TIME * (flutter_freq * 1.35) - span * 7.2 - chord * 5.5) * 0.14 * (0.3 + 0.7 * span);
	vec3 anim_n = normalize(NORMAL + vec3(wave_slope_x, wave_slope_y, 0.0));
	vec3 v = normalize(VIEW);

	// Fresnel reflection for delicate glass & water sheen
	float ndotv = clamp(abs(dot(anim_n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.35);
	float sharp_spec = pow(1.0 - ndotv, 4.6);

	// View-dependent directional golden sunlight specular glint sweeping across the glass wings
	vec3 view_sun_dir = normalize((VIEW_MATRIX * vec4(normalize(vec3(-0.42, 0.82, 0.38)), 0.0)).xyz);
	vec3 half_sun = normalize(view_sun_dir + v);
	float ndoth = clamp(abs(dot(anim_n, half_sun)), 0.0, 1.0);
	float wing_gold_spec_soft = pow(ndoth, 8.0) * 0.42;
	float wing_gold_spec_crisp = pow(ndoth, 34.0) * 1.18;

	// Environmental golden halo reflection on nearby glass wings
	float h_rad = max(fw_gold_halo_pos.w, 4.5);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float h_att = exp(-dot(to_halo, to_halo) / (h_rad * h_rad * 0.55)) * clamp(fw_gold_halo_energy, 0.0, 1.5);

	// Fine glowing radial & branching glass veins from shoulder root
	vec2 root_vec = vec2(max(uv.x, 0.001), chord * 1.18);
	float rad = length(root_vec);
	float ang = atan(root_vec.y, root_vec.x);

	// Primary curving veins fanning into upper and lower lobes (tuned for crisp readability at gameplay distance)
	float curved_ang = ang + 0.28 * rad * rad * sign(chord + 0.001);
	float primary_wave = abs(sin(curved_ang * 6.5));
	float primary_vein = pow(1.0 - clamp(primary_wave, 0.0, 1.0), 8.5) * smoothstep(0.02, 0.12, rad) * (1.0 - 0.25 * span);

	// Delicate secondary cross-vein filaments near the outer membrane
	float cross_wave = abs(sin(rad * 18.0 + sin(curved_ang * 4.5) * 1.1));
	float cross_vein = pow(1.0 - clamp(cross_wave, 0.0, 1.0), 12.0) * smoothstep(0.22, 0.50, rad) * 0.62;

	// Outer crystalline edge rim mask (follows lobe contours)
	float lobe_edge = smoothstep(0.56, 0.95, span) + smoothstep(0.28, 0.43, abs(chord)) * 0.90;
	lobe_edge = clamp(lobe_edge, 0.0, 1.0);

	// Animated internal moonlight / water-caustic energy flowing root -> tip
	float flow_a = sin(rad * 11.5 - TIME * 3.6 + sin(curved_ang * 4.0 + TIME * 1.2) * 1.4) * 0.5 + 0.5;
	float flow_b = sin(uv.x * 9.0 + uv.y * 6.5 - TIME * 2.4) * 0.5 + 0.5;
	float internal_light = mix(flow_a, flow_b, 0.42);
	float vein_pulse = 0.72 + 0.52 * sin(rad * 10.0 - TIME * 4.6);
	float veins = clamp((primary_vein + cross_vein) * vein_pulse, 0.0, 1.0);

	// Subtle rainbow edge dispersion (thin-film spectral shift at grazing & outer edges)
	float disp_phase = fresnel * 4.8 + span * 2.8 + chord * 2.2 - TIME * 0.85;
	vec3 rainbow = 0.5 + 0.5 * cos(6.28318 * (disp_phase * 0.30 + vec3(0.00, 0.33, 0.67)));
	// Keep rainbow pastel and ethereal (blended toward pearl/cyan)
	rainbow = mix(vec3(0.74, 0.96, 1.0), rainbow, 0.70);

	// Base palette: pearl-white, champagne, warm golden highlights, and aquatic crystal iridescence
	vec3 col_pearl = vec3(0.99, 0.985, 0.955);
	vec3 col_champagne = vec3(1.00, 0.945, 0.755);
	vec3 col_warm_gold = vec3(1.00, 0.835, 0.440);
	vec3 col_cyan = vec3(0.48, 0.94, 1.00);
	vec3 col_moon = vec3(0.82, 0.93, 0.98);

	vec3 glass_col = mix(col_cyan, col_pearl, 0.42 + 0.36 * internal_light);
	glass_col = mix(glass_col, col_moon, 0.18 * (1.0 - span));
	// Warm champagne-gold internal reflection sweeping gently across the glass membrane
	float gold_sheen_wave = sin(rad * 7.5 - TIME * 2.2 + chord * 3.0) * 0.5 + 0.5;
	glass_col = mix(glass_col, col_champagne, (0.26 + 0.32 * fresnel + h_att * 0.18) * (0.55 + 0.45 * gold_sheen_wave));

	// Iridescent dispersion concentrated along Fresnel edges and crystalline rim, kissed with champagne-gold
	float irid_mask = clamp(fresnel * 0.82 + lobe_edge * 0.52, 0.0, 1.0);
	vec3 irid_gold = mix(rainbow, mix(col_champagne, col_warm_gold, 0.45), 0.42);
	glass_col = mix(glass_col, irid_gold, irid_mask * 0.68);

	// Add luminous glowing veins (pearl-white -> champagne -> warm gold) and crisp glass Fresnel & sun specular highlights
	vec3 vein_col = mix(col_champagne, col_pearl, 0.52) * (1.26 + 0.44 * shimmer_boost);
	vec3 final_col = glass_col * (0.78 + 0.36 * internal_light + 0.28 * shimmer_boost);
	final_col += vein_col * veins * 1.08;
	final_col += mix(col_pearl, col_champagne, 0.48) * sharp_spec * (1.05 + 0.42 * shimmer_boost);
	final_col += mix(col_champagne, col_warm_gold, 0.45) * (wing_gold_spec_soft + wing_gold_spec_crisp * (0.85 + 0.35 * shimmer_boost) + h_att * (0.26 + 0.42 * fresnel));
	final_col += mix(rainbow, col_warm_gold, 0.54) * lobe_edge * (0.38 + fresnel * 0.74);

	// Gradual luminous-dust dissolve (sweeps organically from outer tips inward into sparkling motes)
	float n1 = value_noise(uv * 15.0 + vec2(0.0, -TIME * 0.45));
	float n2 = value_noise(uv * 32.0 + vec2(TIME * 0.35, -TIME * 0.8));
	float dust_field = (1.0 - span) * 0.52 + n1 * 0.34 + n2 * 0.24;
	float thresh = total_dissolve * 1.16 - 0.06;
	float dissolve_mask = smoothstep(thresh - 0.09, thresh + 0.07, dust_field);

	// Sparkling pearl-champagne-gold ember frontier where the glass turns to luminous dust
	float dust_frontier = smoothstep(thresh - 0.16, thresh + 0.02, dust_field) * (1.0 - smoothstep(thresh + 0.02, thresh + 0.18, dust_field));
	float sparkle = pow(n2, 2.6) * 2.2;
	final_col += mix(col_warm_gold, col_pearl, 0.56) * dust_frontier * (1.9 + sparkle) * step(0.01, total_dissolve);

	// Thin translucent glass alpha: gossamer center, luminous rims, veins & golden specular glints
	float membrane_alpha = base_alpha * (0.72 + 0.32 * internal_light) + fresnel * 0.48 + veins * 0.44 + lobe_edge * 0.24 + wing_gold_spec_crisp * 0.18;
	float unfold_fade = smoothstep(0.0, 0.20, unfold_amount);
	float alpha = clamp(membrane_alpha * unfold_fade * dissolve_mask, 0.0, 0.92);
	if (alpha <= 0.008) {
		discard;
	}

	ALBEDO = final_col;
	ALPHA = alpha;
}
