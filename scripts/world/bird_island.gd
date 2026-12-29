extends Node2D
## Bird Island area controller (80x60 tiles, Section 4.4, 12, 19, 20).
## Generates deterministic WorldGrid + scatter, drives 24-hour lighting, handles
## daily rollover updates, and exports/restores island state for SaveManager.

const PlayerScene = preload("res://scenes/player.tscn")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const GroundItemScene = preload("res://scenes/ground_item.tscn")
const VILLAGER_HOUSE_KEYS: Array[String] = ["house_pippa", "house_bram", "house_lumi"]

@onready var ground_layer: TileMapLayer = $Ground
@onready var overlay_layer: TileMapLayer = $Overlay
@onready var cliffs_layer: TileMapLayer = $CliffsOrWalls
@onready var entities_root: Node2D = $Entities
@onready var critters_root: Node2D = $Critters
@onready var day_tint: CanvasModulate = $DayTint
@onready var weather_particles: CPUParticles2D = $Weather
@onready var preview_camera: Camera2D = $PreviewCamera

var grid: WorldGrid = null
var player: Player = null
var trees_by_id: Dictionary = {}
var rocks_by_id: Dictionary = {}
var _tile_coords: Dictionary = {}
var _welcome_pack_node: Node2D = null


func _ready() -> void:
	add_to_group("saveable_area")
	Game.set_area_id("bird_island")
	EventBus.season_changed.connect(_on_season_changed)
	EventBus.rollover_triggered.connect(_on_rollover_triggered)
	Inventory.drop_requested.connect(_on_inventory_drop_requested)

	build_island(Game.world_seed)
	_apply_saved_island_state()

	var spawn_tile: Vector2i = Game.pending_spawn_tile
	if spawn_tile == Vector2i(-1, -1):
		spawn_tile = Config.ISLAND_ARRIVAL_SPAWN
	var spawn_face: String = Game.pending_spawn_facing if not Game.pending_spawn_facing.is_empty() else "up"
	Game.clear_pending_spawn()

	spawn_player(spawn_tile, spawn_face)
	_build_dock_tip_interactable()
	_build_welcome_pack()
	_build_uncle_door_rest_stub()
	day_tint.color = GameClock.get_outdoor_tint()


func _process(_delta: float) -> void:
	day_tint.color = GameClock.get_outdoor_tint()


func build_island(world_seed: int) -> void:
	grid = BirdIslandGenerator.generate(world_seed)
	_apply_tileset(GameClock.current_season)
	_paint_all_layers()
	_populate_landmarks()
	var scatter_res: Dictionary = IslandScatter.populate(grid, entities_root, grid.seed_used)
	trees_by_id = scatter_res["trees"] as Dictionary
	rocks_by_id = scatter_res["rocks"] as Dictionary


func spawn_player(tile: Vector2i, facing_dir: String = "up") -> Player:
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = PlayerScene.instantiate() as Player
	entities_root.add_child(player)
	player.global_position = GridUtil.tile_to_world_center(tile)
	player.set_facing(facing_dir)
	player.set_energy(SaveManager.saved_player_energy)
	player.set_camera_limits(get_area_pixel_bounds())
	if preview_camera != null:
		preview_camera.enabled = false
	return player


func get_area_pixel_bounds() -> Rect2i:
	return Rect2i(0, 0, Config.ISLAND_WIDTH * Config.TILE_SIZE, Config.ISLAND_HEIGHT * Config.TILE_SIZE)


func spawn_ground_item(
	item_id: String,
	count: int,
	from_pos: Vector2,
	to_pos: Vector2,
	coin_amt: int = 0,
	is_forage: bool = false
) -> GroundItem:
	var gi: GroundItem = GroundItemScene.instantiate() as GroundItem
	entities_root.add_child(gi)
	gi.setup(item_id, count, from_pos, to_pos, coin_amt, is_forage)
	return gi


