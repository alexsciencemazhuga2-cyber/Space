class_name RocketFactory
extends RefCounted
## SFS-подобная модель ракеты: стадии, боковые бустеры, реальные расчёты
## (масса, тяга, Isp, дельта-V по Циолковскому для каждой стадии,
## тяго-вооружённость на старте, центр масс) и визуальная сборка.
## Дизайн: {"stages": [{"engines": int, "tanks": int, "boosters": int}], "capsule": bool, "fins": bool}

const G0 := 9.80665

const ENG_MASS := 900.0        # кг, двигатель
const ENG_THRUST := 500000.0   # Н
const ENG_ISP_SEA := 300.0     # с
const ENG_ISP_VAC := 350.0     # с

const TANK_DRY := 400.0        # кг сухой бак
const TANK_FUEL := 8000.0      # кг топлива в баке

const BOOST_DRY := 700.0       # бустер: бак + двигатель, сухая масса
const BOOST_FUEL := 6000.0     # кг топлива в бустере
const BOOST_THRUST := 350000.0 # Н

const CAPSULE_MASS := 1000.0   # капсула экипажа + авионика
const FINS_MASS := 100.0       # стабилизаторы


static func new_design() -> Dictionary:
	return {"stages": [{"engines": 1, "tanks": 2, "boosters": 0}], "capsule": true, "fins": true}


static func stage_dry(st: Dictionary) -> float:
	return float(st["engines"]) * ENG_MASS + float(st["tanks"]) * TANK_DRY + float(st["boosters"]) * BOOST_DRY


static func stage_fuel(st: Dictionary) -> float:
	return float(st["tanks"]) * TANK_FUEL + float(st["boosters"]) * BOOST_FUEL


static func stage_thrust(st: Dictionary) -> float:
	return float(st["engines"]) * ENG_THRUST + float(st["boosters"]) * BOOST_THRUST


static func stage_wet(st: Dictionary) -> float:
	return stage_dry(st) + stage_fuel(st)


static func payload_mass(design: Dictionary) -> float:
	var m := 0.0
	if design.get("capsule", true):
		m += CAPSULE_MASS
	if design.get("fins", true):
		m += FINS_MASS
	return m


## Влажная масса всего, что находится ВЫШЕ стадии i (полезная нагрузка + верхние стадии).
static func upper_wet(design: Dictionary, i: int) -> float:
	var m := payload_mass(design)
	var stages: Array = design["stages"]
	for j in range(i + 1, stages.size()):
		m += stage_wet(stages[j])
	return m


## Дельта-V стадии с учётом массы верхних ступеней (Циолковский, вакуумный Isp).
static func stage_delta_v(design: Dictionary, i: int) -> float:
	var stages: Array = design["stages"]
	if i < 0 or i >= stages.size():
		return 0.0
	var st: Dictionary = stages[i]
	var fuel := stage_fuel(st)
	var m0 := stage_dry(st) + fuel + upper_wet(design, i)
	var m1 := m0 - fuel
	if fuel <= 0.0 or m1 <= 0.0:
		return 0.0
	return ENG_ISP_VAC * G0 * log(m0 / m1)


static func total_delta_v(design: Dictionary) -> float:
	var dv := 0.0
	for i in range(design["stages"].size()):
		dv += stage_delta_v(design, i)
	return dv


static func total_wet(design: Dictionary) -> float:
	var m := payload_mass(design)
	for st in design["stages"]:
		m += stage_wet(st)
	return m


static func total_dry(design: Dictionary) -> float:
	var m := payload_mass(design)
	for st in design["stages"]:
		m += stage_dry(st)
	return m


static func liftoff_twr(design: Dictionary) -> float:
	var stages: Array = design["stages"]
	if stages.is_empty():
		return 0.0
	var weight := total_wet(design) * G0
	if weight <= 0.0:
		return 0.0
	return stage_thrust(stages[0]) / weight


static func center_of_mass(design: Dictionary) -> float:
	var parts := get_parts(design)
	var sum := 0.0
	var mass := 0.0
	for p in parts:
		sum += float(p["y"]) * float(p["mass"])
		mass += float(p["mass"])
	return sum / mass if mass > 0.0 else 0.0


