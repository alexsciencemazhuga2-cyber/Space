class_name UniverseData
extends RefCounted
## Реальный каталог вселенной: звёзды, все планеты Солнечной системы
## (по данным NASA Fact Sheet) и notable экзопланеты.
## radius — в радиусах Земли, gravity — в g Земли, day_h — сутки в часах
## (отрицательное — ретроградное вращение, 0 — приливное захватывание),
## temp_c — средняя температура поверхности/облаков, °C, pressure — атм.


const STARS := [
	{"id": "sun", "name": "Солнце", "type": "G2V жёлтый карлик", "ly": 0.0, "temp_k": 5778, "radius_sun": 1.0, "color": Color(1.0, 0.95, 0.8)},
	{"id": "proxima", "name": "Проксима Центавра", "type": "M5.5 красный карлик", "ly": 4.24, "temp_k": 3042, "radius_sun": 0.154, "color": Color(1.0, 0.45, 0.3)},
	{"id": "trappist", "name": "TRAPPIST-1", "type": "M8 ультрахолодный карлик", "ly": 40.7, "temp_k": 2566, "radius_sun": 0.119, "color": Color(1.0, 0.5, 0.35)},
	{"id": "kepler452", "name": "Kepler-452", "type": "G2V жёлтая звезда", "ly": 1800.0, "temp_k": 5757, "radius_sun": 1.11, "color": Color(1.0, 0.95, 0.85)},
	{"id": "toi700", "name": "TOI-700", "type": "M2 красный карлик", "ly": 101.4, "temp_k": 3480, "radius_sun": 0.416, "color": Color(1.0, 0.55, 0.4)},
	{"id": "k218", "name": "K2-18", "type": "M2.5 красный карлик", "ly": 124.0, "temp_k": 3457, "radius_sun": 0.444, "color": Color(1.0, 0.55, 0.4)},
	{"id": "55cnc", "name": "55 Cancri A", "type": "G8V жёлтый карлик", "ly": 41.0, "temp_k": 5172, "radius_sun": 0.943, "color": Color(1.0, 0.92, 0.8)},
	{"id": "lhs1140", "name": "LHS 1140", "type": "M4.5 красный карлик", "ly": 48.6, "temp_k": 3216, "radius_sun": 0.21, "color": Color(1.0, 0.5, 0.35)},
	{"id": "sirius", "name": "Сириус A", "type": "A1V бело-голубая", "ly": 8.6, "temp_k": 9940, "radius_sun": 1.711, "color": Color(0.75, 0.85, 1.0)},
]


const GALAXIES := [
	{"name": "Млечный Путь", "type": "Спиральная SBbc", "ly": 0.0, "desc": "Наша галактика: 100–400 млрд звёзд, диаметр ~100 тыс. св. лет, чёрная дыра Sagittarius A*."},
	{"name": "Туманность Андромеды (M31)", "type": "Спиральная", "ly": 2500000.0, "desc": "Ближайшая крупная галактика-соседка: ~1 трлн звёзд, приближается к нам."},
	{"name": "Галактика Треугольник (M33)", "type": "Спиральная", "ly": 2700000.0, "desc": "Третья по величине в Местной группе, ~40 млрд звёзд."},
	{"name": "Водоворот (M51)", "type": "Взаимодействующая спиральная", "ly": 23000000.0, "desc": "Классический пример interacting galaxies: ядро и спутник NGC 5195."},
	{"name": "Сомbrero (M104)", "type": "Линзовидная", "ly": 31000000.0, "desc": "Галактика с пылевой полосой, напоминающей шляпу."},
]


