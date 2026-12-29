extends Node2D
## Helper sprite node for P0 Test Sheet & self-check items.
## Exposes exact footprint rectangle and Y-sort line in world space for the F3 overlay.

var art_key: String = ""
var art_variant: String = ""
var footprint_local: Rect2 = Rect2()
var sort_y_local: float = -1.0

var _sprite: Sprite2D


func setup(key: String, variant: String = "") -> void:
	art_key = key
	art_variant = variant
	add_to_group("debug_footprint")

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	refresh_texture()


func refresh_texture() -> void:
	var tex: Texture2D = Art.get_texture(art_key, art_variant)
	_sprite.texture = tex
	var meta: Dictionary = Art.get_metadata(art_key)
	var fp_i: Rect2i = meta.get("footprint", Rect2i()) as Rect2i
	footprint_local = Rect2(fp_i.position, fp_i.size)
	sort_y_local = float(meta.get("sort_y", -1))


func get_debug_footprint() -> Rect2:
	if footprint_local.size.x <= 0.0 or footprint_local.size.y <= 0.0:
		return Rect2()
	return Rect2(global_position + footprint_local.position, footprint_local.size)


func get_debug_sort_line() -> PackedVector2Array:
	if sort_y_local < 0.0 or _sprite.texture == null:
		return PackedVector2Array()
	var w: float = float(_sprite.texture.get_width())
	var y: float = global_position.y + sort_y_local
	return PackedVector2Array([
		Vector2(global_position.x, y),
		Vector2(global_position.x + w, y),
	])
