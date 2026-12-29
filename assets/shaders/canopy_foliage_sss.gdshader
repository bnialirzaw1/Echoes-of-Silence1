shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

// Organic Canopy Foliage & Individual Leaf Shader (Sections 03 & 04).
// Features:
// - Crisp botanical alpha-cutout leaf clusters & individual leaves (zero sorting artifacts)
// - Physically inspired multi-tier coherent procedural noise wind:
//   1) Slow branch-carry sway + traveling forest canopy gust waves
//   2) Independent cluster rustle with per-instance & depth-layer phase offsets
//   3) High-frequency independent small-leaf tip flutter amplified by passing gusts
// - Rich per-instance variation: age/color/saturation (COLOR.rgb), sun exposure (COLOR.a),
//   phase delay (CUSTOM.r), translucency (CUSTOM.g), moisture/roughness (CUSTOM.b), flutter (CUSTOM.a)
// - Subsurface-scattering-inspired golden sunlight transmission: backlit leaves and thin
//   leaf margins/tips glow warmly with translucent yellow-green illumination.

global uniform float fw_gust_strength;
global uniform float fw_gust_phase;
global uniform vec4 fw_gold_halo_pos;
global uniform float fw_gold_halo_energy;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

uniform float sim_time = 0.0;
uniform vec2 wind_dir = vec2(0.96, 0.14);
uniform float wind_strength = 0.65;
uniform float wave_speed = 2.15;
uniform float spatial_freq = 0.14;

// Direction FROM which the golden canopy sunlight shines (normalized world-space vector toward sun)
uniform vec3 sun_to_light_dir = vec3(-0.35, 0.72, 0.60);
uniform vec3 sun_sss_color : source_color = vec3(1.000, 0.890, 0.600);    // #FFE399 Warm celestial gold
uniform vec3 edge_glow_color : source_color = vec3(1.000, 0.820, 0.400);  // #FFD166 Rich sunlight gold
uniform vec3 deep_shadow_tint : source_color = vec3(0.05, 0.18, 0.16);
uniform float sss_intensity : hint_range(0.0, 2.5) = 0.65;
uniform float edge_sss_boost : hint_range(0.0, 2.0) = 0.45;
uniform float alpha_scissor : hint_range(0.1, 0.85) = 0.42;
uniform float base_roughness : hint_range(0.15, 0.98) = 0.85;
uniform float wind_sway_scale : hint_range(0.0, 1.5) = 0.24;

varying vec3 v_inst_color;
varying float v_sun_exposure;
varying float v_translucency;
varying float v_moisture;
varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

