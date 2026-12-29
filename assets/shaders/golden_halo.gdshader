shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Section 06: Multilayered Golden Halo System Shader.
// Implements physically inspired smooth radial falloff (Gaussian + inverse-square-like
// smooth attenuation with zero hard edges, flat circles, or neon outlines) across:
//   layer_index == 0 : LAYER 1 — LUMINOUS CORE (#FFFBE8 pearl-white center with preserved detail)
//   layer_index == 1 : LAYER 2 — INNER GOLDEN GLOW (#FFF2BF / #FFE399 bright champagne-gold)
//   layer_index == 2 : LAYER 3 — SOFT GOLDEN BLOOM (#FFD166 broad diffused feathered halo)
//   layer_index == 3 : LAYER 4 — ATMOSPHERIC SCATTERING (#FFB84D / #E99A35 mist fade)
//   layer_index == 4 : COMBINED 4-LAYER COMPACT HALO (for GPU-instanced MultiMesh fireflies)

global uniform float fw_sim_time;

uniform int layer_index : hint_range(0, 4) = 0;
uniform float intensity : hint_range(0.0, 4.0) = 1.0;
uniform float falloff_power : hint_range(0.5, 4.0) = 1.0;
uniform float phase_offset : hint_range(0.0, 6.28318) = 0.0;
uniform float pulse_speed : hint_range(0.1, 4.0) = 1.25;
uniform float pulse_amount : hint_range(0.0, 0.35) = 0.08;
uniform float mist_turbulence : hint_range(0.0, 0.35) = 0.14;
uniform vec3 accent_tint : source_color = vec3(1.000, 0.820, 0.400);
uniform float accent_mix : hint_range(0.0, 1.0) = 0.0;
uniform float use_instance_custom : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_inst_custom;
varying vec4 v_inst_color;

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

