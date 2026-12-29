class_name IslandStateSync
extends RefCounted
## Handles Bird Island save-state export/import and daily rollover entity updates.


static func export_state(island: Node) -> Dictionary:
	var trees_by_id: Dictionary = island.get("trees_by_id") as Dictionary
	var rocks_by_id: Dictionary = island.get("rocks_by_id") as Dictionary
	var fm: FarmManager = island.get("farm_manager") as FarmManager
	var grid: WorldGrid = island.get("grid") as WorldGrid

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
	for gi: Node in island.get_tree().get_nodes_in_group("ground_item"):
		if gi.has_method("serialize_state"):
			ground_out.append(gi.call("serialize_state") as Dictionary)

	var lots_out: Array = []
	if grid != null:
		for lot: Vector2i in grid.chosen_lots:
			lots_out.append([lot.x, lot.y])

	var state: Dictionary = SaveManager.island_state.duplicate(true)
	if fm != null:
		var fm_state: Dictionary = fm.export_state()
		state["soil"] = fm_state["soil"]
		state["crops"] = fm_state["crops"]
	state["trees"] = trees_out
	state["rocks"] = rocks_out
	state["ground_items"] = ground_out
	state["chosen_lots"] = lots_out
	return state


static func apply_state(island: Node) -> void:
	var state: Dictionary = SaveManager.island_state
	var fm: FarmManager = island.get("farm_manager") as FarmManager
	if fm != null:
		fm.import_state(
			state.get("soil", {}) as Dictionary,
			state.get("crops", {}) as Dictionary
		)

	var trees_by_id: Dictionary = island.get("trees_by_id") as Dictionary
	var trees_in: Dictionary = state.get("trees", {}) as Dictionary
	for tid: String in trees_in.keys():
		if trees_by_id.has(tid):
			(trees_by_id[tid] as TreeEntity).apply_state(trees_in[tid] as Dictionary)

	var rocks_by_id: Dictionary = island.get("rocks_by_id") as Dictionary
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
				island.call(
					"spawn_ground_item",
					String(d.get("item_id", "")),
					int(d.get("count", 1)),
					pos,
					pos,
					int(d.get("coin_amount", 0)),
					bool(d.get("is_forage", false))
				)


static func apply_rollover(island: Node, days_elapsed: int) -> void:
	for gi: Node in island.get_tree().get_nodes_in_group("ground_item"):
		gi.queue_free()

	var fm: FarmManager = island.get("farm_manager") as FarmManager
	if fm != null:
		fm.on_rollover(days_elapsed)

	var trees_by_id: Dictionary = island.get("trees_by_id") as Dictionary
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

	var weekday: String = String(GameClock.get_date_dict()["weekday"])
	if weekday == "Monday":
		var rocks_by_id: Dictionary = island.get("rocks_by_id") as Dictionary
		for rid: String in rocks_by_id.keys():
			var rock: RockEntity = rocks_by_id[rid] as RockEntity
			if rock != null and rock.is_broken:
				rock.hp = Config.ROCK_HITS
				rock.set_broken(false)

	var grid: WorldGrid = island.get("grid") as WorldGrid
	ForageSpawner.spawn_daily_forage(island, grid)

	var p: Player = island.get("player") as Player
	if p != null and is_instance_valid(p):
		p.set_energy(Config.MAX_ENERGY)
	SaveManager.saved_player_energy = Config.MAX_ENERGY
