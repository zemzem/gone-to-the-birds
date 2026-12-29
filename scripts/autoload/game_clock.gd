extends Node
## Real-time / accelerated clock, calendar, season, and weather skeleton.
## Full 24-hour clock, lighting curve, and 05:00 AM rollover implemented in P6.

var intro_completed: bool = false
var time_offset_seconds: int = 0
var last_rollover_date: String = ""
var current_season: String = Config.INTRO_SEASON
var current_weather: String = "clear"


func get_date_dict() -> Dictionary:
	return {
		"weekday": Config.INTRO_WEEKDAY,
		"season": current_season,
		"day": 1,
		"hour": Config.INTRO_HOUR,
		"minute": Config.INTRO_MINUTE,
	}


func get_time_string() -> String:
	var d: Dictionary = get_date_dict()
	return "%02d:%02d" % [int(d["hour"]), int(d["minute"])]


func cycle_season_debug() -> void:
	var idx: int = Config.SEASONS.find(current_season)
	var next_idx: int = (idx + 1) % Config.SEASONS.size()
	current_season = Config.SEASONS[next_idx]
	EventBus.season_changed.emit(current_season)


# TODO(HOOK): weather forecasts, storms, seasonal festivals, villager birthdays.
