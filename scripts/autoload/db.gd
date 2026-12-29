extends Node
## Data-driven Resource registry skeleton.
## Populated from res://data/ in P5-P11 without touching system code.

var items: Dictionary = {}
var crops: Dictionary = {}
var critters: Dictionary = {}
var fish: Dictionary = {}
var npcs: Dictionary = {}
var tasks: Dictionary = {}
var drop_tables: Dictionary = {}


func get_item(id: String) -> Resource:
	return items.get(id, null) as Resource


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