func export_area_state() -> Dictionary:
	var trees_out: Dictionary = {}
	for tid: String in trees_by_id.keys():
		var tree: TreeEntity = trees_by_id[tid] as TreeEntity
		if tree != null and is_instance_valid(tree):
			trees_out[tid] = tree.serialize_state()

	var rocks_out: Dictionary = {}
	for rid: String in rocks_by_id.keys():
		var rock: RockEntity = rocks_by_id[rid] as RockEntity
		if rock != null and is_instance_valid(rock):
			rocks_out[rid] = {"broken": rock.is_broken, "hp": rock.hp}

	var ground_out: Array[Dictionary] = []
	for gi: Node in get_tree().get_nodes_in_group("ground_item"):
		if gi.has_method("serialize_state"):
			ground_out.append(gi.call("serialize_state") as Dictionary)

	var lots_out: Array = []
	if grid != null:
		for lot: Vector2i in grid.chosen_lots:
			lots_out.append([lot.x, lot.y])

	var state: Dictionary = SaveManager.island_state.duplicate(true)
	state["trees"] = trees_out
	state["rocks"] = rocks_out
	state["ground_items"] = ground_out
	state["chosen_lots"] = lots_out
	return state


func _apply_saved_island_state() -> void:
	var state: Dictionary = SaveManager.island_state
	var trees_in: Dictionary = state.get("trees", {}) as Dictionary
	for tid: String in trees_in.keys():
		if trees_by_id.has(tid):
			(trees_by_id[tid] as TreeEntity).apply_state(trees_in[tid] as Dictionary)

	var rocks_in: Dictionary = state.get("rocks", {}) as Dictionary
	for rid: String in rocks_in.keys():
		if rocks_by_id.has(rid):
			var rd: Dictionary = rocks_in[rid] as Dictionary
			var rock: RockEntity = rocks_by_id[rid] as RockEntity
			rock.hp = int(rd.get("hp", Config.ROCK_HITS))
			rock.set_broken(bool(rd.get("broken", false)))

	var gi_in: Array = state.get("ground_items", []) as Array
	for entry: Variant in gi_in:
		if entry is Dictionary:
			var d: Dictionary = entry as Dictionary
			var p_arr: Array = d.get("pos", []) as Array
			if p_arr.size() == 2:
				var pos := Vector2(float(p_arr[0]), float(p_arr[1]))
				spawn_ground_item(
					String(d.get("item_id", "")),
					int(d.get("count", 1)),
					pos,
					pos,
					int(d.get("coin_amount", 0)),
					bool(d.get("is_forage", false))
				)


func _on_rollover_triggered(days_elapsed: int) -> void:
	# Clear old ground items & uncollected forage
	for gi: Node in get_tree().get_nodes_in_group("ground_item"):
		gi.queue_free()

	# Regrow fruit & chopped trees + reset daily tree rolls
	for tid: String in trees_by_id.keys():
		var tree: TreeEntity = trees_by_id[tid] as TreeEntity
		if tree == null or not is_instance_valid(tree):
			continue
		tree.rolled_today = false
		if tree.is_fruit:
			tree.fruit_count = mini(Config.TREE_MAX_FRUIT, tree.fruit_count + days_elapsed)
		elif tree.is_removed:
			tree.regrow_days = maxi(0, tree.regrow_days - days_elapsed)
			if tree.regrow_days <= 0:
				tree.is_removed = false
				tree.is_stump = false
				tree.hp = Config.TREE_LEAF_HITS
		tree.refresh_visual()

	# Top up rocks on Mondays
	var weekday: String = String(GameClock.get_date_dict()["weekday"])
	if weekday == "Monday":
		for rid: String in rocks_by_id.keys():
			var rock: RockEntity = rocks_by_id[rid] as RockEntity
			if rock != null and rock.is_broken:
				rock.hp = Config.ROCK_HITS
				rock.set_broken(false)

	# Restore player energy
	if player != null and is_instance_valid(player):
		player.set_energy(Config.MAX_ENERGY)
	SaveManager.saved_player_energy = Config.MAX_ENERGY


func _populate_landmarks() -> void:
	var win_variant: String = "night" if GameClock.is_dusk_or_night() else ""
	_spawn_oblique("house_uncle", Config.ISLAND_UNCLE_RECT.position, win_variant, true, true)
	for i: int in range(mini(grid.chosen_lots.size(), VILLAGER_HOUSE_KEYS.size())):
		_spawn_oblique(VILLAGER_HOUSE_KEYS[i], grid.chosen_lots[i], win_variant, true, true)
	_spawn_oblique("shipping_crate", Config.ISLAND_CRATE_TILE, "", true, false)
	_spawn_oblique("mailbox", Config.ISLAND_MAILBOX_TILE, "", true, false)
	_spawn_oblique("notice_board", Config.ISLAND_NOTICE_BOARD_TILE, "", true, false)
	_spawn_oblique("market_stall", Config.ISLAND_MARKET_STALL_RECT.position, "", true, false)
	_spawn_oblique("birdbath", Config.ISLAND_BIRDBATH_TILE, "", true, false)


