extends Node
## Main scene root following Section 20 hierarchy: AreaRoot, UI, Fade.
## Boots to Title Screen, manages transitions with 0.3 s black fade, HUD, and exclusive modals.

const DebugWorldDrawScript = preload("res://scripts/util/debug_world_draw.gd")
const TITLE_SCENE: String = "res://scenes/title.tscn"
const CITY_APARTMENT_SCENE: String = "res://scenes/city_apartment.tscn"
const BIRD_ISLAND_SCENE: String = "res://scenes/bird_island.tscn"

@onready var _area_root: Node2D = $AreaRoot
@onready var _debug_overlay: Control = $UI/DebugOverlay
@onready var _dialogue_box: Control = $UI/DialogueBox
@onready var _inventory_panel: Control = $UI/InventoryPanel
@onready var _chest_panel: Control = $UI/ChestPanel
@onready var _crate_panel: Control = $UI/CratePanel
@onready var _board_panel: Control = $UI/BoardPanel
@onready var _journal_panel: Control = $UI/JournalPanel
@onready var _shop_panel: Control = $UI/ShopPanel
@onready var _pause_menu: Control = $UI/PauseMenu
@onready var _morning_summary: Control = $UI/MorningSummary
@onready var _fade_rect: ColorRect = $Fade/FadeRect

var _active_area: Node = null
var _debug_world_draw: Node2D = null
var _active_modal: Control = null


func _ready() -> void:
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_debug_world_draw = DebugWorldDrawScript.new()
	_debug_world_draw.name = "DebugWorldDraw"
	_area_root.add_child(_debug_world_draw)
	_debug_overlay.call("bind_world_drawer", _debug_world_draw)

	for modal: Control in [_inventory_panel, _chest_panel, _crate_panel, _board_panel, _journal_panel, _shop_panel, _pause_menu, _morning_summary]:
		modal.connect("closed", _on_modal_closed)
	_dialogue_box.connect("dialogue_finished", _sync_sim_pause)
	Game.area_transition_requested.connect(_on_area_transition_requested)
	Game.dialogue_requested.connect(_on_dialogue_requested)
	Game.open_modal_requested.connect(_on_open_modal_requested)
	GameClock.morning_summary_requested.connect(_on_morning_summary_requested)

	if DisplayServer.get_name() == "headless":
		var res: Dictionary = SmokeTest.run_all()
		assert(bool(res["ok"]), "Headless SmokeTest failed: %s" % str(res["errors"]))
		print("[P13] Headless SmokeTest passed (%d Art keys, %d/20 island seeds)." % [int(res["art_keys"]), int(res["seeds_passed"])])

	load_area(TITLE_SCENE, "title")


func _on_open_modal_requested(modal_name: String) -> void:
	match modal_name:
		"chest":
			open_modal(_chest_panel)
		"crate":
			open_modal(_crate_panel)
		"board":
			open_modal(_board_panel)
		"journal":
			open_modal(_journal_panel)
		"shop":
			open_modal(_shop_panel)
		"inventory":
			open_modal(_inventory_panel)


func _unhandled_input(event: InputEvent) -> void:
	if Game.is_transitioning or bool(_dialogue_box.call("is_active")):
		return
	if Game.current_area_id in ["title", "flight_cutscene"]:
		return
	if event.is_action_pressed("inventory"):
		if _active_modal == _inventory_panel:
			close_active_modal()
		elif _active_modal == null:
			open_modal(_inventory_panel)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("journal"):
		if _active_modal == _journal_panel:
			close_active_modal()
		elif _active_modal == null:
			open_modal(_journal_panel)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if _active_modal != null:
			close_active_modal()
		else:
			open_modal(_pause_menu)
		get_viewport().set_input_as_handled()


func open_modal(panel: Control) -> void:
	if _active_modal != null:
		close_active_modal()
	_active_modal = panel
	var p: Player = _find_player()
	if p != null:
		p.state = Player.State.IN_MENU
	if panel.has_method("open_panel"):
		panel.call("open_panel")
	else:
		panel.visible = true
	_sync_sim_pause()


func close_active_modal() -> void:
	if _active_modal == null:
		return
	var panel: Control = _active_modal
	_active_modal = null
	if panel.has_method("close_panel"):
		panel.call("close_panel")
	else:
		panel.visible = false
	_restore_player_from_menu()
	_sync_sim_pause()


func _on_modal_closed() -> void:
	_active_modal = null
	_restore_player_from_menu()
	_sync_sim_pause()


func _on_morning_summary_requested(summary: Dictionary) -> void:
	if Game.current_area_id == "title":
		return
	if _active_modal != null:
		close_active_modal()
	_active_modal = _morning_summary
	var p: Player = _find_player()
	if p != null:
		p.state = Player.State.IN_MENU
	_morning_summary.call("open_summary", summary)
	_sync_sim_pause()


func _sync_sim_pause() -> void:
	GameClock.sim_paused = (_active_modal != null) or bool(_dialogue_box.call("is_active"))


func _restore_player_from_menu() -> void:
	var p: Player = _find_player()
	if p != null and p.state == Player.State.IN_MENU:
		p.state = Player.State.IDLE


func _find_player() -> Player:
	var list: Array[Node] = get_tree().get_nodes_in_group("player")
	if list.is_empty():
		return null
	return list[0] as Player


func load_area(scene_path: String, area_id: String) -> void:
	close_active_modal()
	if _active_area != null and is_instance_valid(_active_area):
		_active_area.queue_free()
		_active_area = null

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_error("Main: failed to load area scene '%s'" % scene_path)
		return

	_active_area = packed.instantiate()
	_area_root.add_child(_active_area)
	_area_root.move_child(_debug_world_draw, _area_root.get_child_count() - 1)
	Game.set_area_id(area_id)


func _on_area_transition_requested(
	scene_path: String,
	area_id: String,
	_spawn_tile: Vector2i,
	_facing: String
) -> void:
	_transition_with_fade(scene_path, area_id)


func _transition_with_fade(scene_path: String, area_id: String) -> void:
	Game.is_transitioning = true
	var half_dur: float = Config.FADE_DURATION_SEC * 0.5
	var tw_out: Tween = create_tween()
	tw_out.tween_property(_fade_rect, "color:a", 1.0, half_dur)
	await tw_out.finished

	load_area(scene_path, area_id)
	await get_tree().process_frame

	var tw_in: Tween = create_tween()
	tw_in.tween_property(_fade_rect, "color:a", 0.0, half_dur)
	await tw_in.finished
	Game.is_transitioning = false


func _on_dialogue_requested(
	speaker: String,
	lines: Array[String],
	choices: Array[Dictionary],
	player: Player
) -> void:
	_dialogue_box.call("open_dialogue", speaker, lines, choices, player)
	_sync_sim_pause()
