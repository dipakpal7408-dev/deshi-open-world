shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
// Lightweight Volumetric Light God-Ray shaft shader for Mobile renderer.

uniform vec3 beam_color : source_color = vec3(1.0, 0.80, 0.44);
uniform float intensity : hint_range(0.0, 1.0) = 0.14;
uniform float fade_power : hint_range(0.5, 4.0) = 2.0;

void fragment() {
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float vertical_fade = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.15, UV.y);
	float alpha = pow(edge, fade_power) * vertical_fade * intensity;
	ALBEDO = beam_color * alpha;
	ALPHA = alpha;
}
