class_name MeshFactory
extends RefCounted
## Процедурные 3D-модели: кубосферы-планеты, кольца, ракета из модулей,
## корабль, камни, флора, рельеф. Никаких внешних ассетов — всё генерируется кодом.

const CUBE_FACES := [
	[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
]


static func material(albedo: Color, metallic := 0.0, roughness := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = roughness
	return m


static func emissive_material(albedo: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = albedo
	m.emission_energy_multiplier = energy
	return m


static func shader_material(shader: Shader, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func _spherical_uv(p: Vector3) -> Vector2:
	return Vector2(atan2(p.z, p.x) / TAU + 0.5, acos(clampf(p.y / p.length(), -1.0, 1.0)) / PI)


## Кубосфера: равномерная высокополигональная сфера для планет.
static func cube_sphere(radius: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in CUBE_FACES:
		var axis: Vector3 = face[0]
		var t1: Vector3 = face[1]
		var t2: Vector3 = face[2]
		for i in range(seg):
			for j in range(seg):
				var uv00 := Vector2(float(i) / seg * 2.0 - 1.0, float(j) / seg * 2.0 - 1.0)
				var uv10 := Vector2(float(i + 1) / seg * 2.0 - 1.0, uv00.y)
				var uv01 := Vector2(uv00.x, float(j + 1) / seg * 2.0 - 1.0)
				var uv11 := Vector2(uv10.x, uv01.y)
				var p00 := (axis + t1 * uv00.x + t2 * uv00.y).normalized()
				var p10 := (axis + t1 * uv10.x + t2 * uv10.y).normalized()
				var p01 := (axis + t1 * uv01.x + t2 * uv01.y).normalized()
				var p11 := (axis + t1 * uv11.x + t2 * uv11.y).normalized()
				_tri(st, p00 * radius, p10 * radius, p01 * radius)
				_tri(st, p10 * radius, p11 * radius, p01 * radius)
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for p in [a, b, c]:
		st.set_normal(p.normalized())
		st.set_uv(_spherical_uv(p))
		st.add_vertex(p)


static func uv_sphere(radius: float, rings: int, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings):
		for s in range(segments):
			var p00 := _sphere_point(radius, r, s, rings, segments)
			var p10 := _sphere_point(radius, r + 1, s, rings, segments)
			var p01 := _sphere_point(radius, r, s + 1, rings, segments)
			var p11 := _sphere_point(radius, r + 1, s + 1, rings, segments)
			_tri(st, p00, p01, p10)
			_tri(st, p10, p01, p11)
	return st.commit()


static func _sphere_point(radius: float, r: int, s: int, rings: int, segments: int) -> Vector3:
	var phi := PI * float(r) / rings
	var theta := TAU * float(s) / segments
	return Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)) * radius


## Цилиндр вдоль Y, центрирован по height/2.
static func cylinder(radius: float, height: float, segments: int, top_radius := -1.0) -> ArrayMesh:
	if top_radius < 0.0:
		top_radius = radius
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := -height * 0.5
	var y1 := height * 0.5
	for s in range(segments):
		var a0 := TAU * float(s) / segments
		var a1 := TAU * float(s + 1) / segments
		var b00 := Vector3(cos(a0) * radius, y0, sin(a0) * radius)
		var b01 := Vector3(cos(a1) * radius, y0, sin(a1) * radius)
		var t00 := Vector3(cos(a0) * top_radius, y1, sin(a0) * top_radius)
		var t01 := Vector3(cos(a1) * top_radius, y1, sin(a1) * top_radius)
		var slope := 0.35 if radius - top_radius > 0.0 else -0.35
		var n00 := Vector3(cos(a0), slope, sin(a0)).normalized()
		var n01 := Vector3(cos(a1), n00.y, sin(a1)).normalized()
		_quad(st, b00, b01, t01, t00, n00, n01)
		if top_radius > 0.01:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(Vector3(0, y1, 0))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, 0.5) + Vector2(cos(a1), sin(a1)) * 0.5)
			st.add_vertex(t01)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, 0.5) + Vector2(cos(a0), sin(a0)) * 0.5)
			st.add_vertex(t00)
		if radius > 0.01:
			st.set_normal(Vector3.DOWN)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(Vector3(0, y0, 0))
			st.set_normal(Vector3.DOWN)
			st.set_uv(Vector2(0.5, 0.5) + Vector2(cos(a0), sin(a0)) * 0.5)
			st.add_vertex(b00)
			st.set_normal(Vector3.DOWN)
			st.set_uv(Vector2(0.5, 0.5) + Vector2(cos(a1), sin(a1)) * 0.5)
			st.add_vertex(b01)
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3) -> void:
	# a,b — низ (a0,a1); d,c — верх (a0,a1). Наружный winding: (a,d,c),(a,c,b).
	_quad_vert(st, a, na, Vector2(0, 0))
	_quad_vert(st, d, na, Vector2(0, 1))
	_quad_vert(st, c, nb, Vector2(1, 1))
	_quad_vert(st, a, na, Vector2(0, 0))
	_quad_vert(st, c, nb, Vector2(1, 1))
	_quad_vert(st, b, nb, Vector2(1, 0))


