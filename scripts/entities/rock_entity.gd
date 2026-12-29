class_name RockEntity
extends StaticBody2D
## Breakable rock prop (16x20, footprint-only Layer 1 collision, 2 pickaxe hits -> 2 stone).

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var entity_id: String = ""
var tile_pos: Vector2i = Vector2i.ZERO
var hp: int = Config.ROCK_HITS
var is_broken: bool = false


func _ready() -> void:
	add_to_group("y_sorted_entity")
	add_to_group("rock")
	collision_layer = 1 << (Config.LAYER_TERRAIN - 1)
	collision_mask = 0


func setup(tile: Vector2i) -> void:
	tile_pos = tile
	entity_id = "rock_%d_%d" % [tile.x, tile.y]
	hp = Config.ROCK_HITS
	is_broken = false

	var origin: Vector2 = GridUtil.tile_to_world_origin(tile)
	global_position = Vector2(origin.x + 8.0, origin.y + 15.0)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(12.0, 9.0)
	collision_shape.shape = shape
	collision_shape.position = Vector2(0.0, -4.5)

	sprite.texture = Art.get_texture("rock")
	sprite.centered = false
	sprite.position = Vector2(-8.0, -19.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_broken(broken: bool) -> void:
	is_broken = broken
	visible = not broken
	collision_shape.disabled = broken
