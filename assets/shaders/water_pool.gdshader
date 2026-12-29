shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

// Shallow Reflective Forest Water Pool Shader (Section 11).
// Features:
// - Screen-space reflections of surrounding vegetation, waterfalls, particles, and Lumi
// - Direct soft luminous reflection of Lumi's spirit aura on the water surface
// - Dual-layer animated water caustics
// - Up to 4 simultaneous interactive expanding circular ripples (when Lumi lands/steps near water)
// - Soft Fresnel reflections & delicate thin-film iridescence on ripple crests

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform vec3 deep_color : source_color = vec3(0.02, 0.17, 0.22);
uniform vec3 reflect_color : source_color = vec3(0.28, 0.84, 0.90);
uniform vec3 caustic_color : source_color = vec3(0.68, 0.98, 1.0);
uniform vec3 gold_sun_color : source_color = vec3(1.0, 0.86, 0.46);
uniform vec3 gold_caustic_color : source_color = vec3(1.0, 0.84, 0.38);
uniform float flow_speed : hint_range(0.0, 3.0) = 0.68;
uniform float ripple_scale : hint_range(1.0, 20.0) = 7.5;
uniform float alpha_strength : hint_range(0.2, 1.0) = 0.88;
uniform float enable_ssr : hint_range(0.0, 1.0) = 1.0;
uniform float refraction_strength : hint_range(0.0, 0.06) = 0.022;
uniform float gold_reflect_strength : hint_range(0.0, 2.0) = 1.05;
uniform float gold_caustic_strength : hint_range(0.0, 2.0) = 0.85;

// Lumi world position & glow for direct water reflection
uniform vec3 lumi_world_pos = vec3(-999.0, 0.0, 0.0);
uniform float lumi_glow_strength : hint_range(0.0, 2.0) = 1.0;

// 4 interactive ripple slots: (world_x, world_z, age_seconds, strength)
uniform vec4 ripple_0 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_1 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_2 = vec4(0.0, 0.0, 99.0, 0.0);
uniform vec4 ripple_3 = vec4(0.0, 0.0, 99.0, 0.0);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float eval_ripple(vec4 rip, vec2 wp_xz, out vec2 grad) {
	grad = vec2(0.0);
	float age = rip.z;
	float strength = rip.w;
	if (strength <= 0.001 || age > 3.2 || age < 0.0) {
		return 0.0;
	}
	vec2 dvec = wp_xz - rip.xy;
	float dist = length(dvec);
	float radius = age * 2.85;
	float band = abs(dist - radius);
	float env = exp(-band * 2.6) * exp(-age * 1.15) * strength;
	float wave = sin((dist - radius) * 14.0);
	if (dist > 0.001) {
		grad = (dvec / dist) * wave * env;
	}
	return (wave * 0.5 + 0.5) * env;
}

