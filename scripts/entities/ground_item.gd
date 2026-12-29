class_name GroundItem
extends Area2D
## Collectible ground item with arc pop, bounce, idle bob, and 0.15 s zip pickup (Section 3 & 6).
## On Layer 4 (interactable) + Layer 5 (ground_item), priority 2 (highest).

const ARC_DURATION: float = 0.34
const ARC_HEIGHT: float = 14.0

var item_id: String = ""
var count: int = 1
var coin_amount: int = 0
var is_forage: bool = false
var priority: int = 2

var _sprite: Sprite2D = null
var _shadow: Sprite2D = null
var _start_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _arc_t: float = 1.0
var _bob_t: float = 0.0
var _collecting: bool = false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("ground_item")
	collision_layer = (1 << (Config.LAYER_INTERACTABLE - 1)) | (1 << (Config.LAYER_GROUND_ITEM - 1))
	collision_mask = 0
	monitoring = false
	monitorable = true


func setup(
	p_item_id: String,
	p_count: int,
	spawn_origin: Vector2,
	land_pos: Vector2,
	p_coin_amount: int = 0,
	p_is_forage: bool = false
) -> void:
	item_id = p_item_id
	count = maxi(1, p_count)
	coin_amount = p_coin_amount
	is_forage = p_is_forage
	_start_pos = spawn_origin
	_target_pos = Vector2(round(land_pos.x), round(land_pos.y))
	global_position = _start_pos
	_arc_t = 0.0 if spawn_origin.distance_squared_to(land_pos) > 4.0 else 1.0

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, 14.0)
	cs.shape = rect
	add_child(cs)

	var art_key: String = "coin_pouch"
	if coin_amount <= 0:
		var def: ItemDef = Db.get_item(item_id)
		art_key = def.art_key if def != null and not def.art_key.is_empty() else item_id

	_sprite = Sprite2D.new()
	_sprite.texture = Art.get_texture(art_key)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0.0, -5.0)
	add_child(_sprite)
	if _arc_t < 1.0:
		AudioManager.play("pop")


func _process(delta: float) -> void:
	if _collecting:
		return
	if _arc_t < 1.0:
		_arc_t = minf(1.0, _arc_t + delta / ARC_DURATION)
		var base: Vector2 = _start_pos.lerp(_target_pos, _arc_t)
		var arc_y: float = 0.0
		if _arc_t < 0.72:
			var u: float = _arc_t / 0.72
			arc_y = -sin(u * PI) * ARC_HEIGHT
		else:
			var u2: float = (_arc_t - 0.72) / 0.28
			arc_y = -sin(u2 * PI) * (ARC_HEIGHT * 0.28)
		global_position = Vector2(round(base.x), round(base.y))
		_sprite.position = Vector2(0.0, round(-5.0 + arc_y))
	else:
		_bob_t += delta
		var bob: float = round(sin(_bob_t * 3.5) * 1.2)
		_sprite.position = Vector2(0.0, -5.0 + bob)


func get_prompt() -> String:
	return "Pick up"


func interact(player: Node) -> void:
	if _collecting:
		return
	if coin_amount > 0:
		Inventory.add_coins(coin_amount)
		AudioManager.play("coin")
		_zip_to_player(player)
		return

	var leftover: int = Inventory.add_item(item_id, count, true)
	if leftover < count:
		count = leftover
		if is_forage:
			EventBus.forage_picked.emit(item_id)
		AudioManager.play("pickup")
		if count <= 0:
			_zip_to_player(player)


func _zip_to_player(player: Node) -> void:
	_collecting = true
	remove_from_group("interactable")
	remove_from_group("ground_item")
	if player is Node2D:
		var tw: Tween = create_tween()
		tw.tween_property(self, "global_position", (player as Node2D).global_position + Vector2(0.0, -10.0), Config.PICKUP_ZIP_SEC)
		tw.tween_callback(queue_free)
	else:
		queue_free()


func serialize_state() -> Dictionary:
	return {
		"item_id": item_id,
		"count": count,
		"coin_amount": coin_amount,
		"is_forage": is_forage,
		"pos": [_target_pos.x, _target_pos.y],
	}