const PLANETS := [
	# === Солнечная система ===
	{"id": "mercury", "name": "Меркурий", "star": "sun", "type": "rock", "radius": 0.383, "gravity": 0.378, "mass": 0.055,
		"day_h": 1407.6, "tilt": 0.03, "temp_c": 167.0, "albedo": 0.14, "pressure": 0.0, "clouds": 0.0, "atmo": 0.05,
		"color": Color(0.45, 0.42, 0.4), "sea": -1.0, "ice_lat": 0.95, "year_d": 88.0, "au": 0.387, "ly": 0.0, "moons": 0, "seed": 11,
		"desc": "Самая малая планета, без атмосферы. Перепады температуры от -173°C до 427°C."},
	{"id": "venus", "name": "Венера", "star": "sun", "type": "rock", "radius": 0.949, "gravity": 0.904, "mass": 0.815,
		"day_h": -5832.5, "tilt": 2.6, "temp_c": 464.0, "albedo": 0.75, "pressure": 92.0, "clouds": 1.0, "atmo": 1.0,
		"color": Color(0.85, 0.75, 0.45), "sea": -1.0, "ice_lat": 0.99, "year_d": 225.0, "au": 0.723, "ly": 0.0, "moons": 0, "seed": 23,
		"desc": "CO₂-атмосфера, давление 92 атм, свинцово-расплавляющая жара. Ретроградные сутки длиннее года."},
	{"id": "earth", "name": "Земля", "star": "sun", "type": "rock", "radius": 1.0, "gravity": 1.0, "mass": 1.0,
		"day_h": 24.0, "tilt": 23.4, "temp_c": 15.0, "albedo": 0.3, "pressure": 1.0, "clouds": 0.55, "atmo": 1.0,
		"color": Color(0.25, 0.45, 0.9), "sea": 0.42, "ice_lat": 0.78, "year_d": 365.25, "au": 1.0, "ly": 0.0, "moons": 1, "seed": 37,
		"desc": "Единственная известная обитаемая планета. N₂/O₂ атмосфера, жидкая вода, магнитосфера.", "night_lights": true},
	{"id": "mars", "name": "Марс", "star": "sun", "type": "rock", "radius": 0.532, "gravity": 0.376, "mass": 0.107,
		"day_h": 24.6, "tilt": 25.2, "temp_c": -63.0, "albedo": 0.25, "pressure": 0.006, "clouds": 0.15, "atmo": 0.25,
		"color": Color(0.75, 0.35, 0.2), "sea": -1.0, "ice_lat": 0.6, "year_d": 687.0, "au": 1.524, "ly": 0.0, "moons": 2, "seed": 51,
		"desc": "Разреженная CO₂-атмосфера, полярные ледяные шапки, Olympus Mons — высочайший вулкан (22 км)."},
	{"id": "jupiter", "name": "Юпитер", "star": "sun", "type": "gas", "radius": 11.21, "gravity": 2.528, "mass": 317.8,
		"day_h": 9.9, "tilt": 3.1, "temp_c": -110.0, "albedo": 0.52, "pressure": 0.0, "clouds": 0.0, "atmo": 1.0,
		"color": Color(0.8, 0.7, 0.55), "band_a": Color(0.87, 0.82, 0.72), "band_b": Color(0.62, 0.43, 0.3), "band_c": Color(0.92, 0.87, 0.78),
		"sea": -1.0, "ice_lat": 0.99, "year_d": 4333.0, "au": 5.203, "ly": 0.0, "moons": 95, "seed": 67, "spot": true,
		"desc": "Газовый гигант H/He: пояса и зоны, Большое Красное Пятно — шторм больше Земли. 95 известных спутников."},
	{"id": "saturn", "name": "Сатурн", "star": "sun", "type": "gas", "radius": 9.45, "gravity": 1.065, "mass": 95.2,
		"day_h": 10.7, "tilt": 26.7, "temp_c": -140.0, "albedo": 0.47, "pressure": 0.0, "clouds": 0.0, "atmo": 1.0,
		"color": Color(0.85, 0.78, 0.55), "band_a": Color(0.88, 0.8, 0.58), "band_b": Color(0.7, 0.6, 0.4), "band_c": Color(0.93, 0.86, 0.66),
		"sea": -1.0, "ice_lat": 0.99, "year_d": 10759.0, "au": 9.537, "ly": 0.0, "moons": 146, "seed": 83,
		"rings": {"inner": 1.24, "outer": 2.27, "opacity": 0.9, "color_a": Color(0.75, 0.68, 0.55), "color_b": Color(0.45, 0.4, 0.35)},
		"desc": "Самая выразительная система колец: кольца A/B/C с делением Кассини, mostly водяной лёд. 146 спутников."},
	{"id": "uranus", "name": "Уран", "star": "sun", "type": "ice", "radius": 4.01, "gravity": 0.889, "mass": 14.5,
		"day_h": -17.2, "tilt": 97.8, "temp_c": -195.0, "albedo": 0.51, "pressure": 0.0, "clouds": 0.0, "atmo": 0.8,
		"color": Color(0.55, 0.8, 0.85), "band_a": Color(0.6, 0.85, 0.88), "band_b": Color(0.45, 0.7, 0.8), "band_c": Color(0.7, 0.9, 0.92),
		"sea": -1.0, "ice_lat": 0.99, "year_d": 30687.0, "au": 19.19, "ly": 0.0, "moons": 28, "seed": 97,
		"rings": {"inner": 1.6, "outer": 2.0, "opacity": 0.25, "color_a": Color(0.5, 0.55, 0.6), "color_b": Color(0.3, 0.35, 0.4)},
		"desc": "Ледяной гигант (водород/гелий/метан), наклон оси 98° — катится вокруг Солнца. Бледные кольца."},
	{"id": "neptune", "name": "Нептун", "star": "sun", "type": "ice", "radius": 3.88, "gravity": 1.14, "mass": 17.1,
		"day_h": 16.1, "tilt": 28.3, "temp_c": -200.0, "albedo": 0.41, "pressure": 0.0, "clouds": 0.0, "atmo": 0.8,
		"color": Color(0.25, 0.45, 0.85), "band_a": Color(0.3, 0.5, 0.9), "band_b": Color(0.15, 0.3, 0.7), "band_c": Color(0.45, 0.65, 0.95),
		"sea": -1.0, "ice_lat": 0.99, "year_d": 60190.0, "au": 30.07, "ly": 0.0, "moons": 16, "seed": 113,
		"rings": {"inner": 1.7, "outer": 2.1, "opacity": 0.2, "color_a": Color(0.4, 0.45, 0.55), "color_b": Color(0.25, 0.3, 0.4)},
		"desc": "Самый далёкий гигант: ветры до 2100 км/ч, метан даёт глубокий синий цвет. 16 спутников."},
	{"id": "pluto", "name": "Плутон", "star": "sun", "type": "rock", "radius": 0.18, "gravity": 0.063, "mass": 0.0218,
		"day_h": -153.3, "tilt": 122.5, "temp_c": -229.0, "albedo": 0.52, "pressure": 0.00001, "clouds": 0.0, "atmo": 0.05,
		"color": Color(0.65, 0.5, 0.4), "sea": -1.0, "ice_lat": 0.35, "year_d": 90800.0, "au": 39.48, "ly": 0.0, "moons": 5, "seed": 131,
		"desc": "Карликовая планета Kuiper belt: азотные льды, сердце Томбо, тонкая N₂-атмосфера."},
	# === Экзопланеты ===
	{"id": "proxima_b", "name": "Proxima b", "star": "proxima", "type": "rock", "radius": 1.03, "gravity": 1.0, "mass": 1.07,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -39.0, "albedo": 0.3, "pressure": 0.5, "clouds": 0.4, "atmo": 0.6,
		"color": Color(0.6, 0.45, 0.4), "sea": 0.45, "ice_lat": 0.7, "year_d": 11.2, "au": 0.0485, "ly": 4.24, "moons": 0, "seed": 151,
		"desc": "Ближайшая к нам экзопланета (4.24 св. лет): в зоне обитаемости красного карлика, вероятно приливно захвачена."},
	{"id": "trappist_b", "name": "TRAPPIST-1 b", "star": "trappist", "type": "rock", "radius": 1.086, "gravity": 1.1, "mass": 1.08,
		"day_h": 0.0, "tilt": 0.0, "temp_c": 127.0, "albedo": 0.1, "pressure": 1.0, "clouds": 0.3, "atmo": 0.7,
		"color": Color(0.5, 0.45, 0.42), "sea": -1.0, "ice_lat": 0.95, "year_d": 1.51, "au": 0.011, "ly": 40.7, "moons": 0, "seed": 161,
		"desc": "Внутренняя планета системы TRAPPIST-1: раскалена, вероятно без атмосферы. Данные оценочные."},
	{"id": "trappist_c", "name": "TRAPPIST-1 c", "star": "trappist", "type": "rock", "radius": 0.788, "gravity": 0.9, "mass": 1.16,
		"day_h": 0.0, "tilt": 0.0, "temp_c": 69.0, "albedo": 0.1, "pressure": 1.0, "clouds": 0.3, "atmo": 0.7,
		"color": Color(0.55, 0.48, 0.42), "sea": -1.0, "ice_lat": 0.9, "year_d": 2.42, "au": 0.016, "ly": 40.7, "moons": 0, "seed": 163,
		"desc": "Каменная планета в системе ультрахолодного карлика, 40.7 св. лет от нас."},
	{"id": "trappist_d", "name": "TRAPPIST-1 d", "star": "trappist", "type": "rock", "radius": 0.92, "gravity": 0.8, "mass": 0.39,
		"day_h": 0.0, "tilt": 0.0, "temp_c": 15.0, "albedo": 0.25, "pressure": 0.5, "clouds": 0.4, "atmo": 0.6,
		"color": Color(0.5, 0.5, 0.45), "sea": 0.45, "ice_lat": 0.75, "year_d": 4.05, "au": 0.022, "ly": 40.7, "moons": 0, "seed": 167,
		"desc": "Самая лёгкая известная планета системы (0.39 M⊕), возможна вода."},
	{"id": "trappist_e", "name": "TRAPPIST-1 e", "star": "trappist", "type": "rock", "radius": 0.91, "gravity": 0.85, "mass": 0.69,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -22.0, "albedo": 0.3, "pressure": 1.0, "clouds": 0.45, "atmo": 0.7,
		"color": Color(0.45, 0.55, 0.5), "sea": 0.45, "ice_lat": 0.7, "year_d": 6.1, "au": 0.029, "ly": 40.7, "moons": 0, "seed": 173,
		"desc": "Один из лучших кандидатов на обитаемость в системе TRAPPIST-1: каменная, в зоне обитаемости."},
	{"id": "trappist_f", "name": "TRAPPIST-1 f", "star": "trappist", "type": "rock", "radius": 0.957, "gravity": 0.9, "mass": 0.68,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -54.0, "albedo": 0.3, "pressure": 1.0, "clouds": 0.45, "atmo": 0.7,
		"color": Color(0.5, 0.55, 0.6), "sea": 0.45, "ice_lat": 0.65, "year_d": 9.21, "au": 0.038, "ly": 40.7, "moons": 0, "seed": 179,
		"desc": "Холоднее Земли, возможен ледяной панцирь или океан под льдом."},
	{"id": "trappist_g", "name": "TRAPPIST-1 g", "star": "trappist", "type": "rock", "radius": 1.049, "gravity": 1.0, "mass": 1.15,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -74.0, "albedo": 0.3, "pressure": 1.0, "clouds": 0.45, "atmo": 0.7,
		"color": Color(0.5, 0.55, 0.55), "sea": 0.45, "ice_lat": 0.6, "year_d": 12.35, "au": 0.045, "ly": 40.7, "moons": 0, "seed": 181,
		"desc": "Самая большая планета системы по радиусу среди обитаемой зоны, возможен водный мир."},
	{"id": "trappist_h", "name": "TRAPPIST-1 h", "star": "trappist", "type": "rock", "radius": 0.32, "gravity": 0.4, "mass": 0.33,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -100.0, "albedo": 0.25, "pressure": 0.1, "clouds": 0.2, "atmo": 0.3,
		"color": Color(0.55, 0.5, 0.48), "sea": -1.0, "ice_lat": 0.5, "year_d": 18.77, "au": 0.062, "ly": 40.7, "moons": 0, "seed": 191,
		"desc": "Внешняя и самая малая планета системы: ледяной мир за зоной обитаемости."},
	{"id": "kepler452b", "name": "Kepler-452b", "star": "kepler452", "type": "rock", "radius": 1.63, "gravity": 1.4, "mass": 5.0,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -8.0, "albedo": 0.3, "pressure": 1.2, "clouds": 0.5, "atmo": 0.8,
		"color": Color(0.4, 0.65, 0.55), "sea": 0.45, "ice_lat": 0.7, "year_d": 384.8, "au": 1.046, "ly": 1800.0, "moons": 0, "seed": 193,
		"desc": "«Супер-Земля» у звезды, похожей на Солнце: год 385 суток, в зоне обитаемости (1800 св. лет)."},
	{"id": "toi700d", "name": "TOI-700 d", "star": "toi700", "type": "rock", "radius": 1.07, "gravity": 1.0, "mass": 1.72,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -5.0, "albedo": 0.3, "pressure": 1.0, "clouds": 0.5, "atmo": 0.8,
		"color": Color(0.45, 0.6, 0.5), "sea": 0.45, "ice_lat": 0.7, "year_d": 37.4, "au": 0.163, "ly": 101.4, "moons": 0, "seed": 197,
		"desc": "Землеподобная планета в зоне обитаемости красного карлика TOI-700 (TESS, 2020)."},
	{"id": "k218b", "name": "K2-18 b", "star": "k218", "type": "subneptune", "radius": 2.61, "gravity": 1.5, "mass": 8.6,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -8.0, "albedo": 0.3, "pressure": 0.0, "clouds": 0.0, "atmo": 1.0,
		"color": Color(0.5, 0.6, 0.7), "band_a": Color(0.6, 0.68, 0.75), "band_b": Color(0.45, 0.52, 0.62), "band_c": Color(0.7, 0.78, 0.85),
		"sea": -1.0, "ice_lat": 0.99, "year_d": 32.9, "au": 0.1429, "ly": 124.0, "moons": 0, "seed": 199,
		"desc": "Суб-нептун с водяным паром в атмосфере; кандидат на Hycean-мир. Твёрдой поверхности нет."},
	{"id": "55cnc_e", "name": "55 Cancri e", "star": "55cnc", "type": "lava", "radius": 1.875, "gravity": 2.3, "mass": 8.08,
		"day_h": 0.0, "tilt": 0.0, "temp_c": 1700.0, "albedo": 0.1, "pressure": 0.0, "clouds": 0.0, "atmo": 0.3,
		"color": Color(0.5, 0.2, 0.1), "sea": -1.0, "ice_lat": 0.99, "year_d": 0.736, "au": 0.0154, "ly": 41.0, "moons": 0, "seed": 211, "lava_glow": 0.8,
		"desc": "Лавовая супер-Земля в 0.015 а.е. от звезды: год длится 17 часов, поверхность оплавлена."},
	{"id": "lhs1140b", "name": "LHS 1140 b", "star": "lhs1140", "type": "rock", "radius": 1.73, "gravity": 1.8, "mass": 5.6,
		"day_h": 0.0, "tilt": 0.0, "temp_c": -43.0, "albedo": 0.3, "pressure": 0.5, "clouds": 0.4, "atmo": 0.6,
		"color": Color(0.55, 0.5, 0.45), "sea": 0.45, "ice_lat": 0.65, "year_d": 24.7, "au": 0.0897, "ly": 48.6, "moons": 0, "seed": 223,
		"desc": "Плотная супер-Земля в зоне обитаемости; возможен водный мир или ледяной панцирь."},
]


