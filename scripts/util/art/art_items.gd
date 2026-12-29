class_name ArtItems
extends RefCounted
## Generates 16x16 icons & sprites for tools, seeds, crops (4 stages), fruits, and materials.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")


static func generate(key: String, variant: String) -> Texture2D:
	match key:
		"tool_hoe":
			return _draw_tool_handle(Color("#9DA7B3"), "hoe")
		"tool_watering_can":
			return _draw_watering_can()
		"tool_axe":
			return _draw_tool_handle(Color("#B2BCC7"), "axe")
		"tool_pickaxe":
			return _draw_tool_handle(Color("#8E98A6"), "pickaxe")
		"tool_net":
			return _draw_net()
		"tool_fishing_rod":
			return _draw_fishing_rod()
		"seed_turnip":
			return _draw_seed_packet(Color("#E892B8"))
		"seed_bean":
			return _draw_seed_packet(Color("#69B55C"))
		"seed_pumpkin":
			return _draw_seed_packet(Color("#E38632"))
		"crop_turnip":
			return _draw_crop_stage(Color("#F2EBF5"), Color("#C974B8"), variant)
		"crop_bean":
			return _draw_crop_stage(Color("#5EAD4E"), Color("#8CE077"), variant)
		"crop_pumpkin":
			return _draw_crop_stage(Color("#E8852C"), Color("#B85C16"), variant)
		"fruit_cherry":
			return _draw_fruit(Color("#E03E52"), true)
		"fruit_peach":
			return _draw_fruit(Color("#F5A678"), false)
		"fruit_apple":
			return _draw_fruit(Color("#D64238"), false)
		"fruit_citrus":
			return _draw_fruit(Color("#F2AE30"), false)
		"mat_wood":
			return _draw_material_wood()
		"mat_stick":
			return _draw_material_stick()
		"mat_stone":
			return _draw_material_stone()
		"coin_pouch":
			return _draw_coin_pouch()

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


static func _draw_tool_handle(head_col: Color, kind: String) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var wood: Color = Config.PALETTE_ISLAND_BASE["wood"] as Color
	for i: int in range(9):
		c.fill_rect(3 + i, 12 - i, 2, 2, wood)
	if kind == "hoe":
		c.fill_rect(9, 2, 5, 3, head_col)
		c.fill_rect(12, 5, 2, 3, head_col.darkened(0.15))
	elif kind == "axe":
		c.fill_rect(8, 2, 5, 6, head_col)
		c.fill_rect(12, 3, 2, 4, head_col.lightened(0.2))
	elif kind == "pickaxe":
		c.fill_rect(7, 2, 7, 2, head_col)
		c.fill_rect(12, 4, 2, 4, head_col.darkened(0.12))
		c.fill_rect(6, 3, 2, 2, head_col.darkened(0.12))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_watering_can() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.draw_oblique_box(4, 5, 8, 3, 7, Color("#7BB3D9"), Color("#548AB5"), false)
	c.fill_rect(11, 7, 3, 2, Color("#548AB5"))
	c.fill_rect(2, 6, 2, 5, Color("#406E94"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_net() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var wood: Color = Config.PALETTE_ISLAND_BASE["wood"] as Color
	for i: int in range(6):
		c.fill_rect(3 + i, 12 - i, 2, 2, wood)
	c.fill_ellipse(11.0, 5.0, 3.5, 3.0, Color("#EEF4F7"))
	c.stroke_ellipse(11.0, 5.0, 3.5, 3.0, Color("#9EAAB5"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_fishing_rod() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var wood: Color = Config.PALETTE_ISLAND_BASE["wood"] as Color
	for i: int in range(10):
		c.fill_rect(2 + i, 13 - i, 2, 1, wood)
	c.draw_vline(12, 4, 8, Color("#DCE6F0"))
	c.fill_rect(11, 11, 3, 3, Color("#E04A4A"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_seed_packet(badge_col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(3, 2, 10, 12, Color("#EFE2C4"))
	c.fill_rect(5, 5, 6, 6, badge_col)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_crop_stage(primary: Color, accent: Color, variant: String) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var leaf: Color = Color("#599E44")
	if variant == "0":
		c.fill_ellipse(8.0, 11.0, 4.0, 2.0, Color("#7A593B"))
		c.set_px(7, 10, Color("#E3D3B3"))
		c.set_px(9, 11, Color("#E3D3B3"))
	elif variant == "1":
		c.fill_rect(7, 9, 2, 5, leaf)
		c.fill_rect(5, 7, 3, 2, leaf.lightened(0.15))
		c.fill_rect(8, 7, 3, 2, leaf.lightened(0.15))
	elif variant == "2":
		c.fill_ellipse(8.0, 10.0, 5.5, 4.0, leaf)
		c.fill_ellipse(8.0, 8.0, 4.5, 3.0, leaf.lightened(0.15))
	else:
		c.fill_rect(6, 2, 4, 4, leaf.lightened(0.1))
		c.fill_ellipse(8.0, 10.0, 5.0, 4.2, primary)
		c.fill_rect(5, 8, 6, 2, accent)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_fruit(col: Color, twin: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(7, 2, 2, 4, Color("#599E44"))
	if twin:
		c.fill_ellipse(6.0, 10.0, 3.0, 3.0, col)
		c.fill_ellipse(10.0, 11.0, 3.0, 3.0, col)
	else:
		c.fill_ellipse(8.0, 9.5, 4.5, 4.2, col)
		c.set_px(6, 7, col.lightened(0.35))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_material_wood() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var wood: Color = Config.PALETTE_ISLAND_BASE["wood"] as Color
	c.draw_oblique_box(2, 5, 12, 4, 5, wood.lightened(0.15), wood, true)
	return c.to_texture()


static func _draw_material_stick() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var wood: Color = Config.PALETTE_ISLAND_BASE["wood"] as Color
	for i: int in range(8):
		c.fill_rect(3 + i, 11 - i, 2, 2, wood)
	c.fill_rect(8, 5, 3, 2, wood.lightened(0.12))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_material_stone() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.draw_oblique_cylinder(8, 7, 5, 5, Color("#B0A99B"), Color("#8A8376"))
	return c.to_texture()


static func _draw_coin_pouch() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_ellipse(8.0, 10.0, 4.5, 4.0, Color("#C9A25B"))
	c.fill_rect(6, 4, 4, 3, Color("#E3C264"))
	c.draw_hline(6, 6, 4, Color("#D14B4B"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()
