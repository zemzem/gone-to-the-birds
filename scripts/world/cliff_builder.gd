class_name CliffBuilder
extends RefCounted
## Builds organic north cliff wall, east/west coastal cliffs, and terrace face with stairs,
## ensuring zero hard square cliff corners via diagonal corner autotiling (Section 4.4 & 20).


static func build_cliffs(grid: WorldGrid, rng: RandomNumberGenerator) -> void:
	var w: int = grid.width
	var h: int = grid.height

	# 1. North cliff wall (0..+1 inward bulge)
	var north_locks: Array[Vector2i] = [
		Vector2i(0, 6),
		Vector2i(Config.ISLAND_CLIFF_POND_LOCK_MIN_X, Config.ISLAND_CLIFF_POND_LOCK_MAX_X),
		Vector2i(w - 7, w - 1),
	]
	var north_off: PackedInt32Array = _generate_offsets(w, 0, 1, north_locks, rng)

	# 2. West & East coastal cliffs (0..+1 inward bulge)
	var side_locks: Array[Vector2i] = [
		Vector2i(0, 8),
		Vector2i(15, 22),
		Vector2i(47, h - 1),
	]
	var west_off: PackedInt32Array = _generate_offsets(h, 0, 1, side_locks, rng)
	var east_off: PackedInt32Array = _generate_offsets(h, 0, 1, side_locks, rng)

	# 3. Terrace face (-1..+1 shift, locked near stairs, pond, and side walls)
	var st_w: int = Config.ISLAND_STAIR_WEST_X
	var st_e: int = Config.ISLAND_STAIR_EAST_X
	var m: int = Config.ISLAND_CLIFF_STAIR_MARGIN
	var terrace_locks: Array[Vector2i] = [
		Vector2i(0, 7),
		Vector2i(st_w - m, st_w + Config.ISLAND_STAIR_WIDTH - 1 + m),
		Vector2i(Config.ISLAND_CLIFF_POND_LOCK_MIN_X, Config.ISLAND_CLIFF_POND_LOCK_MAX_X),
		Vector2i(st_e - m, st_e + Config.ISLAND_STAIR_WIDTH - 1 + m),
		Vector2i(w - 8, w - 1),
	]
	var terrace_off: PackedInt32Array = _generate_offsets(w, -1, 1, terrace_locks, rng)

	_paint_north_wall(grid, north_off)
	_paint_side_walls(grid, west_off, east_off)
	_paint_wall_junction_corners(grid)
	_paint_terrace_and_stairs(grid, terrace_off)
	_smooth_all_cliff_corners(grid)


static func _generate_offsets(
	length: int,
	min_off: int,
	max_off: int,
	locked_ranges: Array[Vector2i],
	rng: RandomNumberGenerator
) -> PackedInt32Array:
	var offsets := PackedInt32Array()
	offsets.resize(length)
	offsets.fill(0)
	var cur: int = 0
	var run: int = 0
	for i: int in range(length):
		if _in_any_range(i, locked_ranges):
			cur = 0
			run = 0
		else:
			run += 1
			var dist_lock: int = _dist_to_next_lock(i, locked_ranges)
			if dist_lock <= abs(cur):
				cur += -1 if cur > 0 else 1
				run = 0
			elif run >= Config.ISLAND_CLIFF_MIN_RUN and dist_lock > Config.ISLAND_CLIFF_MIN_RUN:
				var nxt: int = clampi(cur + rng.randi_range(-1, 1), min_off, max_off)
				if nxt != cur:
					cur = nxt
					run = 0
		offsets[i] = cur
	return offsets


static func _in_any_range(idx: int, ranges: Array[Vector2i]) -> bool:
	for r: Vector2i in ranges:
		if idx >= r.x and idx <= r.y:
			return true
	return false


static func _dist_to_next_lock(idx: int, ranges: Array[Vector2i]) -> int:
	var best: int = 9999
	for r: Vector2i in ranges:
		if r.x > idx:
			best = mini(best, r.x - idx)
	return best


static func _paint_north_wall(grid: WorldGrid, north_off: PackedInt32Array) -> void:
	for x: int in range(grid.width):
		var off: int = north_off[x]
		var top_end: int = Config.ISLAND_NORTH_TOP_END + off
		var face_end: int = Config.ISLAND_NORTH_FACE_END + off
		for y: int in range(0, face_end + 1):
			var kind: int = WorldGrid.TileKind.CLIFF_TOP
			if y == top_end + 1:
				kind = WorldGrid.TileKind.CLIFF_FACE_UPPER
			elif y > top_end + 1:
				kind = WorldGrid.TileKind.CLIFF_FACE_BASE
			_set_solid_cliff(grid, Vector2i(x, y), kind, 3)


static func _paint_side_walls(
	grid: WorldGrid,
	west_off: PackedInt32Array,
	east_off: PackedInt32Array
) -> void:
	for y: int in range(Config.ISLAND_NORTH_FACE_END + 1, Config.ISLAND_HEADLAND_END_Y + 1):
		var w_end: int = Config.ISLAND_WEST_CLIFF_END + west_off[y]
		var e_start: int = Config.ISLAND_EAST_CLIFF_START - east_off[y]
		for x: int in range(0, w_end + 1):
			var k: int = WorldGrid.TileKind.CLIFF_TOP if x <= w_end - 2 else WorldGrid.TileKind.CLIFF_SIDE_W
			_set_solid_cliff(grid, Vector2i(x, y), k, 3)
		for x: int in range(e_start, grid.width):
			var k: int = WorldGrid.TileKind.CLIFF_TOP if x >= e_start + 2 else WorldGrid.TileKind.CLIFF_SIDE_E
			_set_solid_cliff(grid, Vector2i(x, y), k, 3)


