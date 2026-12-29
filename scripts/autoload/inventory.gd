extends Node
## Inventory (8 hotbar + 24 backpack), Nest Chest (24 slots), Shipping Crate, Coins,
## and Field Guide Collection Log (Section 7 & 16).

signal inventory_changed
signal selection_changed(slot_index: int)
signal toast_requested(text: String, icon_key: String)
signal first_discovery(item_id: String)
signal drop_requested(item_id: String, count: int)

var slots: Array[Dictionary] = []
var chest_slots: Array[Dictionary] = []
var shipping_crate: Array[Dictionary] = []
var selected_slot: int = 0
var coins: int = 0
var collection_log: Dictionary = {} # item_id -> date_string


func _ready() -> void:
	reset_all()


func reset_all() -> void:
	slots.clear()
	for _i: int in range(Config.TOTAL_INVENTORY_SLOTS):
		slots.append({})
	chest_slots.clear()
	for _i: int in range(Config.CHEST_SLOTS):
		chest_slots.append({})
	shipping_crate.clear()
	selected_slot = 0
	coins = 0
	collection_log.clear()
	inventory_changed.emit()
	selection_changed.emit(selected_slot)


func select_slot(idx: int) -> void:
	selected_slot = posmod(idx, Config.HOTBAR_SLOTS)
	selection_changed.emit(selected_slot)


func get_selected_item() -> Dictionary:
	if selected_slot < 0 or selected_slot >= slots.size():
		return {}
	return slots[selected_slot]


func add_coins(amount: int, show_toast: bool = true) -> void:
	if amount == 0:
		return
	coins = maxi(0, coins + amount)
	EventBus.coins_changed.emit(coins)
	if show_toast and amount > 0:
		toast_requested.emit("+%d Coins" % amount, "icon_coin")


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	EventBus.coins_changed.emit(coins)
	return true


## Stacks onto partial stacks first, then first empty slot (hotbar first).
## Returns leftover count that did not fit (0 means all added).
func add_item(item_id: String, count: int = 1, show_toast: bool = true) -> int:
	if count <= 0:
		return 0
	var def: ItemDef = Db.get_item(item_id)
	var max_stk: int = def.max_stack if def != null else Config.DEFAULT_MAX_STACK
	var remaining: int = count

	# 1. Partial stacks
	for i: int in range(slots.size()):
		if remaining <= 0:
			break
		var s: Dictionary = slots[i]
		if not s.is_empty() and String(s.get("id", "")) == item_id:
			var cur: int = int(s.get("count", 0))
			var space: int = max_stk - cur
			if space > 0:
				var put: int = mini(space, remaining)
				s["count"] = cur + put
				slots[i] = s
				remaining -= put

	# 2. First empty slots (hotbar 0..7 first, then backpack 8..31)
	for i: int in range(slots.size()):
		if remaining <= 0:
			break
		if slots[i].is_empty():
			var put: int = mini(max_stk, remaining)
			var entry: Dictionary = {"id": item_id, "count": put}
			if item_id == "watering_can":
				entry["charges"] = Config.WATERING_CAN_MAX_CHARGES
			slots[i] = entry
			remaining -= put

	var gained: int = count - remaining
	if gained > 0:
		inventory_changed.emit()
		EventBus.item_gained.emit(item_id, gained)
		_record_discovery(item_id)
		if show_toast:
			var label_name: String = def.display_name if def != null else item_id
			var icon_key: String = def.art_key if def != null else ""
			toast_requested.emit("+%d %s" % [gained, label_name], icon_key)
	elif remaining > 0 and show_toast:
		toast_requested.emit("Bag full", "")
	return remaining


func remove_item(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return true
	if count_item(item_id) < count:
		return false
	var need: int = count
	for i: int in range(slots.size()):
		if need <= 0:
			break
		var s: Dictionary = slots[i]
		if not s.is_empty() and String(s.get("id", "")) == item_id:
			var cur: int = int(s.get("count", 0))
			var take: int = mini(cur, need)
			cur -= take
			need -= take
			slots[i] = {} if cur <= 0 else {"id": item_id, "count": cur}
	inventory_changed.emit()
	EventBus.item_lost.emit(item_id, count)
	return true


func remove_from_slot(slot_idx: int, count: int = 1) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size() or slots[slot_idx].is_empty():
		return false
	var s: Dictionary = slots[slot_idx]
	var item_id: String = String(s.get("id", ""))
	var cur: int = int(s.get("count", 0))
	if cur < count:
		return false
	cur -= count
	if cur <= 0:
		slots[slot_idx] = {}
	else:
		s["count"] = cur
		slots[slot_idx] = s
	inventory_changed.emit()
	EventBus.item_lost.emit(item_id, count)
	return true


func count_item(item_id: String) -> int:
	var total: int = 0
	for s: Dictionary in slots:
		if not s.is_empty() and String(s.get("id", "")) == item_id:
			total += int(s.get("count", 0))
	return total


func has_item(item_id: String, count: int = 1) -> bool:
	return count_item(item_id) >= count


func set_watering_can_charges(slot_idx: int, charges: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	var s: Dictionary = slots[slot_idx]
	if String(s.get("id", "")) == "watering_can":
		s["charges"] = clampi(charges, 0, Config.WATERING_CAN_MAX_CHARGES)
		slots[slot_idx] = s
		inventory_changed.emit()


func grant_welcome_pack() -> void:
	for tool_id: String in ["hoe", "watering_can", "axe", "pickaxe", "net", "fishing_rod"]:
		if not has_item(tool_id):
			add_item(tool_id, 1, false)
	add_item("turnip_seed", Config.WELCOME_PACK_SEEDS, false)
	add_coins(Config.WELCOME_PACK_COINS, false)
	toast_requested.emit("Opened Uncle's Welcome Pack! (+Tools, 5 Seeds, 200 Coins)", "welcome_pack")


func give_one_of_everything() -> void:
	for item_id: String in Db.get_all_item_ids():
		add_item(item_id, 1, false)
	toast_requested.emit("Debug F7: Added 1 of every item", "icon_coin")


func request_drop_item(item_id: String, count: int) -> void:
	if count > 0 and not item_id.is_empty():
		drop_requested.emit(item_id, count)


func emit_toast(msg: String, icon_key: String = "") -> void:
	toast_requested.emit(msg, icon_key)


func _record_discovery(item_id: String) -> void:
	var def: ItemDef = Db.get_item(item_id)
	if def == null or not def.is_collectible():
		return
	if collection_log.has(item_id):
		return
	var d: Dictionary = GameClock.get_date_dict()
	collection_log[item_id] = "%s %d" % [String(d.get("season", "spring")).capitalize(), int(d.get("day", 1))]
	first_discovery.emit(item_id)


# TODO(HOOK): item quality stars, crafting recipes, tool upgrades, furniture catalog.
