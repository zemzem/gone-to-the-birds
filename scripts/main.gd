extends Node
## Main scene root following Section 20 hierarchy: AreaRoot, UI, Fade.
## In P0, mounts the placeholder art test sheet and F3 debug overlay.

const DebugWorldDrawScript = preload("res://scripts/util/debug_world_draw.gd")
const P0_TEST_SHEET_SCENE: String = "res://scenes/p0_test_sheet.tscn"
const BIRD_ISLAND_SCENE: String = "res://scenes/bird_island.tscn"

@onready var _area_root: Node2D = $AreaRoot
@onready var _debug_overlay: Control = $UI/DebugOverlay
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

	load_area(BIRD_ISLAND_SCENE, "bird_island")


func load_area(scene_path: String, area_id: String) -> void:
	if _active_area != null:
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
