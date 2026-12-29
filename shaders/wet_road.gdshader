shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// Wet-road specular planar-style reflection sheen shader (activates stronger during Monsoon Night).

uniform vec3 asphalt_color : source_color = vec3(0.14, 0.15, 0.18);
uniform vec3 sky_tint : source_color = vec3(0.42, 0.58, 0.85);
uniform float wetness : hint_range(0.0, 1.0) = 0.35;
uniform float reflection_scale : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void fragment() {
	float n = hash21(floor(UV * 64.0));
	float puddle = smoothstep(0.55 - wetness * 0.35, 0.78 - wetness * 0.25,
		0.5 + 0.5 * sin(UV.x * 14.0) * cos(UV.y * 12.0));
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);

	vec3 base = asphalt_color + (n - 0.5) * 0.03;
	float eff_wet = wetness * reflection_scale;
	float refl_mix = puddle * eff_wet * (0.28 + fresnel * 0.52);
	ALBEDO = mix(base, sky_tint, refl_mix);
	ROUGHNESS = mix(0.88, 0.08, puddle * eff_wet);
	METALLIC = mix(0.05, 0.55, puddle * eff_wet);
}
