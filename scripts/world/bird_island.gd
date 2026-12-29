extends Node2D
## Bird Island area controller (80x60 tiles, Section 4.4 & 20).
## Generates the deterministic WorldGrid, paints Ground/Overlay/CliffsOrWalls TileMapLayers,
## rebuilds TileSet on seasonal palette swaps, and verifies 20 seeds in debug mode.

const PlayerScene = preload("res://scenes/player.tscn")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const GroundItemScene = preload("res://scenes/ground_item.tscn")
const PREVIEW_PAN_SPEED: float = 220.0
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
var _cam_pos: Vector2 = Vector2.ZERO
var _welcome_pack_node: Node2D = null


func _ready() -> void:
	Game.set_area_id("bird_island")
	EventBus.season_changed.connect(_on_season_changed)
	Inventory.drop_requested.connect(_on_inventory_drop_requested)
	build_island(Game.world_seed)
	var spawn_tile: Vector2i = Game.pending_spawn_tile
	if spawn_tile == Vector2i(-1, -1):
		spawn_tile = Config.ISLAND_ARRIVAL_SPAWN
	var spawn_face: String = Game.pending_spawn_facing if not Game.pending_spawn_facing.is_empty() else "up"
	Game.clear_pending_spawn()
	spawn_player(spawn_tile, spawn_face)
	_build_dock_tip_interactable()
	_build_welcome_pack()
	if Config.DEBUG:
		_run_p1_seed_verification()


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


func _on_inventory_drop_requested(item_id: String, count: int) -> void:
	if player == null or not is_instance_valid(player):
		return
	spawn_ground_item(item_id, count, player.global_position, player.global_position + player.get_facing_vector() * 14.0)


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


func spawn_player(tile: Vector2i, facing_dir: String = "up") -> Player:
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = PlayerScene.instantiate() as Player
	entities_root.add_child(player)
	player.global_position = GridUtil.tile_to_world_center(tile)
	player.set_facing(facing_dir)
	player.set_camera_limits(get_area_pixel_bounds())
	if preview_camera != null:
		preview_camera.enabled = false
	return player


func _process(delta: float) -> void:
	if preview_camera == null or not preview_camera.enabled:
		return
	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_vec.length_squared() > 0.0:
		_cam_pos += input_vec.normalized() * PREVIEW_PAN_SPEED * delta
		_clamp_and_apply_camera()


func build_island(world_seed: int) -> void:
	grid = BirdIslandGenerator.generate(world_seed)
	_apply_tileset(GameClock.current_season)
	_paint_all_layers()
	_populate_landmarks()
	var scatter_res: Dictionary = IslandScatter.populate(grid, entities_root, grid.seed_used)
	trees_by_id = scatter_res["trees"] as Dictionary
	rocks_by_id = scatter_res["rocks"] as Dictionary


func _populate_landmarks() -> void:
	# Uncle's Nest & chosen villager houses (45% roof fade when player stands behind)
	_spawn_oblique("house_uncle", Config.ISLAND_UNCLE_RECT.position, "", true, true)
	for i: int in range(mini(grid.chosen_lots.size(), VILLAGER_HOUSE_KEYS.size())):
		_spawn_oblique(VILLAGER_HOUSE_KEYS[i], grid.chosen_lots[i], "", true, true)
	# Homestead & Perch Plaza props
	_spawn_oblique("shipping_crate", Config.ISLAND_CRATE_TILE, "", true, false)
	_spawn_oblique("mailbox", Config.ISLAND_MAILBOX_TILE, "", true, false)
	_spawn_oblique("notice_board", Config.ISLAND_NOTICE_BOARD_TILE, "", true, false)
	_spawn_oblique("market_stall", Config.ISLAND_MARKET_STALL_RECT.position, "", true, false)
	_spawn_oblique("birdbath", Config.ISLAND_BIRDBATH_TILE, "", true, false)


func _spawn_oblique(key: String, tile: Vector2i, variant: String, solid: bool, fade: bool) -> Node2D:
	var prop: StaticBody2D = ObliquePropScript.new()
	entities_root.add_child(prop)
	prop.call("setup", key, GridUtil.tile_to_world_origin(tile), variant, solid, fade)
	return prop


func get_area_pixel_bounds() -> Rect2i:
	return Rect2i(
		0,
		0,
		Config.ISLAND_WIDTH * Config.TILE_SIZE,
		Config.ISLAND_HEIGHT * Config.TILE_SIZE
	)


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


func _setup_preview_camera() -> void:
	var bounds: Rect2i = get_area_pixel_bounds()
	preview_camera.limit_left = bounds.position.x
	preview_camera.limit_top = bounds.position.y
	preview_camera.limit_right = bounds.end.x
	preview_camera.limit_bottom = bounds.end.y
	preview_camera.position_smoothing_enabled = false
	_cam_pos = GridUtil.tile_to_world_center(Config.ISLAND_ARRIVAL_SPAWN)
	_clamp_and_apply_camera()


func _clamp_and_apply_camera() -> void:
	var bounds: Rect2i = get_area_pixel_bounds()
	var half_w: float = float(Config.VIEW_W) * 0.5
	var half_h: float = float(Config.VIEW_H) * 0.5
	_cam_pos.x = clampf(_cam_pos.x, half_w, float(bounds.end.x) - half_w)
	_cam_pos.y = clampf(_cam_pos.y, half_h, float(bounds.end.y) - half_h)
	preview_camera.position = Vector2(round(_cam_pos.x), round(_cam_pos.y))


func _run_p1_seed_verification() -> void:
	var report: Dictionary = BirdIslandGenerator.verify_seeds(
		Game.world_seed,
		Config.ISLAND_VERIFY_SEED_COUNT
	)
	var passed: int = int(report["passed"])
	var total: int = int(report["total"])
	var failures: Array = report["failures"] as Array
	assert(passed == total, "P1 seed verification failed: %s" % str(failures))
	print(
		"[P1] Verified %d/%d Bird Island seeds (zero square cliff corners, full flood-fill reachability)."
		% [passed, total]
	)


# TODO(HOOK): rivers and bridges, additional islands, caves, outdoor furniture placement.
# TODO(HOOK): Return flight travel back to city_exterior from Arrival Dock south tip.
