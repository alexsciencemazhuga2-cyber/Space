extends Node3D
## Карта видимой вселенной: процедурный Млечный Путь (спиральные рукава,
## ядро), каталог звёзд с реальными расстояниями и внегалактические
## объекты. Выбор звезды → планеты системы → полёт.

var _camera_rig: Node3D
var _planet_box: VBoxContainer
var _star_box: VBoxContainer
var _search: LineEdit
var _info_label: Label
var _selected_star := "sun"
var _sorted_stars: Array = []


func _ready() -> void:
	var world_env := SceneKit.space_environment()
	add_child(world_env)
	Game.apply_quality(world_env)
	add_child(SceneKit.nebula_field(6, 800.0, 2000.0))
	_build_milky_way()
	_build_catalog_stars()
	_build_galaxies()

	_camera_rig = Node3D.new()
	add_child(_camera_rig)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 230, 340)
	camera.fov = 60.0
	camera.current = true
	_camera_rig.add_child(camera)
	_camera_rig.look_at_from_position(Vector3(0, 230, 340), Vector3.ZERO, Vector3.UP)

	_sorted_stars = UniverseData.all_stars()
	_sorted_stars.sort_custom(func(a, b): return _star_key(a) < _star_key(b))
	_build_ui()
	_select_star("sun")


func _process(delta: float) -> void:
	_camera_rig.rotate_y(delta * 0.01)


func _star_key(star: Dictionary) -> float:
	if star["id"] == "sun":
		return -1.0
	var ly := float(star["ly"])
	return ly if ly > 0.0 else 1.0e12


func _build_milky_way() -> void:
	var count: int = [2500, 6000, 12000][Game.quality]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	mm.mesh = quad
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240517
	for i in range(count):
		var pos: Vector3
		var col: Color
		if rng.randf() < 0.22:
			# Ядро-балдж.
			pos = Vector3(rng.randfn(0, 18), rng.randfn(0, 10), rng.randfn(0, 18))
			col = Color(1.0, 0.85, 0.6).lerp(Color.WHITE, rng.randf() * 0.5)
		else:
			# Спиральные рукава.
			var arm := i % 4
			var r := sqrt(rng.randf()) * 260.0
			var theta := arm * TAU / 4.0 + r * 0.02 + rng.randf_range(-0.28, 0.28)
			pos = Vector3(cos(theta) * r, rng.randfn(0, 4.0 + 8.0 * (1.0 - r / 300.0)), sin(theta) * r)
			var t := rng.randf()
			col = Color(0.75, 0.85, 1.0).lerp(Color(1.0, 0.85, 0.65), t)
		col.a = rng.randf_range(0.5, 1.0)
		var s := rng.randf_range(0.5, 1.8)
		var xform := Transform3D(Basis.from_scale(Vector3.ONE * s), pos)
		mm.set_instance_transform(i, xform)
		mm.set_instance_color(i, col)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)

	var core := SceneKit.star_node({"color": Color(1.0, 0.85, 0.6)}, 22.0)
	add_child(core)


func _build_catalog_stars() -> void:
	for i in range(UniverseData.STARS.size()):
		var star: Dictionary = UniverseData.STARS[i]
		var angle := float(i) * 2.4
		var r := 140.0 if star["id"] == "sun" else clampf(60.0 + log(float(star["ly"]) + 1.0) * 42.0, 60.0, 250.0)
		var pos := Vector3(cos(angle) * r, rng_height(i), sin(angle) * r)
		var node := SceneKit.star_node(star, 2.5 + float(star["radius_sun"]) * 2.0)
		node.position = pos
		add_child(node)
		var label := Label3D.new()
		label.text = "%s\n%.1f св. лет" % [star["name"], float(star["ly"])]
		label.font_size = 40
		label.pixel_size = 0.01
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = pos + Vector3(0, 8, 0)
		add_child(label)


func rng_height(i: int) -> float:
	return sin(float(i) * 12.9898) * 6.0


