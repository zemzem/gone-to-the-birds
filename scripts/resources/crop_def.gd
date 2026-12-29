class_name CropDef
extends Resource
## Data-driven crop definition Resource stored in res://data/crops/ (Section 10).

@export var id: String = ""
@export var seed_item: String = ""
@export var yield_item: String = ""
@export var seasons: PackedStringArray = PackedStringArray()
@export var days_to_mature: int = 4
@export var regrow_days: int = 0
@export var art_key: String = ""


func grows_in_season(season: String) -> bool:
	return seasons.has(season)
