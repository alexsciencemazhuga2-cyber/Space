extends Node3D
## Летаемая Солнечная система: взлёт с Земли, реальные орбиты планет
## (масштаб 1 а.е. = 60 ед.), гравитация Солнца и планет, космический
## корабль 6DoF, посадка на планеты (первое лицо), выход в межзвёздное
## пространство через каталог NASA.

const AU_SCALE := 60.0
const SUN_MU := 2.0e4
const SHIP_ACCEL := 80.0

var _planets: Array = []
var _ship: Node3D
var _camera: Camera3D
var _velocity := Vector3.ZERO
var _throttle := 0.0
var _left_joy: TouchJoystick
var _right_joy: TouchJoystick
var _sim_time := 0.0
var _speed_label: Label
var _near_label: Label
var _message_label: Label
var _message_time := 0.0


func _ready() -> void:
	var world_env := SceneKit.space_environment()
	add_child(world_env)
	Game.apply_quality(world_env)
	add_child(SceneKit.nebula_field(6, 1500.0, 4000.0))

	var sun := SceneKit.star_node(UniverseData.STARS[0], 12.0)
	add_child(sun)
	var light := SceneKit.sun()
	add_child(light)

	_build_planets()
	_build_ship()
	_build_camera()
	_build_ui()


func _build_planets() -> void:
	for i in range(mini(9, UniverseData.PLANETS.size())):
		var data: Dictionary = UniverseData.PLANETS[i]
		var au := float(data["au"])
		var orbit_r := au * AU_SCALE
		var period := maxf(float(data["year_d"]), 1.0)
		var omega := TAU / (period * 0.25)
		var angle0 := float(i) * 2.39996
		var r_vis := clampf(3.0 + 4.0 * sqrt(float(data["radius"])), 3.0, 40.0)
		var node := SceneKit.planet_node(data, r_vis, 24, Vector3(0, 0, 1))
		add_child(node)
		var surface_mat := (node.get_node("Surface").material_override as ShaderMaterial)
		var mu := 9.8 * float(data["gravity"]) * r_vis * r_vis
		_planets.append({
			"data": data, "index": i, "node": node, "mat": surface_mat,
			"orbit_r": orbit_r, "omega": omega, "angle0": angle0,
			"r_vis": r_vis, "mu": mu, "pos": Vector3.ZERO,
		})


func _build_ship() -> void:
	_ship = MeshFactory.make_spaceship()
	add_child(_ship)
	var earth: Dictionary = _planets[2]
	_ship.position = earth["pos"] + Vector3(0, earth["r_vis"] * 4.0, earth["r_vis"] * 2.0)
	_velocity = Vector3(20, 0, 0)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.far = 10000.0
	_camera.current = true
	add_child(_camera)
	_update_camera()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_speed_label = _label(layer, Vector2(16, 12), 18)
	_near_label = _label(layer, Vector2(16, 38), 18)
	_message_label = _label(layer, Vector2(16, 64), 20)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))

	var row := HBoxContainer.new()
	row.position = Vector2(16, 96)
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)
	row.add_child(_button("Посадка", _on_land_pressed))
	row.add_child(_button("Взлёт с Земли", _on_takeoff_earth))
	row.add_child(_button("К Земле", _on_earth))
	row.add_child(_button("Межзвёздный полёт", _on_deep))
	row.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))

	_left_joy = TouchJoystick.new()
	_left_joy.position = Vector2(30, 648 - 190)
	_left_joy.size = Vector2(160, 160)
	layer.add_child(_left_joy)
	_right_joy = TouchJoystick.new()
	_right_joy.position = Vector2(1152 - 190, 648 - 190)
	_right_joy.size = Vector2(160, 160)
	layer.add_child(_right_joy)


func _label(layer: CanvasLayer, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	layer.add_child(l)
	return l


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 44)
	b.pressed.connect(action)
	return b


func _message(text: String) -> void:
	_message_label.text = text
	_message_time = 5.0


func _process(delta: float) -> void:
	_sim_time += delta

	for p in _planets:
		var angle: float = p["angle0"] + _sim_time * p["omega"]
		var pos := Vector3(cos(angle) * p["orbit_r"], 0, sin(angle) * p["orbit_r"])
		p["pos"] = pos
		p["node"].position = pos
		p["mat"].set_shader_parameter("sun_direction", (-pos).normalized())

	_read_controls(delta)

	var to_sun: Vector3 = -_ship.position
	var dist_sun := maxf(to_sun.length(), 1.0)
	var accel := to_sun.normalized() * (SUN_MU / (dist_sun * dist_sun))
	var nearest: Dictionary = {}
	var nearest_d := INF
	for p in _planets:
		var to_p: Vector3 = p["pos"] - _ship.position
		var d := to_p.length()
		if d < nearest_d:
			nearest_d = d
			nearest = p
		if d < p["r_vis"] * 10.0 and d > 0.01:
			accel += to_p.normalized() * (p["mu"] / (d * d))

	var thrust_dir := -_ship.global_transform.basis.z
	accel += thrust_dir * (_throttle * SHIP_ACCEL)
	_velocity += accel * delta
	_ship.position += _velocity * delta

	_update_camera()
	_update_hud(nearest, nearest_d)
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


