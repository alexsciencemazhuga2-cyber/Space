shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float noise_scale = 2.5;
uniform float sea_level = 0.42;
uniform vec4 deep_ocean : source_color = vec4(0.02, 0.08, 0.25, 1.0);
uniform vec4 shallow_ocean : source_color = vec4(0.05, 0.25, 0.5, 1.0);
uniform vec4 beach : source_color = vec4(0.75, 0.7, 0.5, 1.0);
uniform vec4 land_low : source_color = vec4(0.2, 0.45, 0.18, 1.0);
uniform vec4 land_high : source_color = vec4(0.45, 0.4, 0.3, 1.0);
uniform vec4 mountain : source_color = vec4(0.65, 0.65, 0.68, 1.0);
uniform vec4 ice : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform float ice_latitude = 0.78;
uniform float roughness_value = 0.95;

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
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm(vec3 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += value_noise(p) * amp;
		p *= 2.03;
		amp *= 0.5;
	}
	return sum;
}

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	vec3 dir = normalize(obj_pos);
	float h = fbm(dir * noise_scale * 3.0);
	float latitude = abs(dir.y);

	vec3 col;
	if (h < sea_level - 0.12) {
		col = deep_ocean.rgb;
	} else if (h < sea_level) {
		col = mix(deep_ocean.rgb, shallow_ocean.rgb, smoothstep(sea_level - 0.12, sea_level, h));
	} else if (h < sea_level + 0.03) {
		col = beach.rgb;
	} else if (h < 0.62) {
		col = mix(land_low.rgb, land_high.rgb, smoothstep(sea_level + 0.03, 0.62, h));
	} else {
		col = mix(land_high.rgb, mountain.rgb, smoothstep(0.62, 0.8, h));
	}

	float ice_mask = smoothstep(ice_latitude, ice_latitude + 0.12, latitude);
	ice_mask = max(ice_mask, smoothstep(0.82, 0.92, h));
	col = mix(col, ice.rgb, ice_mask);

	// Лёгкое затенение впадин для читаемости рельефа.
	float detail = fbm(dir * noise_scale * 18.0);
	col *= 0.85 + detail * 0.3;

	ALBEDO = col;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.25;
	METALLIC = 0.0;
}
