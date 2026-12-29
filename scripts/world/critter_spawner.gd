class_name CritterSpawner
extends Node
## Spawns seasonal/hourly/weather-filtered critters into matching habitats every 10 s
## (max 6 alive, >= 6 tiles from player) and resolves Bug Net catches (Section 11).

const CritterScene = preload("res://scenes/critter.tscn")

var grid: WorldGrid = null
var critters_root: Node2D = null
var _timer: float = 2.0


func bind(p_grid: WorldGrid, p_critters_root: Node2D) -> void:
	grid = p_grid
	critters_root = p_critters_root


func _process(delta: float) -> void:
	if GameClock.sim_paused or grid == null or critters_root == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = Config.CRITTER_SPAWN_INTERVAL_SEC
		_try_spawn_one()


func _try_spawn_one() -> void:
	var alive: Array[Node] = get_tree().get_nodes_in_group("critter")
	if alive.size() >= Config.CRITTER_MAX_ALIVE:
		return
	var d: Dictionary = GameClock.get_date_dict()
	var season: String = String(d["season"])
	var hr: int = int(d["hour"])
	var weather: String = GameClock.current_weather

	var valid_defs: Array[CritterDef] = []
	for raw_id: Variant in Db.critters.keys():
		var cdef: CritterDef = Db.get_critter(String(raw_id)) as CritterDef
		if cdef != null and cdef.is_valid_now(season, hr, weather):
			valid_defs.append(cdef)
	if valid_defs.is_empty():
		return

	var chosen: CritterDef = valid_defs[randi_range(0, valid_defs.size() - 1)]
	var spot: Dictionary = _find_habitat_spot(chosen.habitat)
	if spot.is_empty():
		return

	var ent: CritterEntity = CritterScene.instantiate() as CritterEntity
	critters_root.add_child(ent)
	ent.setup(chosen, spot["pos"] as Vector2, String(spot.get("tree_id", "")))


func try_catch_critter(player: Player, target_tile: Vector2i) -> bool:
	var target_center: Vector2 = GridUtil.tile_to_world_center(target_tile)
	var reach_center: Vector2 = target_center + player.get_facing_vector() * 8.0
	var catch_radius: float = float(Config.TILE_SIZE) * 1.45

	var best: CritterEntity = null
	var best_d: float = INF
	var critters: Array[Node] = get_tree().get_nodes_in_group("critter")
	for raw: Node in critters:
		var c: CritterEntity = raw as CritterEntity
		if c == null or c.is_fleeing or c.def == null:
			continue
		var dist: float = c.global_position.distance_to(reach_center)
		if dist <= catch_radius and dist < best_d:
			best = c
			best_d = dist

	if best != null:
		var cid: String = best.def.id
		Inventory.add_item(cid, 1, true)
		AudioManager.play("catch")
		EventBus.critter_caught.emit(cid)
		best.queue_free()
		return true

	# Missed swing scares nearby critters inside their alert radius
	for raw: Node in critters:
		var c: CritterEntity = raw as CritterEntity
		if c != null and not c.is_fleeing and c.def != null:
			if c.global_position.distance_to(player.global_position) <= c.def.alert_radius_px:
				c.flee_from(player.global_position)
	return false


func _find_habitat_spot(habitat: String) -> Dictionary:
	var p_pos: Vector2 = _get_player_pos()
	var min_dist: float = float(Config.CRITTER_MIN_SPAWN_DIST_TILES * Config.TILE_SIZE)
	var candidates: Array[Dictionary] = []

	match habitat:
		"flower":
			for raw: Node in get_tree().get_nodes_in_group("flower"):
				var f: Node2D = raw as Node2D
				if f != null and f.global_position.distance_to(p_pos) >= min_dist:
					candidates.append({"pos": f.global_position})
		"trunk":
			for raw: Node in get_tree().get_nodes_in_group("tree"):
				var t: TreeEntity = raw as TreeEntity
				if t != null and not t.is_stump and not t.is_removed and t.global_position.distance_to(p_pos) >= min_dist:
					candidates.append({"pos": t.global_position + Vector2(0.0, -8.0), "tree_id": t.entity_id})
		"light":
			for raw: Node in get_tree().get_nodes_in_group("house"):
				var h: HouseEntity = raw as HouseEntity
				if h != null and h.is_window_lit() and h.global_position.distance_to(p_pos) >= min_dist:
					candidates.append({"pos": h.global_position + Vector2(randf_range(-24.0, 24.0), 8.0)})
		"water_surface":
			var r: Rect2i = Config.ISLAND_POND_RECT
			for _i: int in range(8):
				var t := Vector2i(randi_range(r.position.x + 1, r.end.x - 2), randi_range(r.position.y + 1, r.end.y - 2))
				var wp: Vector2 = GridUtil.tile_to_world_center(t)
				if wp.distance_to(p_pos) >= min_dist:
					candidates.append({"pos": wp})
		"shore_air":
			for _i: int in range(12):
				var t := Vector2i(randi_range(6, grid.width - 7), randi_range(Config.ISLAND_BEACH_START_Y, Config.ISLAND_WET_SAND_Y))
				var wp: Vector2 = GridUtil.tile_to_world_center(t)
				if wp.distance_to(p_pos) >= min_dist:
					candidates.append({"pos": wp})
		_:
			for _i: int in range(20):
				var t := Vector2i(randi_range(5, grid.width - 6), randi_range(7, Config.ISLAND_BEACH_START_Y - 2))
				if grid.is_walkable(t) and grid.get_ground(t) in [WorldGrid.TileKind.GRASS, WorldGrid.TileKind.GRASS_ALT]:
					var wp: Vector2 = GridUtil.tile_to_world_center(t)
					if wp.distance_to(p_pos) >= min_dist:
						candidates.append({"pos": wp})

	if candidates.is_empty():
		return {}
	return candidates[randi_range(0, candidates.size() - 1)]


func _get_player_pos() -> Vector2:
	var arr: Array[Node] = get_tree().get_nodes_in_group("player")
	if arr.is_empty():
		return Vector2(-9999.0, -9999.0)
	return (arr[0] as Node2D).global_position