func _read_controls(delta: float) -> void:
	var joy_left: Vector2 = _left_joy.value if _left_joy != null else Vector2.ZERO
	var joy_right: Vector2 = _right_joy.value if _right_joy != null else Vector2.ZERO
	_ship.rotate_object_local(Vector3.RIGHT, -joy_left.y * 1.2 * delta)
	_ship.rotate_object_local(Vector3.UP, -joy_left.x * 1.2 * delta)
	_ship.rotate_object_local(Vector3.FORWARD, -joy_right.x * 1.5 * delta)
	_throttle = clampf(_throttle - joy_right.y * delta * 0.7, 0.0, 1.0)

	var pitch := 0.0
	var yaw := 0.0
	var roll := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		pitch -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		pitch += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		yaw -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		yaw += 1.0
	if Input.is_physical_key_pressed(KEY_Q):
		roll -= 1.0
	if Input.is_physical_key_pressed(KEY_E):
		roll += 1.0
	if pitch != 0.0 or yaw != 0.0 or roll != 0.0:
		_ship.rotate_object_local(Vector3.RIGHT, pitch * 1.2 * delta)
		_ship.rotate_object_local(Vector3.UP, -yaw * 1.2 * delta)
		_ship.rotate_object_local(Vector3.FORWARD, roll * 1.5 * delta)
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_throttle = minf(1.0, _throttle + delta * 0.7)
	if Input.is_physical_key_pressed(KEY_CTRL):
		_throttle = maxf(0.0, _throttle - delta * 0.7)


func _update_camera() -> void:
	_camera.position = _ship.position + _ship.global_transform.basis.z * 20.0 + _ship.global_transform.basis.y * 5.0
	_camera.look_at(_ship.position, Vector3.UP)


func _update_hud(nearest: Dictionary, nearest_d: float) -> void:
	_speed_label.text = "Скорость: %d м/с   Тяга: %d%%" % [int(_velocity.length()), int(_throttle * 100.0)]
	if nearest.is_empty():
		return
	var data: Dictionary = nearest["data"]
	var dist_text := "%d км" % int(nearest_d / 1000.0) if nearest_d >= 1000.0 else "%d м" % int(nearest_d)
	var can_land: bool = UniverseData.is_landable(data) and nearest_d < float(nearest["r_vis"]) * 2.0
	_near_label.text = "Ближайшая: %s · %s%s" % [data["name"], dist_text, " · посадка доступна" if can_land else ""]


func _nearest_planet() -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_d := INF
	for p in _planets:
		var d: float = p["pos"].distance_to(_ship.position)
		if d < nearest_d:
			nearest_d = d
			nearest = p
	return nearest


func _on_land_pressed() -> void:
	var p := _nearest_planet()
	if p.is_empty():
		return
	var data: Dictionary = p["data"]
	var d: float = p["pos"].distance_to(_ship.position)
	if not UniverseData.is_landable(data):
		_message("Газовый гигант — посадка невозможна.")
		return
	if d > p["r_vis"] * 2.0 or _velocity.length() > 100.0:
		_message("Подлетите ближе и замедлитесь для посадки.")
		return
	Game.current_star = data["star"]
	Game.current_planet = p["index"]
	Game.launch_mode = "orbit"
	get_tree().change_scene_to_file("res://scenes/planet.tscn")


func _on_takeoff_earth() -> void:
	var earth: Dictionary = _planets[2]
	if earth["pos"].distance_to(_ship.position) > earth["r_vis"] * 3.0:
		_message("Подлетите к Земле для взлёта с поверхности.")
		return
	Game.current_star = "sun"
	Game.current_planet = 2
	Game.launch_mode = "launch"
	get_tree().change_scene_to_file("res://scenes/flight.tscn")


func _on_earth() -> void:
	var earth: Dictionary = _planets[2]
	_ship.position = earth["pos"] + Vector3(0, earth["r_vis"] * 4.0, earth["r_vis"] * 2.0)
	_velocity = Vector3(20, 0, 0)
	_message("Курс на Землю.")


func _on_deep() -> void:
	get_tree().change_scene_to_file("res://scenes/galaxy.tscn")
