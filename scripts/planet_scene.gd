extends Node3D
## Сцена планеты: процедурный рельеф, биомы, ресурсы, выживание
## (кислород, температура, радиация), крафт, взлёт обратно в космос.

const TERRAIN_SIZE := 1200.0
const TERRAIN_HEIGHT := 40.0
const MOVE_SPEED := 9.0

var _noise: FastNoiseLite
var _player: Node3D
var _camera: Camera3D
var _cam_yaw := 0.0
var _cam_pitch := 0.35
var _left_joy: TouchJoystick
var _right_joy: TouchJoystick
var _oxygen_bar: ProgressBar
var _stats_label: Label
var _message_label: Label
var _message_time := 0.0
var _resources: Array = []  # [{node: Node3D, kind: String}]
var _game_over := false


func _ready() -> void:
	var data := Game.planet()
	Game.temperature = float(data["temp"])
	Game.radiation = float(data["rad"])

	_build_environment()
	_build_terrain(int(data["seed"]))
	_build_player()
	_build_scatter(int(data["seed"]))
	_build_ui(data)


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	var data := Game.planet()
	var base: Color = data["color"]
	sky_mat.sky_top_color = base.darkened(0.5)
	sky_mat.sky_horizon_color = base.lightened(0.35)
	sky_mat.ground_bottom_color = Color(0.05, 0.05, 0.08)
	sky_mat.ground_horizon_color = base.darkened(0.3)
	sky_mat.sun_angle_max = 20.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = Game.quality >= 1
	env.ssao_enabled = Game.quality >= 2
	env.fog_enabled = Game.quality >= 2
	env.fog_light_color = base.lightened(0.3)
	env.fog_density = 0.002
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.2
	sun.shadow_enabled = Game.quality >= 1
	add_child(sun)


func _build_terrain(seed_value: int) -> void:
	var result := MeshFactory.terrain(TERRAIN_SIZE, 48, TERRAIN_HEIGHT, seed_value)
	var mesh: ArrayMesh = result[0]
	_noise = result[1]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)


func _build_player() -> void:
	_player = Node3D.new()
	_player.name = "Lander"
	var craft: Node3D = MeshFactory.make_rocket(Game.rocket_modules) if not Game.rocket_modules.is_empty() else MeshFactory.make_ship()
	craft.scale = Vector3.ONE * 0.6
	_player.add_child(craft)
	_player.position = Vector3(0, _height(0, 0) + 1.0, 0)
	add_child(_player)

	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 65.0
	add_child(_camera)
	_update_camera()


func _build_scatter(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + 3
	var data := Game.planet()
	var fertile := float(data["temp"]) > -40.0 and float(data["rad"]) < 2.5
	for i in range(46):
		var kind := "metal"
		var node: Node3D
		var roll := rng.randf()
		if roll < 0.45:
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = MeshFactory.rock(rng.randf_range(0.6, 1.8), rng.randi())
			(node as MeshInstance3D).material_override = MeshFactory.material(Color(0.45, 0.42, 0.4), 0.6, 0.6)
		elif roll < 0.75:
			kind = "crystal"
			node = MeshFactory.make_crystal(rng.randi())
		elif fertile:
			kind = "tree"
			node = MeshFactory.make_tree(rng.randi())
		else:
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = MeshFactory.rock(rng.randf_range(0.5, 1.2), rng.randi())
			(node as MeshInstance3D).material_override = MeshFactory.material(Color(0.5, 0.45, 0.4), 0.2, 0.9)
		var angle := rng.randf_range(0, TAU)
		var dist := rng.randf_range(15.0, 520.0)
		var x := cos(angle) * dist
		var z := sin(angle) * dist
		node.position = Vector3(x, _height(x, z), z)
		add_child(node)
		if kind == "metal" or kind == "crystal":
			_resources.append({"node": node, "kind": kind})


func _build_ui(data: Dictionary) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var title := Label.new()
	title.text = "%s — %s" % [data["name"], data["type"]]
	title.position = Vector2(16, 12)
	title.add_theme_font_size_override("font_size", 22)
	layer.add_child(title)

	var desc := Label.new()
	desc.text = data["desc"]
	desc.position = Vector2(16, 44)
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9))
	layer.add_child(desc)

	_oxygen_bar = ProgressBar.new()
	_oxygen_bar.position = Vector2(16, 76)
	_oxygen_bar.size = Vector2(260, 24)
	_oxygen_bar.max_value = 100.0
	layer.add_child(_oxygen_bar)

	_stats_label = Label.new()
	_stats_label.position = Vector2(16, 106)
	_stats_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(_stats_label)

	_message_label = Label.new()
	_message_label.position = Vector2(16, 134)
	_message_label.add_theme_font_size_override("font_size", 19)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	layer.add_child(_message_label)

	var buttons := VBoxContainer.new()
	buttons.position = Vector2(16, 170)
	buttons.add_theme_constant_override("separation", 8)
	layer.add_child(buttons)
	buttons.add_child(_button("Собрать ресурс (рядом)", _collect_nearest))
	buttons.add_child(_button("Заправить O2 (баллон)", _on_refill))
	buttons.add_child(_button("Крафт O2 баллон (2 кристалла)", _on_craft_oxygen))
	buttons.add_child(_button("Крафт топливо (3 металла)", _on_craft_fuel))
	buttons.add_child(_button("Взлёт в космос (1 топливо)", _take_off))
	buttons.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))

	_left_joy = TouchJoystick.new()
	_left_joy.position = Vector2(30, 648 - 190)
	_left_joy.size = Vector2(160, 160)
	layer.add_child(_left_joy)

	_right_joy = TouchJoystick.new()
	_right_joy.position = Vector2(1152 - 190, 648 - 190)
	_right_joy.size = Vector2(160, 160)
	layer.add_child(_right_joy)

	var move_hint := Label.new()
	move_hint.text = "Движение"
	move_hint.position = Vector2(70, 648 - 220)
	layer.add_child(move_hint)
	var cam_hint := Label.new()
	cam_hint.text = "Камера"
	cam_hint.position = Vector2(1152 - 110, 648 - 220)
	layer.add_child(cam_hint)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 40)
	b.pressed.connect(action)
	return b


