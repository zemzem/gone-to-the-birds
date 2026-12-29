class_name NpcState
extends RefCounted
## Persistent friendship, daily chat/gift flags, known likes, and villager request manager (Section 14).

const ISLAND_VILLAGERS: Array[String] = ["pippa", "bram", "lumi"]
const SEASONAL_REQUEST_POOL: Dictionary = {
	"spring": ["cherry", "wild_herb", "spiral_shell", "flat_shell", "wood", "stick", "shore_minnow", "pond_carp", "turnip"],
	"summer": ["peach", "berry", "spiral_shell", "flat_shell", "wood", "stick", "shore_minnow", "pond_carp", "bean"],
	"fall": ["apple", "mushroom", "spiral_shell", "flat_shell", "wood", "stick", "shore_minnow", "pond_carp", "pumpkin"],
	"winter": ["citrus", "pinecone", "spiral_shell", "flat_shell", "wood", "stick", "shore_minnow", "pond_carp"],
}


static func get_state(npc_id: String) -> Dictionary:
	if not SaveManager.npc_state.has(npc_id):
		SaveManager.npc_state[npc_id] = {
			"friendship": 0,
			"met": false,
			"talked_today": false,
			"gifted_today": false,
			"known_likes": [],
			"last_line": "",
			"active_request": {},
		}
	return SaveManager.npc_state[npc_id] as Dictionary


static func get_hearts(npc_id: String) -> int:
	var st: Dictionary = get_state(npc_id)
	return clampi(int(floor(float(int(st.get("friendship", 0))) / float(Config.FRIENDSHIP_PER_HEART))), 0, 5)


static func add_friendship(npc_id: String, delta: int) -> void:
	var st: Dictionary = get_state(npc_id)
	st["friendship"] = clampi(int(st.get("friendship", 0)) + delta, 0, Config.FRIENDSHIP_MAX)
	SaveManager.npc_state[npc_id] = st


static func record_chat(npc_id: String) -> bool:
	var st: Dictionary = get_state(npc_id)
	var is_first_meet: bool = not bool(st.get("met", false))
	st["met"] = true
	if not bool(st.get("talked_today", false)):
		st["talked_today"] = true
		add_friendship(npc_id, Config.FRIENDSHIP_CHAT_GAIN)
	SaveManager.npc_state[npc_id] = st
	EventBus.npc_talked.emit(npc_id)
	return is_first_meet


static func give_gift(npc_def: NpcDef, item_id: String) -> String:
	var st: Dictionary = get_state(npc_def.id)
	st["gifted_today"] = true
	var reaction: String = "neutral"
	var pts: int = Config.FRIENDSHIP_GIFT_NEUTRAL
	if npc_def.likes.has(item_id):
		reaction = "liked"
		pts = Config.FRIENDSHIP_GIFT_LIKED
		var kl: Array = st.get("known_likes", []) as Array
		if not kl.has(item_id):
			kl.append(item_id)
		st["known_likes"] = kl
	elif npc_def.dislikes.has(item_id):
		reaction = "disliked"
		pts = Config.FRIENDSHIP_GIFT_DISLIKED
	add_friendship(npc_def.id, pts)
	SaveManager.npc_state[npc_def.id] = st
	EventBus.gift_given.emit(npc_def.id, item_id)
	return reaction


static func accept_request(npc_id: String) -> void:
	var st: Dictionary = get_state(npc_id)
	var req: Dictionary = st.get("active_request", {}) as Dictionary
	if not req.is_empty():
		req["accepted"] = true
		st["active_request"] = req
		SaveManager.npc_state[npc_id] = st


static func decline_request(npc_id: String) -> void:
	var st: Dictionary = get_state(npc_id)
	st["active_request"] = {}
	SaveManager.npc_state[npc_id] = st


static func complete_request(npc_id: String) -> int:
	var st: Dictionary = get_state(npc_id)
	var req: Dictionary = st.get("active_request", {}) as Dictionary
	if req.is_empty():
		return 0
	var item_id: String = String(req.get("item_id", ""))
	var cnt: int = int(req.get("count", 1))
	if not Inventory.remove_item(item_id, cnt):
		return 0
	var def: ItemDef = Db.get_item(item_id)
	var unit_sell: int = def.sell_price if def != null else 10
	var reward: int = int(round(float(unit_sell * cnt) * Config.REQUEST_REWARD_MULT))
	Inventory.add_coins(reward)
	AudioManager.play("coin")
	add_friendship(npc_id, Config.FRIENDSHIP_REQUEST_GAIN)
	st["active_request"] = {}
	SaveManager.npc_state[npc_id] = st
	EventBus.request_completed.emit(npc_id)
	return reward


static func on_rollover(days_elapsed: int) -> void:
	var candidates_for_request: Array[String] = []
	for nid: String in ISLAND_VILLAGERS:
		var st: Dictionary = get_state(nid)
		st["talked_today"] = false
		st["gifted_today"] = false
		var req: Dictionary = st.get("active_request", {}) as Dictionary
		if not req.is_empty():
			var left: int = int(req.get("days_left", 1)) - days_elapsed
			if left <= 0:
				st["active_request"] = {}
				candidates_for_request.append(nid)
			else:
				req["days_left"] = left
				st["active_request"] = req
		else:
			candidates_for_request.append(nid)
		SaveManager.npc_state[nid] = st

	# Generate 1 new daily request for a random villager without an active request
	if not candidates_for_request.is_empty():
		var pick_npc: String = candidates_for_request[randi_range(0, candidates_for_request.size() - 1)]
		var pool: Array = SEASONAL_REQUEST_POOL.get(GameClock.current_season, SEASONAL_REQUEST_POOL["spring"]) as Array
		var req_item: String = String(pool[randi_range(0, pool.size() - 1)])
		var req_cnt: int = randi_range(1, 3)
		var st: Dictionary = get_state(pick_npc)
		st["active_request"] = {
			"item_id": req_item,
			"count": req_cnt,
			"days_left": Config.REQUEST_EXPIRY_DAYS,
			"accepted": false,
		}
		SaveManager.npc_state[pick_npc] = st

# TODO(HOOK): heart events, dynamic villager-to-villager chats, new birds moving into unused lots.
