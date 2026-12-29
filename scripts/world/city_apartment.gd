extends Node2D
## Area 1: High-Rise Apartment (24x16 tiles — Intro Start, Section 4.1).
## Single-floor family apartment with Player's Bedroom, Mom's Bedroom, Kitchen/Living Room,
## Mom Puffin auto-reminder on first boot, and Elevator Alcove to City Exterior.

const PlayerScene = preload("res://scenes/player.tscn")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")

@onready var ground_layer: TileMapLayer = $Ground
@onready var walls_layer: TileMapLayer = $CliffsOrWalls
@onready var entities_root: Node2D = $Entities
@onready var day_tint: CanvasModulate = $DayTint

var player: Player = null
var _coords: Dictionary = {}


func _ready() -> void:
	Game.set_area_id("city_apartment")
	day_tint.color = Config.INTERIOR_WARM_TINT
	_build_tiles()
	_build_furniture_and_actors()

	var spawn_tile: Vector2i = Game.pending_spawn_tile
	if spawn_tile == Vector2i(-1, -1):
		spawn_tile = Vector2i(4, 5)
	var spawn_face: String = Game.pending_spawn_facing if not Game.pending_spawn_facing.is_empty() else "down"
	Game.clear_pending_spawn()

	spawn_player(spawn_tile, spawn_face)

	if not Game.mom_intro_shown:
		Game.mom_intro_shown = true
		call_deferred("_trigger_mom_intro_dialogue")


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
		Config.APT_WIDTH * Config.TILE_SIZE,
		Config.APT_HEIGHT * Config.TILE_SIZE
	)


func _build_tiles() -> void:
	var built: Dictionary = CityTileSetBuilder.build_tileset()
	var ts: TileSet = built["tileset"] as TileSet
	_coords = built["coords"] as Dictionary
	ground_layer.tile_set = ts
	walls_layer.tile_set = ts

	var w: int = Config.APT_WIDTH
	var h: int = Config.APT_HEIGHT

	# Floor tiles: kitchen tiles in SW kitchen (x 1-6, y 9-14) and elevator alcove (x 19-22, y 9-14)
	for y: int in range(2, h - 1):
		for x: int in range(1, w - 1):
			var is_tiled: bool = (x <= 6 and y >= 9) or (x >= 19 and y >= 9)
			var floor_id: String = "kitchen_tile" if is_tiled else "apt_wood"
			ground_layer.set_cell(Vector2i(x, y), 0, _coords[floor_id] as Vector2i)

	# Perimeter walls: 2-tile north back wall (rows 0-1), side caps (x=0, x=23), south cap (y=15)
	for x: int in range(w):
		walls_layer.set_cell(Vector2i(x, 0), 0, _coords["interior_wall_n"] as Vector2i)
		walls_layer.set_cell(Vector2i(x, 1), 0, _coords["interior_wall_n"] as Vector2i)
		walls_layer.set_cell(Vector2i(x, h - 1), 0, _coords["interior_wall_cap"] as Vector2i)
	for y: int in range(2, h - 1):
		walls_layer.set_cell(Vector2i(0, y), 0, _coords["interior_wall_cap"] as Vector2i)
		walls_layer.set_cell(Vector2i(w - 1, y), 0, _coords["interior_wall_cap"] as Vector2i)

	# North-East filler block above elevator alcove (x 19-22, y 2-8) so alcove has a crisp 2-tile north wall
	for y: int in range(2, 9):
		for x: int in range(19, w - 1):
			var wid: String = "interior_wall_n" if y >= 7 else "interior_wall_cap"
			walls_layer.set_cell(Vector2i(x, y), 0, _coords[wid] as Vector2i)

	# Divider between Player's Bedroom (x 1-9) and Mom's Bedroom (x 11-18)
	for y: int in range(2, 9):
		walls_layer.set_cell(Vector2i(10, y), 0, _coords["interior_wall_cap"] as Vector2i)

	# East-West interior divider at y=8 with doorway gaps at x=5-6 (Player) and x=14-15 (Mom)
	for x: int in range(1, 19):
		if x in [5, 6, 14, 15]:
			continue
		walls_layer.set_cell(Vector2i(x, 8), 0, _coords["interior_wall_ew"] as Vector2i)

	# Divider between Living Room and Elevator Alcove (x=18, y 9-14) with wide doorway at y 11-12
	for y: int in range(9, 15):
		if y in [11, 12]:
			continue
		walls_layer.set_cell(Vector2i(18, y), 0, _coords["interior_wall_cap"] as Vector2i)


