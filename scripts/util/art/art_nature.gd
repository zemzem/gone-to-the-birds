class_name ArtNature
extends RefCounted
## Generates oblique trees (leaf & fruit), stumps, rocks, bushes, flowers, forage, and shells.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")


static func generate(key: String, variant: String, season: String) -> Texture2D:
	var pal: Dictionary = Config.get_island_palette(season)
	match key:
		"tree_leaf":
			return _draw_tree(pal, false, 0, season == "spring" and variant == "blossom", season)
		"tree_fruit":
			var count: int = int(variant) if variant.is_valid_int() else 3
			return _draw_tree(pal, true, clampi(count, 0, 3), false, season)
		"stump":
			return _draw_stump(pal)
		"rock":
			return _draw_rock(pal)
		"bush":
			return _draw_bush(pal)
		"flower":
			return _draw_flower(variant)
		"forage_herb":
			return _draw_small_forage(Color("#4D9E56"), Color("#8CE08B"))
		"forage_berry":
			return _draw_small_forage(Color("#C93B5B"), Color("#569648"))
		"forage_mushroom":
			return _draw_mushroom()
		"forage_pinecone":
			return _draw_small_forage(Color("#7A5236"), Color("#A87954"))
		"shell_spiral":
			return _draw_shell(Color("#F0C8D4"), true)
		"shell_flat":
			return _draw_shell(Color("#E8DFC8"), false)

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


static func _draw_tree(
	pal: Dictionary,
	is_fruit: bool,
	fruit_count: int,
	has_blossoms: bool,
	season: String
) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(48, 64)
	var wood: Color = pal["wood"] as Color
	var top_col: Color = (pal["canopy_fruit_top"] if is_fruit else pal["canopy_top"]) as Color
	var front_col: Color = (pal["canopy_fruit_front"] if is_fruit else pal["canopy_front"]) as Color

	c.draw_shadow(24.0, 58.0, 14.0, 5.0)
	c.fill_rect(18, 42, 12, 20, wood)
	c.fill_rect(20, 42, 4, 18, wood.lightened(0.12))
	c.fill_rect(18, 60, 12, 2, Config.PALETTE_CONTACT)
	c.stroke_rect(18, 42, 12, 20, Config.PALETTE_OUTLINE)

	c.fill_ellipse(24.0, 26.0, 21.0, 18.0, front_col)
	c.fill_ellipse(24.0, 19.0, 20.0, 15.0, top_col)
	c.fill_ellipse(20.0, 15.0, 12.0, 8.0, top_col.lightened(0.12))

	if has_blossoms:
		var bl: Color = pal["blossom"] as Color
		for pt: Vector2i in [
			Vector2i(14, 14), Vector2i(28, 12), Vector2i(19, 24),
			Vector2i(33, 21), Vector2i(24, 18),
		]:
			c.fill_rect(pt.x, pt.y, 3, 2, bl)

	if is_fruit and fruit_count > 0:
		var fcol: Color = _fruit_color_for_season(season)
		var spots: Array[Vector2i] = [Vector2i(15, 22), Vector2i(29, 18), Vector2i(22, 30)]
		for i: int in range(fruit_count):
			var sp: Vector2i = spots[i]
			c.fill_rect(sp.x, sp.y, 4, 4, fcol)
			c.set_px(sp.x + 1, sp.y + 1, fcol.lightened(0.3))

	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _fruit_color_for_season(season: String) -> Color:
	match season:
		"summer":
			return Color("#F5A678")
		"fall":
			return Color("#D64238")
		"winter":
			return Color("#F2AE30")
		_:
			return Color("#E03E52")


static func _draw_stump(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 12)
	var wood: Color = pal["wood"] as Color
	c.draw_oblique_cylinder(8, 4, 6, 5, wood.lightened(0.26), wood)
	c.fill_ellipse(8.0, 4.0, 3.0, 1.5, wood.lightened(0.1))
	return c.to_texture()


static func _draw_rock(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 20)
	var face: Color = pal["cliff_face"] as Color
	var side: Color = pal["cliff_side"] as Color
	c.draw_oblique_cylinder(8, 8, 6, 8, face.lightened(0.1), side)
	return c.to_texture()


static func _draw_bush(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 18)
	c.draw_shadow(8.0, 15.0, 6.5, 2.5)
	c.fill_ellipse(8.0, 10.0, 7.0, 6.0, pal["canopy_front"] as Color)
	c.fill_ellipse(8.0, 7.0, 6.5, 4.5, pal["canopy_top"] as Color)
	c.fill_rect(4, 15, 8, 2, Config.PALETTE_CONTACT)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_flower(variant: String) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(8, 8)
	var petal: Color = Color("#F5D55B")
	if variant == "pink":
		petal = Color("#F288A8")
	elif variant == "blue":
		petal = Color("#7BB8F2")
	c.fill_rect(3, 5, 2, 3, Color("#4D8C39"))
	c.fill_rect(2, 2, 4, 4, petal)
	c.fill_rect(3, 3, 2, 2, Color("#FFF7D6"))
	return c.to_texture()


static func _draw_small_forage(primary: Color, accent: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(10, 10)
	c.draw_shadow(5.0, 8.5, 3.5, 1.2)
	c.fill_rect(3, 3, 4, 5, primary)
	c.fill_rect(2, 4, 6, 3, primary)
	c.fill_rect(4, 2, 2, 2, accent)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_mushroom() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(10, 10)
	c.draw_shadow(5.0, 8.5, 3.5, 1.2)
	c.fill_rect(4, 5, 2, 4, Color("#EFE5D2"))
	c.fill_ellipse(5.0, 4.0, 3.5, 2.2, Color("#C9483B"))
	c.set_px(4, 3, Color("#FFF4E6"))
	c.set_px(6, 4, Color("#FFF4E6"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_shell(col: Color, spiral: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(10, 10)
	c.draw_shadow(5.0, 8.0, 3.5, 1.4)
	c.fill_ellipse(5.0, 5.5, 3.5, 2.5, col)
	if spiral:
		c.draw_hline(3, 5, 4, col.darkened(0.28))
		c.set_px(6, 4, col.darkened(0.28))
	else:
		c.draw_vline(5, 4, 3, col.darkened(0.22))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()
