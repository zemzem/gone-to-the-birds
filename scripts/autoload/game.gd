extends Node
## Top-level Game state, area transition router, dialogue bridge, new game setup, and debug keys.

signal area_transition_requested(scene_path: String, area_id: String, spawn_tile: Vector2i, facing: String)
signal dialogue_requested(speaker: String, lines: Array[String], choices: Array[Dictionary], player: Player)
signal open_modal_requested(modal_name: String)

var current_area_id: String = "title"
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
	if event.is_action_pressed("debug_1"):
		GameClock.trigger_next_day_debug()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_2"):
		GameClock.advance_hour_debug()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_3"):
		toggle_debug_overlay()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_4"):
		noclip_enabled = not noclip_enabled
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_5"):
		GameClock.cycle_season_debug()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_6"):
		GameClock.toggle_weather_debug()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_7"):
		Inventory.give_one_of_everything()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_8"):
		warp_to_island_debug()
		get_viewport().set_input_as_handled()


func start_new_game(seed_val: int) -> void:
	world_seed = seed_val
	welcome_pack_opened = false
	mom_intro_shown = false
	GameClock.reset_for_new_game()
	Inventory.reset_all()
	SaveManager.reset_state()
	TaskManager.reset_for_new_game()
	request_area_transition("res://scenes/city_apartment.tscn", "city_apartment", Vector2i(4, 5), "down")


func rest_in_nest_bed(player: Player) -> void:
	var choices: Array[Dictionary] = [
		{
			"label": "Rest & Save",
			"callback": func() -> void:
				if player != null and is_instance_valid(player):
					player.set_energy(Config.MAX_ENERGY)
				SaveManager.saved_player_energy = Config.MAX_ENERGY
				EventBus.rested.emit()
				SaveManager.save_game()
				Inventory.emit_toast("Rested & Saved! Energy restored to 100%.", "")
				AudioManager.play("task_done")
		},
	]
	if Config.TIME_MODE == "accelerated":
		choices.append({
			"label": "Sleep until 06:00",
			"callback": func() -> void:
				if player != null and is_instance_valid(player):
					player.set_energy(Config.MAX_ENERGY)
				GameClock.sleep_until_morning_accelerated()
		})
	choices.append({"label": "Cancel", "callback": Callable()})
	show_dialogue("Uncle's Nest-Bed", ["Take a cozy rest in the woven nest-bed?"], choices, player)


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
	SaveManager.capture_active_area()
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
