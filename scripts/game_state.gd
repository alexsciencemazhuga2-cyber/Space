extends Node
## Глобальное состояние игры (Autoload "Game"): ресурсы, выживание по реальным
## данным планеты, конструкция ракеты (стадии), сохранения JSON, пресеты качества.

signal stats_changed

const SAVE_PATH := "user://save.json"

var metal := 6
var crystal := 4
var fuel := 2
var oxygen_canisters := 1

var oxygen := 100.0
var temperature := 15.0
var radiation := 0.1

var current_star := "sun"
var current_planet := 2  # индекс в UniverseData.PLANETS (Земля)
var quality := 1         # 0 = Low, 1 = Medium, 2 = High
var launch_mode := "orbit"  # "orbit" или "launch" (со поверхности)

var rocket_design: Dictionary = {}


func _ready() -> void:
	if rocket_design.is_empty():
		rocket_design = RocketFactory.new_design()
	load_game()
	# Отладочные аргументы запуска: -- --planet=5 --star=sun --launch
	for arg in OS.get_cmdline_user_args():
		if arg == "--launch":
			launch_mode = "launch"
		elif arg == "--orbit":
			launch_mode = "orbit"
		elif arg.begins_with("--planet="):
			current_planet = int(arg.substr(9))
		elif arg.begins_with("--star="):
			current_star = arg.substr(7)


func planet() -> Dictionary:
	var all := UniverseData.planets()
	if current_planet < 0 or current_planet >= all.size():
		current_planet = 2
	return all[current_planet]


func star() -> Dictionary:
	return UniverseData.star_by_id(planet()["star"])


func set_target(star_id: String, planet_index: int) -> void:
	current_star = star_id
	current_planet = planet_index
	launch_mode = "orbit"


func planets_of_current_star() -> Array:
	return UniverseData.planets_of_star(current_star)


## Выживание по реальным данным: температура, радиация, потребность в O2.
func apply_planet_environment() -> void:
	var p := planet()
	temperature = float(p["temp_c"])
	var pressure := minf(float(p["pressure"]), 1.0)
	radiation = 0.1 + (1.0 - pressure) * 0.7
	if float(star()["temp_k"]) < 3600.0:
		radiation += 1.5  # вспышки красных карликов
	if p["type"] == "lava":
		radiation += 2.0


func is_breathable() -> bool:
	return planet()["id"] == "earth"


func oxygen_drain_per_sec() -> float:
	if is_breathable():
		return 0.0
	return 0.25 + radiation * 0.12


func add_resource(kind: String, amount: int) -> void:
	match kind:
		"metal": metal += amount
		"crystal": crystal += amount
		"fuel": fuel += amount
		"oxygen": oxygen_canisters += amount
	stats_changed.emit()


func craft(item: String) -> bool:
	match item:
		"oxygen":
			if crystal < 2:
				return false
			crystal -= 2
			oxygen_canisters += 1
		"fuel":
			if metal < 3:
				return false
			metal -= 3
			fuel += 1
		_:
			return false
	stats_changed.emit()
	return true


func refill_oxygen() -> bool:
	if oxygen_canisters <= 0 or oxygen >= 99.0:
		return false
	oxygen_canisters -= 1
	oxygen = 100.0
	stats_changed.emit()
	return true


func cycle_quality() -> void:
	quality = (quality + 1) % 3


func quality_name() -> String:
	return ["Низкое", "Среднее", "Высокое"][quality]


func apply_quality(env: WorldEnvironment) -> void:
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = [0.6, 0.85, 1.0][quality]
	if env == null or env.environment == null:
		return
	var e := env.environment
	e.glow_enabled = quality >= 1
	e.ssao_enabled = quality >= 2
	e.fog_enabled = quality >= 2


func save_game() -> void:
	var data := {
		"metal": metal, "crystal": crystal, "fuel": fuel,
		"oxygen_canisters": oxygen_canisters, "oxygen": oxygen,
		"rocket_design": rocket_design,
		"current_star": current_star, "current_planet": current_planet,
		"quality": quality,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	metal = int(parsed.get("metal", metal))
	crystal = int(parsed.get("crystal", crystal))
	fuel = int(parsed.get("fuel", fuel))
	oxygen_canisters = int(parsed.get("oxygen_canisters", oxygen_canisters))
	oxygen = float(parsed.get("oxygen", oxygen))
	current_star = str(parsed.get("current_star", current_star))
	current_planet = int(parsed.get("current_planet", current_planet))
	quality = int(parsed.get("quality", quality))
	if current_planet < 0 or current_planet >= UniverseData.planets().size():
		current_planet = 2
	var design = parsed.get("rocket_design", null)
	if typeof(design) == TYPE_DICTIONARY and design.has("stages") and not design["stages"].is_empty():
		rocket_design = design


func reset_progress() -> void:
	metal = 6
	crystal = 4
	fuel = 2
	oxygen_canisters = 1
	oxygen = 100.0
	current_star = "sun"
	current_planet = 2
	rocket_design = RocketFactory.new_design()
	save_game()
	stats_changed.emit()
