class_name IslandScatter
extends RefCounted
## Seeded Bird Island scatter placer (Section 4.4):
## - 6 fruit trees on upper terrace west of col 36 (>= 3 tiles apart)
## - 40 leaf trees (>= 3 tiles apart, denser near cliffs/terrace)
## - 8 rocks, 10 bushes (>= 2 tiles apart)
## - 50 flowers in clusters of 3-6
## Validates flood-fill reachability after placement; retries with seed + 1 if blocked.

const TreeScene = preload("res://scenes/tree.tscn")
const RockScene = preload("res://scenes/rock.tscn")
const BushScene = preload("res://scenes/bush.tscn")
const FlowerScript = preload("res://scripts/entities/flower_entity.gd")

const FRUIT_TREE_COUNT: int = 6
const FRUIT_MAX_COL: int = 36
const LEAF_TREE_COUNT: int = 40
const TREE_MIN_SPACING: int = 3
const ROCK_COUNT: int = 8
const BUSH_COUNT: int = 10
const PROP_MIN_SPACING: int = 2
const FLOWER_TARGET_COUNT: int = 50
const FLOWER_VARIANTS: Array[String] = ["", "pink", "blue"]
const MAX_SCATTER_RETRIES: int = 16


static func populate(grid: WorldGrid, entities_root: Node2D, world_seed: int) -> Dictionary:
	for attempt: int in range(MAX_SCATTER_RETRIES):
		var plan: Dictionary = _plan_scatter(grid, world_seed + attempt)
		var solid_tiles: Array = plan["solid_tiles"] as Array
		# Temporarily mark solid tiles unwalkable to check flood-fill reachability
		for t: Vector2i in solid_tiles:
			grid.set_walkable(t, false)
		var missing: Array[String] = BirdIslandValidator.find_unreachable_targets(grid)
		if missing.is_empty():
			return _instantiate_plan(grid, entities_root, plan)
		# Revert and try seed + 1
		for t: Vector2i in solid_tiles:
			grid.set_walkable(t, true)

	push_warning("IslandScatter: reachability fallback used for seed %d" % world_seed)
	return {"trees": {}, "rocks": {}, "bushes": [], "flowers": []}


