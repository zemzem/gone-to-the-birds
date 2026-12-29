class_name FlowerEntity
extends Node2D
## Walkable decorative flower (8x8) anchoring meadow butterflies (Section 9 & 11).

var tile_pos: Vector2i = Vector2i.ZERO


func setup(tile: Vector2i, variant: String = "") -> void:
	tile_pos = tile
	add_to_group("flower")
	var center: Vector2 = GridUtil.tile_to_world_center(tile)
	global_position = Vector2(round(center.x), round(center.y + 2.0))

	var spr := Sprite2D.new()
	spr.texture = Art.get_texture("flower", variant)
	spr.centered = false
	spr.position = Vector2(-4.0, -7.0)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(spr)
