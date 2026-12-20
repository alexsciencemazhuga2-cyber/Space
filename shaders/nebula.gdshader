shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color_a : source_color = vec4(0.4, 0.15, 0.6, 1.0);
uniform vec4 color_b : source_color = vec4(0.1, 0.3, 0.6, 1.0);
uniform float density = 0.8;
uniform float scale = 3.5;

varying vec2 neb_uv;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1, 0, 0));
	float n010 = hash31(i + vec3(0, 1, 0));
	float n110 = hash31(i + vec3(1, 1, 0));
	float n001 = hash31(i + vec3(0, 0, 1));
	float n101 = hash31(i + vec3(1, 0, 1));
	float n011 = hash31(i + vec3(0, 1, 1));
	float n111 = hash31(i + vec3(1, 1, 1));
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
		p *= 2.05;
		amp *= 0.5;
	}
	return sum;
}

void vertex() {
	neb_uv = UV;
}

void fragment() {
	vec2 centered = neb_uv - vec2(0.5);
	float radial = 1.0 - smoothstep(0.15, 0.5, length(centered));
	float n = fbm(vec3(neb_uv * scale, TIME * 0.01));
	float shape = smoothstep(0.35, 0.85, n) * radial;
	vec3 col = mix(color_a.rgb, color_b.rgb, n);
	ALBEDO = col * shape * density;
	ALPHA = shape * density;
}
