extends Node3D
## Верстак сборки ракеты: модульная сборка, масса/тяга/центр масс,
## дельта-V по Циолковскому, тяго-вооружённость, сохранение конструкции.

var _rocket_holder: Node3D
var _world_env: WorldEnvironment
var _resources_label: Label
var _assembly_box: VBoxContainer
var _stats_label: Label
var _message_label: Label


func _ready() -> void:
	_world_env = SceneKit.space_environment()
	add_child(_world_env)
	Game.apply_quality(_world_env)
	var sun := SceneKit.sun()
	add_child(sun)
	add_child(SceneKit.nebula_field(4, 400.0, 900.0))

	_rocket_holder = Node3D.new()
	add_child(_rocket_holder)
	_rebuild_rocket()

	var camera := Camera3D.new()
	camera.position = Vector3(9, 6, 12)
	camera.look_at_from_position(camera.position, Vector3(0, 3, 0), Vector3.UP)
	camera.current = true
	add_child(camera)

	_build_ui()


func _process(delta: float) -> void:
	_rocket_holder.rotate_y(delta * 0.4)


func _rebuild_rocket() -> void:
	for c in _rocket_holder.get_children():
		c.queue_free()
	_rocket_holder.add_child(MeshFactory.make_rocket(Game.rocket_modules))


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(380, 0)
	panel.add_theme_constant_override("separation", 8)
	layer.add_child(panel)

	var title := Label.new()
	title.text = "Верстак ракеты"
	title.add_theme_font_size_override("font_size", 28)
	panel.add_child(title)

	_resources_label = Label.new()
	panel.add_child(_resources_label)

	var add_title := Label.new()
	add_title.text = "Добавить модуль:"
	panel.add_child(add_title)
	for type in Game.MODULE_ORDER:
		var spec: Dictionary = Game.MODULE_SPECS[type]
		var cost := "%d М" % int(spec.get("metal", 0))
		if int(spec.get("crystal", 0)) > 0:
			cost += ", %d К" % int(spec["crystal"])
		panel.add_child(_button("＋ %s (%s)" % [spec["name"], cost], func(): _add_module(type)))

	var assembly_title := Label.new()
	assembly_title.text = "Конструкция (снизу вверх):"
	panel.add_child(assembly_title)
	_assembly_box = VBoxContainer.new()
	panel.add_child(_assembly_box)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 17)
	panel.add_child(_stats_label)

	_message_label = Label.new()
	_message_label.add_theme_font_size_override("font_size", 17)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	panel.add_child(_message_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_button("Сохранить", _on_save))
	row.add_child(_button("В космос", func(): get_tree().change_scene_to_file("res://scenes/flight.tscn")))
	row.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))
	panel.add_child(row)

	_refresh()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b


func _on_save() -> void:
	Game.save_game()
	_message_label.text = "Сохранено."


func _add_module(type: String) -> void:
	if Game.add_module(type):
		_message_label.text = "Модуль добавлен."
		_rebuild_rocket()
		_refresh()
	else:
		_message_label.text = "Не хватает ресурсов. Соберите их на планете."


func _remove_module(index: int) -> void:
	Game.remove_module(index)
	_rebuild_rocket()
	_refresh()


func _refresh() -> void:
	_resources_label.text = "Металл: %d   Кристалл: %d   Топливо: %d" % [Game.metal, Game.crystal, Game.fuel]

	for c in _assembly_box.get_children():
		c.queue_free()
	if Game.rocket_modules.is_empty():
		var empty := Label.new()
		empty.text = "Пусто. Добавьте капсулу, баки и двигатель."
		_assembly_box.add_child(empty)
	for i in range(Game.rocket_modules.size()):
		var type: String = Game.rocket_modules[i]
		var spec: Dictionary = Game.MODULE_SPECS[type]
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = "%d. %s" % [i + 1, spec["name"]]
		l.custom_minimum_size = Vector2(250, 0)
		row.add_child(l)
		row.add_child(_button("×", func(): _remove_module(i)))
		_assembly_box.add_child(row)

	var dry := Game.rocket_dry_mass()
	var prop := Game.rocket_fuel_mass()
	var dv := Game.rocket_delta_v()
	var twr := Game.rocket_twr()
	var isp := Game.rocket_isp()
	var engines := 0
	for t in Game.rocket_modules:
		if t == "engine":
			engines += 1
	_stats_label.text = "Сухая масса: %.0f кг   Топливо: %.0f кг\nДвигателей: %d   Тяга: %.0f кН   Isp: %.0f с\nТяго-вооружённость: %.2f   Дельта-V: %d м/с%s" % [
		dry, prop, engines, Game.rocket_thrust() / 1000.0, isp, twr, int(dv),
		"\nОРБИТА ДОСТИЖИМА ✔" if dv >= 3000.0 and twr >= 1.1 else "\nНужно: ΔV ≥ 3000 м/с и ТВ ≥ 1.1 для выхода на орбиту"]
