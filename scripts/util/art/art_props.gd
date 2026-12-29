class_name ArtProps
extends RefCounted
## Generates oblique village, city, farm, apartment, and house props & furniture (<295 lines).

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")


static func generate(key: String, season: String) -> Texture2D:
	var pal: Dictionary = Config.get_island_palette(season)
	var city: Dictionary = Config.PALETTE_CITY
	var wood: Color = pal["wood"] as Color

	match key:
		"notice_board":
			return _draw_notice_board(pal, wood)
		"market_stall":
			return _draw_market_stall(wood, city)
		"birdbath":
			return _draw_birdbath(pal)
		"shipping_crate":
			return _draw_crate(wood, true)
		"crate":
			return _draw_crate(wood, false)
		"mailbox":
			return _draw_mailbox(wood)
		"welcome_pack":
			return _draw_welcome_pack(pal["roof"] as Color)
		"lamp_post":
			return _draw_lamp_post(city)
		"bench":
			return _draw_bench(wood)
		"fountain":
			return _draw_fountain(city, pal)
		"fence_h":
			return _draw_fence(wood, true)
		"fence_v":
			return _draw_fence(wood, false)
		"barrel":
			return _draw_barrel(wood)
		"elevator_doors":
			return _draw_elevator_doors(city)
		"apt_window":
			return _draw_apt_window(city)
		"nest_bed":
			return _draw_nest_bed(wood)
		"apt_bed":
			return _draw_apt_bed(wood)
		"desk":
			return _draw_table(24, 20, wood.lightened(0.1))
		"table":
			return _draw_table(32, 24, wood)
		"sofa":
			return _draw_sofa()
		"kitchen_counter":
			return _draw_kitchen_counter(city)
		"fridge":
			return _draw_fridge(city)
		"dresser":
			return _draw_dresser(wood)
		"potted_plant":
			return _draw_potted_plant(pal)
		"rug":
			return _draw_rug()
		"chest":
			return _draw_chest(wood)
		"doormat":
			return _draw_doormat(wood)

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


static func _draw_notice_board(pal: Dictionary, wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 24)
	c.draw_shadow(8.0, 22.0, 6.0, 2.0)
	c.fill_rect(3, 14, 2, 9, wood.darkened(0.2))
	c.fill_rect(11, 14, 2, 9, wood.darkened(0.2))
	c.draw_oblique_box(1, 2, 14, 4, 12, wood.lightened(0.14), wood, true)
	c.fill_rect(3, 7, 4, 5, pal["ui_panel"] as Color)
	c.fill_rect(9, 8, 4, 4, Color("#E8D8A0"))
	return c.to_texture()


