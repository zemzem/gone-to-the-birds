class_name NpcEntity
extends CharacterBody2D
## Autonomous Bird Villager with AStarGrid2D pathfinding, daily schedule,
## contextual DialogueProvider conversations, gifts, and requests (Section 14).

const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var request_badge: Label = $RequestBadge

var npc_id: String = ""
var npc_def: NpcDef = null
var home_tile: Vector2i = Vector2i.ZERO
var facing: String = "down"
var is_indoor_instance: bool = false

var _astar: AStarGrid2D = null
var _grid: WorldGrid = null
var _path: Array[Vector2i] = []
var _idle_timer: float = 2.0
var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _last_variant: String = ""
var _daily_dest_anchor: Vector2i = Vector2i.ZERO
var _provider: DialogueProvider = DialogueProvider.new()
var _interact_area: Area2D = null


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("npc")
	add_to_group("y_sorted_entity")
	collision_layer = 1 << (Config.LAYER_NPC - 1)
	collision_mask = 1 << (Config.LAYER_TERRAIN - 1)
	EventBus.hour_changed.connect(_on_hour_changed)
	EventBus.rollover_triggered.connect(_on_rollover)


func setup(p_npc_id: String, p_home_tile: Vector2i, p_grid: WorldGrid = null, indoor: bool = false) -> void:
	npc_id = p_npc_id
	npc_def = Db.get_npc(npc_id) as NpcDef
	home_tile = p_home_tile
	_grid = p_grid
	is_indoor_instance = indoor
	_daily_dest_anchor = home_tile

	var rect := RectangleShape2D.new()
	rect.size = Vector2(float(Config.PLAYER_FOOTPRINT_W), float(Config.PLAYER_FOOTPRINT_H))
	collision_shape.shape = rect
	collision_shape.position = Vector2(0.0, -float(Config.PLAYER_FOOTPRINT_H) * 0.5)

	sprite.centered = false
	sprite.position = Vector2(-8.0, -23.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	request_badge.position = Vector2(-4.0, -32.0)
	request_badge.add_theme_font_size_override("font_size", 8)
	request_badge.add_theme_color_override("font_color", Color("#FFD54F"))

	_interact_area = SimpleInteractableScript.new()
	_interact_area.position = Vector2(0.0, -6.0)
	_interact_area.call("setup", "Talk", _on_interact, Vector2(20.0, 20.0), 1)
	add_child(_interact_area)

	global_position = GridUtil.tile_to_world_center(home_tile)
	if _grid != null and not is_indoor_instance:
		_build_astar()
		_pick_daily_destination()
	_update_schedule_visibility()
	_refresh_request_badge()
	_refresh_sprite(false)


func _physics_process(delta: float) -> void:
	if not visible or GameClock.sim_paused:
		return
	_refresh_request_badge()

	# Pause and face player if within 1.5 tiles
	var p: Player = _find_player()
	if p != null and global_position.distance_to(p.global_position) <= Config.NPC_FACE_PLAYER_DIST_TILES * float(Config.TILE_SIZE):
		velocity = Vector2.ZERO
		_face_towards(p.global_position - global_position)
		_refresh_sprite(false)
		return

	if is_indoor_instance or _astar == null:
		_refresh_sprite(false)
		return

	if not _path.is_empty():
		var next_world: Vector2 = GridUtil.tile_to_world_center(_path[0])
		var diff: Vector2 = next_world - global_position
		if diff.length() <= 2.0:
			global_position = Vector2(round(next_world.x), round(next_world.y))
			_path.remove_at(0)
			if _path.is_empty():
				_idle_timer = randf_range(Config.NPC_IDLE_MIN_SEC, Config.NPC_IDLE_MAX_SEC)
		else:
			var dir: Vector2 = diff.normalized()
			velocity = dir * Config.NPC_WALK_SPEED
			_face_towards(dir)
			move_and_slide()
			global_position = Vector2(round(global_position.x), round(global_position.y))
			_step_walk_anim(delta)
			_refresh_sprite(true)
			return
	else:
		_idle_timer -= delta
		if _idle_timer <= 0.0:
			_choose_next_wander_target()
			_idle_timer = randf_range(Config.NPC_IDLE_MIN_SEC, Config.NPC_IDLE_MAX_SEC)

	_refresh_sprite(false)


func _on_hour_changed(_h: int) -> void:
	_update_schedule_visibility()


func _on_rollover(_days: int) -> void:
	_pick_daily_destination()
	_update_schedule_visibility()
	_refresh_request_badge()


func _update_schedule_visibility() -> void:
	var hr: int = int(GameClock.get_date_dict()["hour"])
	var should_be_inside: bool = hr < 8 or hr >= 21
	var show_here: bool = should_be_inside if is_indoor_instance else not should_be_inside
	visible = show_here
	collision_shape.disabled = not show_here
	if _interact_area != null:
		_interact_area.monitorable = show_here


func _pick_daily_destination() -> void:
	var destinations: Array[Vector2i] = [
		home_tile,
		Vector2i(Config.ISLAND_PLAZA_RECT.position.x + 2, Config.ISLAND_PLAZA_RECT.position.y + 4),
		Vector2i(36, Config.ISLAND_BEACH_START_Y + 2),
		Vector2i(Config.ISLAND_POND_RECT.position.x + 4, Config.ISLAND_POND_RECT.end.y),
	]
	_daily_dest_anchor = destinations[randi_range(0, destinations.size() - 1)]


func _choose_next_wander_target() -> void:
	if _grid == null or _astar == null:
		return
	var hr: int = int(GameClock.get_date_dict()["hour"])
	var anchor: Vector2i = home_tile
	if hr >= 12 and hr < 17 and GameClock.current_weather != "rain":
		anchor = _daily_dest_anchor
	var cur_tile: Vector2i = GridUtil.world_to_tile(global_position)
	for _try: int in range(8):
		var target: Vector2i = anchor + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
		if _grid.in_bounds(target) and _grid.is_walkable(target) and target != cur_tile:
			_path = _astar.get_id_path(cur_tile, target)
			if _path.size() > 1:
				_path.remove_at(0)
				return


func _build_astar() -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _grid.width, _grid.height)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_astar.update()
	for y: int in range(_grid.height):
		for x: int in range(_grid.width):
			if not _grid.is_walkable(Vector2i(x, y)):
				_astar.set_point_solid(Vector2i(x, y), true)


