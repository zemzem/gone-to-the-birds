class_name TreeEntity
extends StaticBody2D
## Leaf or Fruit tree entity (Section 2.3, 4.4, 9).
## 1-tile trunk footprint collision on Layer 1, Y-sort at trunk south-centre,
## 45% canopy alpha fade, and E-to-Shake dropping seasonal fruit or daily leaf-tree loot.

const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")
const GroundItemScene = preload("res://scenes/ground_item.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var entity_id: String = ""
var tile_pos: Vector2i = Vector2i.ZERO
var is_fruit: bool = false
var is_blossom: bool = false
var fruit_count: int = Config.TREE_MAX_FRUIT
var is_stump: bool = false
var is_removed: bool = false
var regrow_days: int = 0
var rolled_today: bool = false
var hp: int = Config.TREE_LEAF_HITS

var _wobble_timer: float = 0.0
var _base_sprite_pos: Vector2 = Vector2(-24.0, -62.0)
var _shake_area: Area2D = null


func _ready() -> void:
	add_to_group("y_sorted_entity")
	add_to_group("tree")
	collision_layer = 1 << (Config.LAYER_TERRAIN - 1)
	collision_mask = 0
	EventBus.season_changed.connect(_on_season_changed)


func setup(tile: Vector2i, fruit: bool, blossom: bool = false) -> void:
	tile_pos = tile
	entity_id = "tree_%d_%d" % [tile.x, tile.y]
	is_fruit = fruit
	is_blossom = blossom
	fruit_count = Config.TREE_MAX_FRUIT if fruit else 0
	is_stump = false
	is_removed = false
	hp = Config.TREE_LEAF_HITS

	var origin: Vector2 = GridUtil.tile_to_world_origin(tile)
	global_position = Vector2(origin.x + 8.0, origin.y + 16.0)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(14.0, 12.0)
	collision_shape.shape = shape
	collision_shape.position = Vector2(0.0, -6.0)

	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_shake_area = SimpleInteractableScript.new()
	_shake_area.position = Vector2(0.0, -6.0)
	_shake_area.call("setup", "Shake", _on_shake, Vector2(20.0, 18.0), 0)
	add_child(_shake_area)

	_refresh_visual()


func _process(delta: float) -> void:
	if is_removed:
		return
	if _wobble_timer > 0.0:
		_wobble_timer = maxf(0.0, _wobble_timer - delta)
		var amp: float = 2.0 * (_wobble_timer / Config.TREE_WOBBLE_SEC)
		sprite.position = _base_sprite_pos + Vector2(round(sin(_wobble_timer * 48.0) * amp), 0.0)
		if _wobble_timer <= 0.0:
			sprite.position = _base_sprite_pos
	_update_canopy_fade()


func trigger_wobble() -> void:
	_wobble_timer = Config.TREE_WOBBLE_SEC
	_spawn_leaf_burst()


func _on_shake(_player: Node) -> void:
	if is_stump or is_removed:
		return
	trigger_wobble()
	AudioManager.play("shake")
	EventBus.tree_shaken.emit(entity_id)

	if is_fruit:
		if fruit_count > 0:
			var fruit_id: String = _seasonal_fruit_id()
			var offsets: Array[Vector2] = [Vector2(-14.0, 8.0), Vector2(14.0, 8.0), Vector2(0.0, 14.0)]
			for i: int in range(fruit_count):
				_drop_item(fruit_id, 1, global_position + offsets[i % offsets.size()], 0)
			fruit_count = 0
			_refresh_visual()
	elif not rolled_today:
		rolled_today = true
		var roll: float = randf()
		if roll < 0.30:
			_drop_item("stick", 1, global_position + Vector2(randf_range(-14.0, 14.0), 10.0), 0)
		elif roll < 0.40:
			var coins_n: int = randi_range(10, 30)
			_drop_item("", 1, global_position + Vector2(randf_range(-14.0, 14.0), 10.0), coins_n)
		elif roll < 0.45:
			Inventory.emit_toast("A startled critter darted out of the leaves!", "")


func _drop_item(item_id: String, count: int, land_pos: Vector2, coin_amt: int) -> void:
	var gi: GroundItem = GroundItemScene.instantiate() as GroundItem
	get_parent().add_child(gi)
	gi.setup(item_id, count, global_position + Vector2(0.0, -28.0), land_pos, coin_amt, false)


func _spawn_leaf_burst() -> void:
	var pal: Dictionary = Config.get_island_palette(GameClock.current_season)
	var p := CPUParticles2D.new()
	p.position = Vector2(0.0, -34.0)
	p.emitting = true
	p.one_shot = true
	p.amount = 5
	p.lifetime = 0.55
	p.explosiveness = 0.85
	p.direction = Vector2(0.0, 1.0)
	p.spread = 70.0
	p.initial_velocity_min = 16.0
	p.initial_velocity_max = 32.0
	p.gravity = Vector2(0.0, 48.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	p.color = pal["canopy_top"] as Color
	add_child(p)
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _seasonal_fruit_id() -> String:
	match GameClock.current_season:
		"summer":
			return "peach"
		"fall":
			return "apple"
		"winter":
			return "citrus"
		_:
			return "cherry"


func refresh_visual() -> void:
	_refresh_visual()


func _refresh_visual() -> void:
	visible = not is_removed
	collision_shape.disabled = is_removed
	if _shake_area != null:
		_shake_area.visible = not is_stump and not is_removed
		_shake_area.monitorable = not is_stump and not is_removed
	if is_removed:
		return
	if is_stump:
		sprite.texture = Art.get_texture("stump")
		_base_sprite_pos = Vector2(-8.0, -11.0)
	elif is_fruit:
		sprite.texture = Art.get_texture("tree_fruit", str(fruit_count))
		_base_sprite_pos = Vector2(-24.0, -62.0)
	else:
		var variant: String = "blossom" if is_blossom else ""
		sprite.texture = Art.get_texture("tree_leaf", variant)
		_base_sprite_pos = Vector2(-24.0, -62.0)
	sprite.position = _base_sprite_pos


func _update_canopy_fade() -> void:
	if is_stump or sprite.texture == null:
		sprite.modulate.a = 1.0
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node2D = players[0] as Node2D
	if p == null:
		return
	var spr_rect := Rect2(
		global_position + _base_sprite_pos,
		Vector2(float(sprite.texture.get_width()), float(sprite.texture.get_height()))
	)
	var behind: bool = p.global_position.y < global_position.y and spr_rect.has_point(p.global_position)
	sprite.modulate.a = Config.TALL_SPRITE_FADE_ALPHA if behind else 1.0


func _on_season_changed(_season: String) -> void:
	_refresh_visual()


func serialize_state() -> Dictionary:
	return {
		"id": entity_id,
		"tile": [tile_pos.x, tile_pos.y],
		"is_fruit": is_fruit,
		"fruit_count": fruit_count,
		"is_stump": is_stump,
		"is_removed": is_removed,
		"regrow_days": regrow_days,
		"rolled_today": rolled_today,
		"hp": hp,
	}


func apply_state(data: Dictionary) -> void:
	fruit_count = int(data.get("fruit_count", fruit_count))
	is_stump = bool(data.get("is_stump", false))
	is_removed = bool(data.get("is_removed", false))
	regrow_days = int(data.get("regrow_days", 0))
	rolled_today = bool(data.get("rolled_today", false))
	hp = int(data.get("hp", Config.TREE_LEAF_HITS))
	_refresh_visual()
