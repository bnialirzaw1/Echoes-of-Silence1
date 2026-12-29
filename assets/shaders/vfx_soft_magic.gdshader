shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Hand-painted 2D magical VFX shader with feathered radial falloff,
// animated watercolor noise distortion, smoothstep edge transitions, and gentle iridescence.

uniform sampler2D vfx_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.80, 0.42, 1.0);
uniform float opacity : hint_range(0.0, 2.0) = 1.0;
uniform float distortion_amp : hint_range(0.0, 0.12) = 0.018;
uniform float flow_speed : hint_range(0.0, 8.0) = 2.4;
uniform float iridescence : hint_range(0.0, 1.0) = 0.18;
uniform float radial_feather : hint_range(0.0, 1.0) = 0.88;
uniform float time_offset = 0.0;

void fragment() {
	float t = TIME * flow_speed + time_offset;
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0;

	// Soft organic watercolor UV distortion
	vec2 warp = vec2(
		sin(UV.y * 9.0 + t) * cos(UV.x * 7.0 - t * 0.7),
		cos(UV.x * 8.0 - t * 0.85) * sin(UV.y * 6.5 + t * 0.6)
	) * distortion_amp;

	vec2 uv = clamp(UV + warp, vec2(0.002), vec2(0.998));
	vec4 tex = texture(vfx_texture, uv);

	// Smoothstep radial opacity falloff so boundaries are always feathered & organic
	float feather = 1.0 - smoothstep(radial_feather * 0.65, 1.0, dist);
	float soft_alpha = smoothstep(0.02, 0.28, tex.a) * tex.a * feather * opacity * tint_color.a;
	if (soft_alpha <= 0.004) {
		discard;
	}

	// Subtle iridescent glass-like highlight shimmer
	float irid_phase = sin(dist * 6.0 - t * 1.4 + UV.x * 4.0) * 0.5 + 0.5;
	vec3 irid_col = mix(vec3(0.68, 0.98, 1.0), vec3(1.0, 0.84, 0.92), irid_phase);

	vec3 base_col = mix(edge_color.rgb, tint_color.rgb, clamp(1.0 - dist * 0.75, 0.0, 1.0));
	vec3 final_col = tex.rgb * base_col;
	final_col = mix(final_col, final_col + irid_col * 0.28, iridescence * (1.0 - dist * 0.5));

	ALBEDO = final_col * (1.05 + (1.0 - dist) * 0.25);
	ALPHA = clamp(soft_alpha, 0.0, 1.0);
}
