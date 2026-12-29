class_name ArtTilesIsland
extends RefCounted
## Generates 16x16 Island ground, water, soil, diagonal cliff autotiles, stairs,
## waterfall, and oblique wooden docks (Section 2.2/2.3). Zero outlines on ground tiles.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")


static func generate(key: String, variant: String, season: String) -> Texture2D:
	var pal: Dictionary = Config.get_island_palette(season if variant.is_empty() else variant)
	match key:
		"tile_grass":
			return _tile_grass(pal, false)
		"tile_grass_alt":
			return _tile_grass(pal, true)
		"tile_path":
			var pc: Color = pal["path"] as Color
			return _tile_textured(pc, pc.darkened(0.08), 3)
		"tile_paving":
			return _tile_paving(pal["paving"] as Color)
		"tile_sand":
			var sc: Color = pal["sand"] as Color
			return _tile_textured(sc, sc.darkened(0.07), 5)
		"tile_wet_sand":
			var wc: Color = pal["wet_sand"] as Color
			return _tile_textured(wc, wc.darkened(0.08), 4)
		"tile_foam":
			return _tile_foam(pal)
		"tile_shallow_water":
			return _tile_water(pal["shallow"] as Color, pal["foam"] as Color, false)
		"tile_deep_water":
			return _tile_water(pal["deep"] as Color, pal["shallow"] as Color, true)
		"tile_water_bank_n":
			return _tile_water_bank_north(pal)
		"tile_soil_dry":
			return _tile_soil(pal["soil_dry"] as Color)
		"tile_soil_wet":
			return _tile_soil(pal["soil_wet"] as Color)
		"tile_cliff_top":
			return _tile_grass(pal, false)
		"tile_cliff_lip_n":
			return _tile_cliff_lip_north(pal)
		"tile_cliff_face_upper":
			return _tile_cliff_face(pal, true)
		"tile_cliff_face_base":
			return _tile_cliff_face(pal, false)
		"tile_cliff_side_w":
			return _tile_cliff_side(pal, true)
		"tile_cliff_side_e":
			return _tile_cliff_side(pal, false)
		"tile_cliff_outer_sw":
			return _tile_cliff_diag(pal, "sw", false)
		"tile_cliff_outer_se":
			return _tile_cliff_diag(pal, "se", false)
		"tile_cliff_outer_nw":
			return _tile_cliff_diag(pal, "nw", false)
		"tile_cliff_outer_ne":
			return _tile_cliff_diag(pal, "ne", false)
		"tile_cliff_inner_sw":
			return _tile_cliff_diag(pal, "sw", true)
		"tile_cliff_inner_se":
			return _tile_cliff_diag(pal, "se", true)
		"tile_cliff_inner_nw":
			return _tile_cliff_diag(pal, "nw", true)
		"tile_cliff_inner_ne":
			return _tile_cliff_diag(pal, "ne", true)
		"tile_stairs":
			return _tile_stairs(pal)
		"tile_waterfall":
			return _tile_waterfall(pal)
		"tile_dock_plank":
			return _tile_dock_plank(pal["dock_wood"] as Color, false)
		"tile_dock_south_edge":
			return _tile_dock_plank(pal["dock_wood"] as Color, true)
		"dock_city":
			return _draw_dock_structure(4, 4, pal)
		"dock_island":
			return _draw_dock_structure(3, 4, pal)

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


static func _tile_grass(pal: Dictionary, alt: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, pal["grass"] as Color)
	var dark: Color = pal["grass_dark"] as Color
	if alt:
		c.fill_rect(3, 4, 2, 1, dark)
		c.fill_rect(10, 11, 2, 1, dark)
		c.set_px(12, 5, dark)
		c.set_px(5, 13, dark)
	else:
		c.set_px(4, 6, dark)
		c.set_px(11, 9, dark)
	return c.to_texture()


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


