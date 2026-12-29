shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec3 core_color : source_color = vec3(0.035, 0.031, 0.071);      // Obsidian black #090812
uniform vec3 mid_color : source_color = vec3(0.090, 0.075, 0.157);       // Midnight purple #171328
uniform vec3 rim_color : source_color = vec3(0.188, 0.125, 0.267);       // Shadow violet #302044
uniform vec3 accent_color : source_color = vec3(0.471, 0.169, 0.271);    // Muted crimson #782B45
uniform float rim_power : hint_range(1.0, 5.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 3.0) = 0.85;
uniform float breathe_amp : hint_range(0.0, 0.08) = 0.014;
uniform float breathe_speed : hint_range(0.0, 6.0) = 2.2;
uniform float telegraph_amount : hint_range(0.0, 1.0) = 0.0;
uniform float recoil_amount : hint_range(0.0, 1.0) = 0.0;
uniform float purify_amount : hint_range(0.0, 1.0) = 0.0;
uniform float fog_fade : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	// Subtle organic breathing and shadow ripple
	float pulse = sin(TIME * breathe_speed + VERTEX.y * 4.5 + VERTEX.x * 3.0);
	VERTEX += NORMAL * (pulse * breathe_amp * (1.0 + telegraph_amount * 1.4 + purify_amount * 1.8));
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);

	// Subtle organic ink veining across the dark carapace/hide
	float vein = sin(UV.x * 18.0 + TIME * 0.9) * cos(UV.y * 14.0 - TIME * 0.7);
	float vein_mask = smoothstep(0.35, 0.92, vein * 0.5 + 0.5);

	// Golden purification cracks radiating across the shadow body on defeat
	float crack_wave = abs(sin(UV.x * 26.0 + sin(UV.y * 11.0) * 1.8) * cos(UV.y * 22.0 - cos(UV.x * 9.0) * 1.5));
	float crack_mask = (1.0 - smoothstep(0.04, 0.24 + purify_amount * 0.42, crack_wave)) * smoothstep(0.05, 0.35, purify_amount);

	vec3 base = mix(core_color, mid_color, fresnel * 0.65 + vein_mask * 0.25);
	base = mix(base, vec3(1.0, 0.92, 0.64), purify_amount * 0.55);
	vec3 active_rim = mix(rim_color, accent_color, telegraph_amount);
	vec3 recoil_tint = vec3(0.55, 0.88, 1.0);
	vec3 gold_purify = vec3(1.0, 0.88, 0.48);

	ALBEDO = base;
	ROUGHNESS = mix(0.62, 0.34, fresnel);
	METALLIC = 0.05;
	SPECULAR = 0.28;

	vec3 glow = active_rim * fresnel * (rim_strength + telegraph_amount * 1.65);
	glow += accent_color * (vein_mask * telegraph_amount * 0.65);
	glow += recoil_tint * (recoil_amount * (0.45 + fresnel * 1.25));
	glow += gold_purify * (crack_mask * 2.8 + purify_amount * (0.65 + fresnel * 2.2));
	EMISSION = glow;
	ALPHA = fog_fade * (1.0 - smoothstep(0.62, 1.0, purify_amount));
}
