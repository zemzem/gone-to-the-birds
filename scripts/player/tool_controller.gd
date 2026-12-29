class_name ToolController
extends RefCounted
## Executes Space (use_item) actions for tools, seeds, and edible food (Section 6 & 8).
## Swinging at empty air costs 0 energy; entity hits run before tile fallback.


static func use_selected_item(player: Player) -> void:
	var slot: Dictionary = Inventory.get_selected_item()
	if slot.is_empty():
		return
	var item_id: String = String(slot.get("id", ""))
	var def: ItemDef = Db.get_item(item_id)
	if def == null:
		return

	if def.category == "tool":
		_use_tool(player, item_id, slot)
	elif def.category == "seed":
		_use_seed(player, item_id)
	elif def.is_edible():
		_eat_food(player, def)
	# TODO(HOOK): placeable furniture items on Space.


static func is_target_valid_for_selected(player: Player) -> Dictionary:
	var slot: Dictionary = Inventory.get_selected_item()
	if slot.is_empty():
		return {"show": false, "valid": false}
	var item_id: String = String(slot.get("id", ""))
	var def: ItemDef = Db.get_item(item_id)
	if def == null or (def.category != "tool" and def.category != "seed"):
		return {"show": false, "valid": false}

	var area: Node = _get_active_island(player)
	var tile: Vector2i = player.get_target_tile()
	if area == null:
		return {"show": true, "valid": false}
	var fm: FarmManager = area.get("farm_manager") as FarmManager
	var grid: WorldGrid = area.get("grid") as WorldGrid

	if def.category == "seed":
		return {"show": true, "valid": fm != null and fm.can_plant(tile, item_id)}

	match item_id:
		"hoe":
			return {"show": true, "valid": fm != null and fm.can_till(tile)}
		"watering_can":
			var valid_w: bool = (fm != null and fm.can_water(tile)) or _is_refill_tile(grid, tile)
			return {"show": true, "valid": valid_w}
		"axe":
			return {"show": true, "valid": _find_tree_at(area, tile) != null}
		"pickaxe":
			return {"show": true, "valid": _find_rock_at(area, tile) != null}
		"fishing_rod":
			return {"show": true, "valid": grid != null and grid.get_water_kind(tile) != WorldGrid.WaterKind.NONE}
		"net":
			return {"show": true, "valid": true}
	return {"show": true, "valid": false}


static func _eat_food(player: Player, def: ItemDef) -> void:
	if player.energy >= Config.MAX_ENERGY:
		Inventory.emit_toast("Already full of energy!", "")
		return
	if Inventory.remove_from_slot(Inventory.selected_slot, 1):
		player.set_energy(player.energy + def.energy)
		AudioManager.play("pickup")
		Inventory.emit_toast("Ate %s (+%d Energy)" % [def.display_name, def.energy], def.art_key)


static func _use_seed(player: Player, seed_id: String) -> void:
	var area: Node = _get_active_island(player)
	if area == null:
		return
	var fm: FarmManager = area.get("farm_manager") as FarmManager
	if fm == null:
		return
	var tile: Vector2i = player.get_target_tile()
	if fm.plant(tile, seed_id):
		Inventory.remove_from_slot(Inventory.selected_slot, 1)


static func _use_tool(player: Player, tool_id: String, slot: Dictionary) -> void:
	var cost: int = int(Config.TOOL_ENERGY_COST.get(tool_id, 1))
	if player.energy <= 0:
		Inventory.emit_toast("Too tired! Eat food or rest in Uncle's nest-bed.", "")
		return

	var area: Node = _get_active_island(player)
	var tile: Vector2i = player.get_target_tile()
	player.start_tool_lock()

	if area == null:
		return

	var did_work: bool = false
	match tool_id:
		"hoe":
			var fm: FarmManager = area.get("farm_manager") as FarmManager
			did_work = fm != null and fm.till(tile)
		"watering_can":
			did_work = _use_watering_can(area, tile, slot)
		"axe":
			did_work = _use_axe(area, tile)
		"pickaxe":
			did_work = _use_pickaxe(area, tile)
		"net":
			AudioManager.play("net_swing")
			if area.has_method("try_catch_critter"):
				did_work = bool(area.call("try_catch_critter", player, tile))
		"fishing_rod":
			if area.has_method("try_start_fishing"):
				did_work = bool(area.call("try_start_fishing", player, tile))

	if did_work:
		player.spend_energy(cost)