func _message(text: String) -> void:
	_message_label.text = text
	_message_time = 4.0


func _height(x: float, z: float) -> float:
	return MeshFactory.height_at(_noise, x, z, TERRAIN_HEIGHT)


func _process(delta: float) -> void:
	if _game_over:
		return

	var move: Vector2 = _left_joy.value if _left_joy != null else Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		move.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		move.x += 1.0
	move = move.limit_length(1.0)

	# Движение относительно направления камеры.
	var forward := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	var right := Vector3(forward.z, 0, -forward.x)
	_player.position += (forward * -move.y + right * move.x) * MOVE_SPEED * delta
	_player.position.x = clampf(_player.position.x, -TERRAIN_SIZE * 0.45, TERRAIN_SIZE * 0.45)
	_player.position.z = clampf(_player.position.z, -TERRAIN_SIZE * 0.45, TERRAIN_SIZE * 0.45)
	_player.position.y = _height(_player.position.x, _player.position.z) + 1.0

	var cam_move: Vector2 = _right_joy.value if _right_joy != null else Vector2.ZERO
	_cam_yaw -= cam_move.x * delta * 1.5
	_cam_pitch = clampf(_cam_pitch + cam_move.y * delta, -0.2, 1.2)
	_update_camera()

	# Выживание: радиация ускоряет расход кислорода.
	var drain := 0.25 + Game.radiation * 0.12
	Game.oxygen = maxf(0.0, Game.oxygen - drain * delta)
	if Game.oxygen <= 0.0 and not _game_over:
		_game_over = true
		_message("Кислород кончился! Эвакуация на орбиту, O2 = 25%.")
		Game.oxygen = 25.0
		await get_tree().create_timer(2.5).timeout
		get_tree().change_scene_to_file("res://scenes/flight.tscn")

	_update_hud()
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


func _update_camera() -> void:
	var offset := Vector3(
		sin(_cam_yaw) * cos(_cam_pitch),
		sin(_cam_pitch),
		cos(_cam_yaw) * cos(_cam_pitch)
	) * 14.0
	_camera.position = _player.position + offset + Vector3(0, 2, 0)
	_camera.look_at(_player.position + Vector3(0, 1, 0), Vector3.UP)


func _update_hud() -> void:
	_oxygen_bar.value = Game.oxygen
	_stats_label.text = "O2: %d%%   T: %.0f°C   Радиация: %.1f мЗв/сут\nМеталл: %d   Кристалл: %d   Топливо: %d   O2 баллонов: %d" % [
		int(Game.oxygen), Game.temperature, Game.radiation,
		Game.metal, Game.crystal, Game.fuel, Game.oxygen_canisters]


func _collect_nearest() -> void:
	var best: Dictionary = {}
	var best_dist := 7.0
	for r in _resources:
		var node: Node3D = r["node"]
		if not is_instance_valid(node):
			continue
		var d := node.position.distance_to(_player.position)
		if d < best_dist:
			best_dist = d
			best = r
	if best.is_empty():
		_message("Рядом нет ресурсов (нужно ближе 7 м).")
		return
	var node: Node3D = best["node"]
	Game.add_resource(best["kind"], 1)
	_message("Собрано: %s +1" % best["kind"])
	_resources.erase(best)
	node.queue_free()


func _on_refill() -> void:
	if not Game.refill_oxygen():
		_message("Нет баллонов или кислород полный. Крафт: 2 кристалла -> баллон.")


func _on_craft_oxygen() -> void:
	_message("О2 баллон создан." if Game.craft("oxygen") else "Не хватает кристаллов.")


func _on_craft_fuel() -> void:
	_message("Топливо создано." if Game.craft("fuel") else "Не хватает металла.")


func _take_off() -> void:
	if Game.fuel <= 0:
		_message("Нет топлива! Крафт: 3 металла -> 1 топливо.")
		return
	Game.fuel -= 1
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/flight.tscn")
