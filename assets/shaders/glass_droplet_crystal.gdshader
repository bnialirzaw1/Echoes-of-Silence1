shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Glass-Like Droplet, Translucent Flower, Magical Crystal & Spiritual Particle Shader (Section 10 & 11).
// Supports subtle screen-space optical refraction of surrounding forest colors,
// view-dependent golden & iridescent Fresnel reflections, animated micro-ripple normals,
// diagonal golden sunlight shaft sparkles for falling droplets, and golden halo response.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

global uniform float fw_sim_time;
global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform vec3 body_tint : source_color = vec3(0.58, 0.92, 0.96);
uniform vec3 transmission_color : source_color = vec3(0.32, 0.86, 0.92);
uniform vec3 sun_glint_color : source_color = vec3(1.0, 0.89, 0.56);
uniform float refraction_strength : hint_range(0.0, 0.08) = 0.028;
uniform float fresnel_power : hint_range(1.0, 6.0) = 2.5;
uniform float fresnel_strength : hint_range(0.0, 2.0) = 0.92;
uniform float iridescence_strength : hint_range(0.0, 1.5) = 0.48;
uniform float core_glow_energy : hint_range(0.0, 2.5) = 0.72;
uniform float base_alpha : hint_range(0.15, 1.0) = 0.86;
uniform float roughness_val : hint_range(0.02, 0.45) = 0.05;
uniform float pulse_speed : hint_range(0.0, 4.0) = 1.4;
uniform float enable_refraction : hint_range(0.0, 1.0) = 1.0;
uniform float gold_fresnel_mix : hint_range(0.0, 1.0) = 0.44;
uniform float sunbeam_sparkle_strength : hint_range(0.0, 2.5) = 0.35;
uniform float normal_ripple_strength : hint_range(0.0, 0.35) = 0.06;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sim_t = fw_sim_time > 0.001 ? fw_sim_time : TIME;
	vec3 n = normalize(NORMAL);
	if (normal_ripple_strength > 0.001) {
		float rx = sin(v_world_pos.y * 14.0 - sim_t * 3.8 + v_world_pos.x * 6.0);
		float ry = cos(v_world_pos.x * 13.0 + sim_t * 3.1 - v_world_pos.z * 5.0);
		n = normalize(n + vec3(rx, ry, 0.0) * normal_ripple_strength);
		NORMAL = n;
	}
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, fresnel_power);
	float sharp_spec = pow(1.0 - ndotv, 4.8);

	// Subtle optical refraction of surrounding forest colors
	vec3 refracted = body_tint * 0.45;
	if (enable_refraction > 0.5) {
		vec2 refract_off = n.xy * refraction_strength * (0.45 + 0.55 * (1.0 - ndotv));
		vec2 suv_r = clamp(SCREEN_UV + refract_off * 1.08, vec2(0.004), vec2(0.996));
		vec2 suv_g = clamp(SCREEN_UV + refract_off, vec2(0.004), vec2(0.996));
		vec2 suv_b = clamp(SCREEN_UV + refract_off * 0.92, vec2(0.004), vec2(0.996));
		// Subtle chromatic dispersion across R/G/B channels like real glass/water
		refracted = vec3(
			textureLod(screen_texture, suv_r, 0.6).r,
			textureLod(screen_texture, suv_g, 0.6).g,
			textureLod(screen_texture, suv_b, 0.6).b
		);
	}

	// Thin-film rainbow iridescence at grazing angles (kept pastel & ethereal)
	float irid_phase = fresnel * 4.2 + (v_world_pos.x + v_world_pos.y) * 0.65 - sim_t * 0.45;
	vec3 thin_film = 0.5 + 0.5 * cos(6.28318 * (irid_phase * 0.28 + vec3(0.0, 0.33, 0.67)));
	thin_film = mix(vec3(0.76, 0.96, 1.0), thin_film, 0.62);

	// True view-space directional golden canopy sunlight reflection (responds naturally to camera movement!)
	vec3 view_sun_dir = normalize((VIEW_MATRIX * vec4(normalize(vec3(-0.42, 0.82, 0.38)), 0.0)).xyz);
	vec3 half_sun = normalize(view_sun_dir + v);
	float ndoth = clamp(dot(n, half_sun), 0.0, 1.0);
	float soft_sun_spec = pow(ndoth, 10.0) * 0.45;
	float crisp_sun_spec = pow(ndoth, 44.0) * 1.35;
	float sun_trans = pow(clamp(dot(-v, view_sun_dir) * 0.5 + 0.5, 0.0, 1.0), 2.0) * (1.0 - ndotv * 0.42);

	// Diagonal golden sunlight shaft sparkle (brief radiant golden glint as water droplets pass through sunbeams)
	float sunbeam_sparkle = 0.0;
	if (sunbeam_sparkle_strength > 0.001) {
		float shaft_coord = v_world_pos.x * 0.88 + v_world_pos.y * 0.44 - sim_t * 0.12;
		float shaft_a = pow(clamp(sin(shaft_coord * 0.52) * 0.5 + 0.5, 0.0, 1.0), 6.0);
		float shaft_b = pow(clamp(sin(shaft_coord * 1.18 + 2.1 + v_world_pos.z * 0.35) * 0.5 + 0.5, 0.0, 1.0), 8.0);
		float flash_twinkle = pow(clamp(sin(v_world_pos.y * 3.6 - sim_t * 5.2 + v_world_pos.x * 2.4) * 0.5 + 0.5, 0.0, 1.0), 5.0);
		sunbeam_sparkle = clamp((shaft_a * 0.72 + shaft_b * 0.55) * (0.45 + 1.35 * flash_twinkle), 0.0, 1.5) * sunbeam_sparkle_strength;
	}

	// Section 06 Layer 5: Environmental golden halo reflection response
	float h_rad = max(fw_gold_halo_pos.w, 4.5);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float h_att = exp(-dot(to_halo, to_halo) / (h_rad * h_rad * 0.55)) * clamp(fw_gold_halo_energy, 0.0, 1.5);

	float pulse = 0.88 + 0.12 * sin(sim_t * pulse_speed + v_world_pos.x * 0.8 + v_world_pos.y * 0.5);

	// Compose refracted interior + light transmission + golden & iridescent Fresnel rim
	vec3 glass_body = mix(refracted * mix(vec3(1.0), body_tint, 0.42), body_tint, 0.28);
	glass_body += transmission_color * (0.30 * (1.0 - ndotv * 0.5) + sun_trans * 0.18);
	glass_body += sun_glint_color * (sun_trans * 0.16 + h_att * 0.22);

	vec3 rim_base = mix(transmission_color, thin_film, clamp(iridescence_strength, 0.0, 1.0));
	vec3 rim_gold = mix(rim_base, sun_glint_color, clamp(gold_fresnel_mix + h_att * 0.30 + sunbeam_sparkle * 0.35, 0.0, 0.88));
	vec3 rim_glow = rim_gold * fresnel * fresnel_strength;
	vec3 highlight = sun_glint_color * (
		crisp_sun_spec
		+ soft_sun_spec
		+ sharp_spec * 0.45
		+ sunbeam_sparkle * (0.65 + 0.65 * fresnel + crisp_sun_spec * 0.5)
		+ h_att * (0.28 + 0.48 * fresnel)
	);

	ALBEDO = glass_body;
	ROUGHNESS = roughness_val;
	METALLIC = 0.08;
	SPECULAR = 0.82;
	EMISSION = (transmission_color * core_glow_energy * (0.55 + 0.45 * ndotv) * pulse)
		+ rim_glow
		+ highlight;
	ALPHA = clamp(mix(base_alpha * 0.72, 0.96, clamp(fresnel + sunbeam_sparkle * 0.28, 0.0, 1.0)), 0.25, 0.98);
}
