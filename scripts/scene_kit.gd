class_name SceneKit
extends RefCounted
## Общие построители сцен: космос-окружение со шейдерным небом, солнце,
## планета (кубосфера + атмосфера + облака + кольца), поля туманностей.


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


static func planet_node(data: Dictionary, radius: float, seg: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Planet"
	var base: Color = data.get("color", Color(0.3, 0.5, 0.9))

	var surface := MeshInstance3D.new()
	surface.name = "Surface"
	surface.mesh = MeshFactory.cube_sphere(radius, seg)
	var surface_mat := MeshFactory.shader_material(load("res://shaders/planet_surface.gdshader"), {
		"deep_ocean": Color(base.r * 0.25, base.g * 0.3, base.b * 0.6),
		"shallow_ocean": Color(base.r * 0.4, base.g * 0.5, base.b * 0.8),
		"land_low": base.darkened(0.25),
		"land_high": base.darkened(0.45),
		"noise_scale": 2.5,
	})
	surface.material_override = surface_mat
	root.add_child(surface)

	var clouds := MeshInstance3D.new()
	clouds.name = "Clouds"
	clouds.mesh = MeshFactory.cube_sphere(radius * 1.012, maxi(16, int(seg * 0.5)))
	clouds.material_override = MeshFactory.shader_material(load("res://shaders/clouds.gdshader"), {
		"coverage": 0.55,
	})
	root.add_child(clouds)

	var atmosphere := MeshInstance3D.new()
	atmosphere.name = "Atmosphere"
	atmosphere.mesh = MeshFactory.uv_sphere(radius * 1.06, 32, 48)
	atmosphere.material_override = MeshFactory.shader_material(load("res://shaders/atmosphere.gdshader"), {
		"atmosphere_color": Color(base.r + 0.25, base.g + 0.3, base.b + 0.35, 0.9),
		"power": 3.0,
		"intensity": 1.4,
	})
	root.add_child(atmosphere)

	if data.get("rings", false):
		var rings := MeshInstance3D.new()
		rings.name = "Rings"
		rings.mesh = MeshFactory.ring(radius * 1.35, radius * 2.4, 128)
		rings.material_override = MeshFactory.shader_material(load("res://shaders/rings.gdshader"))
		rings.rotation_degrees.x = 12.0
		root.add_child(rings)
		root.rotation_degrees.z = 18.0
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
		mat.set_shader_parameter("color_a", Color.from_hsv(rng.randf_range(0.55, 0.85), 0.6, 0.8))
		mat.set_shader_parameter("color_b", Color.from_hsv(rng.randf_range(0.5, 0.65), 0.5, 0.7))
		mat.set_shader_parameter("density", rng.randf_range(0.4, 0.9))
		quad.material_override = mat
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		quad.position = dir * rng.randf_range(min_distance, max_distance)
		quad.look_at_from_position(quad.position, Vector3.ZERO, Vector3.UP)
		root.add_child(quad)
	return root
