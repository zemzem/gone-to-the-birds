extends Control
## Top-right Clock, Calendar, Weather, and Coins HUD panel (Section 17).

@onready var _panel: PanelContainer = $Panel
@onready var _date_label: Label = $Panel/Margin/VBox/DateLabel
@onready var _time_label: Label = $Panel/Margin/VBox/Row/TimeLabel
@onready var _weather_icon: TextureRect = $Panel/Margin/VBox/Row/WeatherIcon
@onready var _coin_icon: TextureRect = $Panel/Margin/VBox/CoinRow/CoinIcon
@onready var _coin_label: Label = $Panel/Margin/VBox/CoinRow/CoinLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_theme()
	_coin_icon.texture = Art.get_texture("icon_coin")
	EventBus.minute_tick.connect(_on_tick)
	EventBus.season_changed.connect(_on_refresh_arg)
	EventBus.weather_changed.connect(_on_refresh_arg)
	EventBus.coins_changed.connect(_on_coins_changed)
	EventBus.area_changed.connect(_on_refresh_arg)
	_refresh()


func _on_tick(_h: int, _m: int) -> void:
	_refresh()


func _on_refresh_arg(_arg: Variant) -> void:
	_refresh()


func _on_coins_changed(_total: int) -> void:
	_refresh()


func _refresh() -> void:
	visible = Game.current_area_id not in ["title", "flight_cutscene", "p0_test_sheet"]
	var d: Dictionary = GameClock.get_date_dict()
	var wd: String = String(d["weekday"]).substr(0, 3)
	var sea: String = String(d["season"]).capitalize()
	_date_label.text = "%s, %s %d" % [wd, sea, int(d["day"])]
	_time_label.text = GameClock.get_time_string()
	var w_key: String = "icon_sun"
	if GameClock.current_weather == "rain":
		w_key = "icon_rain"
	elif GameClock.current_weather == "snow":
		w_key = "icon_snow"
	_weather_icon.texture = Art.get_texture(w_key)
	_coin_label.text = str(Inventory.coins)


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	var tc: Color = pal["ui_text"] as Color
	for lbl: Label in [_date_label, _time_label, _coin_label]:
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", tc)