static func _paint_wall_junction_corners(grid: WorldGrid) -> void:
	# Rounded inner corners where North cliff meets West & East cliffs
	_set_solid_cliff(
		grid,
		Vector2i(Config.ISLAND_WEST_CLIFF_END + 1, Config.ISLAND_NORTH_FACE_END + 1),
		WorldGrid.TileKind.CLIFF_INNER_NW,
		3
	)
	_set_solid_cliff(
		grid,
		Vector2i(Config.ISLAND_EAST_CLIFF_START - 1, Config.ISLAND_NORTH_FACE_END + 1),
		WorldGrid.TileKind.CLIFF_INNER_NE,
		3
	)
	# Diagonal outer corners where rocky headlands meet the sea (row 56)
	_set_solid_cliff(
		grid,
		Vector2i(Config.ISLAND_WEST_CLIFF_END, Config.ISLAND_HEADLAND_END_Y),
		WorldGrid.TileKind.CLIFF_OUTER_SE,
		3
	)
	_set_solid_cliff(
		grid,
		Vector2i(Config.ISLAND_EAST_CLIFF_START, Config.ISLAND_HEADLAND_END_Y),
		WorldGrid.TileKind.CLIFF_OUTER_SW,
		3
	)


static func _paint_terrace_and_stairs(grid: WorldGrid, terrace_off: PackedInt32Array) -> void:
	var st_w: int = Config.ISLAND_STAIR_WEST_X
	var st_e: int = Config.ISLAND_STAIR_EAST_X
	for x: int in range(Config.ISLAND_WEST_CLIFF_END + 1, Config.ISLAND_EAST_CLIFF_START):
		var fy: int = Config.ISLAND_TERRACE_FACE_Y + terrace_off[x]
		var is_stair: bool = (
			(x >= st_w and x < st_w + Config.ISLAND_STAIR_WIDTH)
			or (x >= st_e and x < st_e + Config.ISLAND_STAIR_WIDTH)
		)
		for y: int in range(Config.ISLAND_NORTH_FACE_END + 1, fy):
			if grid.is_walkable(Vector2i(x, y)):
				grid.set_elevation(Vector2i(x, y), 2)
		for dy: int in range(Config.ISLAND_TERRACE_HEIGHT):
			var p := Vector2i(x, fy + dy)
			if is_stair:
				grid.set_cliff(p, WorldGrid.TileKind.STAIRS)
				grid.set_walkable(p, true)
				grid.set_reserved(p, true)
			else:
				var k: int = WorldGrid.TileKind.CLIFF_FACE_UPPER if dy == 0 else WorldGrid.TileKind.CLIFF_FACE_BASE
				_set_solid_cliff(grid, p, k, 2)


static func _smooth_all_cliff_corners(grid: WorldGrid) -> void:
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var p := Vector2i(x, y)
			var kind: int = grid.get_cliff(p)
			if kind == WorldGrid.TileKind.NONE or kind == WorldGrid.TileKind.STAIRS:
				continue
			if kind == WorldGrid.TileKind.WATERFALL or WorldGrid.is_diagonal_cliff(kind):
				continue
			if _borders_stairs(grid, p):
				continue
			var n_open: bool = _is_open(grid, p + Vector2i(0, -1))
			var s_open: bool = _is_open(grid, p + Vector2i(0, 1))
			var w_open: bool = _is_open(grid, p + Vector2i(-1, 0))
			var e_open: bool = _is_open(grid, p + Vector2i(1, 0))
			if s_open and w_open:
				grid.set_cliff(p, WorldGrid.TileKind.CLIFF_OUTER_SW)
			elif s_open and e_open:
				grid.set_cliff(p, WorldGrid.TileKind.CLIFF_OUTER_SE)
			elif n_open and w_open:
				grid.set_cliff(p, WorldGrid.TileKind.CLIFF_OUTER_NW)
			elif n_open and e_open:
				grid.set_cliff(p, WorldGrid.TileKind.CLIFF_OUTER_NE)


static func _is_open(grid: WorldGrid, p: Vector2i) -> bool:
	return grid.in_bounds(p) and grid.get_cliff(p) == WorldGrid.TileKind.NONE


static func _borders_stairs(grid: WorldGrid, p: Vector2i) -> bool:
	for d: Vector2i in GridUtil.CARDINAL_DIRS:
		var n: Vector2i = p + d
		if grid.in_bounds(n) and grid.get_cliff(n) == WorldGrid.TileKind.STAIRS:
			return true
	return false


static func _set_solid_cliff(grid: WorldGrid, p: Vector2i, kind: int, elev: int) -> void:
	grid.set_cliff(p, kind)
	grid.set_walkable(p, false)
	grid.set_reserved(p, true)
	grid.set_elevation(p, elev)
