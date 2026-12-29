shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Section 07: Depth-Aware Volumetric Golden God Rays & Canopy Light Shafts.
// Streams warm golden sunlight diagonally through openings in the upper forest canopy with:
//   - Genuine depth-aware volumetric soft intersection & open-air thickness scattering
//   - Wide soft primary golden beams AND narrow secondary light shafts
//   - Dynamic branch occlusion silhouettes & moving leaf-shaped shadows (animated canopy gobo)
//   - Forest mist interaction (drifting mist pockets catching volumetric light)
//   - Smooth distance attenuation & organic non-periodic intensity breathing
//   - Illuminated floating dust motes sparkling inside lit shafts (dimmed inside branch shadows)
// Uses the 6-color golden-hour palette:
//   #FFFBE8 (Bright pearl gold) -> #FFF2BF (Luminous champagne) -> #FFE399 (Warm celestial gold)
//   -> #FFD166 (Rich sunlight gold) -> #FFB84D (Deep honey gold) -> #E99A35 (Amber atmospheric)

global uniform float fw_sim_time;
global uniform vec2 fw_wind_dir;
global uniform float fw_wind_strength;
global uniform float fw_gust_strength;
global uniform float fw_gust_phase;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

uniform vec3 pearl_core_color : source_color = vec3(1.000, 0.984, 0.910);  // #FFFBE8
uniform vec3 ray_color : source_color = vec3(1.000, 0.890, 0.600);         // #FFE399
uniform vec3 mid_gold_color : source_color = vec3(1.000, 0.820, 0.400);    // #FFD166
uniform vec3 honey_color : source_color = vec3(1.000, 0.722, 0.302);       // #FFB84D
uniform vec3 scatter_tint : source_color = vec3(0.914, 0.604, 0.208);      // #E99A35
uniform vec3 mist_scatter_tint : source_color = vec3(0.46, 0.84, 0.76);    // Cool forest mist scatter

uniform float intensity : hint_range(0.02, 2.5) = 0.72;
uniform float beam_softness : hint_range(0.15, 1.5) = 0.75;        // Higher = wider soft beam; lower = tighter narrow shaft
uniform float shaft_sharpness : hint_range(0.2, 2.5) = 1.0;        // Secondary sub-shaft contrast
uniform float canopy_occlusion : hint_range(0.0, 1.0) = 0.68;      // Dynamic branch & leaf shadow interruption
uniform float mist_interaction : hint_range(0.0, 1.2) = 0.58;      // Volumetric brightening in drifting forest mist
uniform float dust_intensity : hint_range(0.0, 1.5) = 0.72;        // Sparkling dust motes inside lit beam
uniform float distance_fade_power : hint_range(0.4, 2.2) = 0.92;   // Gradual downward distance attenuation
uniform float depth_fade_distance : hint_range(0.2, 8.0) = 2.4;    // Depth-aware soft geometry intersection fade
uniform float depth_scatter_mix : hint_range(0.0, 0.75) = 0.12;    // Atmospheric mist blend for deeper Z layers
uniform float phase_offset : hint_range(0.0, 62.83) = 0.0;         // Unique per-beam phase (no synced loops)
uniform float half_res_volumetric : hint_range(0.0, 1.0) = 0.0;    // Section 13: 1.0 enables 2x2 half-res depth & fast mist/dust

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p, bool fast_mode) {
	float v = vnoise2(p) * 0.62;
	v += vnoise2(p * 2.07 + vec2(5.3, 1.9)) * (fast_mode ? 0.38 : 0.26);
	if (!fast_mode) {
		v += vnoise2(p * 4.19 + vec2(11.7, 7.4)) * 0.12;
	}
	return v;
}

