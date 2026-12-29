class_name HouseEntity
extends StaticBody2D
## Island Nest-House (5x3 footprint, height 2 -> 80x80 px, Section 2.3 & 13).
## Supports 45% roof alpha fade when player walks north, dusk-to-dawn glowing windows,
## and centred door interaction entering the shared 12x9 interior scene.

const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var owner_id: String = "uncle"
var art_key: String = "house_uncle"
var lot_tile: Vector2i = Vector2i.ZERO
var return_tile: Vector2i = Vector2i.ZERO
var _is_night_glow: bool = false


func _ready() -> void:
	add_to_group("y_sorted_entity")
	add_to_group("house")
	collision_layer = 1 << (Config.LAYER_TERRAIN - 1)
	collision_mask = 0
	EventBus.hour_changed.connect(_on_hour_changed)


func setup(p_owner_id: String, p_art_key: String, p_lot_tile: Vector2i) -> void:
	owner_id = p_owner_id
	art_key = p_art_key
	lot_tile = p_lot_tile
	return_tile = Vector2i(p_lot_tile.x + 2, p_lot_tile.y + 3)

	var tl: Vector2 = GridUtil.tile_to_world_origin(p_lot_tile)
	# 5x3 tiles = 80x48 footprint; origin sits at bottom-centre of footprint
	global_position = Vector2(tl.x + 40.0, tl.y + 48.0)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(80.0, 48.0)
	collision_shape.shape = shape
	collision_shape.position = Vector2(0.0, -24.0)

	sprite.centered = false
	sprite.position = Vector2(-40.0, -80.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var door_area: Area2D = SimpleInteractableScript.new()
	door_area.position = Vector2(0.0, 4.0)
	door_area.call("setup", "Enter", _on_enter_door, Vector2(20.0, 14.0), 0)
	add_child(door_area)

	_refresh_window_glow()


func _process(_delta: float) -> void:
	if sprite.texture == null:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node2D = players[0] as Node2D
	if p == null:
		return
	var spr_rect := Rect2(global_position + sprite.position, Vector2(80.0, 80.0))
	var behind: bool = p.global_position.y < global_position.y and spr_rect.has_point(p.global_position)
	sprite.modulate.a = Config.TALL_SPRITE_FADE_ALPHA if behind else 1.0


func _on_hour_changed(_h: int) -> void:
	_refresh_window_glow()


func _refresh_window_glow() -> void:
	_is_night_glow = GameClock.is_dusk_or_night()
	sprite.texture = Art.get_texture(art_key, "night" if _is_night_glow else "")


func is_window_lit() -> bool:
	return _is_night_glow


func _on_enter_door(p: Node) -> void:
	var hr: int = int(GameClock.get_date_dict()["hour"])
	if owner_id != "uncle" and (hr < 8 or hr >= 21):
		Game.show_dialogue("Door", ["Still tucked in their nest... (Open 08:00 - 21:00)"], [], p as Player)
		return
	AudioManager.play("door")
	Game.interior_owner_id = owner_id
	Game.interior_return_area = "bird_island"
	Game.interior_return_tile = return_tile
	var area_id: String = "uncle_nest_interior" if owner_id == "uncle" else "npc_house_interior"
	Game.request_area_transition("res://scenes/interior.tscn", area_id, Vector2i(5, 7), "up")
