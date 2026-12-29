class_name BirdIslandValidator
extends RefCounted
## Validates Bird Island geography (Section 4.4):
## 1) Zero unsmoothed 90-degree square cliff corners.
## 2) Flood-fill reachability from Arrival Dock (41, 55) to all required landmarks.


static func validate_island(grid: WorldGrid) -> Dictionary:
	var square_corners: Array[Vector2i] = find_square_cliff_corners(grid)
	var missing_targets: Array[String] = find_unreachable_targets(grid)
	return {
		"ok": square_corners.is_empty() and missing_targets.is_empty(),
		"square_corners": square_corners,
		"missing_targets": missing_targets,
	}


## Any non-diagonal cliff cell that exposes two adjacent orthogonal walkable sides
## (N+W, N+E, S+W, or S+E) is a hard square corner and must be a diagonal corner tile.
static func find_square_cliff_corners(grid: WorldGrid) -> Array[Vector2i]:
	var bad: Array[Vector2i] = []
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var p := Vector2i(x, y)
			var kind: int = grid.get_cliff(p)
			if kind == WorldGrid.TileKind.NONE or kind == WorldGrid.TileKind.STAIRS:
				continue
			if kind == WorldGrid.TileKind.WATERFALL:
				continue
			if WorldGrid.is_diagonal_cliff(kind):
				continue

			var n_open: bool = _is_open_non_cliff(grid, p + Vector2i(0, -1))
			var s_open: bool = _is_open_non_cliff(grid, p + Vector2i(0, 1))
			var w_open: bool = _is_open_non_cliff(grid, p + Vector2i(-1, 0))
			var e_open: bool = _is_open_non_cliff(grid, p + Vector2i(1, 0))

			# Exclude tiles directly bordering staircases (stair cutouts are vertical cuts)
			if _borders_stairs(grid, p):
				continue

			if (n_open and w_open) or (n_open and e_open) or (s_open and w_open) or (s_open and e_open):
				bad.append(p)
	return bad


static func find_unreachable_targets(grid: WorldGrid) -> Array[String]:
	var reachable: Dictionary = GridUtil.flood_fill(grid, Config.ISLAND_FLOOD_START)
	var missing: Array[String] = []

	var required: Array[Dictionary] = [
		{"name": "arrival_spawn", "tile": Config.ISLAND_ARRIVAL_SPAWN},
		{"name": "uncle_nest_door", "tile": Config.ISLAND_UNCLE_SPAWN},
		{"name": "west_stairs_bottom", "tile": Vector2i(Config.ISLAND_STAIR_WEST_X, Config.ISLAND_TERRACE_FACE_Y + Config.ISLAND_TERRACE_HEIGHT)},
		{"name": "west_stairs_top", "tile": Vector2i(Config.ISLAND_STAIR_WEST_X, Config.ISLAND_TERRACE_FACE_Y - 1)},
		{"name": "east_stairs_bottom", "tile": Vector2i(Config.ISLAND_STAIR_EAST_X, Config.ISLAND_TERRACE_FACE_Y + Config.ISLAND_TERRACE_HEIGHT)},
		{"name": "east_stairs_top", "tile": Vector2i(Config.ISLAND_STAIR_EAST_X, Config.ISLAND_TERRACE_FACE_Y - 1)},
		{"name": "pond_shore", "tile": Vector2i(Config.ISLAND_POND_RECT.position.x + 4, Config.ISLAND_POND_RECT.end.y)},
		{"name": "perch_plaza", "tile": Vector2i(Config.ISLAND_PLAZA_RECT.position.x + 2, Config.ISLAND_PLAZA_RECT.position.y + 2)},
		{"name": "farm_interior", "tile": Vector2i(Config.ISLAND_FARM_GATE.x, Config.ISLAND_FARM_GATE.y + 2)},
		{"name": "beach_west", "tile": Vector2i(20, Config.ISLAND_BEACH_START_Y + 2)},
		{"name": "beach_east", "tile": Vector2i(60, Config.ISLAND_BEACH_START_Y + 2)},
	]

	for i: int in range(grid.chosen_lots.size()):
		var lot: Vector2i = grid.chosen_lots[i]
		var doorstep := Vector2i(lot.x + 2, lot.y + Config.ISLAND_VILLAGER_LOT_SIZE.y)
		required.append({"name": "villager_lot_%d" % i, "tile": doorstep})

	for req: Dictionary in required:
		var t: Vector2i = req["tile"] as Vector2i
		if not reachable.has(t):
			missing.append("%s(%d,%d)" % [String(req["name"]), t.x, t.y])

	return missing


static func _is_open_non_cliff(grid: WorldGrid, p: Vector2i) -> bool:
	if not grid.in_bounds(p):
		return false
	var c: int = grid.get_cliff(p)
	return c == WorldGrid.TileKind.NONE


static func _borders_stairs(grid: WorldGrid, p: Vector2i) -> bool:
	for d: Vector2i in GridUtil.CARDINAL_DIRS:
		var n: Vector2i = p + d
		if grid.in_bounds(n) and grid.get_cliff(n) == WorldGrid.TileKind.STAIRS:
			return true
	return false
