extends Node2D
## Shared 12x9 Interior scene for Uncle's Nest and Bird Villager Houses (Section 4.5 & 13).
## Constant warm interior tint; back-wall window mirrors outdoor sky tint.

const PlayerScene = preload("res://scenes/player.tscn")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")

@onready var ground_layer: TileMapLayer = $Ground
@onready var walls_layer: TileMapLayer = $CliffsOrWalls
@onready var entities_root: Node2D = $Entities
@onready var day_tint: CanvasModulate = $DayTint

var player: Player = null
var _coords: Dictionary = {}
var _window_node: Node2D = null


func _ready() -> void:
	var area_id: String = "uncle_nest_interior" if Game.interior_owner_id == "uncle" else "npc_house_interior"
	Game.set_area_id(area_id)
	day_tint.color = Config.INTERIOR_WARM_TINT
	_build_room_tiles()
	_build_furniture()

	var spawn_tile: Vector2i = Game.pending_spawn_tile
	if spawn_tile == Vector2i(-1, -1):
		spawn_tile = Vector2i(5, 7)
	Game.clear_pending_spawn()

	player = PlayerScene.instantiate() as Player
	entities_root.add_child(player)
	player.global_position = GridUtil.tile_to_world_center(spawn_tile)
	player.set_facing("up")
	player.set_energy(SaveManager.saved_player_energy)
	player.set_camera_limits(get_area_pixel_bounds())


func _process(_delta: float) -> void:
	if _window_node != null and is_instance_valid(_window_node):
		_window_node.modulate = GameClock.get_outdoor_tint()


func get_area_pixel_bounds() -> Rect2i:
	return Rect2i(0, 0, Config.INTERIOR_WIDTH * Config.TILE_SIZE, Config.INTERIOR_HEIGHT * Config.TILE_SIZE)


func _build_room_tiles() -> void:
	var built: Dictionary = CityTileSetBuilder.build_tileset()
	var ts: TileSet = built["tileset"] as TileSet
	_coords = built["coords"] as Dictionary
	ground_layer.tile_set = ts
	walls_layer.tile_set = ts

	var w: int = Config.INTERIOR_WIDTH
	var h: int = Config.INTERIOR_HEIGHT

	for y: int in range(2, h - 1):
		for x: int in range(1, w - 1):
			ground_layer.set_cell(Vector2i(x, y), 0, _coords["nest_floor"] as Vector2i)

	# 2-tile north back wall + side caps + south cap with doorway gap at (5, 8) and (6, 8)
	for x: int in range(w):
		walls_layer.set_cell(Vector2i(x, 0), 0, _coords["interior_wall_n"] as Vector2i)
		walls_layer.set_cell(Vector2i(x, 1), 0, _coords["interior_wall_n"] as Vector2i)
		if x != 5 and x != 6:
			walls_layer.set_cell(Vector2i(x, h - 1), 0, _coords["interior_wall_cap"] as Vector2i)
		else:
			ground_layer.set_cell(Vector2i(x, h - 1), 0, _coords["nest_floor"] as Vector2i)
	for y: int in range(2, h - 1):
		walls_layer.set_cell(Vector2i(0, y), 0, _coords["interior_wall_cap"] as Vector2i)
		walls_layer.set_cell(Vector2i(w - 1, y), 0, _coords["interior_wall_cap"] as Vector2i)


func _build_furniture() -> void:
	# Back-wall window mirroring outdoor sky tint
	_window_node = _add_prop("apt_window", Vector2i(5, 0), "", false)
	_add_prop("rug", Vector2i(4, 5), "", false)
	_add_prop("doormat", Vector2i(5, 7), "", false)

	# Exit doormat trigger
	var exit_area: Area2D = SimpleInteractableScript.new()
	exit_area.global_position = GridUtil.tile_to_world_center(Vector2i(5, 7)) + Vector2(8.0, 6.0)
	exit_area.call("setup", "Exit", _on_exit, Vector2(28.0, 16.0), 0)
	entities_root.add_child(exit_area)

	if Game.interior_owner_id == "uncle":
		_build_uncle_nest_furniture()
	else:
		_build_villager_furniture()


func _build_uncle_nest_furniture() -> void:
	# Woven Nest-Bed (Rest & Save)
	var bed: Node2D = _add_prop("nest_bed", Vector2i(2, 3), "", true)
	var bed_area: Area2D = SimpleInteractableScript.new()
	bed_area.position = Vector2(0.0, 2.0)
	bed_area.call("setup", "Rest", func(_p: Node) -> void: Game.rest_in_nest_bed(player), Vector2(36.0, 22.0), 0)
	bed.add_child(bed_area)

	# Storage Chest (24 extra slots)
	var chest: Node2D = _add_prop("chest", Vector2i(9, 3), "", true)
	var chest_area: Area2D = SimpleInteractableScript.new()
	chest_area.position = Vector2(0.0, 2.0)
	chest_area.call("setup", "Open", func(_p: Node) -> void: Game.open_modal_requested.emit("chest"), Vector2(20.0, 18.0), 0)
	chest.add_child(chest_area)

	# Table with Uncle's Welcome Letter
	var tbl: Node2D = _add_prop("table", Vector2i(5, 3), "", true)
	var letter_area: Area2D = SimpleInteractableScript.new()
	letter_area.position = Vector2(0.0, 2.0)
	letter_area.call("setup", "Read", _on_read_welcome_letter, Vector2(34.0, 20.0), 0)
	tbl.add_child(letter_area)

	_add_prop("potted_plant", Vector2i(1, 6), "", true)


func _build_villager_furniture() -> void:
	_add_prop("apt_bed", Vector2i(2, 3), "", true)
	_add_prop("table", Vector2i(5, 4), "", true)
	_add_prop("dresser", Vector2i(8, 3), "", true)
	_add_prop("potted_plant", Vector2i(10, 6), "", true)
	var npc_packed: PackedScene = load("res://scenes/npc.tscn") as PackedScene
	if npc_packed != null:
		var resident: NpcEntity = npc_packed.instantiate() as NpcEntity
		entities_root.add_child(resident)
		resident.setup(Game.interior_owner_id, Vector2i(4, 5), null, true)


func _on_read_welcome_letter(_p: Node) -> void:
	Game.show_dialogue(
		"Uncle's Welcome Letter",
		[
			"Dear little puffin — if you're reading this, the tailwinds carried you safely to Bird Island!",
			"This cozy nest and the coastal garden outside are yours now. Shake trees, grow seasonal crops, and meet Pippa, Bram, Lumi, and Gully.",
			"There's no rush here. Drop goods in the shipping crate outside whenever you like, and rest in the nest-bed anytime. — Love, Uncle",
		],
		[],
		player
	)


func _on_exit(_p: Node) -> void:
	AudioManager.play("door")
	Game.request_area_transition(
		"res://scenes/bird_island.tscn",
		"bird_island",
		Game.interior_return_tile,
		"down"
	)


func _add_prop(key: String, tile: Vector2i, variant: String, solid: bool) -> Node2D:
	var prop: StaticBody2D = ObliquePropScript.new()
	entities_root.add_child(prop)
	prop.call("setup", key, GridUtil.tile_to_world_origin(tile), variant, solid, false)
	return prop

# TODO(HOOK): grid furniture placement, wallpaper/flooring swaps, house expansions, cooking hearth.
