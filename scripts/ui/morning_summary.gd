extends Control
## Morning Summary modal panel displaying date, weather, itemised crate earnings, and total coins.

signal closed

@onready var _panel: PanelContainer = $Center/Panel
@onready var _header: Label = $Center/Panel/Margin/VBox/Header
@onready var _body: Label = $Center/Panel/Margin/VBox/Body
@onready var _ok_btn: Button = $Center/Panel/Margin/VBox/OkBtn


func _ready() -> void:
	visible = false
	_apply_theme()
	_ok_btn.pressed.connect(close_panel)


func open_summary(summary: Dictionary) -> void:
	var d: Dictionary = summary.get("date", {}) as Dictionary
	var w: String = String(summary.get("weather", "clear")).capitalize()
	var days_n: int = int(summary.get("days_elapsed", 1))
	var lines_arr: Array = summary.get("crate_lines", []) as Array
	var earned: int = int(summary.get("total_earned", 0))
	var total_coins: int = int(summary.get("total_coins", Inventory.coins))

	_header.text = "Good Morning! — %s, %s %d (%s)" % [
		String(d.get("weekday", "Sunday")),
		String(d.get("season", "spring")).capitalize(),
		int(d.get("day", 1)),
		w,
	]

	var rows: PackedStringArray = PackedStringArray()
	if days_n > 1:
		rows.append("%d days passed peacefully on Bird Island." % days_n)
	if lines_arr.is_empty():
		rows.append("Shipping Crate: (empty)")
	else:
		rows.append("Shipping Crate Earnings:")
		for item_row: Variant in lines_arr:
			if item_row is Dictionary:
				var r: Dictionary = item_row as Dictionary
				rows.append("  %s x%d -> +%d Coins" % [String(r["name"]), int(r["count"]), int(r["earned"])])
		rows.append("Earned: +%d Coins" % earned)
	rows.append("Total Coins: %d" % total_coins)
	_body.text = "\n".join(rows)

	visible = true
	_ok_btn.grab_focus()
	AudioManager.play("ui_open")


func close_panel() -> void:
	visible = false
	AudioManager.play("ui_click")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("use_item") or event.is_action_pressed("pause"):
		close_panel()
		get_viewport().set_input_as_handled()


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	var tc: Color = pal["ui_text"] as Color
	_header.add_theme_font_size_override("font_size", 8)
	_header.add_theme_color_override("font_color", pal["ui_border"] as Color)
	_body.add_theme_font_size_override("font_size", 7)
	_body.add_theme_color_override("font_color", tc)
	_ok_btn.add_theme_font_size_override("font_size", 8)
