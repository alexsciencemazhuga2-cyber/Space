class_name SceneKit
extends RefCounted
## Построители сцен: космос-окружение, Солнце/звёзды, планета по реальным
## данным каталога (тип поверхности, пояса, кольца, наклон оси, облака),
## поля туманностей.


static func space_environment() -> WorldEnvironment:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/starfield.gdshader")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.55)
	env.ambient_light_energy = 0.4
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.ssao_enabled = false
	env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	return we


static func sun() -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.light_color = Color(1.0, 0.96, 0.88)
	light.light_energy = 1.4
	light.shadow_enabled = true
	light.rotation_degrees = Vector3(-35, -30, 0)
	return light


## Направление «на звезду» в мировых координатах для шейдера планеты.
static func sun_direction(light: DirectionalLight3D) -> Vector3:
	return light.global_transform.basis.z.normalized()


static func planet_node(data: Dictionary, radius: float, seg: int, sun_dir := Vector3(0, 0.5, 1)) -> Node3D:
	var root := Node3D.new()
	root.name = "Planet"
	var base: Color = data.get("color", Color(0.3, 0.5, 0.9))
	var gas := UniverseData.is_gas(data)

	var params := {
		"sun_direction": sun_dir,
		"night_lights": data.get("night_lights", false),
		"lava_glow": float(data.get("lava_glow", 0.0)),
	}
	if gas:
		params["gas_giant"] = true
		params["band_a"] = data.get("band_a", base.lightened(0.2))
		params["band_b"] = data.get("band_b", base.darkened(0.3))
		params["band_c"] = data.get("band_c", base.lightened(0.35))
		params["bands_freq"] = 22.0 if data["type"] == "gas" else 14.0
		params["spot"] = data.get("spot", false)
	else:
		params["deep_ocean"] = Color(base.r * 0.25, base.g * 0.3, base.b * 0.6)
		params["shallow_ocean"] = Color(base.r * 0.4, base.g * 0.5, base.b * 0.8)
		params["land_low"] = base.darkened(0.25)
		params["land_high"] = base.darkened(0.45)
		params["mountain"] = base.lightened(0.25)
		params["sea_level"] = float(data.get("sea", 0.42))
		params["ice_latitude"] = float(data.get("ice_lat", 0.78))
		if data["type"] == "lava":
			params["land_low"] = Color(0.15, 0.05, 0.02)
			params["land_high"] = Color(0.5, 0.15, 0.05)
			params["mountain"] = Color(1.0, 0.5, 0.1)

	var surface := MeshInstance3D.new()
	surface.name = "Surface"
	surface.mesh = MeshFactory.cube_sphere(radius, seg)
	surface.material_override = MeshFactory.shader_material(load("res://shaders/planet_surface.gdshader"), params)
	root.add_child(surface)

	var cloud_amount := float(data.get("clouds", 0.0))
	if cloud_amount > 0.01 and not gas:
		var clouds := MeshInstance3D.new()
		clouds.name = "Clouds"
		clouds.mesh = MeshFactory.cube_sphere(radius * 1.012, maxi(16, int(seg * 0.5)))
		clouds.material_override = MeshFactory.shader_material(load("res://shaders/clouds.gdshader"), {
			"coverage": lerpf(0.75, 0.2, cloud_amount),
		})
		root.add_child(clouds)

	var atmo := float(data.get("atmo", 0.5))
	if atmo > 0.02:
		var atmosphere := MeshInstance3D.new()
		atmosphere.name = "Atmosphere"
		atmosphere.mesh = MeshFactory.uv_sphere(radius * 1.06, 32, 48)
		atmosphere.material_override = MeshFactory.shader_material(load("res://shaders/atmosphere.gdshader"), {
			"atmosphere_color": Color(minf(base.r + 0.25, 1.0), minf(base.g + 0.3, 1.0), minf(base.b + 0.35, 1.0), 0.9),
			"power": 3.0,
			"intensity": atmo * 1.6,
		})
		root.add_child(atmosphere)

	if data.has("rings"):
		var rd: Dictionary = data["rings"]
		var rings := MeshInstance3D.new()
		rings.name = "Rings"
		rings.mesh = MeshFactory.ring(radius * float(rd["inner"]), radius * float(rd["outer"]), 128)
		rings.material_override = MeshFactory.shader_material(load("res://shaders/rings.gdshader"), {
			"color_a": rd.get("color_a", Color(0.75, 0.68, 0.55)),
			"color_b": rd.get("color_b", Color(0.45, 0.4, 0.35)),
			"opacity": float(rd.get("opacity", 0.85)),
		})
		rings.rotation_degrees.x = 12.0
		root.add_child(rings)

	# Наклон оси вращения (Уран — 98°).
	root.rotation_degrees.z = float(data.get("tilt", 0.0))
	return root


## Звезда/Солнце: яркое ядро + гало.
static func star_node(data: Dictionary, radius: float) -> Node3D:
	var root := Node3D.new()
	var color: Color = data.get("color", Color(1, 0.95, 0.8))
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	core.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color.lightened(0.4)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	core.material_override = mat
	root.add_child(core)
	var halo := MeshInstance3D.new()
	halo.mesh = MeshFactory.uv_sphere(radius * 1.8, 24, 32)
	halo.material_override = MeshFactory.shader_material(load("res://shaders/atmosphere.gdshader"), {
		"atmosphere_color": Color(color.r, color.g, color.b, 0.9),
		"power": 2.0,
		"intensity": 2.5,
	})
	root.add_child(halo)
	return root


static func nebula_field(count: int, min_distance: float, max_distance: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Nebulae"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in range(count):
		var quad := MeshInstance3D.new()
		var q := QuadMesh.new()
		var size := rng.randf_range(600.0, 1600.0)
		q.size = Vector2(size, size)
		quad.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/nebula.gdshader")
		# Туманности почти незаметны: космос остаётся глубоко чёрным.
		mat.set_shader_parameter("color_a", Color(0.04, 0.05, 0.09))
		mat.set_shader_parameter("color_b", Color(0.02, 0.03, 0.06))
		mat.set_shader_parameter("density", rng.randf_range(0.04, 0.12))
		quad.material_override = mat
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		quad.position = dir * rng.randf_range(min_distance, max_distance)
		quad.look_at_from_position(quad.position, Vector3.ZERO, Vector3.UP)
		root.add_child(quad)
	return root
