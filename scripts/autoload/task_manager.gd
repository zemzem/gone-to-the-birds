extends Node
## Unified TaskManager skeleton listening to EventBus signals.
## Full tutorial chain, Notice Board, and villager requests implemented in P11.

var active_tasks: Array[Dictionary] = []
var completed_task_ids: Array[String] = []


func get_tracked_task_hint() -> String:
	if active_tasks.is_empty():
		return ""
	var first: Dictionary = active_tasks[0]
	return String(first.get("title", ""))


# TODO(HOOK): story milestones, island restoration goals, achievements.
