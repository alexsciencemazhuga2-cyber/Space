shader_type spatial;
render_mode unshaded, cull_back;

// Оррери: вся планета движется по орбите в вершинном шейдере.
// INSTANCE_CUSTOM = (орбитальный радиус, угловая скорость, фаза, размер)
// INSTANCE TRANSFORM: диагональ базиса = RGB планеты, перевод.y = сила атмосферы.
// Так цвет передаётся без INSTANCE_COLOR (его в Godot 4 нет).
uniform float sim_time = 0.0;

varying vec4 v_color;
varying vec3 v_world;
varying vec3 v_normal_w;

void vertex() {
	float radius = INSTANCE_CUSTOM.x;
	float speed = INSTANCE_CUSTOM.y;
	float phase = INSTANCE_CUSTOM.z;
	float size = INSTANCE_CUSTOM.w;
	float angle = phase + sim_time * speed;
	vec3 orbit_pos = vec3(cos(angle) * radius, sin(phase * 13.0) * 3.0, sin(angle) * radius);

	vec3 scale_v = vec3(
		max(MODEL_MATRIX[0].x, 0.05),
		max(MODEL_MATRIX[1].y, 0.05),
		max(MODEL_MATRIX[2].z, 0.05)
	);
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_color = vec4(scale_v, origin.y);
	v_normal_w = normalize(NORMAL);

	vec3 world = orbit_pos + VERTEX * size;
	v_world = world;
	// Компенсация instance-трансформа: итоговая позиция = world.
	VERTEX = (world - origin) / scale_v;
}

void fragment() {
	// Фазы освещения от центральной звезды, как в реальности.
	vec3 to_star = normalize(-v_world);
	float ndl = max(dot(normalize(v_normal_w), to_star), 0.0);
	vec3 col = v_color.rgb * (0.12 + 0.88 * ndl);

	// Атмосферный лимб.
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world);
	float fres = pow(1.0 - max(dot(normalize(v_normal_w), view_dir), 0.0), 3.0);
	col += v_color.rgb * fres * v_color.a * 0.8;

	ALBEDO = col;
}
