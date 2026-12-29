extends Node2D
## Bird Island area controller (80x60 tiles, Section 4.4, 12, 19, 20).
## Generates deterministic WorldGrid + scatter, drives 24-hour lighting, handles
## daily rollover updates, and exports/restores island state for SaveManager.

const PlayerScene = preload("res://scenes/player.tscn")
const HouseScene = preload("res://scenes/house.tscn")
const NpcScene = preload("res://scenes/npc.tscn")
const BobberScene = preload("res://scenes/bobber.tscn")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const GroundItemScene = preload("res://scenes/ground_item.tscn")
const VILLAGER_OWNERS: Array[String] = ["pippa", "bram", "lumi"]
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
var farm_manager: FarmManager = null
var critter_spawner: CritterSpawner = null
var trees_by_id: Dictionary = {}
var rocks_by_id: Dictionary = {}
var _tile_coords: Dictionary = {}
var _welcome_pack_node: Node2D = null


func _ready() -> void:
	add_to_group("saveable_area")
	Game.set_area_id("bird_island")
	EventBus.season_changed.connect(_on_season_changed)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.rollover_triggered.connect(_on_rollover_triggered)
	Inventory.drop_requested.connect(_on_inventory_drop_requested)

	farm_manager = FarmManager.new()
	farm_manager.name = "FarmManager"
	add_child(farm_manager)

	critter_spawner = CritterSpawner.new()
	critter_spawner.name = "CritterSpawner"
	add_child(critter_spawner)

	build_island(Game.world_seed)
	farm_manager.bind(grid, overlay_layer, entities_root, _tile_coords)
	critter_spawner.bind(grid, critters_root)
	_apply_saved_island_state()
	if (SaveManager.island_state.get("ground_items", []) as Array).is_empty():
		ForageSpawner.spawn_daily_forage(self, grid)

	var spawn_tile: Vector2i = Game.pending_spawn_tile
	if spawn_tile == Vector2i(-1, -1):
		spawn_tile = Config.ISLAND_ARRIVAL_SPAWN
	var spawn_face: String = Game.pending_spawn_facing if not Game.pending_spawn_facing.is_empty() else "up"
	Game.clear_pending_spawn()

	spawn_player(spawn_tile, spawn_face)
	_build_dock_tip_interactable()
	_build_welcome_pack()
	day_tint.color = GameClock.get_outdoor_tint()


func try_catch_critter(p: Player, tile: Vector2i) -> bool:
	return critter_spawner != null and critter_spawner.try_catch_critter(p, tile)


func try_start_fishing(p: Player, target_tile: Vector2i) -> bool:
	if grid == null:
		return false
	var w_kind: int = grid.get_water_kind(target_tile)
	if w_kind == WorldGrid.WaterKind.NONE:
		return false
	var dir_v: Vector2 = p.get_facing_vector()
	var cast_tile: Vector2i = GridUtil.world_to_tile(p.global_position) + Vector2i(int(dir_v.x) * 2, int(dir_v.y) * 2)
	if not grid.in_bounds(cast_tile) or grid.get_water_kind(cast_tile) == WorldGrid.WaterKind.NONE:
		cast_tile = target_tile
	var water_str: String = "pond" if w_kind == WorldGrid.WaterKind.POND else "sea"
	var bobber: FishingBobber = BobberScene.instantiate() as FishingBobber
	entities_root.add_child(bobber)
	bobber.setup(p, GridUtil.tile_to_world_center(cast_tile), water_str)
	return true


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
	_spawn_villagers()


func _spawn_villagers() -> void:
	for i: int in range(mini(grid.chosen_lots.size(), VILLAGER_OWNERS.size())):
		var lot: Vector2i = grid.chosen_lots[i]
		var doorstep := Vector2i(lot.x + 2, lot.y + Config.ISLAND_VILLAGER_LOT_SIZE.y)
		var npc: NpcEntity = NpcScene.instantiate() as NpcEntity
		entities_root.add_child(npc)
		npc.setup(VILLAGER_OWNERS[i], doorstep, grid, false)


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
	return IslandStateSync.export_state(self)


func _apply_saved_island_state() -> void:
	IslandStateSync.apply_state(self)


func _on_rollover_triggered(days_elapsed: int) -> void:
	IslandStateSync.apply_rollover(self, days_elapsed)


func _populate_landmarks() -> void:
	_spawn_house("uncle", "house_uncle", Config.ISLAND_UNCLE_RECT.position)
	for i: int in range(mini(grid.chosen_lots.size(), VILLAGER_HOUSE_KEYS.size())):
		_spawn_house(VILLAGER_OWNERS[i], VILLAGER_HOUSE_KEYS[i], grid.chosen_lots[i])

	var crate_node: Node2D = _spawn_oblique("shipping_crate", Config.ISLAND_CRATE_TILE, "", true, false)
	var crate_area: Area2D = SimpleInteractableScript.new()
	crate_area.position = Vector2(0.0, -4.0)
	crate_area.call("setup", "Ship", func(_p: Node) -> void: Game.open_modal_requested.emit("crate"), Vector2(20.0, 18.0), 0)
	crate_node.add_child(crate_area)

	var mail_node: Node2D = _spawn_oblique("mailbox", Config.ISLAND_MAILBOX_TILE, "", true, false)
	var mail_area: Area2D = SimpleInteractableScript.new()
	mail_area.position = Vector2(0.0, -4.0)
	mail_area.call(
		"setup",
		"Read",
		func(_p: Node) -> void:
			# TODO(HOOK): letters from Mom and island villagers.
			Game.show_dialogue("Mailbox", ["No new letters today."], [], player),
		Vector2(18.0, 18.0),
		0
	)
	mail_node.add_child(mail_area)

	var board_node: Node2D = _spawn_oblique("notice_board", Config.ISLAND_NOTICE_BOARD_TILE, "", true, false)
	var board_area: Area2D = SimpleInteractableScript.new()
	board_area.position = Vector2(0.0, -4.0)
	board_area.call("setup", "Read", func(_p: Node) -> void: Game.open_modal_requested.emit("board"), Vector2(20.0, 18.0), 0)
	board_node.add_child(board_area)
	_spawn_oblique("market_stall", Config.ISLAND_MARKET_STALL_RECT.position, "", true, false)
	_spawn_oblique("birdbath", Config.ISLAND_BIRDBATH_TILE, "", true, false)


func _spawn_house(owner_id: String, art_key: String, lot_tile: Vector2i) -> HouseEntity:
	var h: HouseEntity = HouseScene.instantiate() as HouseEntity
	entities_root.add_child(h)
	h.setup(owner_id, art_key, lot_tile)
	return h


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


func _on_weather_changed(kind: String) -> void:
	if farm_manager != null:
		farm_manager.on_weather_changed(kind)


func _on_season_changed(season: String) -> void:
	_apply_tileset(season)
	if farm_manager != null:
		farm_manager.update_tile_coords(_tile_coords)
		farm_manager.on_season_changed(season)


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
