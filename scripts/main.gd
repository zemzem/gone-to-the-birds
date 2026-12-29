extends Node
## Main scene root following Section 20 hierarchy: AreaRoot, UI, Fade.
## Coordinates area transitions with 0.3 s black fade and mounts UI panels.

const DebugWorldDrawScript = preload("res://scripts/util/debug_world_draw.gd")
const P0_TEST_SHEET_SCENE: String = "res://scenes/p0_test_sheet.tscn"
const CITY_APARTMENT_SCENE: String = "res://scenes/city_apartment.tscn"
const BIRD_ISLAND_SCENE: String = "res://scenes/bird_island.tscn"

@onready var _area_root: Node2D = $AreaRoot
@onready var _debug_overlay: Control = $UI/DebugOverlay
@onready var _dialogue_box: Control = $UI/DialogueBox
@onready var _fade_rect: ColorRect = $Fade/FadeRect

var _active_area: Node = null
var _debug_world_draw: Node2D = null


func _ready() -> void:
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_debug_world_draw = DebugWorldDrawScript.new()
	_debug_world_draw.name = "DebugWorldDraw"
	_area_root.add_child(_debug_world_draw)
	_debug_overlay.call("bind_world_drawer", _debug_world_draw)

	Game.area_transition_requested.connect(_on_area_transition_requested)
	Game.dialogue_requested.connect(_on_dialogue_requested)

	if GameClock.intro_completed:
		load_area(BIRD_ISLAND_SCENE, "bird_island")
	else:
		load_area(CITY_APARTMENT_SCENE, "city_apartment")


func load_area(scene_path: String, area_id: String) -> void:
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