func _on_interact(p_node: Node) -> void:
	var p: Player = p_node as Player
	if npc_def == null:
		return
	if p != null:
		_face_towards(p.global_position - global_position)
		_refresh_sprite(false)

	var st: Dictionary = NpcState.get_state(npc_id)
	var req: Dictionary = st.get("active_request", {}) as Dictionary

	# 1. Check active request offer / turn-in
	if not req.is_empty():
		var req_item: String = String(req.get("item_id", ""))
		var req_cnt: int = int(req.get("count", 1))
		var def: ItemDef = Db.get_item(req_item)
		var item_name: String = def.display_name if def != null else req_item
		if not bool(req.get("accepted", false)):
			Game.show_dialogue(
				npc_def.display_name,
				["Hey! Could you bring me %d %s? I'll pay double!" % [req_cnt, item_name]],
				[
					{"label": "Accept", "callback": func() -> void:
						NpcState.accept_request(npc_id)
						Inventory.emit_toast("Accepted %s's request!" % npc_def.display_name, "")
					},
					{"label": "Decline", "callback": func() -> void: NpcState.decline_request(npc_id)},
				],
				p
			)
			return
		elif Inventory.has_item(req_item, req_cnt):
			Game.show_dialogue(
				npc_def.display_name,
				["You brought the %d %s! Ready to hand them over?" % [req_cnt, item_name]],
				[
					{"label": "Give %s" % item_name, "callback": func() -> void:
						var earned: int = NpcState.complete_request(npc_id)
						Game.show_dialogue(npc_def.display_name, ["Thank you so much! Here's %d Coins for your trouble!" % earned], [], p)
					},
					{"label": "Later", "callback": Callable()},
				],
				p
			)
			return

	# 2. Check gift offer if holding a sellable item and not yet gifted today
	var sel: Dictionary = Inventory.get_selected_item()
	if not sel.is_empty() and not bool(st.get("gifted_today", false)):
		var item_id: String = String(sel.get("id", ""))
		var def: ItemDef = Db.get_item(item_id)
		if def != null and def.is_sellable():
			Game.show_dialogue(
				npc_def.display_name,
				["Give %s to %s?" % [def.display_name, npc_def.display_name]],
				[
					{"label": "Give %s" % def.display_name, "callback": func() -> void: _do_gift(item_id, p)},
					{"label": "Just Chat", "callback": func() -> void: _do_chat(p)},
				],
				p
			)
			return

	_do_chat(p)


func _do_gift(item_id: String, p: Player) -> void:
	if not Inventory.remove_from_slot(Inventory.selected_slot, 1):
		return
	var react: String = NpcState.give_gift(npc_def, item_id)
	var lines: Array[String] = _provider.get_dialogue(npc_def, {"recent_gift": react})
	Game.show_dialogue(npc_def.display_name, lines, [], p)


func _do_chat(p: Player) -> void:
	var first_meet: bool = NpcState.record_chat(npc_id)
	var st: Dictionary = NpcState.get_state(npc_id)
	var d: Dictionary = GameClock.get_date_dict()
	var ctx: Dictionary = {
		"hour": int(d["hour"]),
		"season": String(d["season"]),
		"weather": GameClock.current_weather,
		"friendship": int(st.get("friendship", 0)),
		"active_request": st.get("active_request", {}),
		"first_meet": first_meet,
		"recent_gift": "",
		"last_line": String(st.get("last_line", "")),
	}
	var lines: Array[String] = _provider.get_dialogue(npc_def, ctx)
	if not lines.is_empty():
		st["last_line"] = lines[0]
		SaveManager.npc_state[npc_id] = st
	Game.show_dialogue(npc_def.display_name, lines, [], p)


func _refresh_request_badge() -> void:
	var req: Dictionary = NpcState.get_state(npc_id).get("active_request", {}) as Dictionary
	request_badge.visible = visible and not req.is_empty()


func _step_walk_anim(delta: float) -> void:
	_anim_timer += delta
	if _anim_timer >= 0.18:
		_anim_timer = 0.0
		_anim_frame = (_anim_frame + 1) % 4


func _face_towards(vec: Vector2) -> void:
	if absf(vec.x) > absf(vec.y):
		facing = "right" if vec.x > 0.0 else "left"
	else:
		facing = "down" if vec.y >= 0.0 else "up"


func _refresh_sprite(walking: bool) -> void:
	if npc_def == null:
		return
	var anim: String = "walk" if walking else "idle"
	var fr: int = _anim_frame if walking else 0
	var v: String = "%s_%s_%d" % [facing, anim, fr]
	if v != _last_variant:
		_last_variant = v
		sprite.texture = Art.get_texture(npc_def.art_key, v)


func _find_player() -> Player:
	var arr: Array[Node] = get_tree().get_nodes_in_group("player")
	return arr[0] as Player if not arr.is_empty() else null
