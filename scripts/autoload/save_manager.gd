extends Node
## Single-slot JSON persistence at user://save.json (version 1, Section 19).
## Also keeps in-memory island_state across area transitions (e.g. island <-> interior).

var island_state: Dictionary = {
	"soil": {},
	"crops": {},
	"trees": {},
	"rocks": {},
	"ground_items": [],
	"chosen_lots": [],
}
var npc_state: Dictionary = {}
var saved_player_energy: int = Config.MAX_ENERGY
var _loaded_player_data: Dictionary = {}


func has_save() -> bool:
	return FileAccess.file_exists(Config.SAVE_PATH)


func reset_state() -> void:
	island_state = {
		"soil": {},
		"crops": {},
		"trees": {},
		"rocks": {},
		"ground_items": [],
		"chosen_lots": [],
	}
	npc_state = {}
	saved_player_energy = Config.MAX_ENERGY
	_loaded_player_data = {}


func capture_active_area() -> void:
	var areas: Array[Node] = get_tree().get_nodes_in_group("saveable_area")
	for a: Node in areas:
		if a.has_method("export_area_state"):
			island_state = a.call("export_area_state") as Dictionary


func save_game() -> bool:
	capture_active_area()
	var p_data: Dictionary = _capture_player_data()
	var payload: Dictionary = {
		"version": Config.SAVE_VERSION,
		"world_seed": Game.world_seed,
		"intro_completed": GameClock.intro_completed,
		"mom_intro_shown": Game.mom_intro_shown,
		"welcome_pack_opened": Game.welcome_pack_opened,
		"last_rollover_date": GameClock.last_rollover_date,
		"time_offset_seconds": GameClock.time_offset_seconds,
		"season_debug_shift": GameClock.season_debug_shift,
		"weather": GameClock.current_weather,
		"player": p_data,
		"inventory": Inventory.slots,
		"selected_slot": Inventory.selected_slot,
		"chest": Inventory.chest_slots,
		"shipping_crate": Inventory.shipping_crate,
		"collection_log": Inventory.collection_log,
		"island_state": island_state,
		"npc_state": npc_state,
		"tasks": {
			"active": TaskManager.active_tasks,
			"completed": TaskManager.completed_task_ids,
		},
	}

	var f: FileAccess = FileAccess.open(Config.SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: failed to open '%s' for writing." % Config.SAVE_PATH)
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var f: FileAccess = FileAccess.open(Config.SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var raw: String = f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		push_error("SaveManager: corrupt save.json")
		return false
	var data: Dictionary = parsed as Dictionary
	if int(data.get("version", 0)) != Config.SAVE_VERSION:
		push_warning("SaveManager: save version mismatch")

	Game.world_seed = int(data.get("world_seed", 12345))
	GameClock.intro_completed = bool(data.get("intro_completed", false))
	Game.mom_intro_shown = bool(data.get("mom_intro_shown", false))
	Game.welcome_pack_opened = bool(data.get("welcome_pack_opened", false))
	GameClock.last_rollover_date = String(data.get("last_rollover_date", ""))
	GameClock.time_offset_seconds = int(data.get("time_offset_seconds", 0))
	GameClock.season_debug_shift = int(data.get("season_debug_shift", 0))
	GameClock.current_weather = String(data.get("weather", "clear"))
	GameClock.current_season = String(GameClock.get_date_dict()["season"])

	var p_data: Dictionary = data.get("player", {}) as Dictionary
	_loaded_player_data = p_data
	saved_player_energy = int(p_data.get("energy", Config.MAX_ENERGY))
	Inventory.coins = int(p_data.get("coins", 0))
	_restore_slot_array(Inventory.slots, data.get("inventory", []) as Array, Config.TOTAL_INVENTORY_SLOTS)
	_restore_slot_array(Inventory.chest_slots, data.get("chest", []) as Array, Config.CHEST_SLOTS)
	Inventory.shipping_crate.clear()
	for sc: Variant in data.get("shipping_crate", []) as Array:
		if sc is Dictionary:
			Inventory.shipping_crate.append((sc as Dictionary).duplicate())
	Inventory.selected_slot = clampi(int(data.get("selected_slot", 0)), 0, Config.HOTBAR_SLOTS - 1)
	Inventory.collection_log = (data.get("collection_log", {}) as Dictionary).duplicate()
	Inventory.inventory_changed.emit()
	Inventory.selection_changed.emit(Inventory.selected_slot)
	EventBus.coins_changed.emit(Inventory.coins)

	island_state = (data.get("island_state", {}) as Dictionary).duplicate(true)
	npc_state = (data.get("npc_state", {}) as Dictionary).duplicate(true)

	var t_data: Dictionary = data.get("tasks", {}) as Dictionary
	TaskManager.active_tasks.clear()
	for at: Variant in t_data.get("active", []) as Array:
		if at is Dictionary:
			TaskManager.active_tasks.append((at as Dictionary).duplicate(true))
	TaskManager.completed_task_ids.clear()
	for cid: Variant in t_data.get("completed", []) as Array:
		TaskManager.completed_task_ids.append(String(cid))

	EventBus.season_changed.emit(GameClock.current_season)
	EventBus.weather_changed.emit(GameClock.current_weather)
	return true


func get_loaded_target_area() -> Dictionary:
	var area_id: String = String(_loaded_player_data.get("area", "bird_island" if GameClock.intro_completed else "city_apartment"))
	var pos_arr: Array = _loaded_player_data.get("tile", []) as Array
	var tile := Vector2i(-1, -1)
	if pos_arr.size() == 2:
		tile = Vector2i(int(pos_arr[0]), int(pos_arr[1]))
	var facing: String = String(_loaded_player_data.get("facing", "down"))
	var scene_path: String = _area_id_to_scene(area_id)
	return {"scene": scene_path, "area_id": area_id, "tile": tile, "facing": facing}


func _capture_player_data() -> Dictionary:
	var area_id: String = Game.current_area_id
	if area_id == "title" or area_id == "flight_cutscene":
		area_id = "bird_island" if GameClock.intro_completed else "city_apartment"
	var tile: Vector2i = Config.ISLAND_ARRIVAL_SPAWN
	var facing: String = "down"
	var energy_val: int = saved_player_energy

	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p: Player = players[0] as Player
		if p != null:
			tile = GridUtil.world_to_tile(p.global_position)
			facing = p.facing
			energy_val = p.energy
			saved_player_energy = energy_val

	return {
		"area": area_id,
		"tile": [tile.x, tile.y],
		"facing": facing,
		"energy": energy_val,
		"coins": Inventory.coins,
	}


func _restore_slot_array(target: Array[Dictionary], src: Array, expected_len: int) -> void:
	target.clear()
	for i: int in range(expected_len):
		if i < src.size() and src[i] is Dictionary:
			target.append((src[i] as Dictionary).duplicate())
		else:
			target.append({})


func _area_id_to_scene(area_id: String) -> String:
	match area_id:
		"city_apartment":
			return "res://scenes/city_apartment.tscn"
		"city_exterior":
			return "res://scenes/city_exterior.tscn"
		"uncle_nest_interior", "npc_house_interior":
			return "res://scenes/interior.tscn"
		_:
			return "res://scenes/bird_island.tscn"
