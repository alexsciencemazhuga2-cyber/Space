extends Node3D
## Сцена полёта: гравитация по реальным данным планеты (μ = g·R²),
## стадийная физика ракеты (расход топлива, масса, отделение стадий),
## факел двигателя и дым, сканирование, посадка, старт с поверхности.

const BASE_RADIUS := 600.0
const G_EARTH := 9.8

var _craft: Node3D
var _camera: Camera3D
var _velocity := Vector3.ZERO
var _throttle := 0.0
var _left_joy: TouchJoystick
var _right_joy: TouchJoystick
var _planet_node: Node3D
var _planet_radius := BASE_RADIUS
var _mu := 3.0e6
var _sun: DirectionalLight3D

var _has_rocket := false
var _stage := 0
var _fuel_kg := 0.0
var _flame: MeshInstance3D
var _smoke: CPUParticles3D

var _info_label: Label
var _speed_label: Label
var _alt_label: Label
var _throttle_label: Label
var _rocket_label: Label
var _message_label: Label
var _message_time := 0.0
var _scanned := false
var _landed := false


func _ready() -> void:
	var data := Game.planet()
	_planet_radius = BASE_RADIUS * float(data["radius"])
	_mu = G_EARTH * float(data["gravity"]) * _planet_radius * _planet_radius
	_has_rocket = Game.launch_mode == "launch" and not Game.rocket_design["stages"].is_empty()
	if _has_rocket:
		_stage = 0
		_fuel_kg = RocketFactory.stage_fuel(Game.rocket_design["stages"][0])

	var world_env := SceneKit.space_environment()
	add_child(world_env)
	Game.apply_quality(world_env)
	_sun = SceneKit.sun()
	_sun.light_color = Game.star()["color"]
	_sun.shadow_enabled = Game.quality >= 1
	add_child(_sun)

	var star_pos := SceneKit.sun_direction(_sun) * 6000.0
	var star := SceneKit.star_node(Game.star(), 140.0)
	star.position = star_pos
	add_child(star)
	add_child(SceneKit.nebula_field(8, 1500.0, 4000.0))

	var seg_base: int = [24, 48, 64][Game.quality]
	if UniverseData.is_landable(data):
		seg_base = mini(96, int(seg_base * 1.5))  # посадочные миры — детальнее
	_planet_node = SceneKit.planet_node(data, _planet_radius, seg_base, SceneKit.sun_direction(_sun))
	add_child(_planet_node)

	_build_craft()
	_build_camera()
	_build_ui()
	_start()


func _build_craft() -> void:
	if _has_rocket:
		_craft = Node3D.new()
		var model := RocketFactory.build(Game.rocket_design)
		model.rotation_degrees.x = -90.0  # нос +Y → вперёд -Z
		_craft.add_child(model)
		_build_engine_fx()
	else:
		_craft = MeshFactory.make_spaceship()
	add_child(_craft)


