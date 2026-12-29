class_name GridUtil
extends RefCounted
## Grid coordinate conversions, neighbour lookups, free checks, and BFS flood-fill (Section 20).

const CARDINAL_DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]

const DIAGONAL_DIRS: Array[Vector2i] = [
	Vector2i(1, -1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]


static func world_to_tile(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / float(Config.TILE_SIZE))),
		int(floor(world_pos.y / float(Config.TILE_SIZE)))
	)


static func tile_to_world_origin(tile: Vector2i) -> Vector2:
	return Vector2(float(tile.x * Config.TILE_SIZE), float(tile.y * Config.TILE_SIZE))


static func tile_to_world_center(tile: Vector2i) -> Vector2:
	var half: float = float(Config.TILE_SIZE) * 0.5
	return Vector2(
		float(tile.x * Config.TILE_SIZE) + half,
		float(tile.y * Config.TILE_SIZE) + half
	)


static func neighbours(tile: Vector2i, include_diagonals: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for d: Vector2i in CARDINAL_DIRS:
		result.append(tile + d)
	if include_diagonals:
		for d: Vector2i in DIAGONAL_DIRS:
			result.append(tile + d)
	return result


static func is_free(grid: WorldGrid, tile: Vector2i) -> bool:
	if grid == null or not grid.in_bounds(tile):
		return false
	return grid.is_walkable(tile) and not grid.is_reserved(tile)


static func flood_fill(grid: WorldGrid, start: Vector2i) -> Dictionary:
	var visited: Dictionary = {}
	if grid == null or not grid.in_bounds(start) or not grid.is_walkable(start):
		return visited

	var queue: Array[Vector2i] = [start]
	visited[start] = true
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d: Vector2i in CARDINAL_DIRS:
			var nxt: Vector2i = cur + d
			if not visited.has(nxt) and grid.in_bounds(nxt) and grid.is_walkable(nxt):
				visited[nxt] = true
				queue.append(nxt)
	return visited
