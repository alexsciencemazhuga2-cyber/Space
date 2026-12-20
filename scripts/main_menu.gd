extends Node3D
## Главное меню: Сатурн с кольцами и поясами на фоне шейдерного неба,
## каталог всех планет с реальными данными, переход к карте галактики.

var _planet: Node3D
var _world_env: WorldEnvironment
var _resources_label: Label
var _quality_button: Button
var _planet_picker: OptionButton
var _planet_info: Label
var _picker_ids: Array = []


func _ready() -> void:
	_world_env = SceneKit.space_environment()
	add_child(_world_env)
	Game.apply_quality(_world_env)
	var sun := SceneKit.sun()
	add_child(sun)
	add_child(SceneKit.nebula_field(6, 400.0, 900.0))

	var saturn: Dictionary = UniverseData.PLANETS[5]
	_planet = SceneKit.planet_node(saturn, 5.0, 48, SceneKit.sun_direction(sun))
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
	subtitle.text = "реальная вселенная · Godot 4.3+ · мобильная 3D-песочница"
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
	menu.position = Vector2(44, 190)
	menu.custom_minimum_size = Vector2(400, 0)
	menu.add_theme_constant_override("separation", 10)
	layer.add_child(menu)

	menu.add_child(_button("Полёт в космос", func(): get_tree().change_scene_to_file("res://scenes/flight.tscn")))
	menu.add_child(_button("Карта видимой вселенной", func(): get_tree().change_scene_to_file("res://scenes/galaxy.tscn")))
	menu.add_child(_button("Планета: выживание (1-е лицо)", func(): get_tree().change_scene_to_file("res://scenes/planet.tscn")))
	menu.add_child(_button("Верстак ракеты (SFS)", func(): get_tree().change_scene_to_file("res://scenes/workshop.tscn")))

	var picker_title := Label.new()
	picker_title.text = "Цель полёта (избранное; полный каталог NASA — в карте вселенной):"
	menu.add_child(picker_title)
	_planet_picker = OptionButton.new()
	_planet_picker.custom_minimum_size = Vector2(400, 0)
	var all_planets := UniverseData.planets()
	for i in range(UniverseData.PLANETS.size()):
		var p: Dictionary = all_planets[i]
		_picker_ids.append(i)
		_planet_picker.add_item("%s · %s" % [UniverseData.star_by_id(p["star"])["name"], p["name"]])
	if Game.current_planet >= UniverseData.PLANETS.size() and Game.current_planet < all_planets.size():
		var cp: Dictionary = all_planets[Game.current_planet]
		_picker_ids.append(Game.current_planet)
		_planet_picker.add_item("NASA · %s" % cp["name"])
	var sel := _picker_ids.find(Game.current_planet)
	_planet_picker.select(maxi(sel, 0))
	_planet_picker.item_selected.connect(_on_planet_picked)
	menu.add_child(_planet_picker)

	_planet_info = Label.new()
	_planet_info.add_theme_font_size_override("font_size", 15)
	_planet_info.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
	_planet_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_planet_info.custom_minimum_size = Vector2(400, 0)
	menu.add_child(_planet_info)
	_update_planet_info()

	_quality_button = _button("", _on_quality)
	_quality_button.text = "Качество: " + Game.quality_name()
	menu.add_child(_quality_button)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 12)
	save_row.add_child(_button("Сохранить", func(): Game.save_game()))
	save_row.add_child(_button("Загрузить", _on_load))
	save_row.add_child(_button("Сброс", _on_reset))
	menu.add_child(save_row)

	var hint := Label.new()
	hint.text = "Джойстики: курс/движение, крен/тяга/обзор. Клавиатура: WASD/стрелки, Q/E, Shift/Ctrl, F — скан, X — стадия, Space — прыжок."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.55, 0.65))
	hint.position = Vector2(44, 610)
	layer.add_child(hint)


func _on_planet_picked(idx: int) -> void:
	if idx < 0 or idx >= _picker_ids.size():
		return
	var planet_id: int = _picker_ids[idx]
	var p: Dictionary = UniverseData.planets()[planet_id]
	Game.current_star = p["star"]
	Game.current_planet = planet_id
	_update_planet_info()


func _update_planet_info() -> void:
	var p := Game.planet()
	var star := Game.star()
	var day := "приливное захватывание" if float(p["day_h"]) == 0.0 else "%.1f ч" % absf(float(p["day_h"]))
	_planet_info.text = "%s\nR=%.2f R⊕ · g=%.2f g · M=%.2f M⊕ · сутки: %s\nT=%.0f°C · год: %.0f сут · а.е.: %.3f · спутники: %d\n%s" % [
		p["name"], float(p["radius"]), float(p["gravity"]), float(p["mass"]), day,
		float(p["temp_c"]), float(p["year_d"]), float(p["au"]), int(p["moons"]), p["desc"]]


func _on_quality() -> void:
	Game.cycle_quality()
	Game.apply_quality(_world_env)
	_quality_button.text = "Качество: " + Game.quality_name()


func _on_load() -> void:
	Game.load_game()
	_update_resources()
	_update_planet_info()


func _on_reset() -> void:
	Game.reset_progress()
	_update_resources()
	_update_planet_info()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 44)
	b.pressed.connect(action)
	return b


func _update_resources() -> void:
	if _resources_label:
		_resources_label.text = "Металл: %d   Кристалл: %d   Топливо: %d   O2 баллонов: %d" % [
			Game.metal, Game.crystal, Game.fuel, Game.oxygen_canisters]
