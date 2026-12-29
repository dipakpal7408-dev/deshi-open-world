shader_type sky;
// Procedural HDRI-style Sky for DESI OPEN WORLD: UTTAR PRADESH
// Supports Golden Hour, Clear Day, Evening Diya Festival, and Starry Monsoon Night with clouds & moon.

uniform vec3 top_color : source_color = vec3(0.16, 0.34, 0.62);
uniform vec3 horizon_color : source_color = vec3(0.98, 0.64, 0.30);
uniform vec3 ground_color : source_color = vec3(0.14, 0.10, 0.08);
uniform vec3 sun_dir = vec3(0.35, 0.35, -0.86);
uniform vec3 sun_color : source_color = vec3(1.0, 0.90, 0.68);
uniform float sun_size : hint_range(0.005, 0.08) = 0.025;
uniform float night_factor : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_density : hint_range(0.0, 1.0) = 0.42;
uniform float cloud_speed : hint_range(0.0, 0.2) = 0.015;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float elev = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, top_color, pow(elev, 0.52));

	if (d.y < 0.0) {
		col = mix(horizon_color * 0.65, ground_color, clamp(-d.y * 4.0, 0.0, 1.0));
	}

	// Sun / Moon disc + atmospheric halo
	vec3 sd = normalize(sun_dir);
	float cos_angle = max(dot(d, sd), 0.0);
	float halo = pow(cos_angle, 24.0) * (1.0 - night_factor * 0.55);
	float disc = smoothstep(1.0 - sun_size * 0.06, 1.0 - sun_size * 0.015, cos_angle);
	col += sun_color * (halo * 0.55 + disc * mix(2.2, 1.4, night_factor));

	// Shimmering night stars
	if (night_factor > 0.05 && d.y > 0.05) {
		vec2 star_uv = d.xz / (d.y + 0.12) * 58.0;
		vec2 cell = floor(star_uv);
		float s = hash21(cell);
		if (s > 0.985) {
			float twinkle = 0.65 + 0.35 * sin(TIME * 2.5 + s * 90.0);
			float fade = smoothstep(0.05, 0.32, d.y);
			col += vec3(0.92, 0.95, 1.0) * (s - 0.985) * 65.0 * twinkle * night_factor * fade;
		}
	}

	// Soft drifting clouds
	if (d.y > 0.02 && cloud_density > 0.01) {
		vec2 cuv = d.xz / (d.y + 0.25) * 1.8 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float n = fbm(cuv);
		float c_mask = smoothstep(1.0 - cloud_density * 0.72, 1.0 - cloud_density * 0.18, n);
		float horizon_fade = smoothstep(0.02, 0.22, d.y);
		vec3 cloud_col = mix(horizon_color * 1.08 + sun_color * 0.18, vec3(0.14, 0.18, 0.28), night_factor * 0.85);
		col = mix(col, cloud_col, c_mask * horizon_fade * 0.75);
	}

	COLOR = col;
}
