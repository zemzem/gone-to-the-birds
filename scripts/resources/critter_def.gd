class_name CritterDef
extends Resource
## Data-driven critter definition Resource stored in res://data/critters/ (Section 11).

@export var id: String = ""
@export var display_name: String = ""
@export var seasons: PackedStringArray = PackedStringArray()
@export var hour_from: int = 0
@export var hour_to: int = 24
@export var habitat: String = "grass" # flower, grass, trunk, water_surface, shore_air, light
@export var needs_clear_weather: bool = false
@export var move_style: String = "flutter" # flutter, hop, sit, skate, hover
@export var alert_radius_px: float = 24.0
@export var sell_price: int = 60
@export var art_key: String = ""


func is_valid_now(season: String, hour: int, weather: String) -> bool:
	if not seasons.has(season):
		return false
	if needs_clear_weather and weather != "clear":
		return false
	if hour_from == 0 and hour_to == 24:
		return true
	if hour_from < hour_to:
		return hour >= hour_from and hour < hour_to
	return hour >= hour_from or hour < hour_to
