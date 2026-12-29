extends Control
## Bottom-right Energy bar HUD (0-100, hidden during City intro & Title Screen, Section 5 & 17).

@onready var _panel: PanelContainer = $Panel
@onready var _fill: ColorRect = $Panel/Margin/VBox/BarBg/Fill
@onready var _label: Label = $Panel/Margin/VBox/Lbl

var _max_bar_w: float = 46.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_theme()
	EventBus.energy_changed.connect(_on_energy_changed)
	EventBus.area_changed.connect(_on_area_changed)
	_refresh(SaveManager.saved_player_energy)


func _on_energy_changed(val: int) -> void:
	_refresh(val)


func _on_area_changed(_area_id: String) -> void:
	_refresh(SaveManager.saved_player_energy)


func _refresh(val: int) -> void:
	visible = Game.current_area_id not in ["title", "city_apartment", "city_exterior", "flight_cutscene", "p0_test_sheet"]
	var ratio: float = clampf(float(val) / float(Config.MAX_ENERGY), 0.0, 1.0)
	_fill.size.x = round(_max_bar_w * ratio)
	_fill.color = Color("#6BB84D") if ratio > 0.35 else (Color("#E8B038") if ratio > 0.15 else Color("#D94A4A"))
	_label.text = "EN %d" % val


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	_panel.add_theme_stylebox_override("panel", sb)
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", pal["ui_text"] as Color)
