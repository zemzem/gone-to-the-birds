class_name BushEntity
extends StaticBody2D
## Solid decorative bush prop (16x18, footprint-only collision, seasonal tint swap).

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var tile_pos: Vector2i = Vector2i.ZERO


func _ready() -> void:
	add_to_group("y_sorted_entity")
	add_to_group("bush")
	collision_layer = 1 << (Config.LAYER_TERRAIN - 1)
	collision_mask = 0
	EventBus.season_changed.connect(_on_season_changed)


func setup(tile: Vector2i) -> void:
	tile_pos = tile
	var origin: Vector2 = GridUtil.tile_to_world_origin(tile)
	global_position = Vector2(origin.x + 8.0, origin.y + 15.0)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(14.0, 9.0)
	collision_shape.shape = shape
	collision_shape.position = Vector2(0.0, -4.5)

	sprite.centered = false
	sprite.position = Vector2(-8.0, -17.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_refresh()


func _refresh() -> void:
	sprite.texture = Art.get_texture("bush")


func _on_season_changed(_season: String) -> void:
	_refresh()
