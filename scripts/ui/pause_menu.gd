extends Control
## Pause Menu modal (Esc, Section 17): Resume, Save, Mute Audio, Quit to Title.

signal closed

@onready var _panel: PanelContainer = $Center/Panel
@onready var _resume_btn: Button = $Center/Panel/Margin/VBox/ResumeBtn
@onready var _save_btn: Button = $Center/Panel/Margin/VBox/SaveBtn
@onready var _mute_btn: Button = $Center/Panel/Margin/VBox/MuteBtn
@onready var _title_btn: Button = $Center/Panel/Margin/VBox/TitleBtn


func _ready() -> void:
	visible = false
	_apply_theme()
	_resume_btn.pressed.connect(close_panel)
	_save_btn.pressed.connect(_on_save)
	_mute_btn.pressed.connect(_on_toggle_mute)
	_title_btn.pressed.connect(_on_quit_to_title)


func open_panel() -> void:
	visible = true
	_mute_btn.text = "Audio: Muted" if AudioManager.muted else "Audio: On"
	_resume_btn.grab_focus()
	AudioManager.play("ui_open")


func close_panel() -> void:
	visible = false
	closed.emit()


func _on_save() -> void:
	AudioManager.play("ui_click")
	if SaveManager.save_game():
		Inventory.emit_toast("Game saved to user://save.json", "")


func _on_toggle_mute() -> void:
	AudioManager.muted = not AudioManager.muted
	_mute_btn.text = "Audio: Muted" if AudioManager.muted else "Audio: On"
	if not AudioManager.muted:
		AudioManager.play("ui_click")


func _on_quit_to_title() -> void:
	AudioManager.play("ui_click")
	close_panel()
	Game.request_area_transition("res://scenes/title.tscn", "title", Vector2i(-1, -1), "down")


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	for b: Button in [_resume_btn, _save_btn, _mute_btn, _title_btn]:
		b.add_theme_font_size_override("font_size", 8)
