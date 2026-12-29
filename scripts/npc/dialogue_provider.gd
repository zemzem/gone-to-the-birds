class_name DialogueProvider
extends RefCounted
## Decoupled dialogue provider interface + V1 LocalDialogueProvider (Section 14).
## Priority order: active_request > first_meet > rain > time_of_day > season > generic.
## Never repeats the same line twice in a row.


func get_dialogue(npc_def: NpcDef, context: Dictionary) -> Array[String]:
	return select_local_dialogue(npc_def, context)


static func select_local_dialogue(npc_def: NpcDef, context: Dictionary) -> Array[String]:
	if npc_def == null:
		return ["..."]
	var dlg: Dictionary = npc_def.dialogue
	var last_line: String = String(context.get("last_line", ""))

	# 1. Recent gift reaction override
	var gift_react: String = String(context.get("recent_gift", ""))
	if not gift_react.is_empty():
		var key: String = "gift_%s" % gift_react
		if dlg.has(key):
			return [_pick_non_repeating(dlg[key] as Array, last_line)]

	# 2. Active request reminder
	var req: Dictionary = context.get("active_request", {}) as Dictionary
	if not req.is_empty() and bool(req.get("accepted", false)):
		var req_item: String = String(req.get("item_id", ""))
		var req_cnt: int = int(req.get("count", 1))
		var def: ItemDef = Db.get_item(req_item)
		var item_name: String = def.display_name if def != null else req_item
		return ["Still hoping to find %d %s whenever you have a spare moment!" % [req_cnt, item_name]]

	# 3. First meet
	if bool(context.get("first_meet", false)) and dlg.has("first_meet"):
		var fm: Array[String] = []
		for line: Variant in dlg["first_meet"] as Array:
			fm.append(String(line))
		return fm

	# 4. Rain
	if String(context.get("weather", "clear")) == "rain" and dlg.has("rain"):
		return [_pick_non_repeating(dlg["rain"] as Array, last_line)]

	# 5. Time of day
	var hr: int = int(context.get("hour", 10))
	var tod_key: String = "morning" if hr < 12 else ("afternoon" if hr < 17 else "evening")
	if dlg.has(tod_key) and randf() < 0.45:
		return [_pick_non_repeating(dlg[tod_key] as Array, last_line)]

	# 6. Season
	var season: String = String(context.get("season", "spring"))
	if dlg.has(season) and randf() < 0.55:
		return [_pick_non_repeating(dlg[season] as Array, last_line)]

	# 7. Generic fallback
	if dlg.has("generic"):
		return [_pick_non_repeating(dlg["generic"] as Array, last_line)]
	return ["Lovely day on Bird Island!"]


static func _pick_non_repeating(pool: Array, last_line: String) -> String:
	if pool.is_empty():
		return "..."
	if pool.size() == 1:
		return String(pool[0])
	var candidates: Array[String] = []
	for raw: Variant in pool:
		var s: String = String(raw)
		if s != last_line:
			candidates.append(s)
	if candidates.is_empty():
		return String(pool[0])
	return candidates[randi_range(0, candidates.size() - 1)]


# TODO(HOOK): AiDialogueProvider — async LLM client consuming npc_def.persona_prompt,
# context (hour, season, weather, friendship, active_request, first_meet, recent_gift, last_line),
# and persistent conversation memory, with instant fallback to LocalDialogueProvider when offline or timed out.
