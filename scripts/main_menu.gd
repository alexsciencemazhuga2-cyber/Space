extends Node3D
## Главное меню: вращающаяся планета с кольцами на фоне шейдерного звёздного неба.

var _planet: Node3D
var _world_env: WorldEnvironment
var _resources_label: Label
var _quality_button: Button
var _planet_picker: OptionButton


func _ready() -> void:
	_world_env = SceneKit.space_environment()
	add_child(_world_env)
	Game.apply_quality(_world_env)
	add_child(SceneKit.sun())
	add_child(SceneKit.nebula_field(6, 400.0, 900.0))

	_planet = SceneKit.planet_node(Game.PLANETS[2], 5.0, 48)
	add_child(_planet)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.5, 17)
	camera.look_at_from_position(camera.position, Vector3.ZERO, Vector3.UP)
	camera.current = true
	add_child(camera)

	_build_ui()


func _process(delta: float) -> void:
	if _planet:
		_planet.rotate_y(delta * 0.08)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var title := Label.new()
	title.text = "S P A C E"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	title.position = Vector2(40, 30)
	layer.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "мобильная 3D-космическая песочница · Godot 4.3"
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.7, 0.85))
	subtitle.position = Vector2(44, 110)
	layer.add_child(subtitle)

	_resources_label = Label.new()
	_resources_label.position = Vector2(44, 140)
	_resources_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_resources_label)
	_update_resources()

	var menu := VBoxContainer.new()
	menu.position = Vector2(44, 200)
	menu.custom_minimum_size = Vector2(340, 0)
	menu.add_theme_constant_override("separation", 12)
	layer.add_child(menu)

	menu.add_child(_button("Полёт в космос", func(): get_tree().change_scene_to_file("res://scenes/flight.tscn")))
	menu.add_child(_button("Планета: выживание", func(): get_tree().change_scene_to_file("res://scenes/planet.tscn")))
	menu.add_child(_button("Верстак ракеты", func(): get_tree().change_scene_to_file("res://scenes/workshop.tscn")))

	_planet_picker = OptionButton.new()
	for i in range(Game.PLANETS.size()):
		_planet_picker.add_item(Game.PLANETS[i]["name"])
	_planet_picker.select(Game.current_planet)
	_planet_picker.item_selected.connect(func(idx): Game.current_planet = idx)
	menu.add_child(_labeled("Цель полёта:", _planet_picker))

	_quality_button = _button("", func():
		Game.cycle_quality()
		Game.apply_quality(_world_env)
		_quality_button.text = "Качество: " + Game.quality_name()
	)
	_quality_button.text = "Качество: " + Game.quality_name()
	menu.add_child(_quality_button)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 12)
	save_row.add_child(_button("Сохранить", func(): Game.save_game()))
	save_row.add_child(_button("Загрузить", _on_load))
	save_row.add_child(_button("Сброс", _on_reset))
	menu.add_child(save_row)

	var hint := Label.new()
	hint.text = "Сенсорное управление: джойстики, свайпы. С клавиатуры: WASD/стрелки, Q/E — крен, Shift/Ctrl — тяга."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.55, 0.65))
	hint.position = Vector2(44, 600)
	layer.add_child(hint)


func _on_load() -> void:
	Game.load_game()
	_update_resources()


func _on_reset() -> void:
	Game.reset_progress()
	_update_resources()


func _labeled(text: String, control: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	var l := Label.new()
	l.text = text
	box.add_child(l)
	box.add_child(control)
	return box


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 44)
	b.pressed.connect(action)
	return b


func _update_resources() -> void:
	if _resources_label:
		_resources_label.text = "Металл: %d   Кристалл: %d   Топливо: %d   О2 баллонов: %d" % [
			Game.metal, Game.crystal, Game.fuel, Game.oxygen_canisters]
