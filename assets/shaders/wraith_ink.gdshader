shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 core_color : source_color = vec3(0.035, 0.031, 0.071);      // Obsidian black #090812
uniform vec3 fold_color : source_color = vec3(0.063, 0.094, 0.169);      // Deep navy #10182B
uniform vec3 rim_color : source_color = vec3(0.188, 0.125, 0.267);       // Shadow violet #302044
uniform vec3 telegraph_color : source_color = vec3(0.471, 0.169, 0.271); // Muted crimson #782B45
uniform float flow_speed : hint_range(0.2, 6.0) = 2.1;
uniform float sway_amp : hint_range(0.0, 0.35) = 0.12;
uniform float drift_x : hint_range(-1.5, 1.5) = 0.0;
uniform float telegraph_amount : hint_range(0.0, 1.0) = 0.0;
uniform float recoil_amount : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;

void vertex() {
	// Underwater dark ink-ribbon motion increasing along the flowing fabric (UV.y -> 1.0)
	float tail = smoothstep(0.12, 1.0, UV.y);
	float t = TIME * flow_speed;
	float w1 = sin(t + VERTEX.y * 3.8 + VERTEX.x * 4.5);
	float w2 = cos(t * 1.37 - VERTEX.y * 4.2 + VERTEX.z * 5.0);
	float w3 = sin(t * 0.73 + VERTEX.y * 2.1);

	VERTEX.x += (w1 * sway_amp + w3 * sway_amp * 0.45 - drift_x * 0.28) * tail;
	VERTEX.z += (w2 * sway_amp * 0.85) * tail;
	VERTEX.y += sin(t * 1.15 + VERTEX.x * 3.0) * 0.045 * tail;
}

void fragment() {
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.1);

	// Flowing smoky wisp dissolution near the lower hem
	float wisp_a = sin(UV.x * 25.1327 + TIME * 1.9 + UV.y * 6.0) * 0.5 + 0.5;
	float wisp_b = cos(UV.x * 43.9822 - TIME * 2.5 + UV.y * 9.5) * 0.5 + 0.5;
	float smoke = mix(wisp_a, wisp_b, 0.5);

	float edge_fade = 1.0 - smoothstep(0.54 - smoke * 0.22, 0.98 - smoke * 0.08, UV.y);
	vec3 col = mix(core_color, fold_color, fresnel * 0.72 + smoke * 0.18);
	vec3 active_rim = mix(rim_color, telegraph_color, telegraph_amount);

	ALBEDO = col;
	ROUGHNESS = 0.58;
	METALLIC = 0.0;
	SPECULAR = 0.20;

	vec3 glow = active_rim * (fresnel * (0.95 + telegraph_amount * 1.9) + smoke * telegraph_amount * 0.55);
	glow += vec3(0.55, 0.88, 1.0) * (recoil_amount * (0.55 + fresnel * 1.2));
	EMISSION = glow;
	ALPHA = clamp(opacity * edge_fade * mix(0.76, 1.0, fresnel), 0.0, 0.96);
}
