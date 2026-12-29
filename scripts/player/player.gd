class_name Player
extends CharacterBody2D
## Puffin protagonist controller (Section 5 & 20).
## Crisp 8-dir movement, sneak, 4 facings, corner slide <= 4 px, locked integer Camera2D,
## 10x6 feet collision at origin (Y-sort line), FSM states, and energy tracking.

enum State {
	IDLE,
	WALK,
	USE_TOOL,
	HOLD_UP,
	FISHING,
	IN_DIALOGUE,
	IN_MENU,
	IN_CUTSCENE,
}

const IDLE_FPS: float = 2.0
const WALK_FPS: float = 8.0
const STEP_AUDIO_INTERVAL: float = 0.28

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D

var state: State = State.IDLE
var facing: String = "down"
var energy: int = Config.MAX_ENERGY
var is_sneaking: bool = false

var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _state_timer: float = 0.0
var _step_timer: float = 0.0
var _last_variant: String = ""
var _area_bounds: Rect2i = Rect2i()
var _current_interactable: Node2D = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")
	add_to_group("y_sorted_entity")
	collision_layer = 1 << (Config.LAYER_PLAYER - 1)
	collision_mask = 1 << (Config.LAYER_TERRAIN - 1)

	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(float(Config.PLAYER_FOOTPRINT_W), float(Config.PLAYER_FOOTPRINT_H))
	collision_shape.shape = rect_shape
	collision_shape.position = Vector2(0.0, -float(Config.PLAYER_FOOTPRINT_H) * 0.5)

	# Sprite is 16x24, feet at y=23 -> offset so bottom-centre sits at (0, 0)
	sprite.centered = false
	sprite.position = Vector2(-8.0, -23.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	camera.position_smoothing_enabled = false
	camera.enabled = true
	_create_prompt_bubble()
	Inventory.first_discovery.connect(_on_first_discovery)
	_refresh_sprite()


func _on_first_discovery(_item_id: String) -> void:
	if state == State.IDLE or state == State.WALK:
		start_hold_up()


func _unhandled_input(event: InputEvent) -> void:
	if state != State.IDLE and state != State.WALK:
		return
	if event.is_action_pressed("interact") and _current_interactable != null and is_instance_valid(_current_interactable):
		if _current_interactable.has_method("interact"):
			_current_interactable.call("interact", self)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("use_item"):
		ToolController.use_selected_item(self)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	collision_mask = 0 if Game.noclip_enabled else (1 << (Config.LAYER_TERRAIN - 1))

	if state == State.USE_TOOL or state == State.HOLD_UP:
		_state_timer -= delta
		_anim_timer += delta
		if state == State.USE_TOOL:
			_anim_frame = mini(2, int((Config.TOOL_LOCK_SEC - _state_timer) / (Config.TOOL_LOCK_SEC / 3.0)))
		if _state_timer <= 0.0:
			state = State.IDLE
			_anim_frame = 0
		_hide_prompt()
		_refresh_sprite()
		_update_camera_snap()
		queue_redraw()
		return

	if state in [State.FISHING, State.IN_DIALOGUE, State.IN_MENU, State.IN_CUTSCENE]:
		velocity = Vector2.ZERO
		_hide_prompt()
		_step_idle_anim(delta)
		_refresh_sprite()
		_update_camera_snap()
		queue_redraw()
		return

	_process_movement(delta)
	_update_interactable_probe()
	_refresh_sprite()
	_update_camera_snap()
	queue_redraw()


func _draw() -> void:
	if state != State.IDLE and state != State.WALK:
		return
	var check: Dictionary = ToolController.is_target_valid_for_selected(self)
	if not bool(check.get("show", false)):
		return
	var tile: Vector2i = get_target_tile()
	var tl: Vector2 = to_local(GridUtil.tile_to_world_origin(tile))
	var col: Color = Color(1.0, 1.0, 1.0, 0.75) if bool(check.get("valid", false)) else Color(0.95, 0.25, 0.25, 0.75)
	draw_rect(Rect2(tl, Vector2(float(Config.TILE_SIZE), float(Config.TILE_SIZE))), col, false, 1.0)


func _process_movement(delta: float) -> void:
	var raw_x: float = Input.get_axis("move_left", "move_right")
	var raw_y: float = Input.get_axis("move_up", "move_down")
	var move_dir := Vector2(raw_x, raw_y)

	_update_facing_from_input()
	is_sneaking = Input.is_action_pressed("sneak")

	if move_dir.length_squared() > 0.0:
		state = State.WALK
		var dir: Vector2 = move_dir.normalized()
		var spd: float = _current_move_speed()
		velocity = dir * spd

		# Attempt corner slide up to 4 px when moving cardinally into an edge
		_apply_corner_slide(dir, spd * delta)
		move_and_slide()
		global_position = Vector2(round(global_position.x), round(global_position.y))

		_anim_timer += delta
		var frame_dur: float = 1.0 / (WALK_FPS * (0.6 if is_sneaking else 1.0))
		if _anim_timer >= frame_dur:
			_anim_timer -= frame_dur
			_anim_frame = (_anim_frame + 1) % 4

		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = STEP_AUDIO_INTERVAL * (1.4 if is_sneaking else 1.0)
			AudioManager.play("step")
	else:
		state = State.IDLE
		velocity = Vector2.ZERO
		_step_timer = 0.0
		_step_idle_anim(delta)


func _apply_corner_slide(dir: Vector2, step_dist: float) -> void:
	if Game.noclip_enabled:
		return
	var motion: Vector2 = dir * maxf(step_dist, 1.0)
	if not test_move(global_transform, motion):
		return
	var perp: Vector2 = Vector2(0.0, 1.0) if absf(dir.x) > absf(dir.y) else Vector2(1.0, 0.0)
	var max_slide: int = int(Config.PLAYER_CORNER_SLIDE_PX)
	for offset_px: int in range(1, max_slide + 1):
		for sign_v: float in [1.0, -1.0]:
			var nudge: Vector2 = perp * float(offset_px) * sign_v
			if not test_move(global_transform, nudge):
				var shifted: Transform2D = global_transform.translated(nudge)
				if not test_move(shifted, motion):
					global_position += perp * sign_v
					return


func _update_facing_from_input() -> void:
	for pair: Array in [["move_up", "up"], ["move_down", "down"], ["move_left", "left"], ["move_right", "right"]]:
		if Input.is_action_just_pressed(String(pair[0])):
			facing = String(pair[1])
			return
	var vx: float = Input.get_axis("move_left", "move_right")
	var vy: float = Input.get_axis("move_up", "move_down")
	if absf(vx) > 0.1 and absf(vy) < 0.1:
		facing = "right" if vx > 0.0 else "left"
	elif absf(vy) > 0.1 and absf(vx) < 0.1:
		facing = "down" if vy > 0.0 else "up"


func _current_move_speed() -> float:
	if is_sneaking:
		return Config.PLAYER_SNEAK_SPEED
	return Config.PLAYER_EXHAUSTED_SPEED if energy <= 0 else Config.PLAYER_WALK_SPEED


func _step_idle_anim(delta: float) -> void:
	_anim_timer += delta
	if _anim_timer >= 1.0 / IDLE_FPS:
		_anim_timer = 0.0
		_anim_frame = (_anim_frame + 1) % 2


func _refresh_sprite() -> void:
	var anim_name: String = "walk" if state == State.WALK else ("tool" if state == State.USE_TOOL else ("hold_up" if state == State.HOLD_UP else "idle"))
	var variant: String = "%s_%s_%d" % [facing, anim_name, _anim_frame]
	if variant != _last_variant:
		_last_variant = variant
		sprite.texture = Art.get_texture("puffin", variant)


const FACING_VECS: Dictionary = {
	"up": Vector2(0.0, -1.0),
	"down": Vector2(0.0, 1.0),
	"left": Vector2(-1.0, 0.0),
	"right": Vector2(1.0, 0.0),
}


func get_facing_vector() -> Vector2:
	return FACING_VECS.get(facing, Vector2(0.0, 1.0)) as Vector2


func get_target_tile() -> Vector2i:
	return GridUtil.world_to_tile(global_position + get_facing_vector() * Config.PLAYER_TARGET_REACH_PX)


func set_facing(dir_name: String) -> void:
	if FACING_VECS.has(dir_name):
		facing = dir_name
		_refresh_sprite()


func set_camera_limits(bounds: Rect2i) -> void:
	_area_bounds = bounds
	var small: bool = bounds.size.x < Config.VIEW_W or bounds.size.y < Config.VIEW_H
	camera.limit_left = -100000 if small else bounds.position.x
	camera.limit_top = -100000 if small else bounds.position.y
	camera.limit_right = 100000 if small else bounds.end.x
	camera.limit_bottom = 100000 if small else bounds.end.y
	_update_camera_snap()


func _update_camera_snap() -> void:
	if _area_bounds.size.x > 0 and (_area_bounds.size.x < Config.VIEW_W or _area_bounds.size.y < Config.VIEW_H):
		var c: Vector2 = Vector2(_area_bounds.position) + Vector2(_area_bounds.size) * 0.5
		camera.global_position = Vector2(round(c.x), round(c.y))
	else:
		camera.position = Vector2.ZERO


func start_tool_lock() -> void:
	state = State.USE_TOOL
	_state_timer = Config.TOOL_LOCK_SEC
	_anim_frame = 0
	_refresh_sprite()


func start_hold_up() -> void:
	state = State.HOLD_UP
	_state_timer = Config.HOLD_UP_LOCK_SEC
	_anim_frame = 0
	_refresh_sprite()


func set_energy(value: int) -> void:
	energy = clampi(value, 0, Config.MAX_ENERGY)
	EventBus.energy_changed.emit(energy)


func spend_energy(cost: int) -> bool:
	if energy <= 0 and cost > 0:
		return false
	set_energy(energy - cost)
	return true


func _create_prompt_bubble() -> void:
	_prompt_panel = InteractProbe.create_prompt_bubble()
	_prompt_label = _prompt_panel.get_node("PromptLabel") as Label
	add_child(_prompt_panel)


func _update_interactable_probe() -> void:
	_current_interactable = InteractProbe.find_best(self)
	if _current_interactable == null or not _current_interactable.has_method("get_prompt"):
		_hide_prompt()
		return
	var prompt: String = String(_current_interactable.call("get_prompt"))
	if prompt.is_empty():
		_hide_prompt()
		return
	_prompt_label.text = "[E] %s" % prompt
	_prompt_panel.visible = true
	var target_local: Vector2 = to_local(_current_interactable.global_position)
	_prompt_panel.position = Vector2(round(target_local.x - 18.0), round(target_local.y - 26.0))


func _hide_prompt() -> void:
	_current_interactable = null
	if _prompt_panel != null:
		_prompt_panel.visible = false


# TODO(HOOK): short flutter-hop animation / gliding across small gaps.
