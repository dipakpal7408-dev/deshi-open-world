shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// Stylized planar-reflection river water shader (Varanasi Ganga riverfront).
// Uses Fresnel sky reflection, dual-layer animated ripple normals, depth tint, and sun/diya glint.

uniform vec3 deep_color : source_color = vec3(0.04, 0.17, 0.26);
uniform vec3 shallow_color : source_color = vec3(0.10, 0.34, 0.44);
uniform vec3 sky_reflect_color : source_color = vec3(0.96, 0.68, 0.42);
uniform vec3 glint_color : source_color = vec3(1.0, 0.82, 0.46);
uniform float wave_speed : hint_range(0.05, 1.5) = 0.28;
uniform float wave_strength : hint_range(0.01, 0.25) = 0.06;
uniform float reflection_scale : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv1 = UV * 16.0 + vec2(TIME * wave_speed * 0.35, TIME * wave_speed * 0.18);
	vec2 uv2 = UV * 24.0 - vec2(TIME * wave_speed * 0.22, -TIME * wave_speed * 0.30);

	float w1 = sin(uv1.x * 2.1 + uv1.y * 1.4);
	float w2 = cos(uv2.x * 1.7 - uv2.y * 2.3);
	float ripple = (w1 + w2) * 0.5;

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 base = mix(deep_color, shallow_color, clamp(ripple * 0.25 + 0.5, 0.0, 1.0));
	vec3 reflected = mix(base, sky_reflect_color, clamp((fresnel * 0.85 + 0.08) * reflection_scale, 0.0, 0.88));

	float sparkle = pow(max(0.0, sin(uv1.x * 4.5 + w2 * 2.0) * cos(uv2.y * 4.2 + w1 * 2.0)), 14.0);
	ALBEDO = reflected;
	EMISSION = glint_color * sparkle * (0.35 + fresnel * 0.6);
	ROUGHNESS = mix(0.08, 0.22, abs(ripple));
	METALLIC = 0.32;
	NORMAL_MAP = vec3(0.5 + w1 * wave_strength, 0.5 + w2 * wave_strength, 1.0);
}
