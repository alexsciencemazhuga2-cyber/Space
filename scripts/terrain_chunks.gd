class_name TerrainChunks
extends Node3D
## Бесшовный бесконечный мир как в No Man's Sky: рельеф генерируется
## чанками вокруг игрока с LOD, процедурное наполнение (флора, камни,
## кристаллы) по детерминированному сид чанка. Швы исчезают, потому что
## высота считается из одного глобального noise в глобальных координатах.

const CHUNK_SIZE := 256.0
const VIEW_RADIUS := 2

var noise: FastNoiseLite
var height_scale := 40.0
var palette: Dictionary = {}
var biome := "temperate"

var _chunks: Dictionary = {}
var _resources: Array = []
var _player_chunk := Vector2i(1 << 30, 1 << 30)
var _queue: Array = []


func setup(p_noise: FastNoiseLite, p_palette: Dictionary, p_biome: String, p_height_scale: float) -> void:
	noise = p_noise
	palette = p_palette
	biome = p_biome
	height_scale = p_height_scale


func height_at(x: float, z: float) -> float:
	if noise == null:
		return 0.0
	return noise.get_noise_2d(x, z) * height_scale


func update_around(pos: Vector3, immediate := false) -> void:
	if noise == null:
		return
	var pc := Vector2i(floori(pos.x / CHUNK_SIZE), floori(pos.z / CHUNK_SIZE))
	if pc != _player_chunk:
		_player_chunk = pc
		var wanted := {}
		for dx in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
			for dz in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
				wanted[Vector2i(pc.x + dx, pc.y + dz)] = true
		for key in _chunks.keys():
			if not wanted.has(key):
				_unload_chunk(key)
		_queue.clear()
		for key in wanted.keys():
			if not _chunks.has(key):
				_queue.append(key)
		_queue.sort_custom(func(a, b): return a.distance_squared_to(pc) < b.distance_squared_to(pc))
	var budget := 1000 if immediate else 2
	while not _queue.is_empty() and budget > 0:
		var key: Vector2i = _queue.pop_front()
		if _chunks.has(key):
			continue
		_generate_chunk(key)
		budget -= 1


func _unload_chunk(key: Vector2i) -> void:
	var root: Node3D = _chunks[key]
	for r in root.get_meta("resources", []):
		_resources.erase(r)
	root.queue_free()
	_chunks.erase(key)


func _generate_chunk(coord: Vector2i) -> void:
	var origin := Vector2(coord.x * CHUNK_SIZE, coord.y * CHUNK_SIZE)
	var dist := maxi(absi(coord.x - _player_chunk.x), absi(coord.y - _player_chunk.y))
	var seg := 24 if dist <= 1 else 8

	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [coord.x, coord.y]
	add_child(root)

	var mi := MeshInstance3D.new()
	mi.mesh = MeshFactory.terrain_chunk(noise, origin, CHUNK_SIZE, seg, height_scale, palette)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	root.add_child(mi)

	# Детерминированное наполнение чанка.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(coord.x) * 73856093 ^ int(coord.y) * 19349663
	var chunk_resources: Array = []
	for k in range(8):
		var wx := origin.x + rng.randf() * CHUNK_SIZE
		var wz := origin.y + rng.randf() * CHUNK_SIZE
		var y := noise.get_noise_2d(wx, wz) * height_scale
		var kind := "metal"
		var node: Node3D
		var roll := rng.randf()
		if biome == "lava":
			if roll < 0.65:
				node = _rock_node(rng, 0.6, 1.8, Color(0.2, 0.1, 0.08))
			else:
				kind = "crystal"
				node = MeshFactory.make_crystal(rng.randi(), Color(1.0, 0.5, 0.1))
		elif biome == "cold":
			if roll < 0.65:
				node = _rock_node(rng, 0.6, 1.8, Color(0.85, 0.9, 1.0))
			else:
				kind = "crystal"
				node = MeshFactory.make_crystal(rng.randi())
		elif biome == "temperate" and roll < 0.4:
			kind = "tree"
			node = MeshFactory.make_tree(rng.randi())
		elif roll < 0.65:
			node = _rock_node(rng, 0.6, 1.8, Color(0.45, 0.42, 0.4))
		else:
			kind = "crystal"
			node = MeshFactory.make_crystal(rng.randi())
		node.position = Vector3(wx, y, wz)
		root.add_child(node)
		if kind == "metal" or kind == "crystal":
			var entry := {"node": node, "kind": kind}
			_resources.append(entry)
			chunk_resources.append(entry)
	root.set_meta("resources", chunk_resources)
	_chunks[coord] = root


func _rock_node(rng: RandomNumberGenerator, min_r: float, max_r: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = MeshFactory.rock(rng.randf_range(min_r, max_r), rng.randi())
	mi.material_override = MeshFactory.material(color, 0.4, 0.7)
	return mi


func nearest_resource(pos: Vector3, max_dist: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for r in _resources:
		var node: Node3D = r["node"]
		if not is_instance_valid(node):
			continue
		var d := node.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = r
	return best


func remove_resource(node: Node3D) -> void:
	for r in _resources:
		if r["node"] == node:
			_resources.erase(r)
			break
	node.queue_free()