static func _tile_foam(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, pal["shallow"] as Color)
	c.fill_rect(0, 0, 16, 5, pal["wet_sand"] as Color)
	c.fill_rect(0, 5, 16, 3, pal["foam"] as Color)
	c.fill_rect(2, 8, 4, 1, pal["foam"] as Color)
	c.fill_rect(10, 8, 5, 1, pal["foam"] as Color)
	return c.to_texture()


static func _tile_water(base_col: Color, ripple_col: Color, deep: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, base_col)
	var r: Color = ripple_col.lerp(base_col, 0.45 if deep else 0.35)
	c.draw_hline(2, 4, 4, r)
	c.draw_hline(9, 11, 5, r)
	return c.to_texture()


static func _tile_water_bank_north(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var shallow: Color = pal["shallow"] as Color
	var deep: Color = pal["deep"] as Color
	c.fill_rect(0, 0, 16, 16, shallow)
	c.fill_rect(0, 0, 16, 4, pal["cliff_face"] as Color)
	c.fill_rect(0, 0, 16, 1, pal["cliff_lip"] as Color)
	c.fill_rect(0, 4, 16, 2, deep.lerp(shallow, 0.4))
	return c.to_texture()


static func _tile_soil(soil_col: Color) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(1, 1, 14, 14, soil_col)
	var furrow: Color = soil_col.darkened(0.18)
	var ridge: Color = soil_col.lightened(0.1)
	for row: int in [3, 7, 11]:
		c.draw_hline(2, row, 12, furrow)
		c.draw_hline(2, row + 1, 12, ridge)
	return c.to_texture()


static func _tile_cliff_lip_north(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, pal["grass"] as Color)
	c.fill_rect(0, 0, 16, 3, pal["cliff_lip"] as Color)
	c.draw_hline(0, 3, 16, pal["cliff_shadow"] as Color)
	return c.to_texture()


static func _tile_cliff_face(pal: Dictionary, upper: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var face: Color = pal["cliff_face"] as Color
	var shad: Color = pal["cliff_shadow"] as Color
	c.fill_rect(0, 0, 16, 16, face)
	c.draw_hline(0, 5, 16, shad)
	c.draw_hline(0, 11, 16, shad)
	c.fill_rect(2, 6, 4, 2, face.lightened(0.08))
	c.fill_rect(10, 12, 4, 2, face.lightened(0.08))
	if upper:
		c.fill_rect(0, 0, 16, 3, pal["cliff_lip"] as Color)
		c.draw_hline(0, 3, 16, shad)
	else:
		c.fill_rect(0, 14, 16, 2, Config.PALETTE_CONTACT)
	return c.to_texture()


static func _tile_cliff_side(pal: Dictionary, west_edge: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	c.fill_rect(0, 0, 16, 16, pal["grass"] as Color)
	var side: Color = pal["cliff_side"] as Color
	var shad: Color = pal["cliff_shadow"] as Color
	var lip: Color = pal["cliff_lip"] as Color
	if west_edge:
		c.fill_rect(0, 0, 10, 16, side)
		c.fill_rect(0, 0, 3, 16, lip)
		for i: int in range(0, 16, 4):
			c.draw_hline(3, i, 7, shad)
		c.draw_vline(10, 0, 16, Config.PALETTE_CONTACT)
	else:
		c.fill_rect(6, 0, 10, 16, side)
		c.fill_rect(13, 0, 3, 16, lip)
		for i: int in range(0, 16, 4):
			c.draw_hline(6, i, 7, shad)
		c.draw_vline(5, 0, 16, Config.PALETTE_CONTACT)
	return c.to_texture()


static func _tile_cliff_diag(pal: Dictionary, corner: String, inner: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var face: Color = pal["cliff_face"] as Color
	var grass: Color = pal["grass"] as Color
	var lip: Color = pal["cliff_lip"] as Color
	var side: Color = pal["cliff_side"] as Color
	c.fill_rect(0, 0, 16, 16, face if inner else grass)
	var fg: Color = grass if inner else face
	for py: int in range(16):
		for px: int in range(16):
			var sum_v: int = px + py
			if corner == "se":
				sum_v = (15 - px) + py
			elif corner == "nw":
				sum_v = px + (15 - py)
			elif corner == "ne":
				sum_v = (15 - px) + (15 - py)
			if sum_v < 16:
				c.set_px(px, py, fg)
				var d: int = 15 - sum_v
				if d <= 1:
					c.set_px(px, py, lip if inner else Config.PALETTE_CONTACT)
				elif d <= 3:
					c.set_px(px, py, side)
	return c.to_texture()


static func _tile_stairs(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var path_c: Color = pal["path"] as Color
	for s: int in range(4):
		c.fill_rect(0, s * 4, 16, 2, path_c.lightened(0.08))
		c.fill_rect(0, s * 4 + 2, 16, 2, path_c.darkened(0.22))
	c.draw_vline(0, 0, 16, pal["cliff_shadow"] as Color)
	c.draw_vline(15, 0, 16, pal["cliff_shadow"] as Color)
	return c.to_texture()


static func _tile_waterfall(pal: Dictionary) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var foam: Color = pal["foam"] as Color
	c.fill_rect(0, 0, 16, 16, pal["shallow"] as Color)
	c.fill_rect(2, 0, 3, 16, foam)
	c.fill_rect(10, 0, 2, 16, foam)
	c.fill_rect(6, 3, 2, 6, pal["deep"] as Color)
	c.fill_rect(0, 13, 16, 3, foam)
	return c.to_texture()


static func _tile_dock_plank(wood_col: Color, south_edge: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(16, 16)
	var seam: Color = wood_col.darkened(0.22)
	var front: Color = wood_col.darkened(0.28)
	if not south_edge:
		c.fill_rect(0, 0, 16, 16, wood_col)
		for row: int in [3, 7, 11, 15]:
			c.draw_hline(0, row, 16, seam)
	else:
		c.fill_rect(0, 0, 16, 6, wood_col)
		c.draw_hline(0, 3, 16, seam)
		c.fill_rect(0, 6, 16, 6, front)
		c.fill_rect(0, 11, 16, 1, Config.PALETTE_CONTACT)
		c.fill_rect(1, 12, 3, 4, front.darkened(0.2))
		c.fill_rect(12, 12, 3, 4, front.darkened(0.2))
	return c.to_texture()


static func _draw_dock_structure(tiles_w: int, tiles_d: int, pal: Dictionary) -> Texture2D:
	var w: int = tiles_w * Config.TILE_SIZE
	var h: int = tiles_d * Config.TILE_SIZE
	var c: PixelCanvas = PixelCanvasScript.new(w, h)
	var top_col: Color = pal["dock_wood"] as Color
	var front_col: Color = top_col.darkened(0.26)
	var piling_col: Color = top_col.darkened(0.42)
	var foam: Color = pal["foam"] as Color
	var top_h: int = h - 10

	c.fill_rect(0, 0, w, top_h, top_col)
	for py: int in range(4, top_h, 4):
		c.draw_hline(0, py, w, top_col.darkened(0.18))
	c.fill_rect(0, 0, 2, top_h, top_col.lightened(0.08))
	c.fill_rect(w - 2, 0, 2, top_h, top_col.lightened(0.08))
	c.fill_rect(0, top_h, w, 6, front_col)
	c.draw_hline(0, top_h, w, Config.PALETTE_OUTLINE)
	c.draw_hline(0, top_h + 5, w, Config.PALETTE_CONTACT)
	for i: int in range(tiles_w):
		var px: int = i * Config.TILE_SIZE + 2
		c.fill_rect(px, top_h + 6, 4, 4, piling_col)
		c.draw_hline(px, top_h + 9, 4, foam)
	c.fill_rect(w - 6, top_h + 6, 4, 4, piling_col)
	c.draw_hline(w - 6, top_h + 9, 4, foam)
	return c.to_texture()
