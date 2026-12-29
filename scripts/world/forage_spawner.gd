class_name ForageSpawner
extends RefCounted
## Spawns 6 seasonal forage items on free grass and 3 shells on beach sand at rollover (Section 9).

const SEASON_FORAGE_ITEM: Dictionary = {
	"spring": "wild_herb",
	"summer": "berry",
	"fall": "mushroom",
	"winter": "pinecone",
}
const BEACH_SHELLS: Array[String] = ["spiral_shell", "flat_shell"]


static func spawn_daily_forage(island: Node, grid: WorldGrid) -> void:
	if island == null or grid == null:
		return
	var grass_spots: Array[Vector2i] = []
	var sand_spots: Array[Vector2i] = []
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var p := Vector2i(x, y)
			if not GridUtil.is_free(grid, p):
				continue
			var g: int = grid.get_ground(p)
			if g == WorldGrid.TileKind.GRASS or g == WorldGrid.TileKind.GRASS_ALT:
				grass_spots.append(p)
			elif g == WorldGrid.TileKind.SAND and y >= Config.ISLAND_BEACH_START_Y:
				sand_spots.append(p)

	var forage_id: String = String(SEASON_FORAGE_ITEM.get(GameClock.current_season, "wild_herb"))
	grass_spots.shuffle()
	for i: int in range(mini(Config.DAILY_FORAGE_COUNT, grass_spots.size())):
		var wp: Vector2 = GridUtil.tile_to_world_center(grass_spots[i])
		island.call("spawn_ground_item", forage_id, 1, wp, wp, 0, true)

	sand_spots.shuffle()
	for i: int in range(mini(Config.DAILY_SHELL_COUNT, sand_spots.size())):
		var wp: Vector2 = GridUtil.tile_to_world_center(sand_spots[i])
		var shell_id: String = BEACH_SHELLS[randi_range(0, BEACH_SHELLS.size() - 1)]
		island.call("spawn_ground_item", shell_id, 1, wp, wp, 0, true)