float caustics_layer(vec2 p, float t) {
	float w1 = sin(p.x * 2.2 - t * 2.1 + sin(p.y * 1.5 + t * 0.9) * 1.35);
	float w2 = cos(p.y * 2.7 + t * 1.7 + sin(p.x * 1.8 - t * 1.1) * 1.15);
	float w3 = sin((p.x + p.y) * 1.9 - t * 1.4);
	float c = (w1 * 0.42 + w2 * 0.42 + w3 * 0.16) * 0.5 + 0.5;
	return pow(clamp(c, 0.0, 1.0), 4.0);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * flow_speed;

	// Multi-octave animated water surface waves & analytic normal gradients
	float px1 = uv.x * ripple_scale * 2.2 - t * 2.2 + sin(uv.y * ripple_scale * 1.4 + t * 0.6) * 1.25;
	float py1 = uv.y * ripple_scale * 2.8 + t * 1.8 + sin(uv.x * ripple_scale * 1.7 - t * 0.9) * 1.10;
	float w1 = sin(px1);
	float w2 = cos(py1);
	float w3 = sin((uv.x * 1.4 - uv.y * 1.2) * ripple_scale * 3.1 + t * 2.6);
	float ambient_wave = (w1 * 0.42 + w2 * 0.42 + w3 * 0.16) * 0.5 + 0.5;

	// Analytic animated water normal slopes (world XZ)
	vec2 wave_grad = vec2(
		cos(px1) * 0.12 + cos((uv.x * 1.4 - uv.y * 1.2) * ripple_scale * 3.1 + t * 2.6) * 0.06,
		-sin(py1) * 0.12 - cos((uv.x * 1.4 - uv.y * 1.2) * ripple_scale * 3.1 + t * 2.6) * 0.05
	);

	// Interactive expanding concentric ripples from Lumi landing or stepping near water
	vec2 g0, g1, g2, g3;
	float r0 = eval_ripple(ripple_0, v_world_pos.xz, g0);
	float r1 = eval_ripple(ripple_1, v_world_pos.xz, g1);
	float r2 = eval_ripple(ripple_2, v_world_pos.xz, g2);
	float r3 = eval_ripple(ripple_3, v_world_pos.xz, g3);
	float interactive_ring = clamp(r0 + r1 + r2 + r3, 0.0, 1.4);
	vec2 ripple_grad = g0 + g1 + g2 + g3;

	// Perturbed animated world normal transformed cleanly into view space
	vec3 anim_world_n = normalize(vec3(
		-(wave_grad.x + ripple_grad.x * 0.28),
		1.0,
		-(wave_grad.y + ripple_grad.y * 0.28)
	));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(anim_world_n, 0.0)).xyz);
	NORMAL = view_n;
	vec3 v = normalize(VIEW);

	// View-dependent Fresnel reflection for glassy forest pool sheen
	float ndotv = clamp(dot(view_n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.35);
	float crisp_fresnel = pow(1.0 - ndotv, 4.2);

	// View-dependent parallax offset for submerged caustics beneath the water surface
	vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(v, 0.0)).xyz);
	vec2 bed_parallax = -world_view.xz * 0.055 + (wave_grad + ripple_grad * 0.22) * 0.16;

	// Dual-layer animated turquoise water caustics
	float c1 = caustics_layer((uv + bed_parallax * 0.4) * ripple_scale * 0.95, t);
	float c2 = caustics_layer((uv - bed_parallax * 0.3) * ripple_scale * 1.35 + vec2(1.7, -0.9), -t * 0.8);
	float caustic = clamp(c1 * 0.62 + c2 * 0.54 + interactive_ring * 0.42, 0.0, 1.25);

	// Moving golden caustics dancing beneath the water surface (refracted sunlight network)
	vec2 gold_uv = (uv + bed_parallax) * ripple_scale * 1.15;
	float gc1 = caustics_layer(gold_uv + vec2(0.45, -0.32), t * 1.12 + 1.3);
	float gc2 = caustics_layer(gold_uv * 1.42 + vec2(-1.1, 2.2), -t * 0.92 + 0.7);
	float sun_dapple = 0.58 + 0.42 * sin(v_world_pos.x * 0.45 + v_world_pos.z * 0.35 - t * 0.45);
	float gold_caustic = clamp((gc1 * 0.65 + gc2 * 0.55) * (0.72 + 0.42 * sun_dapple) + interactive_ring * 0.35, 0.0, 1.35);

	// Soft oval edge feathering so pools blend organically into mossy surfaces
	vec2 centered = (uv - vec2(0.5)) * 2.0;
	float edge = 1.0 - smoothstep(0.60, 1.0, length(centered));

	// Subtle underwater refraction + Screen-space reflection of surrounding forest & Lumi
	vec3 refracted_bed = deep_color;
	vec3 env_reflect = reflect_color * 0.45;
	if (enable_ssr > 0.5) {
		// Subtle refraction of submerged riverbed pixels beneath the water surface
		vec2 refract_off = (wave_grad * 0.65 + ripple_grad * 0.45) * refraction_strength;
		vec2 refract_uv = clamp(SCREEN_UV + refract_off, vec2(0.005), vec2(0.995));
		vec3 bed_sample = textureLod(screen_texture, refract_uv, 0.55).rgb;
		refracted_bed = mix(deep_color, bed_sample * vec3(0.54, 0.78, 0.74), 0.46);

		// Mirror vertically above the water surface in screen space with animated normal distortion
		vec2 distort = vec2(wave_grad.x * 0.065 + ripple_grad.x * 0.020, wave_grad.y * 0.045 + ripple_grad.y * 0.015);
		float mirror_y = clamp(SCREEN_UV.y - 0.04 - (1.0 - uv.y) * 0.16, 0.02, 0.96);
		vec2 ssr_uv = clamp(vec2(SCREEN_UV.x + distort.x, mirror_y + distort.y), vec2(0.005), vec2(0.995));
		vec3 ssr_sample = textureLod(screen_texture, ssr_uv, 1.25).rgb;
		// Blend with emerald-teal & warm golden canopy reflection
		env_reflect = mix(reflect_color * 0.36, ssr_sample * vec3(0.84, 0.96, 1.00), 0.74);
	}

	// View-dependent golden sunlight specular highlights dancing on animated wave normals
	vec3 view_sun_dir = normalize((VIEW_MATRIX * vec4(normalize(vec3(-0.42, 0.82, 0.38)), 0.0)).xyz);
	vec3 half_sun = normalize(view_sun_dir + v);
	float ndoth = clamp(dot(view_n, half_sun), 0.0, 1.0);
	float soft_gold_spec = pow(ndoth, 9.0) * 0.34 * gold_reflect_strength;
	float crisp_gold_spec = pow(ndoth, 28.0) * 0.92 * gold_reflect_strength * (0.65 + 0.55 * ambient_wave);

	// Golden-cyan Fresnel blend (warms toward golden sunlight at grazing camera angles)
	vec3 fresnel_tint = mix(reflect_color, gold_sun_color, clamp(0.32 + crisp_fresnel * 0.48 + soft_gold_spec * 0.35, 0.0, 0.78));
	env_reflect = mix(env_reflect, fresnel_tint, fresnel * 0.38);

	// Direct shimmering reflection of Lumi's luminous spirit silhouette on the water
	float dx = v_world_pos.x - lumi_world_pos.x;
	float dy = lumi_world_pos.y - v_world_pos.y;
	float lumi_refl = 0.0;
	if (dy > -0.6 && dy < 7.5 && abs(dx) < 3.6) {
		float shimmer_x = dx + sin(v_world_pos.z * 7.0 + TIME * 4.2 + dy * 1.4) * 0.14;
		float horiz = exp(-(shimmer_x * shimmer_x) / 0.55);
		float vert = clamp(1.0 - abs(dy - 1.2) / 6.2, 0.0, 1.0);
		lumi_refl = horiz * vert * lumi_glow_strength * (0.72 + 0.28 * ambient_wave);
	}

	// Subtle thin-film iridescence on interactive ripple crests
	float irid_phase = interactive_ring * 3.5 + fresnel * 2.5 - TIME * 0.7;
	vec3 irid = 0.5 + 0.5 * cos(6.28318 * (irid_phase * 0.3 + vec3(0.0, 0.33, 0.67)));
	irid = mix(gold_sun_color, irid, 0.48);

	// Section 06 Layer 5: Soft golden halo reflection shimmering on nearby water
	float g_rad = max(fw_gold_halo_pos.w, 4.0);
	vec2 g_diff = v_world_pos.xz - fw_gold_halo_pos.xz;
	float g_dy = abs(fw_gold_halo_pos.y - v_world_pos.y);
	float g_att = exp(-dot(g_diff, g_diff) / (g_rad * g_rad * 0.58)) * exp(-g_dy * 0.16) * clamp(fw_gold_halo_energy, 0.0, 1.5);
	float g_shimmer = 0.65 + 0.35 * ambient_wave + gold_caustic * 0.38;
	vec3 gold_water_refl = vec3(1.000, 0.840, 0.440) * g_att * g_shimmer * (0.45 + fresnel * 0.55);

	// Compose glassy forest water color: refracted underwater bed + golden & cyan caustics + Fresnel reflections + golden specular
	vec3 under_water = refracted_bed
		+ caustic_color * caustic * 0.28
		+ gold_caustic_color * gold_caustic * 0.42 * gold_caustic_strength * (1.0 - fresnel * 0.45);
	vec3 base_water = mix(under_water, env_reflect, clamp(0.28 + fresnel * 0.62 + ambient_wave * 0.10, 0.0, 0.93));
	base_water += gold_sun_color * (soft_gold_spec * 0.48 + crisp_gold_spec * 0.65 + pow(ambient_wave, 5.0) * 0.16);
	base_water += vec3(1.00, 0.94, 0.74) * lumi_refl * 0.68;
	base_water += irid * interactive_ring * 0.48;
	base_water += gold_water_refl * 0.58;

	ALBEDO = base_water;
	ROUGHNESS = 0.05;
	METALLIC = 0.16;
	SPECULAR = 0.88;
	EMISSION = (
		env_reflect * (0.16 + fresnel * 0.28)
		+ caustic_color * caustic * 0.34
		+ gold_caustic_color * gold_caustic * 0.46 * gold_caustic_strength * (0.55 + 0.45 * (1.0 - fresnel))
		+ gold_sun_color * (soft_gold_spec * 0.32 + crisp_gold_spec * 0.82 + fresnel * 0.20 * gold_reflect_strength)
		+ vec3(1.00, 0.88, 0.54) * lumi_refl * 0.64
		+ irid * interactive_ring * 0.62
		+ gold_water_refl * 0.52
	) * edge;
	ALPHA = clamp(edge * alpha_strength, 0.0, 0.94);
}
