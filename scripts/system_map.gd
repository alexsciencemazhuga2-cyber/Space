extends Node3D
## Единая система: ВСЕ планеты каталога (Солнечная система + 6488 экзопланет
## NASA) обращаются вокруг одной звезды. Орбитальное движение считается
## на GPU в шейдере orrery_planet (MultiMesh + instance data), поэтому
## тысячи планет не нагружают CPU. Реальные периоды обращения и радиусы,
## логарифмическое масштабирование расстояний и размеров.

var _camera: Camera3D
var _mat: ShaderMaterial
var _sim_time := 0.0
var _cam_angle := 0.0
var _selected := -1

var _orb_r := PackedFloat32Array()
var _orb_speed := PackedFloat32Array()
var _orb_phase := PackedFloat32Array()
var _orb_size := PackedFloat32Array()

var _list_box: VBoxContainer
var _search: LineEdit
var _info_label: Label
var _default_indices: Array = []
var _picker_planets: Array = []


func _ready() -> void:
	var world_env := SceneKit.space_environment()
	add_child(world_env)
	Game.apply_quality(world_env)
	add_child(SceneKit.nebula_field(6, 800.0, 2000.0))

	var sun := SceneKit.star_node(UniverseData.STARS[0], 12.0)
	add_child(sun)

	_picker_planets = UniverseData.planets()
	_build_orrery()
	_build_orbit_lines()

	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 60.0
	add_child(_camera)
	_camera.position = Vector3(0, 140, 230)
	_camera.look_at(Vector3.ZERO, Vector3.UP)

	_build_default_indices()
	_build_ui()
	_select_planet(2)  # Земля


func _process(delta: float) -> void:
	_sim_time += delta
	if _mat:
		_mat.set_shader_parameter("sim_time", _sim_time)
	if _selected >= 0:
		var pos := _planet_pos(_selected)
		var size := _orb_size[_selected]
		var desired := pos + Vector3(1.0, 0.6, 1.0).normalized() * (size * 6.0 + 6.0)
		_camera.position = _camera.position.lerp(desired, clampf(delta * 2.0, 0.0, 1.0))
		_camera.look_at(pos, Vector3.UP)
	else:
		_cam_angle += delta * 0.03
		_camera.position = Vector3(cos(_cam_angle) * 230.0, 140.0, sin(_cam_angle) * 230.0)
		_camera.look_at(Vector3.ZERO, Vector3.UP)


static func orbit_radius(au: float) -> float:
	var norm := clampf((log(maxf(au, 0.001)) / log(10.0) + 3.0) / 4.5, 0.0, 1.0)
	return 35.0 + 95.0 * norm


func _build_orrery() -> void:
	var n := _picker_planets.size()
	_orb_r.resize(n)
	_orb_speed.resize(n)
	_orb_phase.resize(n)
	_orb_size.resize(n)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = true
	mm.mesh = MeshFactory.uv_sphere(1.0, 8, 12)
	mm.instance_count = n

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/orrery_planet.gdshader")

	for i in range(n):
		var p: Dictionary = _picker_planets[i]
		var au := float(p.get("au", 0.0))
		var r := orbit_radius(au)
		var period := maxf(float(p.get("year_d", 365.0)), 0.05)
		var speed := clampf(TAU / 60.0 * 365.25 / period, 0.004, 0.5)
		var phase := float(i) * 2.39996
		var size := clampf(0.5 + 2.2 * sqrt(float(p["radius"])), 0.5, 10.0)
		_orb_r[i] = r
		_orb_speed[i] = speed
		_orb_phase[i] = phase
		_orb_size[i] = size

		var c: Color = p.get("color", Color(0.6, 0.6, 0.6))
		var atmo := clampf(float(p.get("atmo", 0.3)), 0.0, 1.0)
		# RGB планеты — в диагональ базиса, атмосфера — в перевод.y
		# (читает шейдер через MODEL_MATRIX).
		var basis := Basis.from_scale(Vector3(maxf(c.r, 0.05), maxf(c.g, 0.05), maxf(c.b, 0.05)))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(0, atmo, 0)))
		mm.set_instance_custom_data(i, Color(r, speed, phase, size))

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat
	add_child(mmi)


