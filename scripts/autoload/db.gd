extends Node
## Data-driven Resource registry loading all .tres files from res://data/ subdirectories.
## Adding new content requires only adding .tres files — never editing system code.

var items: Dictionary = {}
var crops: Dictionary = {}
var critters: Dictionary = {}
var fish: Dictionary = {}
var npcs: Dictionary = {}
var tasks: Dictionary = {}
var drop_tables: Dictionary = {}


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	items = _load_dir("res://data/items")
	crops = _load_dir("res://data/crops")
	critters = _load_dir("res://data/critters")
	fish = _load_dir("res://data/fish")
	npcs = _load_dir("res://data/npcs")
	tasks = _load_dir("res://data/tasks")
	drop_tables = _load_dir("res://data/drop_tables")


func _load_dir(dir_path: String) -> Dictionary:
	var table: Dictionary = {}
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return table
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".tres"):
			var res: Resource = load("%s/%s" % [dir_path, fname])
			if res != null:
				var res_id: Variant = res.get("id")
				if res_id != null and not String(res_id).is_empty():
					table[String(res_id)] = res
		fname = dir.get_next()
	dir.list_dir_end()
	return table


func get_item(id: String) -> ItemDef:
	return items.get(id, null) as ItemDef


func get_crop(id: String) -> Resource:
	return crops.get(id, null) as Resource


func get_critter(id: String) -> Resource:
	return critters.get(id, null) as Resource


func get_fish(id: String) -> Resource:
	return fish.get(id, null) as Resource


func get_npc(id: String) -> Resource:
	return npcs.get(id, null) as Resource


func get_task(id: String) -> Resource:
	return tasks.get(id, null) as Resource


func get_all_item_ids() -> Array[String]:
	var result: Array[String] = []
	for k: String in items.keys():
		result.append(k)
	result.sort()
	return result


func get_collectible_item_ids() -> Array[String]:
	var result: Array[String] = []
	for k: String in get_all_item_ids():
		var def: ItemDef = get_item(k)
		if def != null and def.is_collectible():
			result.append(k)
	return result
