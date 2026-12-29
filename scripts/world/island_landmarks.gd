class_name IslandLandmarks
extends RefCounted
## Spawns Bird Island houses, homestead props, Perch Plaza landmarks, Welcome Pack, and dock tip.

const HouseScene = preload("res://scenes/house.tscn")
const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")
const ObliquePropScript = preload("res://scripts/entities/oblique_prop.gd")
const VILLAGER_OWNERS: Array[String] = ["pippa", "bram", "lumi"]
const VILLAGER_HOUSE_KEYS: Array[String] = ["house_pippa", "house_bram", "house_lumi"]


static func populate(island: Node, grid: WorldGrid, entities_root: Node2D) -> Dictionary:
	_spawn_house(entities_root, "uncle", "house_uncle", Config.ISLAND_UNCLE_RECT.position)
	for i: int in range(mini(grid.chosen_lots.size(), VILLAGER_HOUSE_KEYS.size())):
		_spawn_house(entities_root, VILLAGER_OWNERS[i], VILLAGER_HOUSE_KEYS[i], grid.chosen_lots[i])

	var crate_node: Node2D = _spawn_oblique(entities_root, "shipping_crate", Config.ISLAND_CRATE_TILE, "", true, false)
	_attach_area(crate_node, "Ship", func(_p: Node) -> void: Game.open_modal_requested.emit("crate"), Vector2(20.0, 18.0))

	var mail_node: Node2D = _spawn_oblique(entities_root, "mailbox", Config.ISLAND_MAILBOX_TILE, "", true, false)
	_attach_area(
		mail_node,
		"Read",
		func(_p: Node) -> void:
			# TODO(HOOK): letters from Mom and island villagers.
			Game.show_dialogue("Mailbox", ["No new letters today."], [], island.get("player") as Player),
		Vector2(18.0, 18.0)
	)

	var board_node: Node2D = _spawn_oblique(entities_root, "notice_board", Config.ISLAND_NOTICE_BOARD_TILE, "", true, false)
	_attach_area(board_node, "Read", func(_p: Node) -> void: Game.open_modal_requested.emit("board"), Vector2(20.0, 18.0))

	var stall_node: Node2D = _spawn_oblique(entities_root, "market_stall", Config.ISLAND_MARKET_STALL_RECT.position, "", true, false)
	var stall_area: Area2D = SimpleInteractableScript.new()
	stall_area.position = Vector2(0.0, 4.0)
	stall_area.call("setup", "Shop", Callable(island, "_on_interact_market_stall"), Vector2(46.0, 18.0), 0)
	stall_node.add_child(stall_area)

	var gully_node: Node2D = _spawn_oblique(
		entities_root,
		"npc_gully",
		Config.ISLAND_MARKET_STALL_RECT.position + Vector2i(1, -1),
		"down_idle_0",
		false,
		false
	)
	_spawn_oblique(entities_root, "birdbath", Config.ISLAND_BIRDBATH_TILE, "", true, false)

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
				island.get("player") as Player
			),
		Vector2(48.0, 14.0),
		0
	)
	entities_root.add_child(tip)

	var pack_node: Node2D = null
	if not Game.welcome_pack_opened:
		pack_node = _spawn_oblique(entities_root, "welcome_pack", Config.ISLAND_WELCOME_PACK_TILE, "", false, false)
		_attach_area(pack_node, "Open", Callable(island, "_on_open_welcome_pack"), Vector2(18.0, 18.0))

	return {"gully": gully_node, "welcome_pack": pack_node}


static func _spawn_house(root: Node2D, owner_id: String, art_key: String, lot_tile: Vector2i) -> void:
	var h: HouseEntity = HouseScene.instantiate() as HouseEntity
	root.add_child(h)
	h.setup(owner_id, art_key, lot_tile)


static func _spawn_oblique(root: Node2D, key: String, tile: Vector2i, variant: String, solid: bool, fade: bool) -> Node2D:
	var prop: StaticBody2D = ObliquePropScript.new()
	root.add_child(prop)
	prop.call("setup", key, GridUtil.tile_to_world_origin(tile), variant, solid, fade)
	return prop


static func _attach_area(parent: Node2D, prompt: String, cb: Callable, box: Vector2) -> void:
	var area: Area2D = SimpleInteractableScript.new()
	area.position = Vector2(0.0, -4.0)
	area.call("setup", prompt, cb, box, 0)
	parent.add_child(area)