static func _quad_vert(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)


## Конус вдоль Y: основание снизу, вершина сверху.
static func cone(radius: float, height: float, segments: int) -> ArrayMesh:
	return cylinder(radius, height, segments, 0.0)


## Тело вращения по профилю (radius, y) снизу вверх — плавные сопла и обтекатели.
static func lathe(profile: PackedVector2Array, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(profile.size() - 1):
		var r0 := profile[i].x
		var y0 := profile[i].y
		var r1 := profile[i + 1].x
		var y1 := profile[i + 1].y
		var dr := r1 - r0
		var dy := y1 - y0
		var nrm := Vector2(dy, -dr).normalized()
		for s in range(segments):
			var a0 := TAU * float(s) / segments
			var a1 := TAU * float(s + 1) / segments
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var n00 := Vector3(cos(a0) * nrm.x, nrm.y, sin(a0) * nrm.x).normalized()
			var n01 := Vector3(cos(a1) * nrm.x, nrm.y, sin(a1) * nrm.x).normalized()
			_lathe_tri(st, p00, p10, p11, n00, n00, n01)
			_lathe_tri(st, p00, p11, p01, n00, n01, n01)
	return st.commit()


static func _lathe_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	st.set_normal(na)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(a)
	st.set_normal(nb)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(b)
	st.set_normal(nc)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(c)


static func box(size: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var faces := [
		[Vector3.RIGHT, Vector3(1, 1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1)],
		[Vector3.LEFT, Vector3(-1, 1, -1), Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1)],
		[Vector3.UP, Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)],
		[Vector3.DOWN, Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1)],
		[Vector3.BACK, Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(-1, -1, 1), Vector3(1, -1, 1)],
		[Vector3.FORWARD, Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, -1)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var pts: Array = f.slice(1)
		var vs: Array = []
		for p in pts:
			vs.append(Vector3(p.x * h.x, p.y * h.y, p.z * h.z))
		_tri_plain(st, n, vs[0], vs[1], vs[2])
		_tri_plain(st, n, vs[0], vs[2], vs[3])
	return st.commit()


static func _tri_plain(st: SurfaceTool, n: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	for p in [a, b, c]:
		st.set_normal(n)
		st.set_uv(Vector2(p.x + 0.5, p.z + 0.5))
		st.add_vertex(p)


## Плоское кольцо в плоскости XZ; UV.x — радиальная координата 0..1.
static func ring(inner: float, outer: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in range(segments):
		var a0 := TAU * float(s) / segments
		var a1 := TAU * float(s + 1) / segments
		var i0 := Vector3(cos(a0) * inner, 0, sin(a0) * inner)
		var i1 := Vector3(cos(a1) * inner, 0, sin(a1) * inner)
		var o0 := Vector3(cos(a0) * outer, 0, sin(a0) * outer)
		var o1 := Vector3(cos(a1) * outer, 0, sin(a1) * outer)
		_ring_vert(st, i0, 0.0)
		_ring_vert(st, o0, 1.0)
		_ring_vert(st, o1, 1.0)
		_ring_vert(st, i0, 0.0)
		_ring_vert(st, o1, 1.0)
		_ring_vert(st, i1, 0.0)
	return st.commit()


static func _ring_vert(st: SurfaceTool, p: Vector3, t: float) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(t, 0.5))
	st.add_vertex(p)


## Неровный астероид/камень.
static func rock(radius: float, seed_value: int) -> ArrayMesh:
	var mesh := uv_sphere(radius, 10, 14)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var offsets: Array = []
	for i in range(verts.size()):
		offsets.append(rng.randf_range(0.75, 1.25))
	for i in range(verts.size()):
		verts[i] = verts[i] * offsets[i]
	arrays[Mesh.ARRAY_VERTEX] = verts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Рельеф с вершинными цветами биома (палитра по данным планеты).
## Возвращает [ArrayMesh, FastNoiseLite].
static func terrain(size: float, segments: int, height_scale: float, seed_value: int, palette: Dictionary = {}) -> Array:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.004
	noise.fractal_octaves = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / segments
	for i in range(segments):
		for j in range(segments):
			var x0 := -size * 0.5 + i * step
			var z0 := -size * 0.5 + j * step
			var x1 := x0 + step
			var z1 := z0 + step
			_terrain_vertex(st, noise, Vector3(x0, 0, z0), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x0, 0, z1), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x1, 0, z1), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x0, 0, z0), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x1, 0, z1), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x1, 0, z0), height_scale, palette)
	var mesh := st.commit()
	return [mesh, noise]


