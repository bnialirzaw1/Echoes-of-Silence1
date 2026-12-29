shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Ability Three — Divine Shield enchanted glass bubble shader.
// Pale turquoise, pearl white, soft cyan, champagne gold with Fresnel reflections,
// gentle rainbow dispersion, liquid highlights, and interactive impact ripple deformation.

uniform float shield_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float parry_glow : hint_range(0.0, 1.0) = 0.0;
uniform float ripple_strength : hint_range(0.0, 1.5) = 0.0;
uniform float ripple_time : hint_range(0.0, 5.0) = 0.0;
uniform vec3 impact_dir = vec3(1.0, 0.0, 0.0);

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = normalize(VERTEX);
	// Slight liquid deformation & expanding water ripple from impact point
	float d = acos(clamp(dot(v_local_pos, normalize(impact_dir)), -1.0, 1.0));
	float wave = sin(d * 14.0 - ripple_time * 18.0) * exp(-d * 1.8) * ripple_strength;
	float indent = -exp(-d * 4.0) * ripple_strength * 0.14 * exp(-ripple_time * 3.5);
	float breath = sin(TIME * 2.6 + VERTEX.y * 3.2) * 0.015;
	VERTEX += NORMAL * (wave * 0.065 + indent + breath);
}

void fragment() {
	if (shield_alpha <= 0.005) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.1);
	float rim = pow(1.0 - ndotv, 4.2);

	// Liquid caustics & gentle rainbow glass dispersion
	float caustic = sin(v_local_pos.x * 11.0 + TIME * 2.2) * cos(v_local_pos.y * 13.0 - TIME * 1.8) * 0.5 + 0.5;
	float disp_phase = fresnel * 3.8 + v_local_pos.y * 2.2 + TIME * 0.8;
	vec3 turquoise = vec3(0.56, 0.94, 0.96);
	vec3 pearl = vec3(0.98, 0.99, 1.0);
	vec3 gold = vec3(1.0, 0.90, 0.62);
	vec3 rainbow = vec3(
		0.72 + 0.28 * sin(disp_phase),
		0.86 + 0.14 * sin(disp_phase + 2.09),
		0.92 + 0.08 * sin(disp_phase + 4.18)
	);

	// Water-like impact ripple ring across bubble surface
	float d = acos(clamp(dot(normalize(v_local_pos), normalize(impact_dir)), -1.0, 1.0));
	float ripple_ring = pow(sin(d * 14.0 - ripple_time * 18.0) * 0.5 + 0.5, 3.0) * exp(-d * 1.4) * ripple_strength;

	vec3 col = mix(turquoise, rainbow, fresnel * 0.58 + caustic * 0.22);
	col = mix(col, pearl, rim * 0.72 + caustic * 0.18);
	col = mix(col, gold, clamp(parry_glow * 0.85 + rim * 0.35 + ripple_ring * 0.55, 0.0, 1.0));

	float a = (0.10 + fresnel * 0.52 + rim * 0.42 + caustic * 0.08 + ripple_ring * 0.38) * shield_alpha;
	ALBEDO = col * (1.15 + parry_glow * 0.65 + ripple_ring * 0.4);
	ALPHA = clamp(a, 0.0, 0.88);
}
