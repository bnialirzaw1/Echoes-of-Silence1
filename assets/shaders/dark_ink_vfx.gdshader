shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Dark underwater-ink enemy magical VFX shader.
// Palette: Obsidian #090812, Midnight Violet #241735, Deep Purple #45265E,
// Shadow Blue #18243D, Muted Crimson #803753 — clearly readable against dark backgrounds.

uniform sampler2D ink_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float opacity : hint_range(0.0, 1.5) = 0.95;
uniform float flow_speed : hint_range(0.0, 6.0) = 2.6;
uniform float rim_boost : hint_range(0.0, 2.0) = 1.0;
uniform float time_offset = 0.0;

void fragment() {
	float t = TIME * flow_speed + time_offset;
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0;

	vec2 warp = vec2(
		sin(UV.y * 8.0 + t) * cos(UV.x * 6.0 - t * 0.7),
		cos(UV.x * 7.5 - t * 0.9) * sin(UV.y * 6.0 + t * 0.5)
	) * 0.028;

	vec4 tex = texture(ink_texture, clamp(UV + warp, vec2(0.002), vec2(0.998)));
	float feather = 1.0 - smoothstep(0.55, 1.0, dist);
	float a = smoothstep(0.03, 0.30, tex.a) * tex.a * feather * opacity;
	if (a <= 0.005) {
		discard;
	}

	vec3 obsidian = vec3(0.035, 0.031, 0.071);      // #090812
	vec3 violet = vec3(0.141, 0.090, 0.208);        // #241735
	vec3 purple = vec3(0.271, 0.149, 0.369);        // #45265E
	vec3 shadow_blue = vec3(0.094, 0.141, 0.239);   // #18243D
	vec3 crimson = vec3(0.502, 0.216, 0.325);       // #803753

	float swirl = sin(dist * 7.0 - t * 1.4 + atan(centered.y, centered.x) * 2.0) * 0.5 + 0.5;
	vec3 col = mix(obsidian, violet, clamp(dist * 0.9, 0.0, 1.0));
	col = mix(col, mix(purple, shadow_blue, swirl), clamp(dist * 0.85, 0.0, 1.0));
	// Soft glowing lavender-crimson halo so dark projectiles remain readable against dark forest
	float rim_band = smoothstep(0.32, 0.72, dist) * (1.0 - smoothstep(0.72, 1.0, dist));
	col += mix(purple * 1.6, crimson * 1.5, swirl) * rim_band * rim_boost;

	ALBEDO = mix(col, tex.rgb * 1.25, 0.45);
	ALPHA = clamp(a, 0.0, 0.95);
}