static func _terrain_vertex(st: SurfaceTool, noise: FastNoiseLite, p: Vector3, height_scale: float, palette: Dictionary) -> void:
	var h := noise.get_noise_2d(p.x, p.z) * height_scale
	p.y = h
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(p.x * 0.01, p.z * 0.01))
	var has_ocean: bool = palette.get("has_ocean", true)
	var ocean_deep: Color = palette.get("ocean_deep", Color(0.1, 0.25, 0.5))
	var ocean_shallow: Color = palette.get("ocean_shallow", Color(0.1, 0.4, 0.6))
	var land_low: Color = palette.get("land_low", Color(0.35, 0.45, 0.25))
	var land_high: Color = palette.get("land_high", Color(0.5, 0.45, 0.4))
	var mountain: Color = palette.get("mountain", Color(0.75, 0.75, 0.78))
	var c: Color
	if has_ocean and h < 0.0:
		c = ocean_shallow if h > -height_scale * 0.25 else ocean_deep
	elif h > height_scale * 0.45:
		c = mountain
	elif h > height_scale * 0.2:
		c = land_high
	else:
		c = land_low
	st.set_color(c)
	st.add_vertex(p)


## Один чанк рельефа в глобальных координатах (для бесшовного мира).
static func terrain_chunk(noise: FastNoiseLite, origin: Vector2, size: float, segments: int, height_scale: float, palette: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / segments
	for i in range(segments):
		for j in range(segments):
			var x0 := origin.x + i * step
			var z0 := origin.y + j * step
			var x1 := x0 + step
			var z1 := z0 + step
			_terrain_vertex(st, noise, Vector3(x0, 0, z0), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x0, 0, z1), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x1, 0, z1), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x0, 0, z0), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x1, 0, z1), height_scale, palette)
			_terrain_vertex(st, noise, Vector3(x1, 0, z0), height_scale, palette)
	return st.commit()


static func height_at(noise: FastNoiseLite, x: float, z: float, height_scale: float) -> float:
	return noise.get_noise_2d(x, z) * height_scale


