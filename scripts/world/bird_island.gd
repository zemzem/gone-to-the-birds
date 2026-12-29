extends Node2D
## Bird Island area controller (80x60 tiles, Section 4.4, 12, 19, 20).
## Coordinates WorldGrid, TileMapLayers, landmarks, scatter, villagers, farming, critters,
## fishing, 24-hour outdoor lighting, weather particles, and Gully's Market Stall.

const PlayerScene = preload("res://scenes/player.tscn")
const NpcScene = preload("res://scenes/npc.tscn")
const BobberScene = preload("res://scenes/bobber.tscn")
const GroundItemScene = preload("res://scenes/ground_item.tscn")
const VILLAGER_OWNERS: Array[String] = ["pippa", "bram", "lumi"]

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
var _gully_node: Node2D = null


func _ready() -> void:
	add_to_group("saveable_area")
	Game.set_area_id("bird_island")
	EventBus.season_changed.connect(_on_season_changed)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.hour_changed.connect(_on_hour_changed)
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
	day_tint.color = GameClock.get_outdoor_tint()
	WeatherFx.apply(weather_particles, GameClock.current_weather)
	_refresh_gully_visibility()


func _process(_delta: float) -> void:
	day_tint.color = GameClock.get_outdoor_tint()
	WeatherFx.follow_camera(weather_particles, get_viewport())


func build_island(world_seed: int) -> void:
	grid = BirdIslandGenerator.generate(world_seed)
	_apply_tileset(GameClock.current_season)
	_paint_all_layers()
	var lm: Dictionary = IslandLandmarks.populate(self, grid, entities_root)
	_gully_node = lm.get("gully", null) as Node2D
	_welcome_pack_node = lm.get("welcome_pack", null) as Node2D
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
	var bobber: FishingBobber = BobberScene.instantiate() as FishingBobber
	entities_root.add_child(bobber)
	bobber.setup(p, GridUtil.tile_to_world_center(cast_tile), "pond" if w_kind == WorldGrid.WaterKind.POND else "sea")
	return true


func export_area_state() -> Dictionary:
	return IslandStateSync.export_state(self)


func _apply_saved_island_state() -> void:
	IslandStateSync.apply_state(self)


func _on_rollover_triggered(days_elapsed: int) -> void:
	IslandStateSync.apply_rollover(self, days_elapsed)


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


func _is_market_open() -> bool:
	var hr: int = int(GameClock.get_date_dict()["hour"])
	return hr >= 9 and hr < 17 and GameClock.current_weather != "rain"


func _refresh_gully_visibility() -> void:
	if _gully_node != null and is_instance_valid(_gully_node):
		_gully_node.visible = _is_market_open()


func _on_interact_market_stall(_p: Node) -> void:
	if not _is_market_open():
		var reason: String = "Gully packed up for the rain! (Open 09:00-17:00 in clear/snow weather.)" if GameClock.current_weather == "rain" else "Gully's Market Stall is closed. (Open 09:00-17:00.)"
		Game.show_dialogue("Market Stall", [reason], [], player)
		return
	Game.open_modal_requested.emit("shop")


func _on_hour_changed(_h: int) -> void:
	_refresh_gully_visibility()


func _on_weather_changed(kind: String) -> void:
	WeatherFx.apply(weather_particles, kind)
	_refresh_gully_visibility()
	if farm_manager != null:
		farm_manager.on_weather_changed(kind)


func _on_season_changed(season: String) -> void:
	_apply_tileset(season)
	if farm_manager != null:
		farm_manager.update_tile_coords(_tile_coords)
		farm_manager.on_season_changed(season)


func _on_inventory_drop_requested(item_id: String, count: int) -> void:
	if player != null and is_instance_valid(player):
		spawn_ground_item(item_id, count, player.global_position, player.global_position + player.get_facing_vector() * 14.0)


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