static func _draw_market_stall(wood: Color, city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(48, 32)
	var aw_a: Color = city["shop_awning_a"] as Color
	var aw_b: Color = city["shop_awning_b"] as Color
	c.draw_shadow(24.0, 30.0, 22.0, 3.0)
	c.draw_oblique_box(2, 14, 44, 6, 12, wood.lightened(0.15), wood, true)
	c.fill_rect(3, 6, 3, 10, wood.darkened(0.2))
	c.fill_rect(42, 6, 3, 10, wood.darkened(0.2))
	for i: int in range(6):
		var col: Color = aw_a if i % 2 == 0 else aw_b
		var sx: int = 1 + i * 7 + (i >> 1)
		c.fill_rect(sx, 1, 8, 7, col)
		c.fill_rect(sx, 8, 8, 3, col.darkened(0.15))
	c.stroke_rect(1, 1, 46, 10, Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_birdbath(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 24)
	var pav: Color = pal["paving"] as Color
	var stone_top: Color = pav.lightened(0.1)
	var stone_front: Color = pav.darkened(0.18)
	c.draw_oblique_cylinder(8, 17, 5, 4, stone_top, stone_front)
	c.fill_rect(6, 10, 4, 8, stone_front)
	c.draw_oblique_cylinder(8, 6, 7, 5, stone_top, stone_front)
	c.fill_ellipse(8.0, 6.0, 5.0, 2.5, pal["shallow"] as Color)
	return c.to_texture()


static func _draw_crate(wood: Color, shipping: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 20)
	c.draw_shadow(8.0, 18.0, 7.0, 2.0)
	c.draw_oblique_box(1, 2, 14, 7, 11, wood.lightened(0.14), wood, true)
	c.draw_hline(2, 13, 12, wood.darkened(0.22))
	if shipping:
		c.fill_rect(5, 11, 6, 4, Color("#E3C264"))
	return c.to_texture()


static func _draw_mailbox(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 20)
	c.draw_shadow(8.0, 18.0, 4.5, 1.8)
	c.fill_rect(7, 11, 2, 8, wood.darkened(0.18))
	c.draw_oblique_box(3, 3, 10, 4, 6, Color("#5682B5"), Color("#3D628C"), true)
	c.fill_rect(12, 4, 2, 4, Color("#D94A4A"))
	return c.to_texture()


static func _draw_welcome_pack(ribbon_col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.draw_shadow(8.0, 14.0, 6.0, 2.0)
	c.draw_oblique_box(2, 2, 12, 5, 8, Color("#E8C882"), Color("#C9A25B"), true)
	c.fill_rect(7, 3, 2, 11, ribbon_col)
	c.draw_hline(3, 5, 10, ribbon_col)
	return c.to_texture()


static func _draw_lamp_post(city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 32)
	var metal: Color = (city["asphalt"] as Color).darkened(0.35)
	c.draw_shadow(8.0, 30.0, 4.5, 1.8)
	c.fill_rect(7, 11, 2, 20, metal)
	c.fill_rect(5, 28, 6, 3, metal)
	c.draw_oblique_box(4, 2, 8, 3, 7, metal.lightened(0.15), Color("#FFE596"), true)
	return c.to_texture()


static func _draw_bench(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(32, 16)
	c.draw_shadow(16.0, 14.0, 14.0, 2.0)
	c.draw_oblique_box(2, 2, 28, 5, 4, wood.lightened(0.16), wood, true)
	c.fill_rect(4, 11, 3, 4, wood.darkened(0.28))
	c.fill_rect(25, 11, 3, 4, wood.darkened(0.28))
	return c.to_texture()


static func _draw_fountain(city: Dictionary, pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(32, 32)
	var ps: Color = city["plaza_stone"] as Color
	var st_top: Color = ps.lightened(0.12)
	var st_front: Color = ps.darkened(0.18)
	c.draw_oblique_cylinder(16, 16, 14, 9, st_top, st_front)
	c.fill_ellipse(16.0, 16.0, 11.0, 5.5, pal["shallow"] as Color)
	c.draw_oblique_cylinder(16, 7, 5, 8, st_top, st_front)
	c.fill_rect(15, 3, 2, 5, pal["foam"] as Color)
	return c.to_texture()


static func _draw_fence(wood: Color, horizontal: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	if horizontal:
		c.draw_oblique_box(0, 4, 16, 3, 9, wood.lightened(0.12), wood, true)
	else:
		c.draw_oblique_box(5, 0, 6, 4, 12, wood.lightened(0.12), wood, true)
	return c.to_texture()


static func _draw_barrel(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 20)
	c.draw_oblique_cylinder(8, 5, 6, 11, wood.lightened(0.18), wood)
	c.draw_hline(2, 9, 12, Color("#4D5259"))
	c.draw_hline(2, 14, 12, Color("#4D5259"))
	return c.to_texture()


static func _draw_elevator_doors(city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(32, 32)
	var metal: Color = city["elevator_metal"] as Color
	c.fill_rect(0, 0, 32, 32, metal.darkened(0.28))
	c.fill_rect(3, 6, 12, 24, metal)
	c.fill_rect(17, 6, 12, 24, metal)
	c.stroke_rect(3, 6, 12, 24, Config.PALETTE_OUTLINE)
	c.stroke_rect(17, 6, 12, 24, Config.PALETTE_OUTLINE)
	c.fill_rect(11, 1, 10, 4, Color("#242933"))
	c.fill_rect(14, 2, 4, 2, Color("#F5C85B"))
	c.fill_rect(0, 30, 32, 2, Config.PALETTE_CONTACT)
	return c.to_texture()


static func _draw_apt_window(city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(32, 24)
	var sky: Color = (city["glass_window"] as Color).lightened(0.18)
	c.fill_rect(1, 1, 30, 22, sky)
	c.fill_rect(4, 11, 6, 11, Color("#6C88A3"))
	c.fill_rect(12, 7, 8, 15, Color("#5D7894"))
	c.fill_rect(22, 13, 6, 9, Color("#6C88A3"))
	c.stroke_rect(0, 0, 32, 24, Config.PALETTE_OUTLINE)
	c.draw_vline(16, 1, 22, city["tower_wall"] as Color)
	return c.to_texture()


static func _draw_nest_bed(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(32, 24)
	c.draw_oblique_cylinder(16, 9, 14, 8, wood.lightened(0.22), wood)
	c.fill_ellipse(16.0, 9.0, 10.0, 5.0, Color("#E8D6B5"))
	c.fill_ellipse(13.0, 8.0, 4.0, 2.0, Color("#FFFFFF"))
	return c.to_texture()


static func _draw_apt_bed(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(32, 24)
	c.draw_shadow(16.0, 22.0, 15.0, 2.5)
	c.draw_oblique_box(1, 2, 30, 14, 8, Color("#6B95C4"), wood, true)
	c.fill_rect(3, 4, 10, 6, Color("#F4F5F7"))
	return c.to_texture()


static func _draw_table(w: int, h: int, wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(w, h)
	c.draw_shadow(float(w) * 0.5, float(h) - 2.0, float(w) * 0.45, 2.2)
	var top_h: int = h >> 1
	c.draw_oblique_box(1, 1, w - 2, top_h, 4, wood.lightened(0.16), wood, true)
	var leg_y: int = top_h + 5
	var leg_h: int = h - leg_y - 1
	c.fill_rect(3, leg_y, 3, leg_h, wood.darkened(0.24))
	c.fill_rect(w - 6, leg_y, 3, leg_h, wood.darkened(0.24))
	return c.to_texture()


static func _draw_sofa() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(48, 24)
	c.draw_shadow(24.0, 22.0, 22.0, 2.5)
	c.draw_oblique_box(1, 2, 46, 10, 11, Color("#C46D5E"), Color("#9E4E42"), true)
	c.fill_rect(5, 6, 38, 6, Color("#D68274"))
	return c.to_texture()


static func _draw_kitchen_counter(city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(48, 24)
	c.draw_oblique_box(0, 1, 48, 9, 14, city["kitchen_tile"] as Color, Color("#9E7855"), true)
	c.fill_rect(6, 3, 10, 5, city["elevator_metal"] as Color)
	return c.to_texture()


static func _draw_fridge(city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 32)
	var metal: Color = city["elevator_metal"] as Color
	c.draw_oblique_box(1, 1, 14, 7, 23, Color("#F4F6F8"), city["bank_marble"] as Color, true)
	c.draw_hline(2, 16, 12, metal)
	c.draw_vline(12, 10, 4, metal)
	c.draw_vline(12, 18, 6, metal)
	return c.to_texture()


static func _draw_dresser(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(24, 24)
	c.draw_oblique_box(1, 2, 22, 8, 13, wood.lightened(0.14), wood, true)
	c.draw_hline(3, 15, 18, wood.darkened(0.22))
	c.fill_rect(10, 12, 4, 2, Color("#E3C264"))
	c.fill_rect(10, 18, 4, 2, Color("#E3C264"))
	return c.to_texture()


static func _draw_potted_plant(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 24)
	c.draw_oblique_cylinder(8, 14, 5, 6, Color("#C46B48"), Color("#9E4E32"))
	c.fill_ellipse(8.0, 9.0, 6.0, 5.5, pal["canopy_front"] as Color)
	c.fill_ellipse(8.0, 6.0, 5.5, 4.0, pal["canopy_top"] as Color)
	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_rug() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(48, 32)
	c.fill_rect(0, 0, 48, 32, Color("#C97B63"))
	c.stroke_rect(3, 3, 42, 26, Color("#F2E5C9"))
	c.fill_rect(8, 8, 32, 16, Color("#B5634D"))
	return c.to_texture()


static func _draw_chest(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 20)
	c.draw_shadow(8.0, 18.0, 7.0, 2.0)
	c.draw_oblique_box(1, 3, 14, 6, 10, wood.lightened(0.18), wood, true)
	c.fill_rect(6, 10, 4, 4, Color("#E3C264"))
	return c.to_texture()


static func _draw_doormat(wood: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 12)
	c.fill_rect(1, 2, 14, 8, wood.lightened(0.28))
	c.stroke_rect(1, 2, 14, 8, wood.darkened(0.15))
	return c.to_texture()
