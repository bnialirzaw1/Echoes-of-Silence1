shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Section 07: Projected Golden Sunlight Pool Shader.
// Renders soft, organic pools of golden sunlight on the forest floor and playable mossy
// platforms where diagonal volumetric god rays land, complete with moving leaf-shaped
// shadows (canopy gobo), smooth radial diffusion, and depth-aware terrain conformity.

global uniform float fw_sim_time;
global uniform vec2 fw_wind_dir;
global uniform float fw_wind_strength;
global uniform float fw_gust_strength;
global uniform float fw_gust_phase;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

uniform vec3 core_color : source_color = vec3(1.000, 0.960, 0.800);    // #FFF2BF champagne-pearl
uniform vec3 mid_color : source_color = vec3(1.000, 0.835, 0.440);     // #FFD166 rich sunlight gold
uniform vec3 edge_color : source_color = vec3(0.960, 0.670, 0.260);    // #FFB84D honey-amber edge
uniform float intensity : hint_range(0.0, 2.0) = 0.52;
uniform float canopy_gobo_strength : hint_range(0.0, 1.0) = 0.58;
uniform float phase_offset : hint_range(0.0, 62.83) = 0.0;
uniform float depth_softness : hint_range(0.15, 3.0) = 0.85;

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
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 >= 1.0) {
		discard;
	}

	float t = fw_sim_time > 0.001 ? fw_sim_time : TIME;
	float ph = phase_offset;
	float wind_x = fw_wind_dir.x * (0.65 + fw_wind_strength * 0.55);

	// Soft depth conformity so the pool hugs uneven mossy roots & boulders cleanly
	bool is_sky = false;
	float scene_depth = get_scene_linear_depth(SCREEN_UV, INV_PROJECTION_MATRIX, is_sky);
	float frag_depth = max(-VERTEX.z, 0.05);
	float depth_proximity = is_sky ? 0.25 : clamp(1.0 - abs(scene_depth - frag_depth) / max(depth_softness * 2.2, 0.35), 0.18, 1.0);

	// C1-continuous zero-at-boundary elliptical pool falloff (no hard quad edges)
	float smooth_window = pow(clamp(1.0 - r2, 0.0, 1.0), 2.15);
	float gauss = exp(-r2 * 2.85);
	float inner_gauss = exp(-r2 * 7.2);

	// Animated moving leaf-shaped shadows dancing across the golden light pool
	float gust_shift = sin(fw_gust_phase - v_world_pos.x * 0.068) * 0.14 * fw_gust_strength;
	vec2 gobo_uv1 = vec2(
		p.x * 2.6 - t * 0.14 * wind_x - gust_shift + ph * 0.33,
		p.y * 3.8 + sin(p.x * 3.2 + t * 0.42) * 0.22 + ph * 0.21
	);
	vec2 gobo_uv2 = vec2(
		p.x * 5.2 + t * 0.09 * wind_x + gust_shift * 1.2 + ph * 0.67,
		p.y * 6.4 - cos(p.x * 4.8 - t * 0.36) * 0.18
	);
	float leaf1 = vnoise2(gobo_uv1);
	float leaf2 = vnoise2(gobo_uv2);
	float leaf_gap = smoothstep(0.28, 0.76, leaf1 * 0.62 + leaf2 * 0.38);
	float gobo_mod = mix(1.0 - canopy_gobo_strength, 1.0 + canopy_gobo_strength * 0.28, leaf_gap);

	// Organic intensity breathing synced with the parent volumetric god ray
	float breath = 0.84 + 0.12 * sin(t * 0.23 + ph) + 0.07 * cos(t * 0.51 - ph * 1.37);

	vec3 col = mix(edge_color, mid_color, clamp(gauss * 1.05, 0.0, 1.0));
	col = mix(col, core_color, clamp(inner_gauss * 0.72 * leaf_gap, 0.0, 0.78));

	float alpha = (gauss * 0.72 + inner_gauss * 0.28) * smooth_window * gobo_mod * intensity * breath * depth_proximity;

	ALBEDO = col * 0.88;
	ALPHA = clamp(alpha, 0.0, 0.46);
}
