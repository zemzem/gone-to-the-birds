extends Node
## Top-level Game state, area transition router, dialogue bridge, and debug shortcuts.

signal area_transition_requested(scene_path: String, area_id: String, spawn_tile: Vector2i, facing: String)
signal dialogue_requested(speaker: String, lines: Array[String], choices: Array[Dictionary], player: Player)

var current_area_id: String = "city_apartment"
var world_seed: int = 12345
var welcome_pack_opened: bool = false
var mom_intro_shown: bool = false
var debug_overlay_enabled: bool = false
var noclip_enabled: bool = false
var is_transitioning: bool = false

var pending_spawn_tile: Vector2i = Vector2i(-1, -1)
var pending_spawn_facing: String = ""
var interior_owner_id: String = "uncle"
var interior_return_area: String = "bird_island"
var interior_return_tile: Vector2i = Config.ISLAND_UNCLE_SPAWN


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
	elif event.is_action_pressed("debug_7"):
		Inventory.give_one_of_everything()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_8"):
		warp_to_island_debug()
		get_viewport().set_input_as_handled()


func toggle_debug_overlay() -> void:
	debug_overlay_enabled = not debug_overlay_enabled
	EventBus.debug_overlay_toggled.emit(debug_overlay_enabled)


func set_area_id(area_id: String) -> void:
	current_area_id = area_id
	EventBus.area_changed.emit(area_id)


func request_area_transition(
	scene_path: String,
	area_id: String,
	spawn_tile: Vector2i = Vector2i(-1, -1),
	facing: String = "down"
) -> void:
	if is_transitioning:
		return
	pending_spawn_tile = spawn_tile
	pending_spawn_facing = facing
	area_transition_requested.emit(scene_path, area_id, spawn_tile, facing)


func clear_pending_spawn() -> void:
	pending_spawn_tile = Vector2i(-1, -1)
	pending_spawn_facing = ""


func show_dialogue(
	speaker: String,
	lines: Array[String],
	choices: Array[Dictionary] = [],
	player: Player = null
) -> void:
	dialogue_requested.emit(speaker, lines, choices, player)


func warp_to_island_debug() -> void:
	mom_intro_shown = true
	if not GameClock.intro_completed:
		GameClock.intro_completed = true
		EventBus.intro_completed.emit()
	if not welcome_pack_opened:
		welcome_pack_opened = true
		Inventory.grant_welcome_pack()
	request_area_transition(
		"res://scenes/bird_island.tscn",
		"bird_island",
		Config.ISLAND_ARRIVAL_SPAWN,
		"up"
	)
