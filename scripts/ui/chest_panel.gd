extends Control
## Modal Nest Chest UI showing 24 Chest slots alongside 32 Backpack slots (Section 7 & 13).
## Click a Backpack slot to store into Chest; click a Chest slot to withdraw to Backpack.

signal closed

@onready var _panel: PanelContainer = $Center/Panel
@onready var _chest_grid: GridContainer = $Center/Panel/Margin/VBox/Columns/ChestCol/ChestGrid
@onready var _bag_grid: GridContainer = $Center/Panel/Margin/VBox/Columns/BagCol/BagGrid
@onready var _hint: Label = $Center/Panel/Margin/VBox/Hint

var _chest_icons: Array[TextureRect] = []
var _chest_counts: Array[Label] = []
var _bag_icons: Array[TextureRect] = []
var _bag_counts: Array[Label] = []
var _slot_style: StyleBoxFlat


func _ready() -> void:
	visible = false
	_apply_theme()
	_build_slots(_chest_grid, Config.CHEST_SLOTS, _chest_icons, _chest_counts, true)
	_build_slots(_bag_grid, Config.TOTAL_INVENTORY_SLOTS, _bag_icons, _bag_counts, false)
	Inventory.inventory_changed.connect(_refresh)


func open_panel() -> void:
	visible = true
	_refresh()
	AudioManager.play("ui_open")


func close_panel() -> void:
	visible = false
	closed.emit()


func _build_slots(
	grid: GridContainer,
	count: int,
	icons_out: Array[TextureRect],
	counts_out: Array[Label],
	is_chest: bool
) -> void:
	for i: int in range(count):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(18.0, 18.0)
		slot.add_theme_stylebox_override("panel", _slot_style)
		slot.gui_input.connect(_on_slot_click.bind(i, is_chest))

		var inner := Control.new()
		inner.custom_minimum_size = Vector2(16.0, 16.0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(inner)

		var icon := TextureRect.new()
		icon.size = Vector2(16.0, 16.0)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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

		grid.add_child(slot)
		icons_out.append(icon)
		counts_out.append(cnt)


func _on_slot_click(event: InputEvent, idx: int, is_chest: bool) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	AudioManager.play("ui_click")
	if is_chest:
		var s: Dictionary = Inventory.chest_slots[idx]
		if s.is_empty():
			return
		var left: int = Inventory.add_item(String(s["id"]), int(s["count"]), false)
		if left <= 0:
			Inventory.chest_slots[idx] = {}
		else:
			s["count"] = left
			Inventory.chest_slots[idx] = s
	else:
		var s: Dictionary = Inventory.slots[idx]
		if s.is_empty():
			return
		var empty_idx: int = _find_chest_target(String(s["id"]))
		if empty_idx < 0:
			Inventory.emit_toast("Chest is full!", "")
			return
		var target: Dictionary = Inventory.chest_slots[empty_idx]
		if target.is_empty():
			Inventory.chest_slots[empty_idx] = s.duplicate()
			Inventory.slots[idx] = {}
		else:
			target["count"] = int(target["count"]) + int(s["count"])
			Inventory.chest_slots[empty_idx] = target
			Inventory.slots[idx] = {}
		Inventory.inventory_changed.emit()
	_refresh()


func _find_chest_target(item_id: String) -> int:
	var def: ItemDef = Db.get_item(item_id)
	var max_stk: int = def.max_stack if def != null else Config.DEFAULT_MAX_STACK
	if max_stk > 1:
		for i: int in range(Inventory.chest_slots.size()):
			var cs: Dictionary = Inventory.chest_slots[i]
			if not cs.is_empty() and String(cs["id"]) == item_id and int(cs["count"]) < max_stk:
				return i
	for i: int in range(Inventory.chest_slots.size()):
		if Inventory.chest_slots[i].is_empty():
			return i
	return -1


func _refresh() -> void:
	_paint_array(Inventory.chest_slots, _chest_icons, _chest_counts)
	_paint_array(Inventory.slots, _bag_icons, _bag_counts)


func _paint_array(arr: Array[Dictionary], icons: Array[TextureRect], counts: Array[Label]) -> void:
	for i: int in range(mini(arr.size(), icons.size())):
		var s: Dictionary = arr[i]
		if s.is_empty():
			icons[i].texture = null
			counts[i].text = ""
		else:
			var def: ItemDef = Db.get_item(String(s["id"]))
			icons[i].texture = Art.get_texture(def.art_key if def != null else String(s["id"]))
			var c: int = int(s["count"])
			counts[i].text = str(c) if c > 1 else ""


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)

	_slot_style = StyleBoxFlat.new()
	_slot_style.bg_color = (pal["ui_panel"] as Color).darkened(0.08)
	_slot_style.border_color = pal["ui_border"] as Color
	_slot_style.set_border_width_all(1)
	_slot_style.set_corner_radius_all(2)

	_hint.add_theme_font_size_override("font_size", 7)
	_hint.add_theme_color_override("font_color", pal["ui_text"] as Color)
