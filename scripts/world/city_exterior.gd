extends Node2D
## Area 2: The City (48x40 tiles — Quiet Sunday Intro Hub, Section 4.2).
## Urban avenue grid, central landscaped City Plaza, High-Rise lobby elevator,
## closed Sunday Shop/Bank/filler buildings, ambient city birds, and Waterfront Dock.

const PlayerScene = preload("res://scenes/player.tscn")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")

@onready var ground_layer: TileMapLayer = $Ground
@onready var overlay_layer: TileMapLayer = $Overlay
@onready var walls_layer: TileMapLayer = $CliffsOrWalls
@onready var entities_root: Node2D = $Entities
@onready var day_tint: CanvasModulate = $DayTint

var player: Player = null
var _coords: Dictionary = {}


func _ready() -> void:
	Game.set_area_id("city_exterior")
	day_tint.color = Color.WHITE
	_build_city_grid()
	_build_buildings_and_props()

	var spawn_tile: Vector2i = Game.pending_spawn_tile
	if spawn_tile == Vector2i(-1, -1):
		spawn_tile = Vector2i(8, 10)
	var spawn_face: String = Game.pending_spawn_facing if not Game.pending_spawn_facing.is_empty() else "down"
	Game.clear_pending_spawn()

	spawn_player(spawn_tile, spawn_face)


func spawn_player(tile: Vector2i, facing_dir: String = "down") -> Player:
	player = PlayerScene.instantiate() as Player
	entities_root.add_child(player)
	player.global_position = GridUtil.tile_to_world_center(tile)
	player.set_facing(facing_dir)
	player.set_camera_limits(get_area_pixel_bounds())
	return player


func get_area_pixel_bounds() -> Rect2i:
	return Rect2i(
		0,
		0,
		Config.CITY_WIDTH * Config.TILE_SIZE,
		Config.CITY_HEIGHT * Config.TILE_SIZE
	)


func _build_city_grid() -> void:
	var built: Dictionary = CityTileSetBuilder.build_tileset()
	var ts: TileSet = built["tileset"] as TileSet
	_coords = built["coords"] as Dictionary
	ground_layer.tile_set = ts
	overlay_layer.tile_set = ts
	walls_layer.tile_set = ts

	var w: int = Config.CITY_WIDTH
	var h: int = Config.CITY_HEIGHT

	for y: int in range(h):
		for x: int in range(w):
			var p := Vector2i(x, y)
			if y >= 36:
				ground_layer.set_cell(p, 0, _coords["deep_water"] as Vector2i)
			elif y == 35:
				ground_layer.set_cell(p, 0, _coords["shallow_water"] as Vector2i)
			elif y == 34:
				walls_layer.set_cell(p, 0, _coords["seawall"] as Vector2i)
			elif x <= 2 or x >= 45 or y <= 3:
				ground_layer.set_cell(p, 0, _coords["sidewalk"] as Vector2i)
				walls_layer.set_cell(p, 0, _coords["city_hedge"] as Vector2i)
			else:
				_paint_city_interior_tile(p)

	# Harbor boardwalk (y 32-33)
	for x: int in range(3, 45):
		ground_layer.set_cell(Vector2i(x, 32), 0, _coords["plaza_stone"] as Vector2i)
		ground_layer.set_cell(Vector2i(x, 33), 0, _coords["plaza_stone"] as Vector2i)

	# Waterfront Wooden Dock jutting south (x 22-25, y 34-37)
	for y: int in range(34, 38):
		for x: int in range(22, 26):
			var p := Vector2i(x, y)
			walls_layer.erase_cell(p)
			var did: String = "dock_south" if y == 37 else "dock_plank"
			ground_layer.set_cell(p, 0, _coords[did] as Vector2i)


func _paint_city_interior_tile(p: Vector2i) -> void:
	# Central landscaped City Plaza (x 19-28, y 16-23)
	if p.x >= 19 and p.x <= 28 and p.y >= 16 and p.y <= 23:
		var is_border: bool = p.x == 19 or p.x == 28 or p.y == 16 or p.y == 23
		ground_layer.set_cell(p, 0, _coords["grass" if is_border else "plaza_stone"] as Vector2i)
		return

	# Wide 4-tile avenues forming a ring around plaza + south avenue to dock
	var in_north_ave: bool = p.y >= 11 and p.y <= 14 and p.x >= 13 and p.x <= 34
	var in_south_ave: bool = p.y >= 25 and p.y <= 28 and p.x >= 13 and p.x <= 34
	var in_west_ave: bool = p.x >= 13 and p.x <= 16 and p.y >= 11 and p.y <= 28
	var in_east_ave: bool = p.x >= 31 and p.x <= 34 and p.y >= 11 and p.y <= 28
	var in_harbor_ave: bool = p.x >= 22 and p.x <= 25 and p.y >= 29 and p.y <= 31

	if in_north_ave or in_south_ave or in_west_ave or in_east_ave or in_harbor_ave:
		var is_cross: bool = (p.y == 11 or p.y == 28) and p.x >= 22 and p.x <= 25
		ground_layer.set_cell(p, 0, _coords["crosswalk" if is_cross else "asphalt"] as Vector2i)
	else:
		ground_layer.set_cell(p, 0, _coords["sidewalk"] as Vector2i)