func _build_furniture_and_actors() -> void:
	# Skyline windows on north wall
	_add_prop("apt_window", Vector2i(4, 0), "", false)
	_add_prop("apt_window", Vector2i(13, 0), "", false)

	# Player's Bedroom (NW)
	_add_prop("rug", Vector2i(3, 5), "", false)
	_add_prop("nest_bed", Vector2i(2, 3), "", true)
	_add_prop("desk", Vector2i(7, 3), "", true)

	# Mom's Bedroom (NE)
	_add_prop("apt_bed", Vector2i(15, 3), "", true)
	_add_prop("dresser", Vector2i(12, 3), "", true)

	# Kitchen & Living Room (SW / Centre)
	_add_prop("kitchen_counter", Vector2i(1, 10), "", true)
	_add_prop("fridge", Vector2i(5, 10), "", true)
	_add_prop("table", Vector2i(2, 13), "", true)
	_add_prop("rug", Vector2i(10, 12), "", false)
	_add_prop("sofa", Vector2i(10, 10), "", true)
	_add_prop("potted_plant", Vector2i(16, 10), "", true)

	# Mom (Puffin NPC) at (9, 11)
	var mom_prop: Node2D = _add_prop("npc_mom", Vector2i(9, 11), "down_idle_0", true)
	var mom_inter: Area2D = SimpleInteractableScript.new()
	mom_inter.position = Vector2(0.0, -4.0)
	mom_inter.call("setup", "Talk", _on_talk_mom, Vector2(20.0, 20.0), 1)
	mom_prop.add_child(mom_inter)

	# Elevator Doors on north alcove wall at (20-21, 9)
	_add_prop("elevator_doors", Vector2i(20, 7), "", false)
	var elev_inter: Area2D = SimpleInteractableScript.new()
	elev_inter.global_position = GridUtil.tile_to_world_center(Vector2i(20, 9)) + Vector2(8.0, -4.0)
	elev_inter.call("setup", "Ride", _on_use_elevator, Vector2(32.0, 18.0), 0)
	entities_root.add_child(elev_inter)


func _add_prop(key: String, tile: Vector2i, variant: String, solid: bool) -> Node2D:
	var p: StaticBody2D = ObliquePropScript.new()
	entities_root.add_child(p)
	p.call("setup", key, GridUtil.tile_to_world_origin(tile), variant, solid, false)
	return p


func _trigger_mom_intro_dialogue() -> void:
	Game.show_dialogue(
		"Mom",
		[
			"Good morning, sweetie! Happy Sunday — and what a bright breeze out there.",
			"Head down the elevator and walk south to the waterfront dock while the tailwinds are still strong!",
			"Your uncle's nest on Bird Island is waiting for you. Don't forget to stretch your wings!",
		],
		[],
		player
	)


func _on_talk_mom(_p: Node) -> void:
	EventBus.npc_talked.emit("mom")
	Game.show_dialogue(
		"Mom",
		[
			"The city shops and bank are closed for Sunday, so the streets will be nice and quiet.",
			"Just head straight south to the harbor dock and fly on over to Bird Island!",
		],
		[],
		player
	)


func _on_use_elevator(_p: Node) -> void:
	Game.show_dialogue(
		"Elevator",
		["Take the elevator to the street?"],
		[
			{
				"label": "Yes",
				"callback": func() -> void:
					AudioManager.play("elevator")
					Game.request_area_transition("res://scenes/city_exterior.tscn", "city_exterior", Vector2i(8, 10), "down")
			},
			{"label": "No", "callback": Callable()},
		],
		player
	)
