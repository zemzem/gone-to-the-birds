extends Node
## Real-time / accelerated clock, calendar, 24-hour outdoor lighting curve,
## weather, and 05:00 AM daily rollover + offline catch-up (Section 12).

signal morning_summary_requested(summary: Dictionary)

const WEEKDAYS: Array[String] = [
	"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
]
const SECONDS_PER_DAY: int = 86400
const SECONDS_PER_HOUR: int = 3600

var intro_completed: bool = false
var time_offset_seconds: int = 0
var season_debug_shift: int = 0
var last_rollover_date: String = ""
var current_season: String = Config.INTRO_SEASON
var current_weather: String = "clear"
var sim_paused: bool = false

# Accelerated mode counters (used only if Config.TIME_MODE == "accelerated")
var _accel_day_index: int = 0
var _accel_minute_of_day: float = 480.0
var _last_emitted_minute: int = -1
var _last_emitted_hour: int = -1


func _ready() -> void:
	EventBus.intro_completed.connect(_on_intro_completed)


func _process(delta: float) -> void:
	if not intro_completed:
		return
	if Config.TIME_MODE == "accelerated":
		if not sim_paused:
			_accel_minute_of_day += delta / float(Config.ACCEL_SEC_PER_GAME_MIN)
			if _accel_minute_of_day >= 1440.0:
				_accel_minute_of_day -= 1440.0
				_accel_day_index += 1

	var d: Dictionary = get_date_dict()
	var hr: int = int(d["hour"])
	var mn: int = int(d["minute"])
	var new_season: String = String(d["season"])
	if new_season != current_season:
		current_season = new_season
		EventBus.season_changed.emit(current_season)

	if mn != _last_emitted_minute:
		_last_emitted_minute = mn
		EventBus.minute_tick.emit(hr, mn)
	if hr != _last_emitted_hour:
		_last_emitted_hour = hr
		EventBus.hour_changed.emit(hr)

	check_rollover(false)


func _on_intro_completed() -> void:
	intro_completed = true
	current_weather = "clear" # Arrival Day 1 is always Clear (Section 12)
	var d: Dictionary = get_date_dict()
	current_season = String(d["season"])
	last_rollover_date = get_rollover_date_key()
	EventBus.season_changed.emit(current_season)
	EventBus.weather_changed.emit(current_weather)
	SaveManager.save_game()


func reset_for_new_game() -> void:
	intro_completed = false
	time_offset_seconds = 0
	season_debug_shift = 0
	last_rollover_date = ""
	current_season = Config.INTRO_SEASON
	current_weather = "clear"
	_accel_day_index = 0
	_accel_minute_of_day = float(Config.INTRO_HOUR * 60 + Config.INTRO_MINUTE)
	_last_emitted_minute = -1
	_last_emitted_hour = -1


func get_effective_unix() -> int:
	return int(Time.get_unix_time_from_system()) + time_offset_seconds


func get_date_dict() -> Dictionary:
	if not intro_completed:
		return {
			"year": 2026,
			"month": 4,
			"day": 1,
			"weekday": Config.INTRO_WEEKDAY,
			"season": Config.INTRO_SEASON,
			"hour": Config.INTRO_HOUR,
			"minute": Config.INTRO_MINUTE,
		}

	if Config.TIME_MODE == "accelerated":
		var total_days: int = _accel_day_index
		var season_idx: int = posmod(int(floor(float(total_days) / float(Config.ACCEL_DAYS_PER_SEASON))) + season_debug_shift, 4)
		var day_in_season: int = (total_days % Config.ACCEL_DAYS_PER_SEASON) + 1
		var total_min: int = int(_accel_minute_of_day) % 1440
		return {
			"year": 1,
			"month": season_idx * 3 + 1,
			"day": day_in_season,
			"weekday": WEEKDAYS[total_days % 7],
			"season": Config.SEASONS[season_idx],
			"hour": int(floor(float(total_min) / 60.0)),
			"minute": total_min % 60,
		}

	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(get_effective_unix())
	var m: int = int(dt["month"])
	var base_season_idx: int = _month_to_season_index(m)
	var season_idx: int = posmod(base_season_idx + season_debug_shift, 4)
	var wd_idx: int = clampi(int(dt["weekday"]), 0, 6)
	return {
		"year": int(dt["year"]),
		"month": m,
		"day": int(dt["day"]),
		"weekday": WEEKDAYS[wd_idx],
		"season": Config.SEASONS[season_idx],
		"hour": int(dt["hour"]),
		"minute": int(dt["minute"]),
	}


func get_time_string() -> String:
	var d: Dictionary = get_date_dict()
	return "%02d:%02d" % [int(d["hour"]), int(d["minute"])]


func get_rollover_date_key() -> String:
	if Config.TIME_MODE == "accelerated":
		var eff_day: int = _accel_day_index - (1 if _accel_minute_of_day < float(Config.ROLLOVER_HOUR * 60) else 0)
		return "accel_%d" % eff_day
	var shifted_unix: int = get_effective_unix() - Config.ROLLOVER_HOUR * SECONDS_PER_HOUR
	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(shifted_unix)
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]


