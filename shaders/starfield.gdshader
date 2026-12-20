shader_type sky;

// Глубокий чёрный космос: почти чёрный фон, плотные звёзды,
// очень subtle Млечный Путь без розово-фиолетовых пятен.
uniform float star_density = 220.0;
uniform float star_threshold = 0.985;
uniform vec4 space_color : source_color = vec4(0.001, 0.001, 0.002, 1.0);
uniform vec4 nebula_a : source_color = vec4(0.03, 0.04, 0.07, 1.0);
uniform vec4 nebula_b : source_color = vec4(0.02, 0.025, 0.045, 1.0);
uniform float milky_way = 0.5;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1, 0, 0));
	float n010 = hash13(i + vec3(0, 1, 0));
	float n110 = hash13(i + vec3(1, 1, 0));
	float n001 = hash13(i + vec3(0, 0, 1));
	float n101 = hash13(i + vec3(1, 0, 1));
	float n011 = hash13(i + vec3(0, 1, 1));
	float n111 = hash13(i + vec3(1, 1, 1));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm(vec3 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += value_noise(p) * amp;
		p *= 2.04;
		amp *= 0.5;
	}
	return sum;
}

void sky() {
	vec3 dir = normalize(EYEDIR);

	// Очень subtle пыль, почти не видна — космос остаётся чёрным.
	float n = fbm(dir * 3.0);
	float band_dir = abs(dot(dir, normalize(vec3(0.35, 0.85, 0.25))));
	float band = exp(-band_dir * band_dir * 18.0) * milky_way;
	vec3 neb = mix(nebula_b.rgb, nebula_a.rgb, n);
	neb *= (0.1 + n * 0.35) * (0.2 + band * 0.8);

	vec3 col = space_color.rgb + neb;

	// Звёзды.
	vec3 p = dir * star_density;
	vec3 id = floor(p);
	vec3 f = fract(p) - 0.5;
	float h = hash13(id);
	float star = step(star_threshold, h);
	float core = smoothstep(0.42, 0.0, length(f));
	float twinkle = 0.75 + 0.25 * sin(TIME * 2.0 + h * 100.0);
	vec3 star_col = mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.9, 0.7), hash13(id + 7.0));
	col += star_col * star * core * twinkle * 2.5;

	float gal_star = step(0.93, hash13(floor(dir * star_density * 2.3))) * band;
	col += vec3(0.75, 0.8, 0.95) * gal_star * 0.25;

	COLOR = col;
}
