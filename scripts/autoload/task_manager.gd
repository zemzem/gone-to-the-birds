extends Node
## Unified TaskManager listening to EventBus signals (Section 15).
## Drives the non-blocking tutorial chain, 2 daily Perch Plaza Notice Board tasks,
## and tracked HUD task hints.

signal tasks_changed

const BOARD_TEMPLATES: Array[Dictionary] = [
	{"title": "Island Foraging", "desc": "Pick up 3 wild forage items or beach shells.", "event": "forage_picked", "target": "", "req": 3, "coins": 75},
	{"title": "Critter Survey", "desc": "Catch 2 critters with your Bug Net.", "event": "critter_caught", "target": "", "req": 2, "coins": 120},
	{"title": "Fresh Catch", "desc": "Reel in 2 fish from the sea or pond.", "event": "fish_caught", "target": "", "req": 2, "coins": 140},
	{"title": "Island Shipment", "desc": "Place 3 items into your Shipping Crate.", "event": "item_shipped", "target": "", "req": 3, "coins": 100},
	{"title": "Timber Gathering", "desc": "Chop 2 leaf trees or stumps for wood.", "event": "tree_chopped", "target": "", "req": 2, "coins": 90},
	{"title": "Garden Harvest", "desc": "Harvest 1 ripe crop from your coastal garden.", "event": "crop_harvested", "target": "", "req": 1, "coins": 150},
]

var active_tasks: Array[Dictionary] = []
var completed_task_ids: Array[String] = []
var board_offers: Array[Dictionary] = []
var _tutorial_order: Array[String] = []


func _ready() -> void:
	_build_tutorial_order()
	_connect_signals()
	reset_for_new_game()


func reset_for_new_game() -> void:
	active_tasks.clear()
	completed_task_ids.clear()
	_advance_tutorial_chain()
	generate_daily_board_tasks()
	tasks_changed.emit()


func _build_tutorial_order() -> void:
	var defs: Array[TaskDef] = []
	for raw_id: Variant in Db.tasks.keys():
		var td: TaskDef = Db.get_task(String(raw_id)) as TaskDef
		if td != null and td.source == "tutorial":
			defs.append(td)
	defs.sort_custom(func(a: TaskDef, b: TaskDef) -> bool: return a.order_index < b.order_index)
	_tutorial_order.clear()
	for td: TaskDef in defs:
		_tutorial_order.append(td.id)


func _connect_signals() -> void:
	EventBus.area_changed.connect(func(aid: String) -> void: _on_event("area_changed", aid, 1))
	EventBus.intro_completed.connect(func() -> void: _on_event("intro_completed", "", 1))
	EventBus.item_gained.connect(func(id: String, cnt: int) -> void: _on_event("item_gained", id, cnt))
	EventBus.tree_shaken.connect(func(id: String) -> void: _on_event("tree_shaken", id, 1))
	EventBus.tree_chopped.connect(func(id: String) -> void: _on_event("tree_chopped", id, 1))
	EventBus.crop_watered.connect(func(_tile: Vector2i) -> void: _on_event("crop_watered", "", 1))
	EventBus.crop_harvested.connect(func(id: String) -> void: _on_event("crop_harvested", id, 1))
	EventBus.npc_talked.connect(func(id: String) -> void: _on_event("npc_talked", id, 1))
	EventBus.item_shipped.connect(func(id: String, cnt: int) -> void: _on_event("item_shipped", id, cnt))
	EventBus.critter_caught.connect(func(id: String) -> void: _on_event("critter_caught", id, 1))
	EventBus.fish_caught.connect(func(id: String) -> void: _on_event("fish_caught", id, 1))
	EventBus.forage_picked.connect(func(id: String) -> void: _on_event("forage_picked", id, 1))
	EventBus.rested.connect(func() -> void: _on_event("rested", "", 1))
	EventBus.rollover_triggered.connect(_on_rollover)


func _on_rollover(_days_elapsed: int) -> void:
	# Clear expired daily board tasks & roll 2 fresh offers
	var kept: Array[Dictionary] = []
	for t: Dictionary in active_tasks:
		if String(t.get("source", "")) != "board":
			kept.append(t)
	active_tasks = kept
	generate_daily_board_tasks()
	tasks_changed.emit()