static func total_height(design: Dictionary) -> float:
	var h := 0.0
	for p in get_parts(design):
		h = maxf(h, float(p["y"]) + float(p["h"]) * 0.5)
	return h


## Список деталей снизу вверх для визуальной сборки и расчёта центра масс.
static func get_parts(design: Dictionary) -> Array:
	var parts: Array = []
	var stages: Array = design["stages"]
	var y := 0.0
	for i in range(stages.size()):
		var st: Dictionary = stages[i]
		var stage_base := y
		if int(st["engines"]) > 0:
			var h := 1.2
			parts.append({"kind": "engines", "y": y + h * 0.5, "h": h, "r": 0.75,
				"mass": float(st["engines"]) * ENG_MASS, "stage": i, "count": int(st["engines"]), "x": 0.0})
			y += h
		var tank_start := y
		for t in range(int(st["tanks"])):
			var h := 2.4
			parts.append({"kind": "tank", "y": y + h * 0.5, "h": h, "r": 0.7,
				"mass": TANK_DRY + TANK_FUEL, "stage": i, "count": 1, "x": 0.0})
			y += h
		var tank_height := y - tank_start
		if int(st["boosters"]) > 0:
			var bottom := stage_base
			var top := maxi(y, bottom + 1.2)
			var bh := top - bottom
			for b in range(int(st["boosters"])):
				var side := -1.0 if b % 2 == 0 else 1.0
				var rank := int(b / 2)
				parts.append({"kind": "booster", "y": (bottom + top) * 0.5, "h": bh, "r": 0.45,
					"mass": BOOST_DRY + BOOST_FUEL, "stage": i, "count": 1, "x": side * (1.15 + rank * 0.9)})
		if i == 0 and design.get("fins", true):
			parts.append({"kind": "fins", "y": stage_base + 0.9, "h": 1.2, "r": 0.95,
				"mass": FINS_MASS, "stage": 0, "count": 4, "x": 0.0})
	if design.get("capsule", true):
		var h := 2.0
		parts.append({"kind": "capsule", "y": y + h * 0.5, "h": h, "r": 0.7,
			"mass": CAPSULE_MASS, "stage": stages.size(), "count": 1, "x": 0.0})
		y += h
	return parts


static func bell_mesh() -> ArrayMesh:
	var profile := PackedVector2Array([
		Vector2(0.5, 0.0), Vector2(0.44, 0.25), Vector2(0.36, 0.5),
		Vector2(0.28, 0.75), Vector2(0.22, 1.0), Vector2(0.18, 1.2)])
	return MeshFactory.lathe(profile, 20)


static func nose_mesh() -> ArrayMesh:
	var profile := PackedVector2Array()
	var steps := 12
	for i in range(steps + 1):
		var t := float(i) / steps
		profile.append(Vector2(0.7 * sqrt(maxf(0.0, 1.0 - t * t)), t))
	return MeshFactory.lathe(profile, 24)


