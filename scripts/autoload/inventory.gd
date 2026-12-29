extends Node
## Inventory, Nest Chest, Shipping Crate, Coins, and Field Guide Collection skeleton.
## Full stack management, hotbar HUD, and Field Guide logic implemented in P5-P10.

var slots: Array[Dictionary] = []
var chest_slots: Array[Dictionary] = []
var shipping_crate: Array[Dictionary] = []
var selected_slot: int = 0
var coins: int = 0
var collection_log: Dictionary = {}


func _ready() -> void:
	_init_empty_arrays()


func _init_empty_arrays() -> void:
	slots.clear()
	for i: int in range(Config.TOTAL_INVENTORY_SLOTS):
		slots.append({})
	chest_slots.clear()
	for i: int in range(Config.CHEST_SLOTS):
		chest_slots.append({})


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	EventBus.coins_changed.emit(coins)


# TODO(HOOK): item quality stars, crafting recipes, tool upgrades, furniture catalog.