func generate_daily_board_tasks() -> void:
	board_offers.clear()
	var pool: Array[Dictionary] = BOARD_TEMPLATES.duplicate(true)
	pool.shuffle()
	var date_tag: String = GameClock.get_rollover_date_key()
	for i: int in range(mini(2, pool.size())):
		var tpl: Dictionary = pool[i]
		board_offers.append({
			"id": "board_%s_%d" % [date_tag, i],
			"title": String(tpl["title"]),
			"description": String(tpl["desc"]),
			"source": "board",
			"event": String(tpl["event"]),
			"target_id": String(tpl["target"]),
			"required": int(tpl["req"]),
			"progress": 0,
			"reward_coins": int(tpl["coins"]),
			"accepted": false,
		})


func accept_board_offer(idx: int) -> bool:
	if idx < 0 or idx >= board_offers.size():
		return false
	var offer: Dictionary = board_offers[idx]
	if bool(offer.get("accepted", false)):
		return false
	offer["accepted"] = true
	board_offers[idx] = offer
	active_tasks.append(offer.duplicate(true))
	Inventory.emit_toast("Accepted: %s" % String(offer["title"]), "")
	AudioManager.play("ui_click")
	tasks_changed.emit()
	return true


func _on_event(event_name: String, target: String, amount: int) -> void:
	var completed_now: Array[Dictionary] = []
	for t: Dictionary in active_tasks:
		if String(t.get("event", "")) != event_name:
			continue
		var req_target: String = String(t.get("target_id", ""))
		if req_target == "villager":
			if not (target in NpcState.ISLAND_VILLAGERS):
				continue
			var seen: Array = t.get("seen_ids", []) as Array
			if not seen.has(target):
				seen.append(target)
				t["seen_ids"] = seen
				t["progress"] = seen.size()
				EventBus.task_updated.emit(String(t["id"]))
		elif req_target.is_empty() or req_target == target:
			t["progress"] = int(t.get("progress", 0)) + amount
			EventBus.task_updated.emit(String(t["id"]))

		if int(t.get("progress", 0)) >= int(t.get("required", 1)):
			completed_now.append(t)

	for done_t: Dictionary in completed_now:
		_complete_task(done_t)

	if not completed_now.is_empty():
		tasks_changed.emit()


func _complete_task(task: Dictionary) -> void:
	var tid: String = String(task["id"])
	active_tasks.erase(task)
	if not completed_task_ids.has(tid):
		completed_task_ids.append(tid)
	var reward: int = int(task.get("reward_coins", 0))
	if reward > 0:
		Inventory.add_coins(reward, false)
	Inventory.emit_toast("Task Done: %s%s" % [String(task["title"]), (" (+%dc)" % reward) if reward > 0 else ""], "icon_coin")
	AudioManager.play("task_done")
	EventBus.task_completed.emit(tid)
	if String(task.get("source", "")) == "tutorial":
		_advance_tutorial_chain()


func _advance_tutorial_chain() -> void:
	for t: Dictionary in active_tasks:
		if String(t.get("source", "")) == "tutorial":
			return
	for tid: String in _tutorial_order:
		if completed_task_ids.has(tid):
			continue
		var def: TaskDef = Db.get_task(tid) as TaskDef
		if def != null:
			active_tasks.insert(0, {
				"id": def.id,
				"title": def.title,
				"description": def.description,
				"source": "tutorial",
				"event": def.event,
				"target_id": def.target_id,
				"required": def.required,
				"progress": 0,
				"reward_coins": def.reward_coins,
			})
			return


func get_tracked_task_hint() -> String:
	if active_tasks.is_empty():
		return ""
	var t: Dictionary = active_tasks[0]
	var req: int = int(t.get("required", 1))
	var prog: int = mini(req, int(t.get("progress", 0)))
	if req > 1:
		return "%s (%d/%d)" % [String(t.get("title", "")), prog, req]
	return String(t.get("title", ""))


# TODO(HOOK): story milestones, island restoration goals, achievements.