float get_scene_linear_depth(vec2 uv, mat4 inv_proj, out bool is_sky) {
	float raw_d = texture(depth_texture, uv).r;
	if (raw_d >= 0.9998) {
		is_sky = true;
		return 140.0;
	}
	is_sky = false;
	vec3 ndc = vec3(uv * 2.0 - 1.0, raw_d * 2.0 - 1.0);
	vec4 vp = inv_proj * vec4(ndc, 1.0);
	return -vp.z / max(vp.w, 0.0001);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool fast_vol = half_res_volumetric > 0.5;
	float t = fw_sim_time > 0.001 ? fw_sim_time : TIME;
	float ph = phase_offset;
	float gust_boost = 1.0 + fw_gust_strength * 0.34;
	float wind_x = fw_wind_dir.x * (0.65 + fw_wind_strength * 0.55);

	// 1. Depth-aware volumetric scattering & soft geometry intersection
	//    In half-res volumetric mode, sample depth on a 2x2 grid for cache-friendly mobile bandwidth.
	vec2 depth_uv = fast_vol
		? (floor(SCREEN_UV * VIEWPORT_SIZE * 0.5) * 2.0 + 0.5) / max(VIEWPORT_SIZE, vec2(1.0))
		: SCREEN_UV;
	bool is_sky = false;
	float scene_depth = get_scene_linear_depth(depth_uv, INV_PROJECTION_MATRIX, is_sky);
	float frag_depth = max(-VERTEX.z, 0.05);
	float depth_diff = scene_depth - frag_depth;
	// Softly fade where beam grazes opaque trunks, roots, or platforms (zero hard quad seams)
	float soft_depth_fade = is_sky ? 1.0 : smoothstep(0.0, max(depth_fade_distance, 0.25), depth_diff);
	// Subtle open-air thickness boost when light travels through deep forest clearings
	float air_thickness = is_sky ? 1.08 : mix(0.84, 1.08, smoothstep(0.6, 9.0, depth_diff));

	// 2. Smooth organic beam sway & C1-continuous feathered envelope (zero hard quad borders)
	float sway = sin(t * 0.27 + UV.y * 1.65 + ph) * (0.028 * gust_boost)
		+ sin(t * 0.61 + UV.y * 3.1 - ph * 0.7) * (0.011 * fw_gust_strength);
	float ux = UV.x + sway;
	float dx = (ux - 0.5) * 2.0; // [-1, 1]
	float dx2 = dx * dx;

	// C1 zero-at-boundary horizontal window so quad edges are 100% invisible
	float edge_window_x = pow(clamp(1.0 - dx2, 0.0, 1.0), 1.85);
	// Wide Gaussian diffusion + crisp luminous inner core
	float wide_gauss = exp(-dx2 * mix(4.6, 1.65, clamp(beam_softness, 0.15, 1.5) / 1.5));
	float core_gauss = exp(-dx2 * mix(16.0, 6.2, clamp(beam_softness, 0.15, 1.5) / 1.5));
	float x_mask = (wide_gauss * 0.68 + core_gauss * 0.32) * edge_window_x;

	// 3. Gradual distance attenuation from upper canopy (UV.y = 0) to forest floor (UV.y = 1)
	float top_fade = smoothstep(0.0, 0.085, UV.y);
	float dist_att = pow(clamp(1.0 - UV.y, 0.0, 1.0), distance_fade_power) * smoothstep(1.0, 0.72, UV.y);
	// Slight beam spreading / diffusion as light descends further from the canopy opening
	float spread_diffuse = mix(1.0, 0.74, UV.y * 0.85);
	float y_mask = top_fade * dist_att;
	float canopy_bloom = exp(-UV.y * 2.85) * exp(-dx2 * 3.4) * edge_window_x;

	// 4. Multi-band volumetric sunlight filaments (narrow secondary rays inside the beam)
	float shaft1 = sin(ux * 14.5 + t * 0.31 + ph) * 0.5 + 0.5;
	float shaft2 = sin(ux * 27.0 - t * 0.22 + ph * 1.6 + 1.3) * 0.5 + 0.5;
	float shaft3 = fast_vol ? 0.5 : (sin(ux * 45.0 + t * 0.17 - ph * 0.9 + 2.7) * 0.5 + 0.5);
	float raw_shafts = shaft1 * 0.50 + shaft2 * 0.32 + shaft3 * 0.18;
	float shaft_bands = mix(0.28, 1.24, pow(raw_shafts, 1.10 + shaft_sharpness * 0.42));

	// 5. Dynamic occlusion from tree branches & moving leaf-shaped shadows (animated canopy gobo)
	// Project shadows downward along the ray direction (UV.x) with subtle penumbra softening as UV.y increases
	float penumbra = mix(1.0, 0.58, smoothstep(0.10, 0.92, UV.y));
	float gust_wave = sin(fw_gust_phase - v_world_pos.x * 0.068) * 0.08 * fw_gust_strength;

	// Arching tree branch silhouettes interrupting the upper-to-mid beam
	float branch_sway = sin(t * 0.36 + ph * 0.8) * 0.025 * gust_boost;
	float br_coord1 = ux * 3.8 + branch_sway + sin(UV.y * 1.4 + ph) * 0.05;
	float br_n1 = vnoise2(vec2(br_coord1, 1.3 + ph * 0.37));
	float br_n2 = fast_vol ? br_n1 : vnoise2(vec2(ux * 6.8 - branch_sway * 1.4 + 2.1, 4.7 + ph * 0.53));
	// Narrow dark bands representing thick & medium tree branches blocking sunlight
	float branch_shadow = smoothstep(0.58, 0.78, br_n1) * 0.62 + smoothstep(0.62, 0.82, br_n2) * 0.44;
	// Branches near the top of the beam cast crisp shadows downward along the light ray
	float branch_occ = clamp(branch_shadow, 0.0, 0.88) * mix(0.98, 0.62, UV.y);

	// Moving leaf-shaped shadows (elongated elliptical leaf-cluster lobes fluttering in forest wind)
	vec2 leaf_uv1 = vec2(
		ux * 7.8 - t * 0.16 * wind_x - gust_wave + ph * 0.41,
		UV.y * 1.20 + sin(ux * 9.0 + t * 0.55) * 0.12
	);
	float leaf_lobe1 = vnoise2(leaf_uv1 * vec2(1.0, 2.2));
	float leaf_lobe2 = fast_vol ? leaf_lobe1 : vnoise2(vec2(
		ux * 14.0 + t * 0.11 * wind_x + gust_wave * 1.3 + ph * 0.77,
		UV.y * 2.05 - cos(ux * 14.0 - t * 0.48) * 0.14
	) * vec2(1.3, 2.8));
	float leaf_shadow = smoothstep(0.52, 0.78, leaf_lobe1 * 0.62 + leaf_lobe2 * 0.38);

	float total_occlusion = clamp((branch_occ * 0.74 + leaf_shadow * 0.56) * canopy_occlusion * penumbra, 0.0, 0.90);
	float lit_mask = 1.0 - total_occlusion;

	// 6. Forest mist interaction: rolling mist ribbons catching & scattering golden light
	vec2 mist_uv = vec2(
		v_world_pos.x * 0.14 - t * (0.075 + fw_wind_strength * 0.04) * wind_x + ph * 0.3,
		v_world_pos.y * 0.16 + sin(v_world_pos.x * 0.18 + t * 0.14) * 0.25
	);
	float mist_cloud = fbm2(mist_uv, fast_vol);
	// Mist is richest in the lower-to-mid forest air (UV.y 0.28..0.94)
	float mist_height_band = smoothstep(0.14, 0.52, UV.y) * smoothstep(1.0, 0.76, UV.y);
	float mist_glow = smoothstep(0.32, 0.78, mist_cloud) * mist_height_band * mist_interaction;

	// 7. Visible floating dust motes illuminated strictly inside the lit sunlight shafts
	vec2 dust_uv1 = vec2(ux * 18.0 + sin(t * 0.28 + UV.y * 4.0) * 0.45 - t * 0.18 * wind_x, UV.y * 28.0 - t * 0.24);
	float d_cell1 = vnoise2(dust_uv1);
	float d_cell2 = fast_vol ? 0.0 : vnoise2(vec2(ux * 31.0 - cos(t * 0.22 + UV.y * 6.0) * 0.35 + t * 0.11, UV.y * 46.0 + t * 0.17));
	float dust_twinkle = 0.55 + 0.45 * sin(t * 2.1 + ux * 24.0 + UV.y * 19.0 + ph);
	float dust_sparkle = (pow(smoothstep(0.68, 0.95, d_cell1), 3.4) * (fast_vol ? 0.85 : 0.62)
		+ (fast_vol ? 0.0 : pow(smoothstep(0.72, 0.96, d_cell2), 4.0) * 0.52)) * dust_twinkle * dust_intensity;
	// Dust motes only light up where sunlight is NOT occluded by branches/leaves!
	dust_sparkle *= clamp(lit_mask * 1.15, 0.0, 1.0) * x_mask * y_mask;

	// 8. Gentle organic changes in beam intensity over time (slow clouds + canopy breeze)
	float cloud_drift = 0.84 + 0.12 * sin(t * 0.23 + ph) + 0.07 * cos(t * 0.51 - ph * 1.37);
	float gust_shimmer = 1.0 + sin(fw_gust_phase - v_world_pos.x * 0.055 + ph) * 0.06 * fw_gust_strength;
	float organic_breath = cloud_drift * gust_shimmer;

	// 9. Rich golden-hour color ramp with layered atmospheric scattering tint
	float core_mask = exp(-dx2 * 5.2) * edge_window_x;
	float inner_core = exp(-dx2 * 11.5) * edge_window_x;
	vec3 col = mix(scatter_tint, honey_color, clamp(0.28 + wide_gauss * 0.72, 0.0, 1.0));
	col = mix(col, mid_gold_color, clamp(core_mask * 0.84, 0.0, 1.0));
	col = mix(col, ray_color, clamp(inner_core * 0.74 + canopy_bloom * 0.48, 0.0, 1.0));
	col = mix(col, pearl_core_color, clamp(canopy_bloom * inner_core * 0.44, 0.0, 0.48));
	// Blend subtle cool-amber forest mist scatter for deeper Z-layers & mist pockets
	col = mix(col, mix(honey_color, mist_scatter_tint, 0.34), clamp(depth_scatter_mix + mist_glow * 0.24, 0.0, 0.62));
	// Sparkling golden dust motes
	col += vec3(0.98, 0.93, 0.76) * dust_sparkle * 1.05;
	col += mid_gold_color * canopy_bloom * 0.12;

	float beam_density = x_mask * y_mask * shaft_bands * lit_mask * spread_diffuse;
	float mist_density = x_mask * mist_glow * (0.45 + 0.55 * lit_mask) * 0.44;
	float raw_alpha = (beam_density + mist_density + canopy_bloom * 0.16 * (0.55 + 0.45 * lit_mask))
		* intensity * organic_breath * soft_depth_fade * air_thickness;
	raw_alpha += dust_sparkle * 0.30 * soft_depth_fade;

	float hdr_ray_lift = 0.78 + core_mask * 0.14 + canopy_bloom * 0.14 + dust_sparkle * 0.24;
	ALBEDO = col * hdr_ray_lift;
	ALPHA = clamp(raw_alpha, 0.0, 0.38);
}