func _build_buildings_and_props() -> void:
	# High-Rise Apartment Tower (x 6-11, y 7-9, door at (8, 9))
	_add_building("city_highrise", Vector2i(6, 7), Vector2i(8, 9), "Ride", _on_highrise_door)

	# City Shop — "Plume & Goods" (x 16-20, y 7-9, door at (18, 9))
	_add_building(
		"city_shop",
		Vector2i(16, 7),
		Vector2i(18, 9),
		"Read",
		func(_p: Node) -> void:
			Game.show_dialogue("Sign", ["Plume & Goods — Closed on Sundays!"], [], player)
	)

	# City Bank — "First Avian Bank" (x 28-33, y 7-9, door at (30, 9))
	_add_building(
		"city_bank",
		Vector2i(28, 7),
		Vector2i(30, 9),
		"Read",
		func(_p: Node) -> void:
			Game.show_dialogue("Sign", ["First Avian Bank — Closed until Monday."], [], player)
	)

	# 3 Closed Sunday Filler Buildings
	_add_building(
		"city_cafe",
		Vector2i(6, 22),
		Vector2i(8, 24),
		"Read",
		func(_p: Node) -> void:
			Game.show_dialogue("Sign", ["Roost & Roast Café — Closed for Sunday brunch with family."], [], player)
	)
	_add_building(
		"city_post",
		Vector2i(36, 22),
		Vector2i(38, 24),
		"Read",
		func(_p: Node) -> void:
			Game.show_dialogue("Sign", ["Harbor Post Office — No Sunday airmail departures."], [], player)
	)
	_add_building(
		"city_harbor",
		Vector2i(36, 12),
		Vector2i(38, 14),
		"Read",
		func(_p: Node) -> void:
			Game.show_dialogue("Sign", ["Harbor Master's Office — Closed on Sundays. Tailwinds: Strong North!"], [], player)
	)

	# City Plaza fountain, benches, ornamental trees, lamp posts
	_add_prop("fountain", Vector2i(23, 19), "", true, false)
	_add_prop("bench", Vector2i(20, 17), "", true, false)
	_add_prop("bench", Vector2i(25, 17), "", true, false)
	_add_prop("tree_leaf", Vector2i(20, 21), "blossom", true, true)
	_add_prop("tree_leaf", Vector2i(26, 21), "blossom", true, true)
	_add_prop("lamp_post", Vector2i(21, 32), "", true, false)
	_add_prop("lamp_post", Vector2i(26, 32), "", true, false)

	# Ambient City Birds on sidewalks
	_add_city_bird("npc_city_pigeon", Vector2i(17, 15), "Pigeon", "Tailwinds out of the north today — great flying weather!")
	_add_city_bird("npc_city_sparrow", Vector2i(29, 20), "Sparrow", "So quiet on Sundays when the Shop and Bank are shut.")
	_add_city_bird("npc_city_pigeon", Vector2i(20, 32), "Harbor Pigeon", "Heading across the sea? Just step to the end of the dock and take off!")

	# Launch Trigger at south tip of Waterfront Dock (x 22-25, y 37)
	var fly_trigger: Area2D = SimpleInteractableScript.new()
	fly_trigger.global_position = GridUtil.tile_to_world_center(Vector2i(23, 37)) + Vector2(8.0, 0.0)
	fly_trigger.call("setup", "Fly", _on_dock_fly, Vector2(64.0, 20.0), 0)
	entities_root.add_child(fly_trigger)


func _add_building(
	art_key: String,
	footprint_tile: Vector2i,
	door_tile: Vector2i,
	prompt: String,
	cb: Callable
) -> void:
	_add_prop(art_key, footprint_tile, "", true, true)
	var door_area: Area2D = SimpleInteractableScript.new()
	door_area.global_position = GridUtil.tile_to_world_center(door_tile) + Vector2(0.0, 8.0)
	door_area.call("setup", prompt, cb, Vector2(20.0, 14.0), 0)
	entities_root.add_child(door_area)


func _add_city_bird(art_key: String, tile: Vector2i, speaker: String, line: String) -> void:
	var bird: Node2D = _add_prop(art_key, tile, "down_idle_0", true, false)
	var area: Area2D = SimpleInteractableScript.new()
	area.position = Vector2(0.0, -4.0)
	area.call(
		"setup",
		"Talk",
		func(_p: Node) -> void:
			Game.show_dialogue(speaker, [line], [], player),
		Vector2(18.0, 18.0),
		1
	)
	bird.add_child(area)


func _add_prop(key: String, tile: Vector2i, variant: String, solid: bool, fade: bool) -> Node2D:
	var p: StaticBody2D = ObliquePropScript.new()
	entities_root.add_child(p)
	p.call("setup", key, GridUtil.tile_to_world_origin(tile), variant, solid, fade)
	return p


func _on_highrise_door(_p: Node) -> void:
	Game.show_dialogue(
		"High-Rise Lobby",
		["Ride the elevator back up to your apartment?"],
		[
			{
				"label": "Yes",
				"callback": func() -> void:
					AudioManager.play("elevator")
					Game.request_area_transition("res://scenes/city_apartment.tscn", "city_apartment", Vector2i(20, 10), "down")
			},
			{"label": "No", "callback": Callable()},
		],
		player
	)


func _on_dock_fly(_p: Node) -> void:
	Game.show_dialogue(
		"Waterfront Dock",
		["The winds are strong and steady. Fly to Bird Island?"],
		[
			{
				"label": "Fly",
				"callback": func() -> void:
					AudioManager.play("wind_whoosh")
					EventBus.flight_started.emit()
					Game.request_area_transition("res://scenes/flight_cutscene.tscn", "flight_cutscene", Vector2i(-1, -1), "up")
			},
			{"label": "No", "callback": Callable()},
		],
		player
	)
