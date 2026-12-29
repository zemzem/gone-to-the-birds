class_name ItemDef
extends Resource
## Data-driven item definition Resource stored in res://data/items/ (Section 7).

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var category: String = "misc" # tool, seed, crop, fruit, forage, material, critter, fish, misc
@export var max_stack: int = 99
@export var buy_price: int = 0
@export var sell_price: int = 0
@export var energy: int = 0
@export var art_key: String = ""
@export var tags: PackedStringArray = PackedStringArray()


func is_sellable() -> bool:
	return sell_price > 0 and category != "tool"


func is_edible() -> bool:
	return energy > 0


func is_collectible() -> bool:
	return category in ["crop", "fruit", "forage", "critter", "fish"]
