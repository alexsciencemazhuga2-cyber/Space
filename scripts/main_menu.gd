extends Node3D
## Главное меню: глубокий чёрный космос со звёздами и чистая тёмная панель.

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
	_build_ui()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(48, 48)
	panel.custom_minimum_size = Vector2(460, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.01, 0.012, 0.02, 0.88)
	style.border_color = Color(0.25, 0.35, 0.5, 0.4)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(410, 540)
	panel.add_child(scroll)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(400, 0)
	menu.add_theme_constant_override("separation", 12)
	scroll.add_child(menu)

	var title := Label.new()
	title.text = "S P A C E"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
	menu.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "MISSION CONTROL · реальная вселенная"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.55, 0.62, 0.75))
	menu.add_child(subtitle)

	_resources_label = Label.new()
	_resources_label.add_theme_font_size_override("font_size", 16)
	menu.add_child(_resources_label)
	_update_resources()

	menu.add_child(_button("Полёт в космос", func(): get_tree().change_scene_to_file("res://scenes/flight.tscn")))
	menu.add_child(_button("Солнечная система (полёт)", func(): get_tree().change_scene_to_file("res://scenes/solar.tscn")))
	menu.add_child(_button("Единая система (все планеты)", func(): get_tree().change_scene_to_file("res://scenes/system.tscn")))
	menu.add_child(_button("Карта вселенной (NASA)", func(): get_tree().change_scene_to_file("res://scenes/galaxy.tscn")))
	menu.add_child(_button("Планета: бесшовный мир", func(): get_tree().change_scene_to_file("res://scenes/planet.tscn")))
	menu.add_child(_button("Верстак ракеты (SFS)", func(): get_tree().change_scene_to_file("res://scenes/workshop.tscn")))

	var picker_title := Label.new()
	picker_title.text = "Цель полёта:"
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
	_planet_info.add_theme_font_size_override("font_size", 14)
	_planet_info.add_theme_color_override("font_color", Color(0.7, 0.78, 0.9))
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
	hint.text = "WASD/стрелки, Q/E, Shift/Ctrl, F — скан, X — стадия, Space — прыжок. Джойстики — сенсорное управление."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.45, 0.5, 0.6))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(400, 0)
	menu.add_child(hint)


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
	var day := "приливное захватывание" if float(p["day_h"]) == 0.0 else "%.1f ч" % absf(float(p["day_h"]))
	_planet_info.text = "%s\nR=%.2f R⊕ · g=%.2f g · T=%.0f°C · год: %.0f сут\n%s" % [
		p["name"], float(p["radius"]), float(p["gravity"]), float(p["temp_c"]),
		float(p["year_d"]), p["desc"]]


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
