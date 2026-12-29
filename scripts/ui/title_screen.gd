extends Control
## Title Screen (384x216, Section 17): Continue (if save exists), New Game (+ optional seed), Quit.

@onready var _panel: PanelContainer = $Center/Panel
@onready var _emblem: TextureRect = $Center/Panel/Margin/VBox/HeaderRow/Emblem
@onready var _title_lbl: Label = $Center/Panel/Margin/VBox/HeaderRow/Title
@onready var _continue_btn: Button = $Center/Panel/Margin/VBox/ContinueBtn
@onready var _seed_input: LineEdit = $Center/Panel/Margin/VBox/SeedRow/SeedInput
@onready var _new_game_btn: Button = $Center/Panel/Margin/VBox/NewGameBtn
@onready var _quit_btn: Button = $Center/Panel/Margin/VBox/QuitBtn


func _ready() -> void:
	Game.set_area_id("title")
	_apply_theme()
	_emblem.texture = Art.get_texture("puffin", "down_idle_0")

	var has_save_file: bool = SaveManager.has_save()
	_continue_btn.visible = has_save_file
	_continue_btn.pressed.connect(_on_continue)
	_new_game_btn.pressed.connect(_on_new_game)
	_quit_btn.pressed.connect(_on_quit)

	if has_save_file:
		_continue_btn.grab_focus()
	else:
		_new_game_btn.grab_focus()


func _on_continue() -> void:
	AudioManager.play("ui_click")
	if SaveManager.load_game():
		var target: Dictionary = SaveManager.get_loaded_target_area()
		Game.request_area_transition(
			String(target["scene"]),
			String(target["area_id"]),
			target["tile"] as Vector2i,
			String(target["facing"])
		)
		call_deferred("_check_offline_rollover")


func _check_offline_rollover() -> void:
	GameClock.check_rollover(false)


func _on_new_game() -> void:
	AudioManager.play("ui_click")
	var raw_seed: String = _seed_input.text.strip_edges()
	var seed_val: int = int(raw_seed) if raw_seed.is_valid_int() else (int(Time.get_unix_time_from_system()) % 999999)
	Game.start_new_game(seed_val)


func _on_quit() -> void:
	AudioManager.play("ui_click")
	get_tree().quit()


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	_panel.add_theme_stylebox_override("panel", sb)
	_title_lbl.add_theme_font_size_override("font_size", 11)
	_title_lbl.add_theme_color_override("font_color", pal["ui_text"] as Color)
	for btn: Button in [_continue_btn, _new_game_btn, _quit_btn]:
		btn.add_theme_font_size_override("font_size", 8)
	_seed_input.add_theme_font_size_override("font_size", 7)
