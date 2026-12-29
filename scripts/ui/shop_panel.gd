extends Control
## Gully's Perch Plaza Market Stall Shop modal (Section 16):
## Sells current season's seeds (Click = 1, Shift-click = 5);
## buys any sellable item from bag instantly at 80% sell_price.

signal closed

const SEASON_SEEDS: Dictionary = {
	"spring": ["turnip_seed"],
	"summer": ["bean_seed"],
	"fall": ["pumpkin_seed"],
	"winter": [],
}

@onready var _panel: PanelContainer = $Center/Panel
@onready var _coins_lbl: Label = $Center/Panel/Margin/VBox/Header/CoinsLbl
@onready var _buy_list: VBoxContainer = $Center/Panel/Margin/VBox/Cols/BuyCol/Scroll/BuyList
@onready var _sell_list: VBoxContainer = $Center/Panel/Margin/VBox/Cols/SellCol/Scroll/SellList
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
	_coins_lbl.text = "Coins: %d" % Inventory.coins
	_clear(_buy_list)
	_clear(_sell_list)

	var seeds: Array = SEASON_SEEDS.get(GameClock.current_season, []) as Array
	if seeds.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No seeds grow in Winter!"
		empty_lbl.add_theme_font_size_override("font_size", 7)
		empty_lbl.add_theme_color_override("font_color", Config.PALETTE_ISLAND_BASE["ui_text"] as Color)
		_buy_list.add_child(empty_lbl)
	else:
		for raw_sid: Variant in seeds:
			var sid: String = String(raw_sid)
			var def: ItemDef = Db.get_item(sid)
			if def == null:
				continue
			var btn := Button.new()
			btn.text = "%s (%dc) [Shift=x5]" % [def.display_name, def.buy_price]
			btn.add_theme_font_size_override("font_size", 7)
			btn.pressed.connect(_on_buy_seed.bind(sid, def.buy_price))
			_buy_list.add_child(btn)

	for i: int in range(Inventory.slots.size()):
		var s: Dictionary = Inventory.slots[i]
		if s.is_empty():
			continue
		var item_id: String = String(s["id"])
		var def: ItemDef = Db.get_item(item_id)
		if def == null or not def.is_sellable():
			continue
		var sell_val: int = maxi(1, int(round(float(def.sell_price) * Config.SHOP_SELL_RATE)))
		var btn := Button.new()
		btn.text = "%s x%d -> +%dc" % [def.display_name, int(s["count"]), sell_val]
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(_on_sell_slot.bind(i, sell_val))
		_sell_list.add_child(btn)


func _on_buy_seed(seed_id: String, unit_price: int) -> void:
	var qty: int = 5 if Input.is_key_pressed(KEY_SHIFT) else 1
	var total: int = unit_price * qty
	if not Inventory.spend_coins(total):
		Inventory.emit_toast("Not enough Coins!", "")
		return
	var left: int = Inventory.add_item(seed_id, qty, true)
	if left > 0:
		Inventory.add_coins(left * unit_price, false)
	AudioManager.play("coin")
	_refresh()


func _on_sell_slot(slot_idx: int, unit_price: int) -> void:
	if Inventory.remove_from_slot(slot_idx, 1):
		Inventory.add_coins(unit_price, true)
		AudioManager.play("coin")
		_refresh()


func _clear(node: Node) -> void:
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
	_coins_lbl.add_theme_font_size_override("font_size", 7)
	_coins_lbl.add_theme_color_override("font_color", pal["ui_text"] as Color)
	_close_btn.add_theme_font_size_override("font_size", 7)

# TODO(HOOK): additional stalls, catalog ordering, nest renovation shop.
