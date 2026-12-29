shader_type canvas_item;
// Lightweight radial speed-lines / motion-blur overlay driven by player or vehicle speed.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_strength : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	vec2 center = vec2(0.5, 0.5);
	vec2 dir = SCREEN_UV - center;
	float dist = length(dir);
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;

	if (blur_strength > 0.01 && dist > 0.20) {
		float amt = blur_strength * (dist - 0.20) * 0.018;
		vec3 acc = col;
		acc += texture(screen_tex, SCREEN_UV - dir * amt * 1.0).rgb;
		acc += texture(screen_tex, SCREEN_UV - dir * amt * 2.0).rgb;
		acc += texture(screen_tex, SCREEN_UV - dir * amt * 3.0).rgb;
		col = acc * 0.25;
	}

	float vig = smoothstep(0.45, 0.92, dist) * vignette_strength;
	col *= (1.0 - vig);
	COLOR = vec4(col, 1.0);
}
