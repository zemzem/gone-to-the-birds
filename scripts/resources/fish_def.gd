class_name FishDef
extends Resource
## Data-driven fish definition Resource stored in res://data/fish/ (Section 11).

@export var id: String = ""
@export var display_name: String = ""
@export var water: String = "sea" # sea, pond
@export var seasons: PackedStringArray = PackedStringArray()
@export var hour_from: int = 0
@export var hour_to: int = 24
@export var weight: int = 10
@export var sell_price: int = 40
@export var art_key: String = ""


func is_valid_now(water_kind: String, season: String, hour: int) -> bool:
	if water != water_kind:
		return false
	if not seasons.has(season):
		return false
	if hour_from == 0 and hour_to == 24:
		return true
	if hour_from < hour_to:
		return hour >= hour_from and hour < hour_to
	return hour >= hour_from or hour < hour_to
