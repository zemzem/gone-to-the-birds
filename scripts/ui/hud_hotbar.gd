extends Control
## Bottom-centre 8-slot Hotbar HUD (Section 17).
## 18 px slots, active slot raised 2 px with bright border, stack counts & watering charges.
## Hidden during City intro until Welcome Pack is opened (or player owns items).

@onready var _slot_row: HBoxContainer = $Center/SlotRow

var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _slot_bars: Array[ColorRect] = []
var _base_style: StyleBoxFlat
var _active_style: StyleBoxFlat


func _ready() -> void:
	_build_styles()
	_build_slots()
	Inventory.inventory_changed.connect(_refresh)
	Inventory.selection_changed.connect(_on_selection_changed)
	EventBus.area_changed.connect(_on_area_changed)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for i: int in range(Config.HOTBAR_SLOTS):
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			Inventory.select_slot(i)
			AudioManager.play("ui_click")
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("hotbar_next"):
		Inventory.select_slot(Inventory.selected_slot + 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("hotbar_prev"):
		Inventory.select_slot(Inventory.selected_slot - 1)
		get_viewport().set_input_as_handled()


func _build_styles() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	_base_style = StyleBoxFlat.new()
	_base_style.bg_color = pal["ui_panel"] as Color
	_base_style.border_color = pal["ui_border"] as Color
	_base_style.set_border_width_all(1)
	_base_style.set_corner_radius_all(2)

	_active_style = StyleBoxFlat.new()
	_active_style.bg_color = (pal["ui_panel"] as Color).lightened(0.08)
	_active_style.border_color = Color("#E89B35")
	_active_style.set_border_width_all(2)
	_active_style.set_corner_radius_all(2)


func _build_slots() -> void:
	for i: int in range(Config.HOTBAR_SLOTS):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(18.0, 18.0)
		slot.add_theme_stylebox_override("panel", _base_style)
		slot.gui_input.connect(_on_slot_gui_input.bind(i))

		var inner := Control.new()
		inner.custom_minimum_size = Vector2(16.0, 16.0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(inner)

		var icon := TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.size = Vector2(16.0, 16.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon)

		var cnt := Label.new()
		cnt.position = Vector2(1.0, 7.0)
		cnt.size = Vector2(14.0, 9.0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.add_theme_font_size_override("font_size", 7)
		cnt.add_theme_color_override("font_color", Config.PALETTE_ISLAND_BASE["ui_text"] as Color)
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(cnt)

		var bar := ColorRect.new()
		bar.position = Vector2(1.0, 13.0)
		bar.size = Vector2(14.0, 2.0)
		bar.color = Color("#5AA2DB")
		bar.visible = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(bar)

		_slot_row.add_child(slot)
		_slot_panels.append(slot)
		_slot_icons.append(icon)
		_slot_counts.append(cnt)
		_slot_bars.append(bar)


func _on_slot_gui_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		Inventory.select_slot(idx)
		AudioManager.play("ui_click")


func _on_selection_changed(_idx: int) -> void:
	_refresh()


func _on_area_changed(_area_id: String) -> void:
	_refresh()


func _refresh() -> void:
	var in_intro: bool = Game.current_area_id in ["city_apartment", "city_exterior", "flight_cutscene", "title"]
	var has_any_item: bool = false
	for s: Dictionary in Inventory.slots:
		if not s.is_empty():
			has_any_item = true
			break
	visible = (not in_intro) and (Game.welcome_pack_opened or has_any_item)

	for i: int in range(Config.HOTBAR_SLOTS):
		var panel: PanelContainer = _slot_panels[i]
		var is_sel: bool = i == Inventory.selected_slot
		panel.add_theme_stylebox_override("panel", _active_style if is_sel else _base_style)
		panel.position.y = -2.0 if is_sel else 0.0

		var slot_data: Dictionary = Inventory.slots[i] if i < Inventory.slots.size() else {}
		if slot_data.is_empty():
			_slot_icons[i].texture = null
			_slot_counts[i].text = ""
			_slot_bars[i].visible = false
		else:
			var item_id: String = String(slot_data.get("id", ""))
			var cnt: int = int(slot_data.get("count", 0))
			var def: ItemDef = Db.get_item(item_id)
			var art_k: String = def.art_key if def != null else item_id
			_slot_icons[i].texture = Art.get_texture(art_k)
			_slot_counts[i].text = str(cnt) if cnt > 1 else ""
			if item_id == "watering_can":
				var ch: int = int(slot_data.get("charges", Config.WATERING_CAN_MAX_CHARGES))
				_slot_bars[i].visible = true
				_slot_bars[i].size.x = maxf(1.0, 14.0 * (float(ch) / float(Config.WATERING_CAN_MAX_CHARGES)))
			else:
				_slot_bars[i].visible = false