static func _plan_scatter(grid: WorldGrid, seed_val: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 31 + 7

	var fruit_tiles: Array[Vector2i] = []
	var leaf_tiles: Array[Vector2i] = []
	var rock_tiles: Array[Vector2i] = []
	var bush_tiles: Array[Vector2i] = []
	var flower_tiles: Array[Dictionary] = []
	var solid_tiles: Array[Vector2i] = []
	var occupied: Dictionary = {}

	# Collect all free grass candidates
	var upper_west: Array[Vector2i] = []
	var all_grass: Array[Vector2i] = []
	var cliff_edge_grass: Array[Vector2i] = []
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var p := Vector2i(x, y)
			if not GridUtil.is_free(grid, p):
				continue
			var g: int = grid.get_ground(p)
			if g != WorldGrid.TileKind.GRASS and g != WorldGrid.TileKind.GRASS_ALT:
				continue
			all_grass.append(p)
			if grid.get_elevation(p) == 2 and x < FRUIT_MAX_COL:
				upper_west.append(p)
			if _near_cliff_or_terrace(grid, p):
				cliff_edge_grass.append(p)

	# 1. 6 Fruit trees on upper terrace west of col 36 (>= 3 tiles apart)
	_shuffle_vec2i(upper_west, rng)
	for p: Vector2i in upper_west:
		if fruit_tiles.size() >= FRUIT_TREE_COUNT:
			break
		if _far_enough(p, fruit_tiles, TREE_MIN_SPACING):
			fruit_tiles.append(p)
			solid_tiles.append(p)
			occupied[p] = true

	# 2. 40 Leaf trees (>= 3 tiles apart, biased denser near cliffs & terrace)
	var all_trees: Array[Vector2i] = fruit_tiles.duplicate()
	_shuffle_vec2i(cliff_edge_grass, rng)
	_shuffle_vec2i(all_grass, rng)
	var leaf_candidates: Array[Vector2i] = []
	leaf_candidates.append_array(cliff_edge_grass)
	leaf_candidates.append_array(all_grass)
	for p: Vector2i in leaf_candidates:
		if leaf_tiles.size() >= LEAF_TREE_COUNT:
			break
		if occupied.has(p):
			continue
		if _far_enough(p, all_trees, TREE_MIN_SPACING):
			leaf_tiles.append(p)
			all_trees.append(p)
			solid_tiles.append(p)
			occupied[p] = true

	# 3. 8 Rocks (>= 2 tiles apart)
	_shuffle_vec2i(all_grass, rng)
	for p: Vector2i in all_grass:
		if rock_tiles.size() >= ROCK_COUNT:
			break
		if occupied.has(p):
			continue
		if _far_enough(p, rock_tiles, PROP_MIN_SPACING) and _far_enough(p, all_trees, PROP_MIN_SPACING):
			rock_tiles.append(p)
			solid_tiles.append(p)
			occupied[p] = true

	# 4. 10 Bushes (>= 2 tiles apart)
	for p: Vector2i in all_grass:
		if bush_tiles.size() >= BUSH_COUNT:
			break
		if occupied.has(p):
			continue
		if _far_enough(p, bush_tiles, PROP_MIN_SPACING) and _far_enough(p, solid_tiles, PROP_MIN_SPACING):
			bush_tiles.append(p)
			solid_tiles.append(p)
			occupied[p] = true

	# 5. 50 Flowers in clusters of 3-6 (walkable)
	var flower_used: Dictionary = {}
	var safety: int = 0
	while flower_tiles.size() < FLOWER_TARGET_COUNT and safety < 200:
		safety += 1
		if all_grass.is_empty():
			break
		var anchor: Vector2i = all_grass[rng.randi_range(0, all_grass.size() - 1)]
		var cluster_size: int = rng.randi_range(3, 6)
		var variant: String = FLOWER_VARIANTS[rng.randi_range(0, FLOWER_VARIANTS.size() - 1)]
		for _c: int in range(cluster_size):
			if flower_tiles.size() >= FLOWER_TARGET_COUNT:
				break
			var fp: Vector2i = anchor + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
			if occupied.has(fp) or flower_used.has(fp) or not GridUtil.is_free(grid, fp):
				continue
			var fg: int = grid.get_ground(fp)
			if fg != WorldGrid.TileKind.GRASS and fg != WorldGrid.TileKind.GRASS_ALT:
				continue
			flower_used[fp] = true
			flower_tiles.append({"tile": fp, "variant": variant})

	return {
		"fruit_tiles": fruit_tiles,
		"leaf_tiles": leaf_tiles,
		"rock_tiles": rock_tiles,
		"bush_tiles": bush_tiles,
		"flower_tiles": flower_tiles,
		"solid_tiles": solid_tiles,
	}


static func _instantiate_plan(grid: WorldGrid, entities_root: Node2D, plan: Dictionary) -> Dictionary:
	var trees_by_id: Dictionary = {}
	var rocks_by_id: Dictionary = {}
	var bushes: Array[Node] = []
	var flowers: Array[Node] = []

	for t: Vector2i in plan["fruit_tiles"] as Array:
		grid.set_reserved(t, true)
		var tree: TreeEntity = TreeScene.instantiate() as TreeEntity
		entities_root.add_child(tree)
		tree.setup(t, true, false)
		trees_by_id[tree.entity_id] = tree

	var leaf_idx: int = 0
	for t: Vector2i in plan["leaf_tiles"] as Array:
		grid.set_reserved(t, true)
		var tree: TreeEntity = TreeScene.instantiate() as TreeEntity
		entities_root.add_child(tree)
		tree.setup(t, false, leaf_idx % 4 == 0)
		trees_by_id[tree.entity_id] = tree
		leaf_idx += 1

	for t: Vector2i in plan["rock_tiles"] as Array:
		grid.set_reserved(t, true)
		var rock: RockEntity = RockScene.instantiate() as RockEntity
		entities_root.add_child(rock)
		rock.setup(t)
		rocks_by_id[rock.entity_id] = rock

	for t: Vector2i in plan["bush_tiles"] as Array:
		grid.set_reserved(t, true)
		var bush: BushEntity = BushScene.instantiate() as BushEntity
		entities_root.add_child(bush)
		bush.setup(t)
		bushes.append(bush)

	for fd: Dictionary in plan["flower_tiles"] as Array:
		var fl: Node2D = FlowerScript.new()
		entities_root.add_child(fl)
		fl.call("setup", fd["tile"] as Vector2i, String(fd["variant"]))
		flowers.append(fl)

	return {
		"trees": trees_by_id,
		"rocks": rocks_by_id,
		"bushes": bushes,
		"flowers": flowers,
	}


static func _near_cliff_or_terrace(grid: WorldGrid, p: Vector2i) -> bool:
	if grid.get_elevation(p) == 2:
		return true
	for dy: int in range(-3, 4):
		for dx: int in range(-3, 4):
			var q: Vector2i = p + Vector2i(dx, dy)
			if grid.in_bounds(q) and grid.get_cliff(q) != WorldGrid.TileKind.NONE:
				return true
	return false


static func _far_enough(p: Vector2i, existing: Array[Vector2i], min_dist: int) -> bool:
	for o: Vector2i in existing:
		if maxi(abs(p.x - o.x), abs(p.y - o.y)) < min_dist:
			return false
	return true


static func _shuffle_vec2i(arr: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
