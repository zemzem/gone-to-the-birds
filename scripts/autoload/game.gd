extends Node
## Top-level Game state & debug shortcut coordinator.

var current_area_id: String = "p0_test_sheet"
var world_seed: int = 12345
var welcome_pack_opened: bool = false
var debug_overlay_enabled: bool = false
var noclip_enabled: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if not Config.DEBUG:
		return
	if event.is_action_pressed("debug_3"):
		toggle_debug_overlay()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_4"):
		noclip_enabled = not noclip_enabled
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_5"):
		GameClock.cycle_season_debug()
		get_viewport().set_input_as_handled()


func toggle_debug_overlay() -> void:
	debug_overlay_enabled = not debug_overlay_enabled
	EventBus.debug_overlay_toggled.emit(debug_overlay_enabled)


func set_area_id(area_id: String) -> void:
	current_area_id = area_id
	EventBus.area_changed.emit(area_id)