void vertex() {
	v_inst_custom = INSTANCE_CUSTOM;
	v_inst_color = COLOR;

	// Uniform circular camera-facing billboard (works in both ortho & perspective,
	// and prevents non-uniform parent scale from squashing halos into ovals).
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float u_scale = (sx + sy) * 0.5;
	if (use_instance_custom > 0.5 && INSTANCE_CUSTOM.a > 0.01) {
		u_scale *= INSTANCE_CUSTOM.a;
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * u_scale, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * u_scale, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * u_scale, 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 >= 1.0) {
		discard;
	}
	float r = sqrt(r2);
	float t = fw_sim_time > 0.001 ? fw_sim_time : TIME;

	float ph = use_instance_custom > 0.5 ? v_inst_custom.g : phase_offset;
	float inst_intensity = use_instance_custom > 0.5 ? max(v_inst_custom.r, 0.0) : 1.0;
	float breath = 1.0 + sin(t * pulse_speed + ph) * pulse_amount;

	// Exact Section 06 Golden Halo Palette
	vec3 col_pearl = vec3(1.000, 0.984, 0.910);     // #FFFBE8 Warm pearl-white core
	vec3 col_champagne = vec3(1.000, 0.949, 0.749); // #FFF2BF Bright champagne-gold
	vec3 col_celestial = vec3(1.000, 0.890, 0.600); // #FFE399 Warm celestial gold
	vec3 col_sunlight = vec3(1.000, 0.820, 0.400);  // #FFD166 Soft golden bloom
	vec3 col_honey = vec3(1.000, 0.722, 0.302);     // #FFB84D Deep honey gold
	vec3 col_amber = vec3(0.914, 0.604, 0.208);     // #E99A35 Amber atmospheric fade

	// C1-continuous zero-at-boundary radial window eliminates any quad edge or circle seam
	float smooth_window = pow(clamp(1.0 - r2, 0.0, 1.0), 1.85);
	vec3 out_col = col_sunlight;
	float out_alpha = 0.0;

	if (layer_index == 0) {
		// LAYER 1 — SOFT CHAMPAGNE-PEARL CORE:
		// Reduced central white core intensity so Lumi's eyes, hair, dress, and lotus petals
		// remain crisp and clearly visible without blowing out to pure white.
		float ang = atan(p.y, p.x);
		float inner_detail = 0.90 + 0.10 * sin(ang * 5.0 + t * 0.85 + ph) * cos(r * 7.5 - t * 0.6);
		float gauss = exp(-r2 * (14.0 * falloff_power));
		float inv_sq = 1.0 / (1.0 + 32.0 * r2 * falloff_power);
		float profile = (gauss * 0.68 + inv_sq * 0.32) * smooth_window * inner_detail;
		out_col = mix(mix(col_pearl, col_champagne, 0.55), col_celestial, smoothstep(0.05, 0.55, r));
		out_alpha = profile * intensity * breath * 0.72;
	} else if (layer_index == 1) {
		// LAYER 2 — INNER GOLDEN GLOW:
		// Soft champagne-gold illumination enveloping the central light source.
		float gauss = exp(-r2 * (5.2 * falloff_power));
		float inv_sq = 1.0 / (1.0 + 14.0 * r2 * falloff_power);
		float profile = (gauss * 0.64 + inv_sq * 0.36) * pow(clamp(1.0 - r2, 0.0, 1.0), 2.15);
		out_col = mix(col_champagne, col_celestial, smoothstep(0.04, 0.44, r));
		out_col = mix(out_col, col_sunlight, smoothstep(0.40, 0.90, r));
		out_alpha = profile * intensity * breath;
	} else if (layer_index == 2) {
		// LAYER 3 — SOFT GOLDEN BLOOM:
		// Broad, beautifully diffused champagne-gold halo with smooth feathered edges.
		float gauss = exp(-r2 * (2.8 * falloff_power));
		float inv_sq = 1.0 / (1.0 + 7.8 * r2 * falloff_power);
		float profile = (gauss * 0.64 + inv_sq * 0.36) * pow(clamp(1.0 - r2, 0.0, 1.0), 2.45);
		out_col = mix(col_sunlight, col_honey, smoothstep(0.18, 0.88, r));
		out_alpha = profile * intensity * breath;
	} else if (layer_index == 3) {
		// LAYER 4 — ATMOSPHERIC SCATTERING:
		// Large translucent golden illumination gradually dissolving into surrounding mist.
		vec2 mist_uv = p * 2.1 + vec2(t * 0.08 + ph * 0.3, -t * 0.05);
		float mist_n = vnoise2(mist_uv) * 0.65 + vnoise2(mist_uv * 2.3 - vec2(t * 0.06, t * 0.04)) * 0.35;
		float mist_mod = mix(1.0 - mist_turbulence, 1.0 + mist_turbulence, mist_n);
		float gauss = exp(-r2 * (2.0 * falloff_power));
		float profile = gauss * pow(clamp(1.0 - r2, 0.0, 1.0), 2.75) * mist_mod;
		out_col = mix(col_honey, col_amber, smoothstep(0.22, 0.94, r));
		out_alpha = profile * intensity * breath;
	} else {
		// LAYER 4 MODE — COMBINED 4-LAYER COMPACT HALO (for MultiMesh golden fireflies):
		// Smoothly integrates all 4 golden illumination bands in a single translucent additive pass.
		float w_core = exp(-r2 * 44.0) * 0.64;
		float w_inner = exp(-r2 * 12.5) * pow(clamp(1.0 - r2, 0.0, 1.0), 1.8) * 0.44;
		float w_bloom = exp(-r2 * 4.2) * pow(clamp(1.0 - r2, 0.0, 1.0), 2.2) * 0.30;
		float w_scatter = exp(-r2 * 1.95) * pow(clamp(1.0 - r2, 0.0, 1.0), 2.6) * 0.18;

		vec3 gold_accum =
			mix(col_pearl, col_champagne, 0.45) * w_core
			+ mix(col_champagne, col_celestial, smoothstep(0.06, 0.36, r)) * w_inner
			+ col_sunlight * w_bloom
			+ mix(col_honey, col_amber, smoothstep(0.28, 0.92, r)) * w_scatter;

		float total_w = max(w_core + w_inner + w_bloom + w_scatter, 0.0001);
		out_col = gold_accum / total_w;

		// Optional cool-turquoise blend for non-golden fireflies when MultiMesh mixes warm/cool
		if (use_instance_custom > 0.5) {
			float warmth = clamp(v_inst_custom.b, 0.0, 1.0);
			vec3 cool_col = mix(v_inst_color.rgb, vec3(0.86, 1.0, 0.98), clamp(w_core * 1.1, 0.0, 0.85));
			out_col = mix(cool_col, out_col, warmth);
		}
		out_alpha = (w_core * 0.72 + w_inner * 0.50 + w_bloom * 0.38 + w_scatter * 0.28) * intensity * inst_intensity * breath;
	}

	if (accent_mix > 0.001) {
		float radial_w = mix(smoothstep(0.18, 0.85, r), 1.0, smoothstep(0.45, 0.85, accent_mix));
		out_col = mix(out_col, accent_tint, accent_mix * radial_w);
	}

	// Calibrated selective HDR emissive values (threshold = 1.25):
	// Cores & fireflies gently cross 1.25 for soft selective bloom while outer feathered
	// golden halo layers stay creamy champagne-gold below clipping.
	float hdr_boost = 0.85;
	if (layer_index == 0) {
		hdr_boost = 1.28; // Soft champagne-pearl core gently crosses 1.25 bloom threshold
	} else if (layer_index == 1) {
		hdr_boost = 1.02; // Inner champagne-gold glow stays warm and unclipped
	} else if (layer_index == 2) {
		hdr_boost = 0.88; // Wide feathered golden halo remains velvety
	} else if (layer_index == 3) {
		hdr_boost = 0.78; // Atmospheric mist scatter stays delicate
	} else {
		hdr_boost = 1.32; // Compact 4-layer magical firefly halo blooms warmly
	}

	float final_a = clamp(out_alpha, 0.0, 0.64);
	ALBEDO = out_col * hdr_boost;
	ALPHA = final_a;
}