static func build(design: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Rocket"
	var body_mat := MeshFactory.material(Color(0.92, 0.92, 0.94), 0.1, 0.4)
	var dark_mat := MeshFactory.material(Color(0.22, 0.22, 0.25), 0.9, 0.25)
	var accent_mat := MeshFactory.material(Color(0.85, 0.35, 0.2), 0.3, 0.5)
	var stage_colors := [Color(0.85, 0.35, 0.2), Color(0.2, 0.5, 0.85), Color(0.85, 0.7, 0.2), Color(0.5, 0.8, 0.4)]
	var parts := get_parts(design)
	for p in parts:
		var kind: String = p["kind"]
		var y: float = p["y"]
		var h: float = p["h"]
		var stage_i: int = p["stage"]
		var band_mat: StandardMaterial3D = accent_mat
		if stage_i < stage_colors.size():
			band_mat = MeshFactory.material(stage_colors[stage_i], 0.3, 0.5)
		match kind:
			"engines":
				var count: int = p["count"]
				for k in range(count):
					var bell := MeshInstance3D.new()
					bell.mesh = bell_mesh()
					bell.material_override = dark_mat
					bell.position = Vector3((k - (count - 1) * 0.5) * 0.85, y - h * 0.5, 0)
					root.add_child(bell)
			"tank":
				var tank := MeshInstance3D.new()
				tank.mesh = MeshFactory.cylinder(0.7, h, 20)
				tank.material_override = body_mat
				tank.position = Vector3(0, y, 0)
				root.add_child(tank)
				var band := MeshInstance3D.new()
				band.mesh = MeshFactory.cylinder(0.72, 0.22, 20)
				band.material_override = band_mat
				band.position = Vector3(0, y, 0)
				root.add_child(band)
			"booster":
				var x: float = p["x"]
				var booster := MeshInstance3D.new()
				booster.mesh = MeshFactory.cylinder(0.45, maxf(h - 1.0, 0.5), 16)
				booster.material_override = body_mat
				booster.position = Vector3(x, y + 0.5, 0)
				root.add_child(booster)
				var bband := MeshInstance3D.new()
				bband.mesh = MeshFactory.cylinder(0.47, 0.2, 16)
				bband.material_override = band_mat
				bband.position = Vector3(x, y + 0.5, 0)
				root.add_child(bband)
				var bbell := MeshInstance3D.new()
				bbell.mesh = bell_mesh()
				bbell.scale = Vector3.ONE * 0.7
				bbell.material_override = dark_mat
				bbell.position = Vector3(x, y - h * 0.5, 0)
				root.add_child(bbell)
			"fins":
				for k in range(4):
					var fin := MeshInstance3D.new()
					fin.mesh = MeshFactory.box(Vector3(0.1, h, 0.9))
					fin.material_override = band_mat
					var ang := TAU * k / 4.0
					fin.position = Vector3(cos(ang) * 0.85, y, sin(ang) * 0.85)
					fin.rotation_degrees.y = rad_to_deg(ang)
					root.add_child(fin)
			"capsule":
				var cap := MeshInstance3D.new()
				cap.mesh = MeshFactory.cylinder(0.7, 1.0, 20)
				cap.material_override = body_mat
				cap.position = Vector3(0, y - 0.5, 0)
				root.add_child(cap)
				var top := MeshInstance3D.new()
				top.mesh = nose_mesh()
				top.material_override = band_mat
				top.position = Vector3(0, y, 0)
				root.add_child(top)

	# Реалистичные детали: трасса, межстадийные кольца, иллюминатор, надпись.
	var tank_bottom := INF
	var tank_top := -INF
	var first_tank_y := 0.0
	var has_tank := false
	var has_capsule := false
	var capsule_y := 0.0
	var stage_base := {}
	for p in parts:
		var base_y: float = p["y"] - p["h"] * 0.5
		var si: int = p["stage"]
		if not stage_base.has(si) or base_y < stage_base[si]:
			stage_base[si] = base_y
		if p["kind"] == "tank":
			if not has_tank:
				first_tank_y = p["y"]
			has_tank = true
			tank_bottom = minf(tank_bottom, base_y)
			tank_top = maxf(tank_top, p["y"] + p["h"] * 0.5)
		if p["kind"] == "capsule":
			has_capsule = true
			capsule_y = p["y"]
	if has_tank:
		var raceway := MeshInstance3D.new()
		raceway.mesh = MeshFactory.cylinder(0.05, tank_top - tank_bottom, 8)
		raceway.material_override = dark_mat
		raceway.position = Vector3(0.73, (tank_top + tank_bottom) * 0.5, 0)
		root.add_child(raceway)
		var decal := Label3D.new()
		decal.text = "SPACE"
		decal.font_size = 64
		decal.pixel_size = 0.0035
		decal.modulate = Color(0.12, 0.12, 0.15)
		decal.position = Vector3(0, first_tank_y, 0.71)
		root.add_child(decal)
	for si in stage_base:
		if si > 0:
			var band := MeshInstance3D.new()
			band.mesh = MeshFactory.cylinder(0.73, 0.3, 20)
			band.material_override = dark_mat
			band.position = Vector3(0, stage_base[si], 0)
			root.add_child(band)
	if has_capsule:
		var window := MeshInstance3D.new()
		window.mesh = MeshFactory.box(Vector3(0.25, 0.25, 0.1))
		window.material_override = MeshFactory.emissive_material(Color(0.4, 0.7, 1.0), 2.0)
		window.position = Vector3(0, capsule_y - 0.4, 0.68)
		root.add_child(window)
	return root
