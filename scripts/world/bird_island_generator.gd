class_name BirdIslandGenerator
extends RefCounted
## Deterministic procedural generator for Bird Island (80x60) matching Section 4.4.
## Coordinates base terrain, organic cliffs (CliffBuilder), pond + waterfall,
## Arrival Dock, Uncle's Nest, farm plot, Perch Plaza, 3 villager lots, and dirt paths.

const MAX_SEED_RETRIES: int = 32


static func generate(world_seed: int) -> WorldGrid:
	for attempt: int in range(MAX_SEED_RETRIES):
		var cur_seed: int = world_seed + attempt
		var grid: WorldGrid = _build_once(cur_seed)
		var report: Dictionary = BirdIslandValidator.validate_island(grid)
		if bool(report["ok"]):
			return grid
	push_error("BirdIslandGenerator: failed validation after %d retries from seed %d" % [MAX_SEED_RETRIES, world_seed])
	return _build_once(world_seed)


static func verify_seeds(start_seed: int, count: int = Config.ISLAND_VERIFY_SEED_COUNT) -> Dictionary:
	var passed: int = 0
	var failures: Array[String] = []
	for i: int in range(count):
		var s: int = start_seed + i
		var grid: WorldGrid = generate(s)
		var rep: Dictionary = BirdIslandValidator.validate_island(grid)
		if bool(rep["ok"]):
			passed += 1
		else:
			failures.append(
				"seed=%d corners=%s missing=%s" % [s, str(rep["square_corners"]), str(rep["missing_targets"])]
			)
	return {
		"total": count,
		"passed": passed,
		"failures": failures,
	}


static func _build_once(cur_seed: int) -> WorldGrid:
	var rng := RandomNumberGenerator.new()
	rng.seed = cur_seed
	var grid := WorldGrid.new(Config.ISLAND_WIDTH, Config.ISLAND_HEIGHT)
	grid.seed_used = cur_seed

	_paint_base_ground_and_beach(grid, rng)
	CliffBuilder.build_cliffs(grid, rng)
	_build_pond_and_waterfall(grid)
	_build_arrival_dock(grid)
	_build_landmarks_and_lots(grid, rng)
	_build_dirt_paths(grid)
	return grid


static func _paint_base_ground_and_beach(grid: WorldGrid, rng: RandomNumberGenerator) -> void:
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var p := Vector2i(x, y)
			if y >= Config.ISLAND_DEEP_START_Y:
				grid.set_ground(p, WorldGrid.TileKind.DEEP_WATER)
				grid.set_walkable(p, false)
				grid.set_water_kind(p, WorldGrid.WaterKind.SEA)
				grid.set_elevation(p, 0)
			elif y == Config.ISLAND_SHALLOW_Y:
				grid.set_ground(p, WorldGrid.TileKind.SHALLOW_WATER)
				grid.set_walkable(p, false)
				grid.set_water_kind(p, WorldGrid.WaterKind.SEA)
				grid.set_elevation(p, 0)
			elif y == Config.ISLAND_FOAM_Y:
				grid.set_ground(p, WorldGrid.TileKind.FOAM)
				grid.set_walkable(p, false)
				grid.set_water_kind(p, WorldGrid.WaterKind.SEA)
				grid.set_elevation(p, 0)
			elif y == Config.ISLAND_WET_SAND_Y:
				grid.set_ground(p, WorldGrid.TileKind.WET_SAND)
				grid.set_walkable(p, true)
				grid.set_elevation(p, 0)
			elif y >= Config.ISLAND_BEACH_START_Y:
				grid.set_ground(p, WorldGrid.TileKind.SAND)
				grid.set_walkable(p, true)
				grid.set_elevation(p, 0)
			else:
				var g_kind: int = WorldGrid.TileKind.GRASS_ALT if rng.randf() < 0.22 else WorldGrid.TileKind.GRASS
				grid.set_ground(p, g_kind)
				grid.set_walkable(p, true)
				grid.set_elevation(p, 2 if y < Config.ISLAND_TERRACE_FACE_Y else 1)