func _build_galaxies() -> void:
	for i in range(UniverseData.GALAXIES.size()):
		var g: Dictionary = UniverseData.GALAXIES[i]
		if float(g["ly"]) <= 0.0:
			continue  # Млечный Путь — мы внутри него
		var angle := float(i) * 1.7 + 0.5
		var dist := 650.0 + i * 180.0
		var pos := Vector3(cos(angle) * dist, sin(angle * 2.0) * 120.0, sin(angle) * dist)
		var quad := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(260, 160)
		quad.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/nebula.gdshader")
		mat.set_shader_parameter("color_a", Color(0.5, 0.4, 0.8))
		mat.set_shader_parameter("color_b", Color(0.3, 0.5, 0.8))
		mat.set_shader_parameter("density", 1.2)
		quad.material_override = mat
		quad.position = pos
		quad.look_at_from_position(pos, Vector3.ZERO, Vector3.UP)
		add_child(quad)
		var label := Label3D.new()
		label.text = "%s\n%s · %.1f млн св. лет" % [g["name"], g["type"], float(g["ly"]) / 1000000.0]
		label.font_size = 40
		label.pixel_size = 0.02
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = pos + Vector3(0, 100, 0)
		add_child(label)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(330, 0)
	panel.add_theme_constant_override("separation", 6)
	layer.add_child(panel)

	var title := Label.new()
	title.text = "Карта видимой вселенной"
	title.add_theme_font_size_override("font_size", 24)
	panel.add_child(title)

	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 16)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(330, 0)
	panel.add_child(_info_label)

	var star_title := Label.new()
	star_title.text = "Звёздные системы (полный каталог NASA):"
	panel.add_child(star_title)
	_search = LineEdit.new()
	_search.placeholder_text = "Поиск звезды по названию…"
	_search.text_changed.connect(_on_search)
	panel.add_child(_search)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 330)
	panel.add_child(scroll)
	_star_box = VBoxContainer.new()
	_star_box.custom_minimum_size = Vector2(310, 0)
	scroll.add_child(_star_box)
	_refresh_star_list()

	panel.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))

	_planet_box = VBoxContainer.new()
	_planet_box.position = Vector2(1152 - 360, 16)
	_planet_box.custom_minimum_size = Vector2(340, 0)
	_planet_box.add_theme_constant_override("separation", 6)
	layer.add_child(_planet_box)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b


func _on_search(_new_text: String) -> void:
	_refresh_star_list()


func _refresh_star_list() -> void:
	for c in _star_box.get_children():
		c.queue_free()
	var query := _search.text.strip_edges().to_lower()
	var shown := 0
	for star in _sorted_stars:
		if shown >= 60:
			break
		var ly := float(star["ly"])
		if query.is_empty():
			if ly <= 0.0 and star["id"] != "sun":
				continue  # без расстояния: ближайшие, остальные — поиском
		elif not star["name"].to_lower().contains(query):
			continue
		var b := Button.new()
		var dist: String = ("%.1f св. лет" % ly) if ly > 0.0 else "расстояние н/д"
		b.text = "%s · %s" % [star["name"], dist]
		b.pressed.connect(_select_star.bind(star["id"]))
		_star_box.add_child(b)
		shown += 1


func _select_star(star_id: String) -> void:
	_selected_star = star_id
	var star := UniverseData.star_by_id(star_id)
	var dist: String = ("%.1f св. лет" % float(star["ly"])) if float(star["ly"]) > 0.0 else "расстояние н/д"
	_info_label.text = "%s\n%s · %s · T=%.0f K · R=%.2f R☉" % [
		star["name"], star["type"], dist, float(star["temp_k"]), float(star["radius_sun"])]
	for c in _planet_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "Планеты системы %s:" % star["name"]
	title.add_theme_font_size_override("font_size", 20)
	_planet_box.add_child(title)
	var indices := UniverseData.planets_of_star(star_id)
	if indices.is_empty():
		var none := Label.new()
		none.text = "В каталоге нет планет этой системы."
		_planet_box.add_child(none)
	for idx in indices:
		var p: Dictionary = UniverseData.PLANETS[idx]
		var b := Button.new()
		b.text = "%s · R=%.2f R⊕ · g=%.2f · T=%.0f°C" % [p["name"], float(p["radius"]), float(p["gravity"]), float(p["temp_c"])]
		b.pressed.connect(_on_planet_selected.bind(idx))
		_planet_box.add_child(b)


func _on_planet_selected(planet_index: int) -> void:
	Game.set_target(_selected_star, planet_index)
	Game.launch_mode = "orbit"
	get_tree().change_scene_to_file("res://scenes/flight.tscn")
