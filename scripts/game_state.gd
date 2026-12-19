extends Node
## Глобальное состояние игры (Autoload "Game"): ресурсы, выживание,
## конструкция ракеты, планеты, сохранения JSON и пресеты качества.

signal stats_changed

const SAVE_PATH := "user://save.json"
const G0 := 9.80665

## Модули ракеты: масса (кг), стоимость в ресурсах, для двигателей — тяга (Н) и Isp (с).
const MODULE_SPECS := {
	"capsule": {"name": "Капсула экипажа", "mass": 500.0, "metal": 4, "crystal": 2},
	"tank": {"name": "Бак топлива", "mass": 300.0, "fuel": 2000.0, "metal": 3, "crystal": 0},
	"engine": {"name": "Двигатель", "mass": 200.0, "thrust": 120000.0, "isp": 320.0, "metal": 5, "crystal": 1},
	"fins": {"name": "Стабилизаторы", "mass": 80.0, "metal": 2, "crystal": 0},
}

const MODULE_ORDER := ["capsule", "tank", "engine", "fins"]

## Солнечная система + экзопланеты. temp °C, rad — фоновая радиация (мЗв/сут),
## gravity в g, breathable — есть ли дыхательная атмосфера.
const PLANETS := [
	{"name": "Земля", "type": "Солнечная система", "temp": 15.0, "rad": 0.1, "gravity": 1.0,
		"breathable": true, "rings": false, "color": Color(0.25, 0.45, 0.9), "seed": 11,
		"desc": "Родной дом. Дышим, летаем, собираем ресурсы."},
	{"name": "Марс", "type": "Солнечная система", "temp": -63.0, "rad": 0.6, "gravity": 0.38,
		"breathable": false, "rings": false, "color": Color(0.75, 0.35, 0.2), "seed": 23,
		"desc": "Холодно и пыльно. Нужны скафандр и запасы кислорода."},
	{"name": "Сатурн", "type": "Солнечная система", "temp": -140.0, "rad": 0.3, "gravity": 1.07,
		"breathable": false, "rings": true, "color": Color(0.85, 0.75, 0.5), "seed": 37,
		"desc": "Газовый гигант с великолепными кольцами. Посадка невозможна."},
	{"name": "TRAPPIST-1e", "type": "Экзопланета", "temp": 8.0, "rad": 1.8, "gravity": 0.92,
		"breathable": false, "rings": false, "color": Color(0.55, 0.6, 0.75), "seed": 51,
		"desc": "Каменная экзопланета в зоне обитаемости TRAPPIST-1. Высокая радиация."},
	{"name": "Proxima b", "type": "Экзопланета", "temp": -39.0, "rad": 4.5, "gravity": 1.07,
		"breathable": false, "rings": false, "color": Color(0.7, 0.4, 0.35), "seed": 67,
		"desc": "Ближайшая экзопланета к Солнцу. Сильные вспышки красного карлика."},
	{"name": "Kepler-452b", "type": "Экзопланета", "temp": -10.0, "rad": 0.9, "gravity": 1.11,
		"breathable": false, "rings": false, "color": Color(0.4, 0.65, 0.55), "seed": 83,
		"desc": "Супер-Земля в системе Kepler-452. Потенциально пригодна для колонизации."},
]

var metal := 6
var crystal := 4
var fuel := 2
var oxygen_canisters := 1

var oxygen := 100.0
var temperature := 15.0
var radiation := 0.1

var rocket_modules: Array = []
var current_planet := 0
var quality := 1  # 0 = Low, 1 = Medium, 2 = High


func _ready() -> void:
	load_game()


func add_resource(kind: String, amount: int) -> void:
	match kind:
		"metal": metal += amount
		"crystal": crystal += amount
		"fuel": fuel += amount
		"oxygen": oxygen_canisters += amount
	stats_changed.emit()


func can_afford(cost: Dictionary) -> bool:
	return metal >= int(cost.get("metal", 0)) and crystal >= int(cost.get("crystal", 0))


func pay(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	metal -= int(cost.get("metal", 0))
	crystal -= int(cost.get("crystal", 0))
	stats_changed.emit()
	return true


func add_module(type: String) -> bool:
	var spec: Dictionary = MODULE_SPECS[type]
	if not pay(spec):
		return false
	rocket_modules.append(type)
	stats_changed.emit()
	return true


func remove_module(index: int) -> void:
	if index < 0 or index >= rocket_modules.size():
		return
	var type: String = rocket_modules[index]
	var spec: Dictionary = MODULE_SPECS[type]
	metal += int(spec.get("metal", 0))
	crystal += int(spec.get("crystal", 0))
	rocket_modules.remove_at(index)
	stats_changed.emit()


## Полная сухая масса конструкции, кг.
func rocket_dry_mass() -> float:
	var m := 0.0
	for t in rocket_modules:
		m += float(MODULE_SPECS[t]["mass"])
	return m


## Запас топлива от всех баков, кг.
func rocket_fuel_mass() -> float:
	var fuel_kg := 0.0
	for t in rocket_modules:
		fuel_kg += float(MODULE_SPECS[t].get("fuel", 0.0))
	return fuel_kg


func rocket_thrust() -> float:
	var thrust := 0.0
	for t in rocket_modules:
		thrust += float(MODULE_SPECS[t].get("thrust", 0.0))
	return thrust


func rocket_isp() -> float:
	var isp := 0.0
	var engines := 0
	for t in rocket_modules:
		if t == "engine":
			isp += float(MODULE_SPECS[t]["isp"])
			engines += 1
	return isp / engines if engines > 0 else 0.0


## Дельта-V по Циолковскому, м/с. multi-stage упрощённо: общий импульс.
func rocket_delta_v() -> float:
	var dry := rocket_dry_mass()
	var prop := rocket_fuel_mass()
	var isp := rocket_isp()
	if dry <= 0.0 or prop <= 0.0 or isp <= 0.0:
		return 0.0
	return isp * G0 * log((dry + prop) / dry)


func rocket_twr() -> float:
	var weight := (rocket_dry_mass() + rocket_fuel_mass()) * G0
	if weight <= 0.0:
		return 0.0
	return rocket_thrust() / weight


## Крафт: кислородный баллон из кристаллов, топливо из металла.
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


## Применяет пресет качества к WorldEnvironment и вьюпорту.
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


func planet() -> Dictionary:
	return PLANETS[current_planet]


func save_game() -> void:
	var data := {
		"metal": metal, "crystal": crystal, "fuel": fuel,
		"oxygen_canisters": oxygen_canisters, "oxygen": oxygen,
		"rocket_modules": rocket_modules, "current_planet": current_planet,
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
	current_planet = int(parsed.get("current_planet", current_planet))
	quality = int(parsed.get("quality", quality))
	rocket_modules.clear()
	for t in parsed.get("rocket_modules", []):
		if MODULE_SPECS.has(t):
			rocket_modules.append(t)


func reset_progress() -> void:
	metal = 6
	crystal = 4
	fuel = 2
	oxygen_canisters = 1
	oxygen = 100.0
	rocket_modules.clear()
	current_planet = 0
	save_game()
	stats_changed.emit()