static func _build_pond_and_waterfall(grid: WorldGrid) -> void:
	var r: Rect2i = Config.ISLAND_POND_RECT
	for y: int in range(r.position.y, r.end.y + 1):
		for x: int in range(r.position.x - 1, r.end.x + 1):
			var p := Vector2i(x, y)
			if grid.is_walkable(p):
				grid.set_ground(p, WorldGrid.TileKind.SAND)
				grid.set_reserved(p, true)

	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var p := Vector2i(x, y)
			var is_corner: bool = (
				(x == r.position.x or x == r.end.x - 1)
				and (y == r.position.y or y == r.end.y - 1)
			)
			grid.set_ground(p, WorldGrid.TileKind.POND_WATER)
			grid.set_walkable(p, false)
			grid.set_reserved(p, true)
			grid.set_water_kind(p, WorldGrid.WaterKind.POND)
			if not is_corner and y == r.position.y:
				var in_wf: bool = (
					x >= Config.ISLAND_WATERFALL_X
					and x < Config.ISLAND_WATERFALL_X + Config.ISLAND_WATERFALL_WIDTH
				)
				if not in_wf:
					grid.set_overlay(p, WorldGrid.OverlayKind.WATER_BANK_N)

	for y: int in range(Config.ISLAND_NORTH_TOP_END + 1, Config.ISLAND_NORTH_FACE_END + 1):
		for x: int in range(Config.ISLAND_WATERFALL_X, Config.ISLAND_WATERFALL_X + Config.ISLAND_WATERFALL_WIDTH):
			var p := Vector2i(x, y)
			grid.set_cliff(p, WorldGrid.TileKind.WATERFALL)
			grid.set_walkable(p, false)
			grid.set_reserved(p, true)


static func _build_arrival_dock(grid: WorldGrid) -> void:
	var r: Rect2i = Config.ISLAND_DOCK_RECT
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var p := Vector2i(x, y)
			var kind: int = WorldGrid.TileKind.DOCK_SOUTH if y == r.end.y - 1 else WorldGrid.TileKind.DOCK_PLANK
			grid.set_ground(p, kind)
			grid.set_cliff(p, WorldGrid.TileKind.NONE)
			grid.set_walkable(p, true)
			grid.set_reserved(p, true)
			grid.set_water_kind(p, WorldGrid.WaterKind.NONE)


static func _build_landmarks_and_lots(grid: WorldGrid, rng: RandomNumberGenerator) -> void:
	_reserve_solid_rect(grid, Config.ISLAND_UNCLE_RECT, true)
	for prop_tile: Vector2i in [Config.ISLAND_CRATE_TILE, Config.ISLAND_MAILBOX_TILE]:
		grid.set_walkable(prop_tile, false)
		grid.set_reserved(prop_tile, true)
	grid.set_reserved(Config.ISLAND_UNCLE_SPAWN, true)
	grid.set_reserved(Config.ISLAND_WELCOME_PACK_TILE, true)

	var fr: Rect2i = Config.ISLAND_FARM_RECT
	for y: int in range(fr.position.y, fr.end.y):
		for x: int in range(fr.position.x, fr.end.x):
			var p := Vector2i(x, y)
			grid.set_reserved(p, true)
			var on_border: bool = (
				x == fr.position.x or x == fr.end.x - 1
				or y == fr.position.y or y == fr.end.y - 1
			)
			if on_border and p != Config.ISLAND_FARM_GATE:
				var is_vert: bool = (x == fr.position.x or x == fr.end.x - 1) and y > fr.position.y and y < fr.end.y - 1
				grid.set_overlay(p, WorldGrid.OverlayKind.FENCE_V if is_vert else WorldGrid.OverlayKind.FENCE_H)
				grid.set_walkable(p, false)
			elif not on_border:
				grid.set_tillable(p, true)

	var pr: Rect2i = Config.ISLAND_PLAZA_RECT
	for y: int in range(pr.position.y, pr.end.y):
		for x: int in range(pr.position.x, pr.end.x):
			var p := Vector2i(x, y)
			grid.set_overlay(p, WorldGrid.OverlayKind.PAVING)
			grid.set_reserved(p, true)
	grid.set_walkable(Config.ISLAND_NOTICE_BOARD_TILE, false)
	grid.set_walkable(Config.ISLAND_BIRDBATH_TILE, false)
	_reserve_solid_rect(grid, Config.ISLAND_MARKET_STALL_RECT, false)

	var pool: Array[Vector2i] = Config.ISLAND_VILLAGER_LOTS.duplicate()
	var chosen: Array[Vector2i] = []
	for _i: int in range(Config.ISLAND_VILLAGER_PICK_COUNT):
		var pick_idx: int = rng.randi_range(0, pool.size() - 1)
		var lot: Vector2i = pool[pick_idx]
		pool.remove_at(pick_idx)
		chosen.append(lot)
		_reserve_solid_rect(grid, Rect2i(lot, Config.ISLAND_VILLAGER_LOT_SIZE), true)
		grid.set_reserved(Vector2i(lot.x + 2, lot.y + Config.ISLAND_VILLAGER_LOT_SIZE.y), true)
	grid.chosen_lots = chosen


