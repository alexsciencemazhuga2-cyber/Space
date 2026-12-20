shader_type spatial;
render_mode cull_disabled, blend_mix, diffuse_burley;

uniform vec4 ring_color_a : source_color = vec4(0.75, 0.68, 0.55, 1.0);
uniform vec4 ring_color_b : source_color = vec4(0.45, 0.4, 0.35, 1.0);
uniform float bands = 38.0;
uniform float opacity = 0.85;

varying vec2 ring_uv;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float noise1d(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), f);
}

void vertex() {
	ring_uv = UV;
}

void fragment() {
	float t = ring_uv.x;
	float band = noise1d(t * bands) * 0.6 + noise1d(t * bands * 3.7) * 0.4;
	// Промежутки Кассини и другие щели.
	float gap = smoothstep(0.62, 0.66, t) * (1.0 - smoothstep(0.68, 0.72, t));
	gap = max(gap, smoothstep(0.28, 0.30, t) * (1.0 - smoothstep(0.32, 0.34, t)));
	float edge = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.92, 1.0, t));
	vec3 col = mix(ring_color_b.rgb, ring_color_a.rgb, band);
	ALBEDO = col;
	ALPHA = band * opacity * edge * (1.0 - gap * 0.95);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
