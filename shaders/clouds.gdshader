shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley;

uniform float noise_scale = 4.0;
uniform float coverage = 0.52;
uniform float speed = 0.015;
uniform vec4 cloud_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 obj_pos;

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
	for (int i = 0; i < 4; i++) {
		sum += value_noise(p) * amp;
		p *= 2.07;
		amp *= 0.5;
	}
	return sum;
}

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	vec3 dir = normalize(obj_pos);
	float n = fbm(dir * noise_scale * 3.0 + vec3(TIME * speed, 0.0, 0.0));
	float alpha = smoothstep(coverage, coverage + 0.22, n);
	ALBEDO = cloud_color.rgb;
	ALPHA = alpha * cloud_color.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