static func _reserve_solid_rect(grid: WorldGrid, rect: Rect2i, reserve_door_margin: bool) -> void:
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var p := Vector2i(x, y)
			grid.set_walkable(p, false)
			grid.set_reserved(p, true)
	if reserve_door_margin:
		for x: int in range(rect.position.x, rect.end.x):
			grid.set_reserved(Vector2i(x, rect.end.y), true)


static func _build_dirt_paths(grid: WorldGrid) -> void:
	var plaza_south := Vector2i(Config.ISLAND_PLAZA_RECT.position.x + 3, Config.ISLAND_PLAZA_RECT.position.y + 4)
	var plaza_west := Vector2i(Config.ISLAND_PLAZA_RECT.position.x - 1, Config.ISLAND_PLAZA_RECT.position.y + 2)
	var plaza_north := Vector2i(Config.ISLAND_PLAZA_RECT.position.x + 3, Config.ISLAND_PLAZA_RECT.position.y - 1)
	var st_w_bot := Vector2i(Config.ISLAND_STAIR_WEST_X, Config.ISLAND_TERRACE_FACE_Y + Config.ISLAND_TERRACE_HEIGHT)
	var st_e_bot := Vector2i(Config.ISLAND_STAIR_EAST_X, Config.ISLAND_TERRACE_FACE_Y + Config.ISLAND_TERRACE_HEIGHT)

	_paint_l_path(grid, Config.ISLAND_UNCLE_SPAWN + Vector2i(0, 1), plaza_west, true)
	_paint_l_path(grid, plaza_north, st_w_bot, false)
	_paint_l_path(grid, plaza_north, st_e_bot, false)
	_paint_l_path(grid, plaza_south, Vector2i(Config.ISLAND_ARRIVAL_SPAWN.x, Config.ISLAND_DOCK_RECT.position.y - 1), false)
	for lot: Vector2i in grid.chosen_lots:
		var doorstep := Vector2i(lot.x + 2, lot.y + Config.ISLAND_VILLAGER_LOT_SIZE.y)
		_paint_l_path(grid, doorstep, plaza_south, false)


static func _paint_l_path(grid: WorldGrid, from: Vector2i, to: Vector2i, horiz_first: bool) -> void:
	var corner: Vector2i = Vector2i(to.x, from.y) if horiz_first else Vector2i(from.x, to.y)
	_paint_segment_2wide(grid, from, corner)
	_paint_segment_2wide(grid, corner, to)


static func _paint_segment_2wide(grid: WorldGrid, a: Vector2i, b: Vector2i) -> void:
	for y: int in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x: int in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			_try_paint_path_tile(grid, Vector2i(x, y))
			_try_paint_path_tile(grid, Vector2i(x + 1, y) if a.x == b.x else Vector2i(x, y + 1))


static func _try_paint_path_tile(grid: WorldGrid, p: Vector2i) -> void:
	if not grid.in_bounds(p) or not grid.is_walkable(p):
		return
	var g: int = grid.get_ground(p)
	if g != WorldGrid.TileKind.GRASS and g != WorldGrid.TileKind.GRASS_ALT:
		return
	if grid.get_overlay(p) != WorldGrid.OverlayKind.NONE or grid.is_tillable(p):
		return
	grid.set_overlay(p, WorldGrid.OverlayKind.PATH)
	grid.set_reserved(p, true)
