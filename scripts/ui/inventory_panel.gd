extends Control
## Modal Inventory Panel (Tab, 8x4 grid = 8 hotbar + 24 backpack slots, Section 7 & 17).
## Left-click picks up / places / swaps / merges; right-click splits stack;
## clicking outside drops held item at player's feet; hover shows tooltip.

signal closed

@onready var _backdrop: ColorRect = $Backdrop
@onready var _panel: PanelContainer = $Center/Panel
@onready var _grid: GridContainer = $Center/Panel/Margin/VBox/Grid
@onready var _tooltip: Label = $Center/Panel/Margin/VBox/TooltipLabel
@onready var _held_preview: TextureRect = $HeldPreview

var _held: Dictionary = {}
var _slot_buttons: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _slot_style: StyleBoxFlat


func _ready() -> void:
	visible = false
	_apply_theme()
	_build_grid()
	_backdrop.gui_input.connect(_on_backdrop_input)
	Inventory.inventory_changed.connect(_refresh)


func open_panel() -> void:
	visible = true
	_held = {}
	_update_held_preview()
	_refresh()
	AudioManager.play("ui_open")


func close_panel() -> void:
	if not _held.is_empty():
		var left: int = Inventory.add_item(String(_held["id"]), int(_held["count"]), false)
		if left > 0:
			Inventory.request_drop_item(String(_held["id"]), left)
		_held = {}
	_update_held_preview()
	visible = false
	closed.emit()


func _process(_delta: float) -> void:
	if visible and not _held.is_empty():
		_held_preview.position = get_local_mouse_position() - Vector2(8.0, 8.0)


func _build_grid() -> void:
	for i: int in range(Config.TOTAL_INVENTORY_SLOTS):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(20.0, 20.0)
		slot.add_theme_stylebox_override("panel", _slot_style)
		slot.gui_input.connect(_on_slot_input.bind(i))
		slot.mouse_entered.connect(_on_slot_hover.bind(i))
		slot.mouse_exited.connect(_on_slot_hover_exit)

		var inner := Control.new()
		inner.custom_minimum_size = Vector2(18.0, 18.0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(inner)

		var icon := TextureRect.new()
		icon.size = Vector2(16.0, 16.0)
		icon.position = Vector2(1.0, 1.0)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon)

		var cnt := Label.new()
		cnt.position = Vector2(1.0, 8.0)
		cnt.size = Vector2(16.0, 9.0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.add_theme_font_size_override("font_size", 7)
		cnt.add_theme_color_override("font_color", Config.PALETTE_ISLAND_BASE["ui_text"] as Color)
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(cnt)

		_grid.add_child(slot)
		_slot_buttons.append(slot)
		_slot_icons.append(icon)
		_slot_counts.append(cnt)


func _on_slot_input(event: InputEvent, idx: int) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_handle_left_click(idx)
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_handle_right_click(idx)


func _handle_left_click(idx: int) -> void:
	var slot_data: Dictionary = Inventory.slots[idx]
	AudioManager.play("ui_click")
	if _held.is_empty():
		if not slot_data.is_empty():
			_held = slot_data.duplicate()
			Inventory.slots[idx] = {}
	else:
		if slot_data.is_empty():
			Inventory.slots[idx] = _held.duplicate()
			_held = {}
		elif String(slot_data["id"]) == String(_held["id"]):
			var def: ItemDef = Db.get_item(String(slot_data["id"]))
			var max_stk: int = def.max_stack if def != null else Config.DEFAULT_MAX_STACK
			var cur: int = int(slot_data["count"])
			var add_n: int = mini(max_stk - cur, int(_held["count"]))
			slot_data["count"] = cur + add_n
			Inventory.slots[idx] = slot_data
			var rem: int = int(_held["count"]) - add_n
			if rem <= 0:
				_held = {}
			else:
				_held["count"] = rem
		else:
			var tmp: Dictionary = slot_data.duplicate()
			Inventory.slots[idx] = _held.duplicate()
			_held = tmp
	Inventory.inventory_changed.emit()
	_update_held_preview()


func _handle_right_click(idx: int) -> void:
	var slot_data: Dictionary = Inventory.slots[idx]
	if _held.is_empty() and not slot_data.is_empty():
		var cur: int = int(slot_data["count"])
		if cur > 1:
			var half: int = cur >> 1
			_held = {"id": slot_data["id"], "count": half}
			slot_data["count"] = cur - half
			Inventory.slots[idx] = slot_data
			AudioManager.play("ui_click")
			Inventory.inventory_changed.emit()
			_update_held_preview()


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if not _held.is_empty():
			var item_id: String = String(_held["id"])
			var def: ItemDef = Db.get_item(item_id)
			if def != null and def.category == "tool":
				Inventory.emit_toast("Tools cannot be dropped.", "")
				return
			Inventory.request_drop_item(item_id, int(_held["count"]))
			_held = {}
			_update_held_preview()


func _on_slot_hover(idx: int) -> void:
	var s: Dictionary = Inventory.slots[idx]
	if s.is_empty():
		_tooltip.text = "Left-click: move/swap | Right-click: split | Click outside: drop"
		return
	var def: ItemDef = Db.get_item(String(s["id"]))
	if def == null:
		_tooltip.text = String(s["id"])
		return
	var price_str: String = "%d Coins" % def.sell_price if def.is_sellable() else "Unsellable"
	_tooltip.text = "%s — %s (%s)" % [def.display_name, def.description, price_str]


func _on_slot_hover_exit() -> void:
	_tooltip.text = "Left-click: move/swap | Right-click: split | Click outside: drop"


func _refresh() -> void:
	for i: int in range(Config.TOTAL_INVENTORY_SLOTS):
		var s: Dictionary = Inventory.slots[i] if i < Inventory.slots.size() else {}
		if s.is_empty():
			_slot_icons[i].texture = null
			_slot_counts[i].text = ""
		else:
			var def: ItemDef = Db.get_item(String(s["id"]))
			_slot_icons[i].texture = Art.get_texture(def.art_key if def != null else String(s["id"]))
			var c: int = int(s["count"])
			_slot_counts[i].text = str(c) if c > 1 else ""


func _update_held_preview() -> void:
	if _held.is_empty():
		_held_preview.visible = false
	else:
		var def: ItemDef = Db.get_item(String(_held["id"]))
		_held_preview.texture = Art.get_texture(def.art_key if def != null else String(_held["id"]))
		_held_preview.visible = true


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

	_tooltip.add_theme_font_size_override("font_size", 7)
	_tooltip.add_theme_color_override("font_color", pal["ui_text"] as Color)
