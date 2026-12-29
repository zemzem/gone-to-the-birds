class_name ObliqueProp
extends StaticBody2D
## Reusable oblique standing prop/building (Section 2.1/2.5).
## Positions origin at south-centre sort line and builds footprint-only Layer 1 collision
## automatically from Art.get_metadata(art_key).

var art_key: String = ""
var art_variant: String = ""
var sprite: Sprite2D = null
var collision_shape: CollisionShape2D = null
var _sort_offset_y: float = 0.0
var _fade_on_overlap: bool = false


func setup(
	key: String,
	world_footprint_top_left: Vector2,
	variant: String = "",
	solid: bool = true,
	fade_when_behind: bool = false
) -> void:
	art_key = key
	art_variant = variant
	_fade_on_overlap = fade_when_behind
	add_to_group("y_sorted_entity")
	collision_layer = (1 << (Config.LAYER_TERRAIN - 1)) if solid else 0
	collision_mask = 0

	var tex: Texture2D = Art.get_texture(key, variant)
	var meta: Dictionary = Art.get_metadata(key)
	var fp: Rect2i = meta.get("footprint", Rect2i()) as Rect2i
	var tw: int = tex.get_width()
	var th: int = tex.get_height()
	var sort_y: int = int(meta.get("sort_y", th))
	if sort_y < 0:
		sort_y = th

	# Place node origin at bottom-centre of footprint (Y-sort line)
	var fp_w: int = fp.size.x if fp.size.x > 0 else tw
	var fp_h: int = fp.size.y if fp.size.y > 0 else th
	var fp_x: int = fp.position.x if fp.size.x > 0 else 0
	var fp_y: int = fp.position.y if fp.size.y > 0 else 0

	var origin_x: float = world_footprint_top_left.x + float(fp_w) * 0.5
	var origin_y: float = world_footprint_top_left.y + float(fp_h)
	global_position = Vector2(round(origin_x), round(origin_y))
	_sort_offset_y = float(sort_y)

	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(
		-float(fp_x) - float(fp_w) * 0.5,
		-float(fp_y) - float(fp_h)
	)
	add_child(sprite)

	if solid and fp_w > 0 and fp_h > 0:
		collision_shape = CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(float(fp_w), float(fp_h))
		collision_shape.shape = shape
		collision_shape.position = Vector2(0.0, -float(fp_h) * 0.5)
		add_child(collision_shape)


func _process(_delta: float) -> void:
	if not _fade_on_overlap or sprite == null or sprite.texture == null:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node2D = players[0] as Node2D
	if p == null:
		return
	var spr_rect := Rect2(
		global_position + sprite.position,
		Vector2(float(sprite.texture.get_width()), float(sprite.texture.get_height()))
	)
	var is_behind: bool = p.global_position.y < global_position.y and spr_rect.has_point(p.global_position)
	sprite.modulate.a = Config.TALL_SPRITE_FADE_ALPHA if is_behind else 1.0
