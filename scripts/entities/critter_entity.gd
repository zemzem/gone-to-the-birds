class_name CritterEntity
extends Node2D
## Living island critter supporting flutter, hop, sit, skate, and hover movement,
## sneak-aware alert radius fleeing, trunk-shake fleeing, and off-screen despawn (Section 11).

var def: CritterDef = null
var anchor_pos: Vector2 = Vector2.ZERO
var host_tree_id: String = ""
var is_fleeing: bool = false

var _sprite: Sprite2D = null
var _age: float = 0.0
var _move_timer: float = 0.0
var _move_dir: Vector2 = Vector2.ZERO
var _flee_dir: Vector2 = Vector2.UP
var _flee_timer: float = 0.0


func _ready() -> void:
	add_to_group("critter")
	EventBus.tree_shaken.connect(_on_tree_shaken)


func setup(p_def: CritterDef, spawn_pos: Vector2, p_tree_id: String = "") -> void:
	def = p_def
	anchor_pos = spawn_pos
	host_tree_id = p_tree_id
	global_position = Vector2(round(spawn_pos.x), round(spawn_pos.y))

	_sprite = Sprite2D.new()
	_sprite.texture = Art.get_texture(def.art_key)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0.0, -6.0)
	add_child(_sprite)


func _process(delta: float) -> void:
	if GameClock.sim_paused or def == null:
		return
	if is_fleeing:
		_flee_timer += delta
		global_position += _flee_dir * 85.0 * delta
		_sprite.modulate.a = maxf(0.0, 1.0 - _flee_timer / 0.7)
		if _flee_timer >= 0.7:
			queue_free()
		return

	_age += delta
	_check_player_alert()
	_step_movement(delta)

	if _age >= Config.CRITTER_DESPAWN_SEC and _is_offscreen():
		queue_free()


func flee_from(threat_pos: Vector2) -> void:
	if is_fleeing:
		return
	is_fleeing = true
	var away: Vector2 = (global_position - threat_pos).normalized()
	if away.length_squared() < 0.01:
		away = Vector2(0.0, -1.0)
	_flee_dir = (away + Vector2(0.0, -0.4)).normalized()


func _on_tree_shaken(tree_id: String) -> void:
	if not host_tree_id.is_empty() and tree_id == host_tree_id:
		flee_from(global_position + Vector2(0.0, 12.0))


func _check_player_alert() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Player = players[0] as Player
	if p == null:
		return
	var radius: float = def.alert_radius_px * (0.5 if p.is_sneaking else 1.0)
	if global_position.distance_to(p.global_position) <= radius:
		flee_from(p.global_position)


func _step_movement(delta: float) -> void:
	match def.move_style:
		"sit":
			return
		"flutter":
			_age += 0.0
			var offset := Vector2(cos(_age * 1.9) * 14.0, sin(_age * 2.7) * 9.0)
			global_position = Vector2(round(anchor_pos.x + offset.x), round(anchor_pos.y + offset.y))
		"hover":
			var offset := Vector2(cos(_age * 1.4) * 18.0, sin(_age * 3.1) * 6.0)
			global_position = Vector2(round(anchor_pos.x + offset.x), round(anchor_pos.y + offset.y))
		"skate":
			_move_timer -= delta
			if _move_timer <= 0.0:
				_move_timer = randf_range(0.8, 1.8)
				var target: Vector2 = anchor_pos + Vector2(randf_range(-20.0, 20.0), randf_range(-14.0, 14.0))
				_move_dir = (target - global_position).normalized()
			global_position += _move_dir * 22.0 * delta
		"hop":
			_move_timer -= delta
			if _move_timer <= 0.0:
				_move_timer = randf_range(1.2, 2.6)
				var hop_vec := Vector2(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
				var cand: Vector2 = anchor_pos + hop_vec
				global_position = Vector2(round(cand.x), round(cand.y))


func _is_offscreen() -> bool:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return true
	var p: Node2D = players[0] as Node2D
	return p == null or global_position.distance_to(p.global_position) > float(Config.VIEW_W) * 0.65
