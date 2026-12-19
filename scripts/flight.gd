extends Node3D
## Сцена полёта: ньютоновская механика (тяга + гравитация планеты),
## 6DoF-управление с джойстиков и клавиатуры, сканирование, посадка.

const PLANET_RADIUS := 600.0
const MU := 3.0e6  # гравитационный параметр планеты (упрощённый Kepler)
const MAX_THRUST := 30.0  # м/с² для корабля

var _craft: Node3D
var _camera: Camera3D
var _velocity := Vector3.ZERO
var _throttle := 0.0
var _left_joy: TouchJoystick
var _right_joy: TouchJoystick
var _info_label: Label
var _speed_label: Label
var _alt_label: Label
var _throttle_label: Label
var _message_label: Label
var _message_time := 0.0
var _scanned := false
var _landed := false

var _max_accel := MAX_THRUST
var _has_rocket := false


func _ready() -> void:
	_has_rocket = not Game.rocket_modules.is_empty()
	if _has_rocket:
		var total := Game.rocket_dry_mass() + Game.rocket_fuel_mass()
		_max_accel = clampf(Game.rocket_thrust() / maxf(total, 1.0), 4.0, 60.0)

	var world_env := SceneKit.space_environment()
	add_child(world_env)
	Game.apply_quality(world_env)
	var sun := SceneKit.sun()
	sun.shadow_enabled = Game.quality >= 1
	add_child(sun)
	add_child(SceneKit.nebula_field(8, 1500.0, 4000.0))

	var planet_data := Game.planet()
	var planet := SceneKit.planet_node(planet_data, PLANET_RADIUS, [24, 48, 64][Game.quality])
	add_child(planet)

	_build_craft()
	_build_camera()
	_build_ui()

	# Старт на расчётной околопланетной орбите.
	var start := Vector3(0, 150, PLANET_RADIUS * 2.5)
	_craft.position = start
	var orbit_speed := sqrt(MU / start.length())
	_velocity = Vector3(orbit_speed, 0, 0)
	_craft.look_at(start + _velocity, Vector3.UP)
	_message("Орбита %s. Тяга — правый джойстик вверх/вниз." % planet_data["name"])


func _build_craft() -> void:
	if _has_rocket:
		_craft = MeshFactory.make_rocket(Game.rocket_modules)
	else:
		_craft = MeshFactory.make_ship()
	add_child(_craft)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 4, 16)
	_camera.fov = 70.0
	_camera.current = true
	_craft.add_child(_camera)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_info_label = Label.new()
	_info_label.position = Vector2(16, 12)
	_info_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_info_label)

	_speed_label = Label.new()
	_speed_label.position = Vector2(16, 40)
	_speed_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_speed_label)

	_alt_label = Label.new()
	_alt_label.position = Vector2(16, 68)
	_alt_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_alt_label)

	_throttle_label = Label.new()
	_throttle_label.position = Vector2(16, 96)
	_throttle_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_throttle_label)

	_message_label = Label.new()
	_message_label.position = Vector2(16, 130)
	_message_label.add_theme_font_size_override("font_size", 20)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	layer.add_child(_message_label)

	var buttons := HBoxContainer.new()
	buttons.position = Vector2(16, 160)
	buttons.add_theme_constant_override("separation", 10)
	layer.add_child(buttons)
	buttons.add_child(_button("Скан", _scan))
	buttons.add_child(_button("Верстак", func(): get_tree().change_scene_to_file("res://scenes/workshop.tscn")))
	buttons.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))

	_left_joy = TouchJoystick.new()
	_left_joy.position = Vector2(30, 648 - 190)
	_left_joy.size = Vector2(160, 160)
	_left_joy.name = "LeftJoystick"
	layer.add_child(_left_joy)

	_right_joy = TouchJoystick.new()
	_right_joy.position = Vector2(1152 - 190, 648 - 190)
	_right_joy.size = Vector2(160, 160)
	_right_joy.name = "RightJoystick"
	layer.add_child(_right_joy)

	var left_hint := Label.new()
	left_hint.text = "Курс"
	left_hint.position = Vector2(70, 648 - 220)
	layer.add_child(left_hint)
	var right_hint := Label.new()
	right_hint.text = "Крен / тяга"
	right_hint.position = Vector2(1152 - 150, 648 - 220)
	layer.add_child(right_hint)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.pressed.connect(action)
	return b


func _message(text: String) -> void:
	_message_label.text = text
	_message_time = 5.0


func _process(delta: float) -> void:
	if _landed:
		return
	_read_keyboard(delta)

	var joy_left: Vector2 = _left_joy.value if _left_joy != null else Vector2.ZERO
	var joy_right: Vector2 = _right_joy.value if _right_joy != null else Vector2.ZERO

	# 6DoF: тангаж/рысканье левым джойстиком, крен правым.
	_craft.rotate_object_local(Vector3.RIGHT, -joy_left.y * 1.2 * delta)
	_craft.rotate_object_local(Vector3.UP, -joy_left.x * 1.2 * delta)
	_craft.rotate_object_local(Vector3.FORWARD, -joy_right.x * 1.5 * delta)

	_throttle = clampf(_throttle - joy_right.y * delta * 0.7, 0.0, 1.0)

	var to_planet: Vector3 = -_craft.position
	var distance := maxf(to_planet.length(), 1.0)
	var gravity := to_planet.normalized() * (MU / (distance * distance))
	var thrust_dir := -_craft.global_transform.basis.z
	var thrust := thrust_dir * (_throttle * _max_accel)

	_velocity += (gravity + thrust) * delta
	_craft.position += _velocity * delta

	# Выживание в космосе: медленный расход кислорода.
	Game.oxygen = maxf(0.0, Game.oxygen - delta * 0.05)
	if Game.oxygen <= 0.0:
		Game.oxygen = 30.0
		_message("Аварийный запас кислорода! Нужен баллон с планеты.")

	var altitude := distance - PLANET_RADIUS
	var speed := _velocity.length()
	if altitude < 3.0 and not _landed:
		if speed < 30.0:
			_land()
		else:
			_message("Жёсткая посадка! Сброс на орбиту, минус кислород.")
			Game.oxygen = maxf(10.0, Game.oxygen - 20.0)
			var start := _craft.position.normalized() * PLANET_RADIUS * 2.5
			_craft.position = start
			_velocity = start.normalized().cross(Vector3.UP).normalized() * sqrt(MU / start.length())

	_update_hud(altitude, speed)
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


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


func _update_hud(altitude: float, speed: float) -> void:
	var planet_data := Game.planet()
	_info_label.text = "%s · %s" % [planet_data["name"], planet_data["type"]]
	_speed_label.text = "Скорость: %d м/с" % int(speed)
	if altitude >= 1000.0:
		_alt_label.text = "Высота: %d км" % int(altitude / 1000.0)
	else:
		_alt_label.text = "Высота: %d м" % int(altitude)
	_throttle_label.text = "Тяга: %d%%   O2: %d%%" % [int(_throttle * 100.0), int(Game.oxygen)]
	if _has_rocket:
		_throttle_label.text += "   ΔV: %d м/с" % int(Game.rocket_delta_v())


func _scan() -> void:
	if _scanned:
		_message("Эта планета уже просканирована.")
		return
	var distance := _craft.position.length()
	if distance > PLANET_RADIUS * 1.6:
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
	Game.temperature = float(Game.planet()["temp"])
	Game.radiation = float(Game.planet()["rad"])
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/planet.tscn")