static func _use_watering_can(area: Node, tile: Vector2i, slot: Dictionary) -> bool:
	var grid: WorldGrid = area.get("grid") as WorldGrid
	if _is_refill_tile(grid, tile):
		Inventory.set_watering_can_charges(Inventory.selected_slot, Config.WATERING_CAN_MAX_CHARGES)
		AudioManager.play("water")
		Inventory.emit_toast("Refilled Watering Can (20/20)", "tool_watering_can")
		return false # Refilling costs 0 energy

	var charges: int = int(slot.get("charges", Config.WATERING_CAN_MAX_CHARGES))
	if charges <= 0:
		Inventory.emit_toast("Watering Can empty! Refill at water or the birdbath.", "tool_watering_can")
		return false
	var fm: FarmManager = area.get("farm_manager") as FarmManager
	if fm != null and fm.water(tile):
		Inventory.set_watering_can_charges(Inventory.selected_slot, charges - 1)
		return true
	return false


static func _use_axe(area: Node, tile: Vector2i) -> bool:
	var tree: TreeEntity = _find_tree_at(area, tile)
	if tree == null or tree.is_removed:
		return false
	var root: Node = area.get("entities_root") as Node
	if tree.is_fruit:
		tree.trigger_wobble()
		AudioManager.play("rock_hit")
		GameFeelFx.spawn_tile_flash(root, tile, Color(1.0, 0.85, 0.6, 0.55))
		Inventory.emit_toast("Fruit trees are too precious to chop!", "")
		return false
	AudioManager.play("chop")
	tree.trigger_wobble()
	GameFeelFx.spawn_tile_flash(root, tile)
	GameFeelFx.spawn_hit_burst(root, tree.global_position + Vector2(0.0, -8.0), Config.PALETTE_ISLAND_BASE["wood"] as Color, 5)
	if tree.is_stump:
		tree.is_removed = true
		tree.regrow_days = Config.TREE_REGROW_DAYS
		tree.refresh_visual()
		var grid: WorldGrid = area.get("grid") as WorldGrid
		if grid != null:
			grid.set_walkable(tree.tile_pos, true)
		area.call("spawn_ground_item", "wood", 1, tree.global_position, tree.global_position + Vector2(0.0, 8.0))
		EventBus.tree_chopped.emit(tree.entity_id)
		return true

	tree.hp -= 1
	if tree.hp <= 0:
		tree.is_stump = true
		tree.hp = Config.TREE_STUMP_HITS
		tree.refresh_visual()
		for ox: float in [-12.0, 0.0, 12.0]:
			area.call("spawn_ground_item", "wood", 1, tree.global_position + Vector2(0.0, -16.0), tree.global_position + Vector2(ox, 10.0))
		EventBus.tree_chopped.emit(tree.entity_id)
	return true


static func _use_pickaxe(area: Node, tile: Vector2i) -> bool:
	var rock: RockEntity = _find_rock_at(area, tile)
	if rock == null or rock.is_broken:
		return false
	var root: Node = area.get("entities_root") as Node
	AudioManager.play("rock_hit")
	GameFeelFx.spawn_tile_flash(root, tile)
	GameFeelFx.spawn_hit_burst(root, rock.global_position + Vector2(0.0, -6.0), Config.PALETTE_ISLAND_BASE["cliff_face"] as Color, 6)
	rock.hp -= 1
	if rock.hp <= 0:
		rock.set_broken(true)
		var grid: WorldGrid = area.get("grid") as WorldGrid
		if grid != null:
			grid.set_walkable(rock.tile_pos, true)
		for ox: float in [-10.0, 10.0]:
			area.call("spawn_ground_item", "stone", 1, rock.global_position + Vector2(0.0, -6.0), rock.global_position + Vector2(ox, 8.0))
		EventBus.rock_broken.emit(rock.entity_id)
	return true


static func _is_refill_tile(grid: WorldGrid, tile: Vector2i) -> bool:
	if tile == Config.ISLAND_BIRDBATH_TILE:
		return true
	return grid != null and grid.get_water_kind(tile) != WorldGrid.WaterKind.NONE


static func _find_tree_at(area: Node, tile: Vector2i) -> TreeEntity:
	var tid: String = "tree_%d_%d" % [tile.x, tile.y]
	var trees: Dictionary = area.get("trees_by_id") as Dictionary
	if trees.has(tid):
		return trees[tid] as TreeEntity
	return null


static func _find_rock_at(area: Node, tile: Vector2i) -> RockEntity:
	var rid: String = "rock_%d_%d" % [tile.x, tile.y]
	var rocks: Dictionary = area.get("rocks_by_id") as Dictionary
	if rocks.has(rid):
		return rocks[rid] as RockEntity
	return null


static func _get_active_island(player: Player) -> Node:
	var areas: Array[Node] = player.get_tree().get_nodes_in_group("saveable_area")
	return areas[0] if not areas.is_empty() else null

# TODO(HOOK): charged swings, shovel, tool tiers.