func _build_engine_fx() -> void:
	_flame = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	_flame.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.6, 0.2, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.55, 0.15)
	mat.emission_energy_multiplier = 5.0
	_flame.material_override = mat
	_flame.position = Vector3(0, 0, 1.6 if _has_rocket else 4.2)
	_craft.add_child(_flame)

	_smoke = CPUParticles3D.new()
	_smoke.amount = 48
	_smoke.lifetime = 2.5
	_smoke.direction = Vector3(0, 0, 1)
	_smoke.spread = 18.0
	_smoke.initial_velocity_min = 8.0
	_smoke.initial_velocity_max = 22.0
	_smoke.gravity = Vector3.ZERO
	_smoke.scale_amount_min = 0.6
	_smoke.scale_amount_max = 2.2
	_smoke.color = Color(0.75, 0.75, 0.78, 0.45)
	_smoke.position = Vector3(0, 0, 1.0 if _has_rocket else 4.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke_mat.albedo_color = Color(1, 1, 1, 0.5)
	quad.material = smoke_mat
	_smoke.mesh = quad
	_smoke.emitting = false
	_craft.add_child(_smoke)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.current = true
	add_child(_camera)
	_update_camera()


func _update_camera() -> void:
	if _craft == null:
		return
	if Game.launch_mode == "launch":
		_camera.position = _craft.position + Vector3(18, 8, 18)
	else:
		var height := 6.0
		if _has_rocket:
			height = RocketFactory.total_height(Game.rocket_design)
		var dist := height * 0.6 + 8.0
		_camera.position = _craft.position + _craft.global_transform.basis.z * dist + _craft.global_transform.basis.y * (height * 0.3 + 3.0)
	_camera.look_at(_craft.position, Vector3.UP)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_info_label = _label(layer, Vector2(16, 12), 17)
	_speed_label = _label(layer, Vector2(16, 36), 17)
	_alt_label = _label(layer, Vector2(16, 60), 17)
	_throttle_label = _label(layer, Vector2(16, 84), 17)
	_rocket_label = _label(layer, Vector2(16, 108), 17)

	_message_label = _label(layer, Vector2(16, 136), 20)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))

	var buttons := HBoxContainer.new()
	buttons.position = Vector2(16, 166)
	buttons.add_theme_constant_override("separation", 10)
	layer.add_child(buttons)
	buttons.add_child(_button("Скан", _scan))
	buttons.add_child(_button("Посадка", _on_land_pressed))
	buttons.add_child(_button("Стадия", _stage_up))

	var nav := HBoxContainer.new()
	nav.position = Vector2(16, 218)
	nav.add_theme_constant_override("separation", 10)
	layer.add_child(nav)
	nav.add_child(_button("Солнечная система", _on_solar))
	nav.add_child(_button("Глубокий космос", _on_deep))
	nav.add_child(_button("Верстак", func(): get_tree().change_scene_to_file("res://scenes/workshop.tscn")))
	nav.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))

	_left_joy = TouchJoystick.new()
	_left_joy.position = Vector2(30, 648 - 190)
	_left_joy.size = Vector2(160, 160)
	layer.add_child(_left_joy)

	_right_joy = TouchJoystick.new()
	_right_joy.position = Vector2(1152 - 190, 648 - 190)
	_right_joy.size = Vector2(160, 160)
	layer.add_child(_right_joy)

	var left_hint := Label.new()
	left_hint.text = "Курс"
	left_hint.position = Vector2(70, 648 - 220)
	layer.add_child(left_hint)
	var right_hint := Label.new()
	right_hint.text = "Крен / тяга"
	right_hint.position = Vector2(1152 - 150, 648 - 220)
	layer.add_child(right_hint)