static func _mesh_instance(mesh: Mesh, mat: Material, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.name = node_name
	return mi


## Корабль из цилиндра-фюзеляжа, носа и крыльев.
static func make_ship() -> Node3D:
	var root := Node3D.new()
	root.name = "Ship"
	var hull := _mesh_instance(cylinder(0.8, 4.0, 20), material(Color(0.75, 0.78, 0.85), 0.7, 0.35), "Hull")
	hull.rotation_degrees.x = 90.0
	root.add_child(hull)
	var nose := _mesh_instance(cone(0.8, 1.6, 20), material(Color(0.9, 0.3, 0.25), 0.4, 0.4), "Nose")
	nose.rotation_degrees.x = -90.0
	nose.position = Vector3(0, 0, -2.8)
	root.add_child(nose)
	for side in [-1.0, 1.0]:
		var wing := _mesh_instance(box(Vector3(2.2, 0.12, 1.2)), material(Color(0.4, 0.45, 0.55), 0.6, 0.4), "Wing")
		wing.position = Vector3(side * 1.4, 0, 1.0)
		wing.rotation_degrees.z = side * -12.0
		root.add_child(wing)
	var engine := _mesh_instance(cylinder(0.45, 0.8, 16), emissive_material(Color(0.3, 0.6, 1.0), 3.0), "EngineGlow")
	engine.rotation_degrees.x = 90.0
	engine.position = Vector3(0, 0, 2.3)
	root.add_child(engine)
	return root


## Ракета из выбранных модулей, собирается снизу вверх, основание в y=0.
static func make_rocket(modules: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Rocket"
	var y := 0.0
	var body_mat := material(Color(0.82, 0.84, 0.88), 0.6, 0.35)
	var accent_mat := material(Color(0.85, 0.35, 0.2), 0.3, 0.5)
	# Двигатели всегда в основании, если есть.
	var engines := 0
	for t in modules:
		if t == "engine":
			engines += 1
	if engines > 0:
		for i in range(engines):
			var nozzle := _mesh_instance(cone(0.55, 1.2, 16), material(Color(0.25, 0.25, 0.3), 0.8, 0.3), "Nozzle")
			nozzle.rotation_degrees.x = 180.0
			nozzle.position = Vector3((i - (engines - 1) * 0.5) * 1.3, 0.6, 0)
			root.add_child(nozzle)
		y = 1.2
	for t in modules:
		match t:
			"engine":
				var blk := _mesh_instance(cylinder(0.5, 0.8, 16), material(Color(0.3, 0.3, 0.35), 0.8, 0.3), "Engine")
				blk.position = Vector3(0, y + 0.4, 0)
				root.add_child(blk)
				y += 0.8
			"tank":
				var tank := _mesh_instance(cylinder(0.7, 2.4, 20), body_mat, "Tank")
				tank.position = Vector3(0, y + 1.2, 0)
				root.add_child(tank)
				var band := _mesh_instance(cylinder(0.72, 0.25, 20), accent_mat, "Band")
				band.position = Vector3(0, y + 1.2, 0)
				root.add_child(band)
				y += 2.4
			"capsule":
				var cap := _mesh_instance(cylinder(0.7, 1.0, 20), body_mat, "Capsule")
				cap.position = Vector3(0, y + 0.5, 0)
				root.add_child(cap)
				var top := _mesh_instance(cone(0.7, 1.0, 20), accent_mat, "CapsuleTop")
				top.position = Vector3(0, y + 1.5, 0)
				root.add_child(top)
				y += 2.0
			"fins":
				for k in range(4):
					var fin := _mesh_instance(box(Vector3(0.1, 1.2, 0.9)), accent_mat, "Fin")
					var ang := TAU * k / 4.0
					fin.position = Vector3(cos(ang) * 0.85, 1.8, sin(ang) * 0.85)
					fin.rotation_degrees.y = rad_to_deg(ang)
					root.add_child(fin)
	if modules.is_empty():
		var cap := _mesh_instance(cone(0.7, 2.0, 20), body_mat, "Empty")
		cap.position = Vector3(0, 1.0, 0)
		root.add_child(cap)
	return root


## Космический корабль в стиле Interstellar: удлинённый корпус,
## блок двигателей, радиаторы, иллюминатор. Нос направлен в -Z.
static func make_spaceship() -> Node3D:
	var root := Node3D.new()
	root.name = "Spaceship"
	var hull_mat := material(Color(0.62, 0.64, 0.7), 0.7, 0.3)
	var dark_mat := material(Color(0.2, 0.21, 0.24), 0.8, 0.3)
	var radiator_mat := material(Color(0.25, 0.3, 0.4), 0.6, 0.4)

	var hull := _mesh_instance(cylinder(0.6, 6.0, 24), hull_mat, "Hull")
	hull.rotation_degrees.x = 90.0
	root.add_child(hull)

	var nose := _mesh_instance(cone(0.6, 1.5, 24), hull_mat, "Nose")
	nose.rotation_degrees.x = -90.0
	nose.position = Vector3(0, 0, -3.75)
	root.add_child(nose)

	for x in [-0.35, 0.0, 0.35]:
		var bell := _mesh_instance(cone(0.28, 1.0, 16), dark_mat, "EngineBell")
		bell.rotation_degrees.x = -90.0
		bell.position = Vector3(x, 0, 3.5)
		root.add_child(bell)

	for side in [-1.0, 1.0]:
		var radiator := _mesh_instance(box(Vector3(0.05, 1.5, 2.5)), radiator_mat, "Radiator")
		radiator.position = Vector3(side * 1.2, 0, 1.0)
		root.add_child(radiator)
		var strut := _mesh_instance(box(Vector3(0.6, 0.08, 0.08)), dark_mat, "Strut")
		strut.position = Vector3(side * 0.85, 0, 1.0)
		root.add_child(strut)

	var cockpit := _mesh_instance(box(Vector3(0.5, 0.25, 0.4)), emissive_material(Color(0.4, 0.7, 1.0), 2.0), "Cockpit")
	cockpit.position = Vector3(0, 0.5, -2.4)
	root.add_child(cockpit)
	return root


static func make_tree(seed_value: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var h := rng.randf_range(2.5, 5.0)
	var trunk := _mesh_instance(cylinder(0.18, h * 0.5, 8), material(Color(0.35, 0.22, 0.12), 0.0, 1.0), "Trunk")
	trunk.position.y = h * 0.25
	root.add_child(trunk)
	for i in range(2):
		var foliage := _mesh_instance(cone(1.3 - i * 0.4, h * 0.6, 10), material(Color(0.15, 0.45, 0.2), 0.0, 0.9), "Foliage")
		foliage.position.y = h * 0.5 + i * h * 0.25
		root.add_child(foliage)
	return root


static func make_crystal(seed_value: int, color := Color(0.4, 0.9, 1.0)) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(3):
		var c := _mesh_instance(cone(0.25, rng.randf_range(0.8, 1.6), 5), emissive_material(color, 2.5), "Crystal")
		c.position = Vector3(rng.randf_range(-0.4, 0.4), 0.5, rng.randf_range(-0.4, 0.4))
		c.rotation_degrees = Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 360), rng.randf_range(-20, 20))
		root.add_child(c)
	return root