void vertex() {
	v_inst_color = COLOR.rgb;
	v_sun_exposure = clamp(COLOR.a, 0.0, 1.0);

	// Per-instance botanical variation packed in INSTANCE_CUSTOM:
	// r = phase_delay, g = translucency, b = moisture (subtle roughness variation), a = flutter_amp
	float phase_delay = INSTANCE_CUSTOM.r;
	v_translucency = clamp(INSTANCE_CUSTOM.g, 0.20, 1.0);
	v_moisture = clamp(INSTANCE_CUSTOM.b, 0.0, 1.0);
	float flutter_amp = max(INSTANCE_CUSTOM.a, 0.25);

	// UV.y = 0 at top tip in Godot 2D textures (image top=0, bottom stem=1)
	// Invert so tip_factor = 0 at stem base (UV.y=1) and 1 at leaf tip (UV.y=0)
	float tip_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float margin_factor = abs(UV.x - 0.5) * 2.0;

	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Depth-independent phase offset so background, midground, hero & foreground canopies never sync
	float depth_seed = world_origin.z * 0.73 + phase_delay * 1.91;

	// Traveling canopy wind wave (gust front sweeping naturally across the forest)
	float g_crest = 0.5 + 0.5 * sin(fw_gust_phase - world_origin.x * 0.068 - world_origin.z * 0.025);
	float gust_local = g_crest * g_crest * g_crest * fw_gust_strength;

	// Tier 1: Coherent branch-carry sway (matches thin branch motion so clusters stay anchored)
	float branch_n = (vnoise2(vec2(world_origin.x * 0.11 - sim_time * 0.46, world_origin.y * 0.09 + world_origin.z * 0.14)) - 0.5) * 2.0;
	float branch_carry = (branch_n * 0.65 + gust_local * 0.90) * wind_strength * wind_sway_scale * (0.28 + 0.72 * tip_factor);

	// Tier 2: Independent cluster rustle (unique frequency & phase per cluster)
	float cluster_freq = 0.72 + fract(phase_delay * 0.37) * 0.45;
	float cluster_n = (vnoise2(vec2(sim_time * cluster_freq + depth_seed, world_origin.x * 0.26 + phase_delay)) - 0.5) * 2.0;
	float cluster_sway = cluster_n * (0.55 + gust_local * 0.85) * wind_strength * wind_sway_scale * pow(tip_factor, 1.25);

	// Tier 3: Independent high-frequency small-leaf flutter & twist (amplified during gusts)
	float leaf_freq = 2.6 + fract(phase_delay * 1.13) * 1.9;
	float flutter_n = (vnoise2(vec2(sim_time * leaf_freq + phase_delay * 3.7 + VERTEX.x * 3.2, VERTEX.y * 2.8 + depth_seed)) - 0.5) * 2.0;
	float flutter_mag = flutter_n * flutter_amp * (0.22 + gust_local * 0.46) * wind_strength * wind_sway_scale * (pow(tip_factor, 1.45) + margin_factor * 0.25);

	float total_sway = branch_carry * 0.75 + cluster_sway * 0.55 + flutter_mag;
	float lateral_z = (vnoise2(vec2(sim_time * 0.95 + depth_seed * 1.3, world_origin.y * 0.22)) - 0.5) * 2.0;

	vec3 world_disp = vec3(
		wind_dir.x * total_sway,
		(wind_dir.y * 0.42 * total_sway + flutter_mag * 0.48) - abs(branch_carry) * 0.12 * tip_factor,
		lateral_z * (abs(total_sway) * 0.52 + abs(flutter_mag) * 0.42)
	);

	// Apply displacement in local space via inverse rotation/scale
	mat3 inv_basis = inverse(mat3(MODEL_MATRIX));
	VERTEX += inv_basis * world_disp;

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	// Alpha-aware edge filtering: derivative-scaled transition eliminates hard blocky borders
	// while RGB-dilated texture padding guarantees zero white/gray outline halos at all mip levels.
	float aa_w = clamp(fwidth(tex.a) * 0.75, 0.015, 0.14);
	float soft_alpha = smoothstep(alpha_scissor - aa_w, alpha_scissor + aa_w, tex.a);
	ALPHA = soft_alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.5;

	// Estimate leaf thinness: margins, tips, and lighter blade areas transmit gentle backlit warmth
	float edge_thin = 1.0 - smoothstep(alpha_scissor, min(alpha_scissor + 0.42, 0.95), tex.a);
	float tip_thin = smoothstep(0.24, 0.95, 1.0 - UV.y);
	float side_thin = smoothstep(0.18, 0.50, abs(UV.x - 0.5));
	float leaf_luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float blade_thinness = clamp(0.34 + edge_thin * 0.48 + tip_thin * 0.34 + side_thin * 0.18, 0.2, 1.15);
	float vein_mask = smoothstep(0.12, 0.40, leaf_luma);

	// Soft painterly base albedo with gentle tip-to-base gradient & lifted shadow floor (never crushed black)
	vec3 leaf_col = tex.rgb * v_inst_color;
	leaf_col *= mix(vec3(0.92, 0.95, 0.94), vec3(1.06, 1.05, 0.96), tip_thin * 0.65);
	float canopy_ao = mix(0.66, 1.04, v_sun_exposure);
	vec3 shadow_col = mix(deep_shadow_tint * 1.35, leaf_col * 0.72, 0.55);
	vec3 shaded_albedo = mix(shadow_col, leaf_col, canopy_ao);

	// Soft matte subsurface-scattering sunlight transmission (zero plastic sheen or white glare)
	vec3 sun_dir_w = normalize(sun_to_light_dir);
	vec3 wn = normalize(v_world_normal);
	if (!FRONT_FACING) {
		wn = -wn;
	}

	vec3 sun_dir_v = normalize((VIEW_MATRIX * vec4(sun_dir_w, 0.0)).xyz);
	vec3 view_dir = normalize(VIEW);
	float back_align = pow(clamp(dot(view_dir, -sun_dir_v) * 0.5 + 0.5, 0.0, 1.0), 2.4);
	float sun_wrap = clamp(dot(wn, sun_dir_w) * 0.45 + 0.55, 0.0, 1.0);
	float top_canopy_catch = smoothstep(-0.35, 0.85, wn.y) * 0.45 + 0.55;

	float ndotv = clamp(abs(dot(normalize(NORMAL), view_dir)), 0.0, 1.0);
	float soft_edge = pow(1.0 - ndotv, 3.0);

	float sss_factor = v_translucency * (0.30 + 0.70 * v_sun_exposure) * vein_mask;
	float body_sss = sss_factor * (0.24 + 0.40 * back_align + 0.32 * sun_wrap) * top_canopy_catch * blade_thinness;
	float edge_sss = sss_factor * (edge_thin * 0.42 + soft_edge * 0.14 + tip_thin * 0.24) * (0.45 + 0.55 * sun_wrap) * edge_sss_boost;

	// Painterly backlit leaf warmth tinted by leaf hue (never clips to white)
	vec3 sss_tint_body = mix(leaf_col, sun_sss_color, 0.54);
	vec3 sss_tint_edge = mix(leaf_col, edge_glow_color, 0.58);
	vec3 sss_glow = sss_tint_body * body_sss * 0.25 * sss_intensity
		+ sss_tint_edge * edge_sss * 0.20 * sss_intensity;

	// Soft golden environmental illumination from Lumi's warm spiritual aura
	float halo_r = max(fw_gold_halo_pos.w, 5.0);
	vec3 to_halo = fw_gold_halo_pos.xyz - v_world_pos;
	float halo_att = exp(-dot(to_halo, to_halo) / (halo_r * halo_r * 0.58)) * clamp(fw_gold_halo_energy, 0.0, 1.5);
	vec3 halo_dir = normalize(to_halo + vec3(0.0001));
	float halo_wrap = clamp(abs(dot(wn, halo_dir)) * 0.65 + 0.35, 0.0, 1.0);
	vec3 gold_halo_leaf = mix(sun_sss_color, edge_glow_color, 0.52) * halo_att * halo_wrap * (0.22 + soft_edge * 0.14) * v_translucency;

	ALBEDO = min(shaded_albedo + sss_tint_body * body_sss * 0.12 * v_sun_exposure + gold_halo_leaf * 0.14, vec3(0.84));

	// Strictly matte velvety leaf finish (Metalness = 0, Roughness >= 0.86, ultra-low specular)
	float matte_base = max(base_roughness, 0.87);
	ROUGHNESS = clamp(mix(matte_base + 0.04, matte_base - 0.01, v_moisture), 0.86, 0.95);
	SPECULAR = 0.025;
	METALLIC = 0.0;

	EMISSION = min(sss_glow * (0.38 + 0.48 * leaf_luma) + gold_halo_leaf * 0.18, vec3(0.24));
}
