extends SceneTree
## Headless-валидация: загружает все скрипты, сцены и шейдеры проекта.

const SCRIPTS := [
	"res://scripts/game_state.gd",
	"res://scripts/universe_data.gd",
	"res://scripts/mesh_factory.gd",
	"res://scripts/rocket_factory.gd",
	"res://scripts/scene_kit.gd",
	"res://scripts/touch_joystick.gd",
	"res://scripts/main_menu.gd",
	"res://scripts/flight.gd",
	"res://scripts/planet_scene.gd",
	"res://scripts/workshop.gd",
	"res://scripts/galaxy_map.gd",
	"res://scripts/system_map.gd",
	"res://scripts/terrain_chunks.gd",
	"res://scripts/solar_system.gd",
]
const SCENES := [
	"res://scenes/main_menu.tscn",
	"res://scenes/flight.tscn",
	"res://scenes/planet.tscn",
	"res://scenes/workshop.tscn",
	"res://scenes/galaxy.tscn",
	"res://scenes/system.tscn",
	"res://scenes/solar.tscn",
]
const SHADERS := [
	"res://shaders/atmosphere.gdshader",
	"res://shaders/planet_surface.gdshader",
	"res://shaders/clouds.gdshader",
	"res://shaders/rings.gdshader",
	"res://shaders/starfield.gdshader",
	"res://shaders/nebula.gdshader",
	"res://shaders/orrery_planet.gdshader",
]


func _init() -> void:
	var failed := 0
	for p in SCRIPTS:
		var s = load(p)
		if s == null:
			printerr("FAILED script: ", p)
			failed += 1
		else:
			print("OK script: ", p)
	for p in SCENES:
		var s = load(p)
		if s == null:
			printerr("FAILED scene: ", p)
			failed += 1
		else:
			print("OK scene: ", p)
	for p in SHADERS:
		var s = load(p)
		if s == null:
			printerr("FAILED shader: ", p)
			failed += 1
		else:
			print("OK shader: ", p)
	var sphere := MeshFactory.cube_sphere(10.0, 8)
	print("cube_sphere surfaces: ", sphere.get_surface_count())
	var design := RocketFactory.new_design()
	var rocket := RocketFactory.build(design)
	print("rocket children: ", rocket.get_child_count())
	print("delta-v: ", RocketFactory.total_delta_v(design), " TWR: ", RocketFactory.liftoff_twr(design))
	var terrain_data := MeshFactory.terrain(100.0, 8, 10.0, 42)
	print("terrain surfaces: ", terrain_data[0].get_surface_count())
	print("planets in catalog: ", UniverseData.planets().size())
	print("VALIDATION_FAILED=", failed)
	quit(1 if failed > 0 else 0)
