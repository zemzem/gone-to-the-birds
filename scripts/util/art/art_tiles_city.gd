class_name ArtTilesCity
extends RefCounted
## Generates 16x16 tiles for City Exterior roads/plazas/seawalls and Apartment/House Interiors.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")


static func generate(key: String) -> Texture2D:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var city: Dictionary = Config.PALETTE_CITY

	match key:
		"tile_asphalt":
			var a: Color = city["asphalt"] as Color
			return _tile_textured(a, a.darkened(0.08), 7)
		"tile_crosswalk":
			return _tile_crosswalk(city)
		"tile_sidewalk":
			return _tile_paving(city["sidewalk"] as Color)
		"tile_plaza_stone":
			return _tile_paving(city["plaza_stone"] as Color)
		"tile_seawall":
			return _tile_seawall(city, pal)
		"tile_city_hedge":
			return _tile_city_hedge(pal)
		"tile_apt_wood":
			return _tile_wood_floor(city["apt_floor_wood"] as Color)
		"tile_kitchen_tile":
			var kt: Color = city["kitchen_tile"] as Color
			return _tile_checker(kt, kt.darkened(0.09))
		"tile_nest_floor":
			var wood_c: Color = pal["wood"] as Color
			return _tile_wood_floor(wood_c.lightened(0.18))
		"tile_interior_wall_n":
			return _tile_interior_north_wall(pal["wall_plaster"] as Color)
		"tile_interior_wall_cap":
			return _tile_wall_cap(pal["wall_plaster"] as Color)
		"tile_interior_wall_ew":
			return _tile_wall_ew(pal["wall_plaster"] as Color)

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


static func _tile_textured(base_col: Color, speck_col: Color, step: int) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, base_col)
	for y: int in range(1, 15, step):
		for x: int in range(1, 15, step):
			if (x + y) % 2 == 0:
				c.set_px(x, y, speck_col)
	return c.to_texture()


static func _tile_paving(base_col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, base_col)
	var seam: Color = base_col.darkened(0.14)
	c.draw_hline(0, 0, 16, base_col.lightened(0.08))
	c.draw_hline(0, 8, 16, seam)
	c.draw_vline(8, 0, 8, seam)
	c.draw_vline(0, 8, 8, seam)
	c.draw_hline(0, 15, 16, seam)
	return c.to_texture()


static func _tile_crosswalk(city: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, city["asphalt"] as Color)
	c.fill_rect(2, 2, 4, 12, city["crosswalk"] as Color)
	c.fill_rect(10, 2, 4, 12, city["crosswalk"] as Color)
	return c.to_texture()


static func _tile_seawall(city: Dictionary, pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var top_col: Color = city["sidewalk"] as Color
	var front_col: Color = (city["plaza_stone"] as Color).darkened(0.24)
	c.fill_rect(0, 0, 16, 5, top_col)
	c.fill_rect(0, 5, 16, 8, front_col)
	c.fill_rect(0, 13, 16, 3, pal["shallow"] as Color)
	c.draw_hline(0, 13, 16, pal["foam"] as Color)
	c.draw_hline(0, 5, 16, front_col.darkened(0.2))
	return c.to_texture()


static func _tile_city_hedge(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.draw_oblique_box(
		0, 0, 16, 9, 7,
		pal["canopy_top"] as Color,
		pal["canopy_front"] as Color,
		false
	)
	return c.to_texture()


static func _tile_wood_floor(base_col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, base_col)
	var seam: Color = base_col.darkened(0.16)
	for py: int in [3, 7, 11, 15]:
		c.draw_hline(0, py, 16, seam)
	c.draw_vline(6, 0, 4, seam)
	c.draw_vline(12, 4, 4, seam)
	c.draw_vline(4, 8, 4, seam)
	c.draw_vline(10, 12, 4, seam)
	return c.to_texture()


static func _tile_checker(col_a: Color, col_b: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 8, 8, col_a)
	c.fill_rect(8, 8, 8, 8, col_a)
	c.fill_rect(8, 0, 8, 8, col_b)
	c.fill_rect(0, 8, 8, 8, col_b)
	return c.to_texture()


static func _tile_interior_north_wall(plaster: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, plaster)
	c.fill_rect(0, 13, 16, 3, plaster.darkened(0.22))
	c.draw_hline(0, 15, 16, Config.PALETTE_CONTACT)
	return c.to_texture()


static func _tile_wall_cap(plaster: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, plaster.darkened(0.35))
	c.fill_rect(5, 0, 6, 16, plaster.darkened(0.18))
	return c.to_texture()


static func _tile_wall_ew(plaster: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 6, plaster.darkened(0.28))
	c.fill_rect(0, 6, 16, 10, plaster)
	c.draw_hline(0, 14, 16, Config.PALETTE_CONTACT)
	c.draw_hline(0, 15, 16, Config.PALETTE_CONTACT)
	return c.to_texture()
