class_name ArtCritters
extends RefCounted
## Generates sprites & icons for all 8 critters, 4 fish, fishing bobber, and HUD icons.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")


static func generate(key: String) -> Texture2D:
	match key:
		"critter_meadow_butterfly":
			return _draw_wing_critter(Color("#F5D55B"), Color("#E89238"))
		"critter_grasshopper":
			return _draw_bug(Color("#73B848"), Color("#4D852D"))
		"critter_bark_beetle":
			return _draw_bug(Color("#5C3D2E"), Color("#8C624A"))
		"critter_firefly":
			return _draw_bug(Color("#363D4A"), Color("#FFF078"))
		"critter_pond_skater":
			return _draw_bug(Color("#46556B"), Color("#8FA4BD"))
		"critter_dragonfly":
			return _draw_wing_critter(Color("#59B8E8"), Color("#B8EAFF"))
		"critter_cricket":
			return _draw_bug(Color("#6B5342"), Color("#9E7D63"))
		"critter_snow_moth":
			return _draw_wing_critter(Color("#EBF4FA"), Color("#B8D4E8"))
		"fish_shore_minnow":
			return _draw_fish(Color("#8FB8D9"), Color("#DCEAF5"))
		"fish_pond_carp":
			return _draw_fish(Color("#D98245"), Color("#F2C278"))
		"fish_silver_darter":
			return _draw_fish(Color("#C9D6E3"), Color("#FFFFFF"))
		"fish_night_eel":
			return _draw_eel()
		"bobber":
			return _draw_bobber()
		"icon_sun":
			return _draw_icon_sun()
		"icon_rain":
			return _draw_icon_rain()
		"icon_snow":
			return _draw_icon_snow()
		"icon_heart_full":
			return _draw_heart(Color("#E04A5A"))
		"icon_heart_empty":
			return _draw_heart(Color("#B5A894"))
		"icon_coin":
			return _draw_coin()

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


static func _draw_wing_critter(wing_col: Color, accent: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(2, 4, 5, 6, wing_col)
	c.fill_rect(9, 4, 5, 6, wing_col)
	c.fill_rect(3, 6, 3, 2, accent)
	c.fill_rect(10, 6, 3, 2, accent)
	c.fill_rect(7, 4, 2, 8, Config.PALETTE_OUTLINE)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_bug(body_col: Color, accent: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_ellipse(8.0, 8.5, 4.5, 3.0, body_col)
	c.fill_rect(9, 7, 3, 3, accent)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_fish(body_col: Color, belly_col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_ellipse(9.0, 8.0, 5.0, 3.2, body_col)
	c.fill_rect(6, 9, 6, 2, belly_col)
	c.fill_rect(2, 6, 3, 5, body_col.darkened(0.15))
	c.set_px(12, 7, Config.PALETTE_OUTLINE)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_eel() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var col: Color = Color("#3F4D6B")
	c.fill_rect(2, 9, 5, 3, col)
	c.fill_rect(6, 7, 5, 3, col)
	c.fill_rect(10, 6, 4, 3, col.lightened(0.12))
	c.set_px(12, 7, Color("#F5E27A"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_bobber() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(8, 8)
	c.fill_rect(2, 1, 4, 3, Color("#E04A4A"))
	c.fill_rect(2, 4, 4, 3, Color("#F4F5F7"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_icon_sun() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(12, 12)
	c.fill_ellipse(6.0, 6.0, 3.2, 3.2, Color("#F5C842"))
	for pt: Vector2i in [Vector2i(5, 1), Vector2i(5, 10), Vector2i(1, 5), Vector2i(10, 5)]:
		c.fill_rect(pt.x, pt.y, 2, 1, Color("#F5C842"))
	return c.to_texture()


static func _draw_icon_rain() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(12, 12)
	c.fill_ellipse(6.0, 4.0, 4.2, 2.5, Color("#9EAAB8"))
	c.fill_rect(3, 8, 1, 3, Color("#5AA2DB"))
	c.fill_rect(6, 8, 1, 3, Color("#5AA2DB"))
	c.fill_rect(9, 8, 1, 3, Color("#5AA2DB"))
	return c.to_texture()


static func _draw_icon_snow() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(12, 12)
	c.draw_vline(6, 2, 8, Color("#EBF6FC"))
	c.draw_hline(2, 6, 8, Color("#EBF6FC"))
	return c.to_texture()


static func _draw_heart(col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(10, 10)
	c.fill_rect(2, 2, 2, 3, col)
	c.fill_rect(6, 2, 2, 3, col)
	c.fill_rect(3, 3, 4, 4, col)
	c.fill_rect(4, 7, 2, 1, col)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_coin() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(10, 10)
	c.fill_ellipse(5.0, 5.0, 3.5, 3.5, Color("#F2C249"))
	c.fill_rect(4, 3, 2, 4, Color("#FFF0A6"))
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()
