extends Control
## Perch Plaza Notice Board modal displaying 2 daily island tasks (Section 15).

signal closed

@onready var _panel: PanelContainer = $Center/Panel
@onready var _list: VBoxContainer = $Center/Panel/Margin/VBox/OfferList
@onready var _close_btn: Button = $Center/Panel/Margin/VBox/CloseBtn


func _ready() -> void:
	visible = false
	_apply_theme()
	_close_btn.pressed.connect(close_panel)


func open_panel() -> void:
	visible = true
	_refresh()
	AudioManager.play("ui_open")


func close_panel() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	for c: Node in _list.get_children():
		c.queue_free()

	for i: int in range(TaskManager.board_offers.size()):
		var offer: Dictionary = TaskManager.board_offers[i]
		var accepted: bool = bool(offer.get("accepted", false))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s — %s (+%d Coins)" % [
			String(offer["title"]),
			String(offer["description"]),
			int(offer["reward_coins"]),
		]
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", Config.PALETTE_ISLAND_BASE["ui_text"] as Color)
		row.add_child(lbl)

		var btn := Button.new()
		btn.text = "Accepted" if accepted else "Accept"
		btn.disabled = accepted
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(_on_accept.bind(i))
		row.add_child(btn)
		_list.add_child(row)


func _on_accept(idx: int) -> void:
	TaskManager.accept_board_offer(idx)
	_refresh()


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	_close_btn.add_theme_font_size_override("font_size", 7)