func _label(layer: CanvasLayer, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	layer.add_child(l)
	return l


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.pressed.connect(action)
	return b


func _start() -> void:
	if Game.launch_mode == "launch" and UniverseData.is_landable(Game.planet()):
		# Старт с поверхности: ракета вертикально, скорость ноль.
		_craft.position = Vector3.UP * (_planet_radius + 2.0)
		_craft.look_at(_craft.position + Vector3.UP, Vector3.RIGHT)
		_velocity = Vector3.ZERO
		_message("Старт с %s. Тяга вверх, затем гравитационный поворот." % Game.planet()["name"])
	else:
		Game.launch_mode = "orbit"
		var start := Vector3(0, _planet_radius * 0.25, _planet_radius * 2.5)
		_craft.position = start
		var orbit_speed := sqrt(_mu / start.length())
		_velocity = Vector3(orbit_speed, 0, 0)
		_craft.look_at(start + _velocity, Vector3.UP)
		_message("Орбита %s. Тяга — правый джойстик." % Game.planet()["name"])
	_update_camera()


func _message(text: String) -> void:
	_message_label.text = text
	_message_time = 5.0


func _process(delta: float) -> void:
	if _landed:
		return
	_read_keyboard(delta)

	var joy_left: Vector2 = _left_joy.value if _left_joy != null else Vector2.ZERO
	var joy_right: Vector2 = _right_joy.value if _right_joy != null else Vector2.ZERO

	_craft.rotate_object_local(Vector3.RIGHT, -joy_left.y * 1.2 * delta)
	_craft.rotate_object_local(Vector3.UP, -joy_left.x * 1.2 * delta)
	_craft.rotate_object_local(Vector3.FORWARD, -joy_right.x * 1.5 * delta)
	_throttle = clampf(_throttle - joy_right.y * delta * 0.7, 0.0, 1.0)

	# Вращение планеты по реальной длине суток (0 — приливное захватывание).
	var day_h := absf(float(Game.planet()["day_h"]))
	if day_h > 0.01:
		_planet_node.rotate_y(delta * clampf(24.0 / day_h, 0.02, 4.0) * 0.05)

	var to_planet: Vector3 = -_craft.position
	var distance := maxf(to_planet.length(), 1.0)
	var altitude := distance - _planet_radius
	var gravity := to_planet.normalized() * (_mu / (distance * distance))

	var thrust_dir := -_craft.global_transform.basis.z
	var thrust := 0.0
	var mass := 1.0
	if _has_rocket:
		mass = _current_mass()
		var stages: Array = Game.rocket_design["stages"]
		if _stage < stages.size() and _fuel_kg > 0.0:
			thrust = RocketFactory.stage_thrust(stages[_stage]) * _throttle
			var isp := lerpf(RocketFactory.ENG_ISP_SEA, RocketFactory.ENG_ISP_VAC, clampf(altitude / (_planet_radius * 0.1), 0.0, 1.0))
			var burn := RocketFactory.stage_thrust(stages[_stage]) / (isp * RocketFactory.G0)
			_fuel_kg = maxf(0.0, _fuel_kg - burn * _throttle * delta)
			if _fuel_kg <= 0.0:
				_message("Топливо стадии кончилось. Отделите стадию (кнопка «Стадия» / X).")
		else:
			_throttle = 0.0
	else:
		mass = 1000.0
		thrust = _throttle * 40.0 * mass

	var accel := gravity + thrust_dir * (thrust / mass)
	_velocity += accel * delta
	_craft.position += _velocity * delta

	Game.oxygen = maxf(0.0, Game.oxygen - delta * 0.05)
	if Game.oxygen <= 0.0:
		Game.oxygen = 30.0
		_message("Аварийный запас кислорода!")

	_update_fx(delta)
	_update_camera()

	var speed := _velocity.length()
	if altitude < 3.0 and not _landed:
		if not UniverseData.is_landable(Game.planet()):
			_message("Газовый гигант — посадка невозможна.")
			_craft.position = _craft.position.normalized() * (_planet_radius * 1.05)
			_velocity = _velocity.bounce(to_planet.normalized()) * 0.5
		elif speed < 30.0:
			_land()
		else:
			_message("Жёсткая посадка! Сброс на орбиту, минус кислород.")
			Game.oxygen = maxf(10.0, Game.oxygen - 20.0)
			var start := _craft.position.normalized() * _planet_radius * 2.5
			_craft.position = start
			_velocity = start.normalized().cross(Vector3.UP).normalized() * sqrt(_mu / start.length())

	_update_hud(altitude, speed)
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


func _current_mass() -> float:
	var design: Dictionary = Game.rocket_design
	var stages: Array = design["stages"]
	if _stage >= stages.size():
		return RocketFactory.payload_mass(design)
	var m := RocketFactory.payload_mass(design)
	for j in range(_stage + 1, stages.size()):
		m += RocketFactory.stage_wet(stages[j])
	m += RocketFactory.stage_dry(stages[_stage]) + _fuel_kg
	return m


func _remaining_delta_v() -> float:
	var design: Dictionary = Game.rocket_design
	var stages: Array = design["stages"]
	if stages.is_empty() or _stage >= stages.size():
		return 0.0
	var dv := 0.0
	for j in range(_stage, stages.size()):
		if j == _stage:
			var m0 := RocketFactory.stage_dry(stages[j]) + _fuel_kg + RocketFactory.upper_wet(design, j)
			var m1 := m0 - _fuel_kg
			if _fuel_kg > 0.0 and m1 > 0.0:
				dv += RocketFactory.ENG_ISP_VAC * RocketFactory.G0 * log(m0 / m1)
		else:
			dv += RocketFactory.stage_delta_v(design, j)
	return dv


func _update_fx(delta: float) -> void:
	if _flame == null:
		return
	var active: bool = _throttle > 0.05 and _has_rocket and _stage < Game.rocket_design["stages"].size() and _fuel_kg > 0.0
	_flame.visible = active
	_smoke.emitting = active
	if active:
		var flicker := 0.8 + randf() * 0.5
		_flame.scale = Vector3(flicker, flicker, 1.5 + _throttle * 3.0 * flicker)


func _update_hud(altitude: float, speed: float) -> void:
	var data := Game.planet()
	var star := Game.star()
	var dist: String = ("%.1f св. лет" % float(star["ly"])) if float(star["ly"]) > 0.0 else "расстояние н/д"
	_info_label.text = "%s · %s · звезда %s (%s)" % [data["name"], data["type"], star["name"], dist]
	_speed_label.text = "Скорость: %d м/с" % int(speed)
	if altitude >= 1000.0:
		_alt_label.text = "Высота: %d км   g: %.2f g   T: %.0f°C" % [int(altitude / 1000.0), float(data["gravity"]), float(data["temp_c"])]
	else:
		_alt_label.text = "Высота: %d м   g: %.2f g   T: %.0f°C" % [int(altitude), float(data["gravity"]), float(data["temp_c"])]
	_throttle_label.text = "Тяга: %d%%   O2: %d%%   R⊕: %.2f   Год: %.0f сут" % [int(_throttle * 100.0), int(Game.oxygen), float(data["radius"]), float(data["year_d"])]
	if _has_rocket:
		var stages: Array = Game.rocket_design["stages"]
		var stage_text := "Стадия %d/%d" % [mini(_stage + 1, stages.size()), stages.size()]
		_rocket_label.text = "%s   Топливо: %d кг   Масса: %.1f т   ΔV остаток: %d м/с" % [
			stage_text, int(_fuel_kg), _current_mass() / 1000.0, int(_remaining_delta_v())]
	else:
		_rocket_label.text = "Космический корабль · открытый космос"


func _read_keyboard(delta: float) -> void:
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
		_craft.rotate_object_local(Vector3.RIGHT, pitch * 1.2 * delta)
		_craft.rotate_object_local(Vector3.UP, -yaw * 1.2 * delta)
		_craft.rotate_object_local(Vector3.FORWARD, roll * 1.5 * delta)
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_throttle = minf(1.0, _throttle + delta * 0.7)
	if Input.is_physical_key_pressed(KEY_CTRL):
		_throttle = maxf(0.0, _throttle - delta * 0.7)
	if Input.is_physical_key_pressed(KEY_F):
		_scan()
	if Input.is_physical_key_pressed(KEY_X):
		_stage_up()


func _on_land_pressed() -> void:
	if not UniverseData.is_landable(Game.planet()):
		_message("Газовый гигант — посадка невозможна.")
		return
	var altitude := _craft.position.length() - _planet_radius
	if altitude > _planet_radius * 0.5:
		_message("Подлетите ближе к планете для посадки.")
		return
	_land()


func _on_solar() -> void:
	get_tree().change_scene_to_file("res://scenes/solar.tscn")


func _on_deep() -> void:
	get_tree().change_scene_to_file("res://scenes/galaxy.tscn")


func _stage_up() -> void:
	if not _has_rocket:
		return
	var stages: Array = Game.rocket_design["stages"]
	if _stage + 1 < stages.size():
		_stage += 1
		_fuel_kg = RocketFactory.stage_fuel(stages[_stage])
		_message("Стадия отделена. Активная стадия %d/%d." % [_stage + 1, stages.size()])
	else:
		_message("Все стадии отработаны.")


func _scan() -> void:
	if _scanned:
		_message("Эта планета уже просканирована.")
		return
	if _craft.position.length() > _planet_radius * 1.6:
		_message("Подлетите ближе к планете для сканирования.")
		return
	_scanned = true
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if rng.randf() < 0.5:
		var amount := rng.randi_range(2, 4)
		Game.add_resource("metal", amount)
		_message("Скан: найдено металлов +%d" % amount)
	else:
		var amount := rng.randi_range(1, 3)
		Game.add_resource("crystal", amount)
		_message("Скан: найдено кристаллов +%d" % amount)


func _land() -> void:
	_landed = true
	Game.apply_planet_environment()
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/planet.tscn")
