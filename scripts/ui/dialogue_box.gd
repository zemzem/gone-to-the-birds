extends Control
## Bottom-anchored 384x56 Dialogue Box with cream/brown styling, multi-line advance,
## and clickable + keyboard-navigable choice buttons (Section 17).

signal dialogue_finished

@onready var _panel: PanelContainer = $Panel
@onready var _speaker_label: Label = $Panel/Margin/VBox/SpeakerLabel
@onready var _body_label: Label = $Panel/Margin/VBox/BodyLabel
@onready var _choices_box: HBoxContainer = $Panel/Margin/VBox/ChoicesBox
@onready var _hint_label: Label = $Panel/Margin/VBox/HintLabel

var _lines: Array[String] = []
var _line_index: int = 0
var _choices: Array[Dictionary] = []
var _choice_buttons: Array[Button] = []
var _selected_choice: int = 0
var _active: bool = false
var _player_ref: Player = null


func _ready() -> void:
	visible = false
	_apply_theme()


func is_active() -> bool:
	return _active


func open_dialogue(
	speaker: String,
	lines: Array[String],
	choices: Array[Dictionary] = [],
	player: Player = null
) -> void:
	if lines.is_empty():
		return
	_player_ref = player
	if _player_ref != null:
		_player_ref.state = Player.State.IN_DIALOGUE
	_lines = lines
	_line_index = 0
	_choices = choices
	_selected_choice = 0
	_active = true
	visible = true
	_speaker_label.text = speaker
	_speaker_label.visible = not speaker.is_empty()
	AudioManager.play("ui_open")
	_render_current_line()


func close_dialogue() -> void:
	_active = false
	visible = false
	_clear_choices()
	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.state == Player.State.IN_DIALOGUE:
			_player_ref.state = Player.State.IDLE
	_player_ref = null
	dialogue_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("pause"):
		if _choices.is_empty():
			close_dialogue()
		else:
			_trigger_choice(_choices.size() - 1)
		get_viewport().set_input_as_handled()
		return

	var on_last_line: bool = _line_index >= _lines.size() - 1
	if on_last_line and not _choices.is_empty():
		if event.is_action_pressed("move_left"):
			_select_choice((_selected_choice - 1 + _choices.size()) % _choices.size())
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("move_right"):
			_select_choice((_selected_choice + 1) % _choices.size())
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") or event.is_action_pressed("use_item"):
			_trigger_choice(_selected_choice)
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact") or event.is_action_pressed("use_item"):
		_advance_line()
		get_viewport().set_input_as_handled()


func _advance_line() -> void:
	AudioManager.play("ui_click")
	if _line_index < _lines.size() - 1:
		_line_index += 1
		_render_current_line()
	else:
		close_dialogue()


func _render_current_line() -> void:
	_body_label.text = _lines[_line_index]
	_clear_choices()
	var on_last: bool = _line_index >= _lines.size() - 1
	if on_last and not _choices.is_empty():
		_hint_label.visible = false
		_choices_box.visible = true
		for i: int in range(_choices.size()):
			var ch: Dictionary = _choices[i]
			var btn := Button.new()
			btn.text = String(ch.get("label", "OK"))
			btn.add_theme_font_size_override("font_size", 8)
			btn.pressed.connect(_trigger_choice.bind(i))
			_choices_box.add_child(btn)
			_choice_buttons.append(btn)
		_select_choice(0)
	else:
		_choices_box.visible = false
		_hint_label.visible = true
		_hint_label.text = "[E / Space] Continue" if not on_last else "[E / Space] Close"


func _select_choice(idx: int) -> void:
	_selected_choice = clampi(idx, 0, maxi(0, _choice_buttons.size() - 1))
	for i: int in range(_choice_buttons.size()):
		var btn: Button = _choice_buttons[i]
		if i == _selected_choice:
			btn.grab_focus()


func _trigger_choice(idx: int) -> void:
	if idx < 0 or idx >= _choices.size():
		close_dialogue()
		return
	AudioManager.play("ui_click")
	var cb: Variant = _choices[idx].get("callback", Callable())
	close_dialogue()
	if cb is Callable and (cb as Callable).is_valid():
		(cb as Callable).call()


func _clear_choices() -> void:
	for btn: Button in _choice_buttons:
		if is_instance_valid(btn):
			btn.queue_free()
	_choice_buttons.clear()


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	var text_col: Color = pal["ui_text"] as Color
	_speaker_label.add_theme_font_size_override("font_size", 8)
	_speaker_label.add_theme_color_override("font_color", pal["ui_border"] as Color)
	_body_label.add_theme_font_size_override("font_size", 8)
	_body_label.add_theme_color_override("font_color", text_col)
	_hint_label.add_theme_font_size_override("font_size", 7)
	_hint_label.add_theme_color_override("font_color", (pal["ui_border"] as Color).lightened(0.15))