func _build_uncle_door_rest_stub() -> void:
	var area: Area2D = SimpleInteractableScript.new()
	area.global_position = GridUtil.tile_to_world_center(Config.ISLAND_UNCLE_DOOR) + Vector2(0.0, 8.0)
	area.call("setup", "Rest", func(_p: Node) -> void: Game.rest_in_nest_bed(player), Vector2(20.0, 14.0), 0)
	entities_root.add_child(area)


func _build_welcome_pack() -> void:
	if Game.welcome_pack_opened:
		return
	_welcome_pack_node = _spawn_oblique("welcome_pack", Config.ISLAND_WELCOME_PACK_TILE, "", false, false)
	var area: Area2D = SimpleInteractableScript.new()
	area.position = Vector2(0.0, -4.0)
	area.call("setup", "Open", _on_open_welcome_pack, Vector2(18.0, 18.0), 0)
	_welcome_pack_node.add_child(area)


func _on_open_welcome_pack(_p: Node) -> void:
	if Game.welcome_pack_opened:
		return
	Game.welcome_pack_opened = true
	Inventory.grant_welcome_pack()
	AudioManager.play("task_done")
	if _welcome_pack_node != null and is_instance_valid(_welcome_pack_node):
		_welcome_pack_node.queue_free()
		_welcome_pack_node = null
	Game.show_dialogue(
		"Uncle's Welcome Pack",
		[
			"Inside you found Uncle's starter tools, 5 Turnip Seeds, and 200 Coins!",
			"Use 1-8 or Mouse Wheel to pick a hotbar slot, Space to use it, and E to interact.",
		],
		[],
		player
	)


func _build_dock_tip_interactable() -> void:
	var tip: Area2D = SimpleInteractableScript.new()
	tip.global_position = GridUtil.tile_to_world_center(Vector2i(41, 57)) + Vector2(0.0, 4.0)
	tip.call(
		"setup",
		"Look",
		func(_p: Node) -> void:
			Game.show_dialogue(
				"Arrival Dock",
				["The city lies far across the sea. (Return flights coming soon.)"],
				[],
				player
			),
		Vector2(48.0, 14.0),
		0
	)
	entities_root.add_child(tip)


func _on_inventory_drop_requested(item_id: String, count: int) -> void:
	if player == null or not is_instance_valid(player):
		return
	spawn_ground_item(item_id, count, player.global_position, player.global_position + player.get_facing_vector() * 14.0)


func _spawn_oblique(key: String, tile: Vector2i, variant: String, solid: bool, fade: bool) -> Node2D:
	var prop: StaticBody2D = ObliquePropScript.new()
	entities_root.add_child(prop)
	prop.call("setup", key, GridUtil.tile_to_world_origin(tile), variant, solid, fade)
	return prop


func _on_season_changed(season: String) -> void:
	_apply_tileset(season)


func _apply_tileset(season: String) -> void:
	var built: Dictionary = TileSetBuilder.build_island_tileset(season)
	var ts: TileSet = built["tileset"] as TileSet
	_tile_coords = built["coords"] as Dictionary
	ground_layer.tile_set = ts
	overlay_layer.tile_set = ts
	cliffs_layer.tile_set = ts


func _paint_all_layers() -> void:
	ground_layer.clear()
	overlay_layer.clear()
	cliffs_layer.clear()
	if grid == null:
		return
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var p := Vector2i(x, y)
			var g_id: String = TileSetBuilder.tile_kind_to_id(grid.get_ground(p))
			if not g_id.is_empty() and _tile_coords.has(g_id):
				ground_layer.set_cell(p, 0, _tile_coords[g_id] as Vector2i)
			var ov_id: String = TileSetBuilder.overlay_kind_to_id(grid.get_overlay(p))
			if not ov_id.is_empty() and _tile_coords.has(ov_id):
				overlay_layer.set_cell(p, 0, _tile_coords[ov_id] as Vector2i)
			var cl_id: String = TileSetBuilder.tile_kind_to_id(grid.get_cliff(p))
			if not cl_id.is_empty() and _tile_coords.has(cl_id):
				cliffs_layer.set_cell(p, 0, _tile_coords[cl_id] as Vector2i)

# TODO(HOOK): rivers and bridges, additional islands, caves, outdoor furniture placement.
# TODO(HOOK): Return flight travel back to city_exterior from Arrival Dock south tip.
