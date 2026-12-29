extends Control
## Top-left single-line tracked task hint HUD (Section 17).

@onready var _panel: PanelContainer = $Panel
@onready var _label: Label = $Panel/Margin/Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_theme()
	TaskManager.tasks_changed.connect(_refresh)
	EventBus.task_updated.connect(_on_any)
	EventBus.task_completed.connect(_on_any)
	EventBus.area_changed.connect(_on_any)
	_refresh()


func _on_any(_arg: Variant) -> void:
	_refresh()


func _refresh() -> void:
	if Game.current_area_id in ["title", "flight_cutscene", "p0_test_sheet"]:
		visible = false
		return
	var hint: String = TaskManager.get_tracked_task_hint()
	visible = not hint.is_empty()
	_label.text = "Task: %s" % hint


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
