extends Control
## Shipping Crate modal UI (Section 16): deposit/withdraw sellable items before 05:00 rollover.
## Pays 100% sell_price in Morning Summary.

signal closed

@onready var _panel: PanelContainer = $Center/Panel
@onready var _crate_list: VBoxContainer = $Center/Panel/Margin/VBox/Cols/CrateCol/Scroll/CrateList
@onready var _bag_list: VBoxContainer = $Center/Panel/Margin/VBox/Cols/BagCol/Scroll/BagList
@onready var _total_lbl: Label = $Center/Panel/Margin/VBox/TotalLabel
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
	_clear_children(_crate_list)
	_clear_children(_bag_list)

	var est_total: int = 0
	for i: int in range(Inventory.shipping_crate.size()):
		var entry: Dictionary = Inventory.shipping_crate[i]
		var item_id: String = String(entry["id"])
		var cnt: int = int(entry["count"])
		var def: ItemDef = Db.get_item(item_id)
		var price: int = (def.sell_price if def != null else 0) * cnt
		est_total += price
		var btn := Button.new()
		btn.text = "%s x%d (%d c) [Undo]" % [def.display_name if def != null else item_id, cnt, price]
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(_withdraw_from_crate.bind(i))
		_crate_list.add_child(btn)

	for i: int in range(Inventory.slots.size()):
		var s: Dictionary = Inventory.slots[i]
		if s.is_empty():
			continue
		var item_id: String = String(s["id"])
		var def: ItemDef = Db.get_item(item_id)
		if def == null or not def.is_sellable():
			continue
		var cnt: int = int(s["count"])
		var btn := Button.new()
		btn.text = "%s x%d (%d c ea)" % [def.display_name, cnt, def.sell_price]
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(_deposit_slot.bind(i))
		_bag_list.add_child(btn)

	_total_lbl.text = "Estimated 05:00 AM Payout: %d Coins (100%% value)" % est_total


func _deposit_slot(slot_idx: int) -> void:
	var s: Dictionary = Inventory.slots[slot_idx]
	if s.is_empty():
		return
	var item_id: String = String(s["id"])
	if not Inventory.remove_from_slot(slot_idx, 1):
		return
	var merged: bool = false
	for entry: Dictionary in Inventory.shipping_crate:
		if String(entry["id"]) == item_id:
			entry["count"] = int(entry["count"]) + 1
			merged = true
			break
	if not merged:
		Inventory.shipping_crate.append({"id": item_id, "count": 1})
	AudioManager.play("pop")
	EventBus.item_shipped.emit(item_id, 1)
	_refresh()


func _withdraw_from_crate(crate_idx: int) -> void:
	if crate_idx < 0 or crate_idx >= Inventory.shipping_crate.size():
		return
	var entry: Dictionary = Inventory.shipping_crate[crate_idx]
	var item_id: String = String(entry["id"])
	var left: int = Inventory.add_item(item_id, 1, false)
	if left > 0:
		Inventory.emit_toast("Bag full", "")
		return
	var new_cnt: int = int(entry["count"]) - 1
	if new_cnt <= 0:
		Inventory.shipping_crate.remove_at(crate_idx)
	else:
		entry["count"] = new_cnt
	AudioManager.play("ui_click")
	_refresh()


func _clear_children(node: Node) -> void:
	for c: Node in node.get_children():
		c.queue_free()


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	_total_lbl.add_theme_font_size_override("font_size", 7)
	_total_lbl.add_theme_color_override("font_color", pal["ui_text"] as Color)
	_close_btn.add_theme_font_size_override("font_size", 7)