func _build_orbit_lines() -> void:
	# Орбитальные линии только для планет Солнечной системы.
	for i in range(mini(9, _picker_planets.size())):
		var r := _orb_r[i]
		var mi := MeshInstance3D.new()
		mi.mesh = MeshFactory.ring(r - 0.12, r + 0.12, 128)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.6, 0.7, 0.9, 0.14)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		add_child(mi)


func _planet_pos(i: int) -> Vector3:
	var angle := _orb_phase[i] + _sim_time * _orb_speed[i]
	return Vector3(cos(angle) * _orb_r[i], sin(_orb_phase[i] * 13.0) * 3.0, sin(angle) * _orb_r[i])


func _build_default_indices() -> void:
	for i in range(mini(22, _picker_planets.size())):
		_default_indices.append(i)
	# Экзопланеты с известным расстоянием — по близости.
	var extra: Array = []
	for i in range(22, _picker_planets.size()):
		if float(_picker_planets[i].get("ly", 0.0)) > 0.0:
			extra.append(i)
	extra.sort_custom(func(a, b): return float(_picker_planets[a]["ly"]) < float(_picker_planets[b]["ly"]))
	for i in extra:
		if _default_indices.size() >= 60:
			break
		_default_indices.append(i)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(360, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.06, 0.82)
	style.border_color = Color(0.3, 0.5, 0.8, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Единая система"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Все %d планет каталога на одних орбитах вокруг звезды" % _picker_planets.size()
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(320, 0)
	box.add_child(subtitle)

	_search = LineEdit.new()
	_search.placeholder_text = "Поиск планеты…"
	_search.text_changed.connect(func(_t): _refresh_list())
	box.add_child(_search)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 280)
	box.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.custom_minimum_size = Vector2(310, 0)
	scroll.add_child(_list_box)
	_refresh_list()

	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 15)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(320, 0)
	box.add_child(_info_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_button("Обзор", _on_overview))
	row.add_child(_button("Полёт", _on_fly))
	row.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))
	box.add_child(row)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b


func _refresh_list() -> void:
	for c in _list_box.get_children():
		c.queue_free()
	var query := _search.text.strip_edges().to_lower()
	var indices: Array = []
	if query.is_empty():
		indices = _default_indices
	else:
		for i in range(_picker_planets.size()):
			if _picker_planets[i]["name"].to_lower().contains(query):
				indices.append(i)
			if indices.size() >= 60:
				break
	for idx in indices:
		var p: Dictionary = _picker_planets[idx]
		var b := Button.new()
		b.text = "%s · R=%.2f R⊕" % [p["name"], float(p["radius"])]
		b.pressed.connect(_select_planet.bind(idx))
		_list_box.add_child(b)


func _select_planet(idx: int) -> void:
	_selected = idx
	var p: Dictionary = _picker_planets[idx]
	var star := UniverseData.star_by_id(p["star"])
	var land := "посадочный мир" if UniverseData.is_landable(p) else "посадка невозможна"
	_info_label.text = "%s\n%s · звезда %s\nR=%.2f R⊕ · g=%.2f · T=%.0f°C · год %.1f сут\n%s\n%s" % [
		p["name"], p["type"], star["name"], float(p["radius"]), float(p["gravity"]),
		float(p["temp_c"]), float(p["year_d"]), land, p["desc"]]


func _on_overview() -> void:
	_selected = -1


func _on_fly() -> void:
	if _selected < 0:
		return
	var p: Dictionary = _picker_planets[_selected]
	Game.set_target(p["star"], _selected)
	Game.launch_mode = "orbit"
	get_tree().change_scene_to_file("res://scenes/flight.tscn")