## Полный каталог: базовые планеты + все экзопланеты NASA (data/exoplanets.json).
## Индексы базовых планет не меняются, экзопланеты идут после них.
static var _loaded := false
static var _all_planets: Array = []
static var _all_stars: Array = []
static var _star_map: Dictionary = {}
static var _planets_by_star: Dictionary = {}


static func _color_from(v, fallback: Color) -> Color:
	if typeof(v) == TYPE_ARRAY and v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return fallback


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_all_planets.append_array(PLANETS)
	for i in range(PLANETS.size()):
		var sid: String = PLANETS[i]["star"]
		if not _planets_by_star.has(sid):
			_planets_by_star[sid] = []
		_planets_by_star[sid].append(i)
	for s in STARS:
		_star_map[s["id"]] = s
		_all_stars.append(s)
	if not FileAccess.file_exists("res://data/exoplanets.json"):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/exoplanets.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for s in parsed.get("stars", []):
		var ns: Dictionary = s.duplicate()
		ns["color"] = _color_from(s.get("color"), Color(1, 0.9, 0.8))
		_star_map[ns["id"]] = ns
		_all_stars.append(ns)
	for p in parsed.get("planets", []):
		var np: Dictionary = p.duplicate()
		for key in ["color", "band_a", "band_b", "band_c"]:
			if np.has(key):
				np[key] = _color_from(np[key], Color(0.5, 0.5, 0.5))
		var idx := _all_planets.size()
		_all_planets.append(np)
		var sid: String = np["star"]
		if not _planets_by_star.has(sid):
			_planets_by_star[sid] = []
		_planets_by_star[sid].append(idx)


static func planets() -> Array:
	_ensure_loaded()
	return _all_planets


static func all_stars() -> Array:
	_ensure_loaded()
	return _all_stars


static func star_by_id(id: String) -> Dictionary:
	_ensure_loaded()
	if _star_map.has(id):
		return _star_map[id]
	return STARS[0]


static func planets_of_star(star_id: String) -> Array:
	_ensure_loaded()
	return _planets_by_star.get(star_id, [])


static func is_landable(p: Dictionary) -> bool:
	return p["type"] == "rock" or p["type"] == "lava"


static func is_gas(p: Dictionary) -> bool:
	return p["type"] == "gas" or p["type"] == "ice" or p["type"] == "subneptune"
