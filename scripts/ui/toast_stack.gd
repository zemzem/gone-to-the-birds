extends Control
## Top-centre toast stack displaying item gains and feedback (max 3 stacked, Section 17).

const TOAST_LIFETIME_SEC: float = 2.4

@onready var _vbox: VBoxContainer = $Center/VBox


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Inventory.toast_requested.connect(show_toast)


func show_toast(message: String, icon_key: String = "") -> void:
	while _vbox.get_child_count() >= Config.MAX_TOASTS:
		var oldest: Node = _vbox.get_child(0)
		_vbox.remove_child(oldest)
		oldest.queue_free()

	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	panel.add_child(row)

	if not icon_key.is_empty():
		var icon := TextureRect.new()
		icon.texture = Art.get_texture(icon_key)
		icon.custom_minimum_size = Vector2(10.0, 10.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)

	var lbl := Label.new()
	lbl.text = message
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", pal["ui_text"] as Color)
	row.add_child(lbl)

	_vbox.add_child(panel)

	var tw: Tween = create_tween()
	tw.tween_interval(TOAST_LIFETIME_SEC)
	tw.tween_property(panel, "modulate:a", 0.0, 0.3)
	tw.tween_callback(panel.queue_free)
