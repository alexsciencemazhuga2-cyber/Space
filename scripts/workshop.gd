extends Node3D
## Верстак ракеты в стиле SFS: стадии, баки, двигатели, боковые бустеры,
## капсула и стабилизаторы. Живые расчёты: масса, тяга, ТWR, дельта-V
## по каждой стадии, центр масс на 3D-превью.

var _rocket_holder: Node3D
var _com_marker: MeshInstance3D
var _design_box: VBoxContainer
var _stats_label: Label
var _bottom_label: Label
var _message_label: Label
var _camera: Camera3D


func _ready() -> void:
	var world_env := SceneKit.space_environment()
	add_child(world_env)
	Game.apply_quality(world_env)
	add_child(SceneKit.sun())
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 150, 0)
	fill.light_energy = 0.7
	fill.light_color = Color(0.8, 0.85, 1.0)
	add_child(fill)
	add_child(SceneKit.nebula_field(4, 400.0, 900.0))

	_rocket_holder = Node3D.new()
	add_child(_rocket_holder)

	_camera = Camera3D.new()
	_camera.current = true
	add_child(_camera)

	_build_ui()
	_rebuild()


func _process(delta: float) -> void:
	_rocket_holder.rotate_y(delta * 0.35)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(360, 0)
	panel.add_theme_constant_override("separation", 6)
	layer.add_child(panel)

	var title := Label.new()
	title.text = "Верстак ракеты · SFS"
	title.add_theme_font_size_override("font_size", 26)
	panel.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 420)
	panel.add_child(scroll)
	_design_box = VBoxContainer.new()
	_design_box.custom_minimum_size = Vector2(340, 0)
	_design_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_design_box)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 16)
	panel.add_child(_stats_label)

	_message_label = Label.new()
	_message_label.add_theme_font_size_override("font_size", 16)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	panel.add_child(_message_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_button("Сохранить", _on_save))
	row.add_child(_button("В космос", _on_fly))
	row.add_child(_button("Меню", func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))
	panel.add_child(row)

	_bottom_label = Label.new()
	_bottom_label.add_theme_font_size_override("font_size", 22)
	_bottom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bottom_label.position = Vector2(0, 648 - 60)
	_bottom_label.size = Vector2(1152, 40)
	layer.add_child(_bottom_label)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b


func _on_save() -> void:
	Game.save_game()
	_message_label.text = "Конструкция сохранена."


func _on_fly() -> void:
	Game.launch_mode = "orbit"
	get_tree().change_scene_to_file("res://scenes/flight.tscn")


func _on_capsule_toggled(on: bool) -> void:
	Game.rocket_design["capsule"] = on
	_rebuild()


func _on_fins_toggled(on: bool) -> void:
	Game.rocket_design["fins"] = on
	_rebuild()


func _rebuild() -> void:
	for c in _rocket_holder.get_children():
		c.queue_free()
	var model := RocketFactory.build(Game.rocket_design)
	_rocket_holder.add_child(model)

	var height := maxf(RocketFactory.total_height(Game.rocket_design), 2.0)
	var com := RocketFactory.center_of_mass(Game.rocket_design)
	_com_marker = MeshInstance3D.new()
	_com_marker.mesh = MeshFactory.uv_sphere(0.18, 8, 12)
	_com_marker.material_override = MeshFactory.emissive_material(Color(0.3, 1.0, 0.4), 3.0)
	_com_marker.position = Vector3(0, com, 0)
	_rocket_holder.add_child(_com_marker)
	var com_label := Label3D.new()
	com_label.text = "Ц.М."
	com_label.font_size = 48
	com_label.pixel_size = 0.004
	com_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	com_label.position = Vector3(0, com, 0)
	_com_marker.add_child(com_label)

	_camera.look_at_from_position(Vector3(height * 0.35 + 3, height * 0.55 + 2, height * 0.35 + 4), Vector3(0, height * 0.5, 0), Vector3.UP)
	_refresh_ui()


func _refresh_ui() -> void:
	for c in _design_box.get_children():
		c.queue_free()
	var design: Dictionary = Game.rocket_design
	var stages: Array = design["stages"]

	for i in range(stages.size()):
		var st: Dictionary = stages[i]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		var header := Label.new()
		header.text = "Стадия %d %s" % [i + 1, "(нижняя)" if i == 0 else ""]
		header.add_theme_font_size_override("font_size", 18)
		box.add_child(header)
		box.add_child(_counter_row(i, "engines", "Двигатели", int(st["engines"])))
		box.add_child(_counter_row(i, "tanks", "Баки", int(st["tanks"])))
		box.add_child(_counter_row(i, "boosters", "Бустеры сбоку", int(st["boosters"])))
		var dv := Label.new()
		dv.text = "ΔV стадии: %d м/с" % int(RocketFactory.stage_delta_v(design, i))
		box.add_child(dv)
		if stages.size() > 1:
			box.add_child(_button("Удалить стадию", func(): _remove_stage(i)))
		_design_box.add_child(box)

	_design_box.add_child(_button("＋ Добавить стадию сверху", _add_stage))

	var toggles := HBoxContainer.new()
	var capsule := CheckBox.new()
	capsule.text = "Капсула экипажа"
	capsule.button_pressed = design.get("capsule", true)
	capsule.toggled.connect(_on_capsule_toggled)
	toggles.add_child(capsule)
	var fins := CheckBox.new()
	fins.text = "Стабилизаторы"
	fins.button_pressed = design.get("fins", true)
	fins.toggled.connect(_on_fins_toggled)
	toggles.add_child(fins)
	_design_box.add_child(toggles)

	var wet := RocketFactory.total_wet(design)
	var dry := RocketFactory.total_dry(design)
	var twr := RocketFactory.liftoff_twr(design)
	var dv_total := RocketFactory.total_delta_v(design)
	var thrust0 := RocketFactory.stage_thrust(stages[0]) if not stages.is_empty() else 0.0
	_stats_label.text = "Взлётная масса: %.1f т   Сухая: %.1f т\nТяга 1-й стадии: %.0f кН   ТWR старта: %.2f\nСуммарный ΔV: %d м/с   Высота: %.1f м   Ц.М.: y=%.1f м" % [
		wet / 1000.0, dry / 1000.0, thrust0 / 1000.0, twr, int(dv_total),
		RocketFactory.total_height(design), RocketFactory.center_of_mass(design)]
	_bottom_label.text = "Масса: %.1f т    Тяга: %.0f т    Тяга / вес: %.2f    ΔV: %d м/с" % [
		wet / 1000.0, thrust0 / 9806.65, twr, int(dv_total)]


func _counter_row(stage_i: int, field: String, label_text: String, value: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(170, 0)
	row.add_child(l)
	row.add_child(_button("−", func(): _change(stage_i, field, -1)))
	var v := Label.new()
	v.text = str(value)
	v.custom_minimum_size = Vector2(40, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(v)
	row.add_child(_button("＋", func(): _change(stage_i, field, 1)))
	return row


func _change(stage_i: int, field: String, delta: int) -> void:
	var st: Dictionary = Game.rocket_design["stages"][stage_i]
	st[field] = clampi(int(st[field]) + delta, 0, 9)
	_rebuild()


func _add_stage() -> void:
	Game.rocket_design["stages"].append({"engines": 1, "tanks": 1, "boosters": 0})
	_rebuild()


func _remove_stage(i: int) -> void:
	if Game.rocket_design["stages"].size() <= 1:
		_message_label.text = "Должна остаться хотя бы одна стадия."
		return
	Game.rocket_design["stages"].remove_at(i)
	_rebuild()