func get_outdoor_tint() -> Color:
	var d: Dictionary = get_date_dict()
	var cur_min: float = float(int(d["hour"]) * 60 + int(d["minute"]))
	var frames: Array = Config.LIGHTING_KEYFRAMES
	var col: Color = Color.WHITE
	for i: int in range(frames.size() - 1):
		var a: Dictionary = frames[i]
		var b: Dictionary = frames[i + 1]
		var ma: float = float(a["minute"])
		var mb: float = float(b["minute"])
		if cur_min >= ma and cur_min <= mb:
			var t: float = 0.0 if mb <= ma else (cur_min - ma) / (mb - ma)
			col = (a["color"] as Color).lerp(b["color"] as Color, t)
			break
	if current_weather == "rain":
		col = col.darkened(Config.RAIN_TINT_DARKEN)
	return col


func is_dusk_or_night() -> bool:
	var hr: int = int(get_date_dict()["hour"])
	return hr >= Config.DUSK_WINDOW_GLOW_START_HOUR or hr < Config.DUSK_WINDOW_GLOW_END_HOUR


func check_rollover(force: bool = false, forced_days: int = 1) -> void:
	if not intro_completed:
		return
	var cur_key: String = get_rollover_date_key()
	if last_rollover_date.is_empty():
		last_rollover_date = cur_key
		return
	if not force and cur_key == last_rollover_date:
		return

	var days_elapsed: int = maxi(1, forced_days)
	if not force:
		days_elapsed = maxi(1, _estimate_days_diff(last_rollover_date, cur_key))
	last_rollover_date = cur_key
	_run_rollover_pipeline(days_elapsed)


func _run_rollover_pipeline(days_elapsed: int) -> void:
	EventBus.day_ended.emit()

	# 1. Pay out Shipping Crate at 100% sell_price
	var crate_lines: Array[Dictionary] = []
	var total_earned: int = 0
	for entry: Dictionary in Inventory.shipping_crate:
		var item_id: String = String(entry.get("id", ""))
		var cnt: int = int(entry.get("count", 0))
		var def: ItemDef = Db.get_item(item_id)
		var unit_price: int = def.sell_price if def != null else 0
		var sub: int = unit_price * cnt
		total_earned += sub
		crate_lines.append({
			"name": def.display_name if def != null else item_id,
			"count": cnt,
			"earned": sub,
		})
	Inventory.shipping_crate.clear()
	if total_earned > 0:
		Inventory.add_coins(total_earned, false)
		AudioManager.play("coin")

	# 2. Update date/season & roll daily weather
	var d: Dictionary = get_date_dict()
	var new_season: String = String(d["season"])
	if new_season != current_season:
		current_season = new_season
		EventBus.season_changed.emit(current_season)
	_roll_daily_weather()

	# 3. Reset villager daily flags & generate requests, then notify all world systems
	NpcState.on_rollover(days_elapsed)
	EventBus.rollover_triggered.emit(days_elapsed)
	EventBus.day_started.emit(d)
	SaveManager.save_game()

	# 4. Show Morning Summary
	morning_summary_requested.emit({
		"date": d,
		"weather": current_weather,
		"days_elapsed": days_elapsed,
		"crate_lines": crate_lines,
		"total_earned": total_earned,
		"total_coins": Inventory.coins,
	})


func _roll_daily_weather() -> void:
	var chance: float = float(Config.WEATHER_CHANCE.get(current_season, 0.2))
	if randf() < chance:
		current_weather = "snow" if current_season == "winter" else "rain"
	else:
		current_weather = "clear"
	EventBus.weather_changed.emit(current_weather)


func trigger_next_day_debug() -> void:
	if Config.TIME_MODE == "accelerated":
		_accel_day_index += 1
		_accel_minute_of_day = 360.0
	else:
		time_offset_seconds += SECONDS_PER_DAY
	if not intro_completed:
		return
	check_rollover(true, 1)


func advance_hour_debug() -> void:
	if Config.TIME_MODE == "accelerated":
		_accel_minute_of_day += 60.0
	else:
		time_offset_seconds += SECONDS_PER_HOUR


func cycle_season_debug() -> void:
	season_debug_shift = (season_debug_shift + 1) % 4
	current_season = String(get_date_dict()["season"])
	EventBus.season_changed.emit(current_season)


func toggle_weather_debug() -> void:
	var order: Array[String] = ["clear", "rain", "snow"]
	var idx: int = order.find(current_weather)
	current_weather = order[(idx + 1) % order.size()]
	EventBus.weather_changed.emit(current_weather)


func sleep_until_morning_accelerated() -> void:
	if Config.TIME_MODE == "accelerated":
		_accel_day_index += 1
		_accel_minute_of_day = 360.0
		check_rollover(true, 1)


func _month_to_season_index(month: int) -> int:
	if month >= 3 and month <= 5:
		return 0
	if month >= 6 and month <= 8:
		return 1
	if month >= 9 and month <= 11:
		return 2
	return 3


func _estimate_days_diff(old_key: String, new_key: String) -> int:
	if old_key.begins_with("accel_") and new_key.begins_with("accel_"):
		return maxi(1, int(new_key.substr(6)) - int(old_key.substr(6)))
	var old_unix: int = Time.get_unix_time_from_datetime_string(old_key + "T00:00:00")
	var new_unix: int = Time.get_unix_time_from_datetime_string(new_key + "T00:00:00")
	if old_unix > 0 and new_unix > old_unix:
		return maxi(1, int(float(new_unix - old_unix) / float(SECONDS_PER_DAY)))
	return 1


# TODO(HOOK): weather forecasts, storms, seasonal festivals, villager birthdays.
