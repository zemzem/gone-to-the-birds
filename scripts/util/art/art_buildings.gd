class_name ArtBuildings
extends RefCounted
## Generates oblique Island Nest-Houses and City Buildings strictly obeying Section 2.3:
## Top face (roof) stacked directly above Front face (south facade). Zero side walls.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")

const HOUSE_ROOF_COLORS: Dictionary = {
	"uncle": Color("#C45B45"),
	"pippa": Color("#D15447"),
	"bram": Color("#6A7485"),
	"lumi": Color("#4687B5"),
}


static func generate(key: String, variant: String) -> Texture2D:
	match key:
		"house_uncle":
			return _draw_island_house("uncle", variant == "night")
		"house_pippa":
			return _draw_island_house("pippa", variant == "night")
		"house_bram":
			return _draw_island_house("bram", variant == "night")
		"house_lumi":
			return _draw_island_house("lumi", variant == "night")
		"city_highrise":
			return _draw_city_highrise()
		"city_shop":
			return _draw_city_shop()
		"city_bank":
			return _draw_city_bank()
		"city_cafe":
			return _draw_city_filler(80, 80, Color("#B58E78"), Color("#78655B"), Color("#7FA8C4"))
		"city_post":
			return _draw_city_filler(80, 96, Color("#B8C0C7"), Color("#78838F"), Color("#7FA8C4"))
		"city_harbor":
			return _draw_city_filler(80, 80, Color("#A8B5B2"), Color("#6B7C78"), Color("#7FA8C4"))

	var fb: PixelCanvas = PixelCanvasScript.new(16, 16)
	fb.fill_rect(0, 0, 16, 16, Color.MAGENTA)
	return fb.to_texture()


## Island Nest-House: 5x3 footprint, height 2 -> 80x80 px.
## Upper 48 px pitched roof (darker north slope, lighter south slope, 2 px eaves).
## Lower 32 px front wall with centred door and two windows.
static func _draw_island_house(resident: String, is_night: bool) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(80, 80)
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var roof_south: Color = HOUSE_ROOF_COLORS.get(resident, pal["roof"])
	var roof_north: Color = roof_south.darkened(0.18)
	var plaster: Color = pal["wall_plaster"]
	var wood: Color = pal["wood"]
	var win_col: Color = pal["window_night"] if is_night else pal["window_day"]

	# Front wall (y 48..79, inset 2 px for 2 px roof eaves overhang)
	c.fill_rect(2, 48, 76, 32, plaster)
	c.fill_rect(2, 48, 76, 3, plaster.darkened(0.18)) # Eaves shadow on wall
	c.fill_rect(2, 78, 76, 2, Config.PALETTE_CONTACT) # 2 px ground contact line
	c.stroke_rect(2, 48, 76, 32, Config.PALETTE_OUTLINE)

	# Centred wooden door (16x22)
	c.fill_rect(32, 56, 16, 22, wood)
	c.fill_rect(34, 58, 12, 18, wood.lightened(0.08))
	c.stroke_rect(32, 56, 16, 22, Config.PALETTE_OUTLINE)
	c.fill_rect(44, 67, 2, 2, Color("#E3C264")) # Doorknob

	# Two front windows
	for wx: int in [11, 55]:
		c.fill_rect(wx, 56, 14, 12, win_col)
		c.stroke_rect(wx, 56, 14, 12, wood.darkened(0.2))
		c.draw_vline(wx + 7, 57, 10, wood.darkened(0.15))
		c.draw_hline(wx + 1, 62, 12, wood.darkened(0.15))
		c.fill_rect(wx - 1, 68, 16, 2, wood) # Sill

	# Pitched roof top face (y 0..47): north slope (0..22), ridge (23..25), south slope (26..47)
	c.fill_rect(0, 0, 80, 23, roof_north)
	c.fill_rect(0, 23, 80, 3, roof_south.lightened(0.16))
	c.fill_rect(0, 26, 80, 22, roof_south)
	# Horizontal shingle lines
	for ry: int in [7, 15, 33, 41]:
		c.draw_hline(1, ry, 78, roof_north.darkened(0.14))
	# Uncle's Nest woven-twig eaves accent (Section 3)
	if resident == "uncle":
		for tx: int in range(2, 78, 4):
			c.fill_rect(tx, 44, 3, 4, wood)
			c.set_px(tx + 1, 45, wood.lightened(0.18))
	c.stroke_rect(0, 0, 80, 48, Config.PALETTE_OUTLINE)
	return c.to_texture()


## High-Rise Apartment Tower: 6x3 footprint, height 4 -> 96x112 px.
static func _draw_city_highrise() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(96, 112)
	var city: Dictionary = Config.PALETTE_CITY
	var roof_col: Color = city["tower_roof"]
	var wall_col: Color = city["tower_wall"]
	var win_col: Color = city["glass_window"]

	# Flat parapet rooftop (y 0..47) + tall front facade (y 48..111)
	c.draw_oblique_box(0, 0, 96, 48, 64, roof_col, wall_col, true)
	# Rooftop parapet inner recess & vents/skylight
	c.stroke_rect(4, 4, 88, 40, roof_col.darkened(0.2))
	c.draw_oblique_box(12, 12, 20, 8, 6, roof_col.lightened(0.15), roof_col.darkened(0.15), true)
	c.draw_oblique_box(60, 16, 22, 10, 6, win_col.lightened(0.15), roof_col.darkened(0.2), true)

	# 3 rows of apartment facade windows
	for row: int in range(3):
		var wy: int = 54 + row * 12
		for col_i: int in range(5):
			var wx: int = 8 + col_i * 17
			c.fill_rect(wx, wy, 12, 8, win_col)
			c.fill_rect(wx, wy, 12, 2, win_col.lightened(0.2))
			c.stroke_rect(wx, wy, 12, 8, wall_col.darkened(0.32))

	# Ground-floor glass lobby doors (centred around tile x=2..3 of 6 -> x 32..63)
	var elev_metal: Color = city["elevator_metal"] as Color
	c.fill_rect(28, 91, 40, 19, elev_metal.darkened(0.15))
	c.fill_rect(32, 93, 15, 17, win_col.lightened(0.08))
	c.fill_rect(49, 93, 15, 17, win_col.lightened(0.08))
	c.stroke_rect(28, 91, 40, 19, Config.PALETTE_OUTLINE)
	c.fill_rect(24, 88, 48, 4, roof_col.darkened(0.1)) # Lobby awning
	c.fill_rect(0, 110, 96, 2, Config.PALETTE_CONTACT)
	return c.to_texture()


## City Shop ("Plume & Goods"): 5x3 footprint, height 2 -> 80x80 px.
static func _draw_city_shop() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(80, 80)
	var city: Dictionary = Config.PALETTE_CITY
	var wall_col: Color = city["tower_wall"] as Color
	var roof_col: Color = (city["tower_roof"] as Color).lightened(0.06)

	c.draw_oblique_box(0, 0, 80, 48, 32, roof_col, wall_col, true)
	c.stroke_rect(4, 4, 72, 40, roof_col.darkened(0.18))
	# Shop sign plaque
	c.fill_rect(14, 50, 52, 6, Config.PALETTE_ISLAND_BASE["wood"])
	c.fill_rect(16, 52, 48, 2, city["shop_awning_b"])
	# Striped awning
	for i: int in range(8):
		var stripe_col: Color = city["shop_awning_a"] if i % 2 == 0 else city["shop_awning_b"]
		c.fill_rect(4 + i * 9, 57, 9, 6, stripe_col)
	c.stroke_rect(4, 57, 72, 6, Config.PALETTE_OUTLINE)
	# Display windows + centred door with closed plaque
	c.fill_rect(8, 65, 18, 10, city["glass_window"])
	c.stroke_rect(8, 65, 18, 10, Config.PALETTE_OUTLINE)
	c.fill_rect(54, 65, 18, 10, city["glass_window"])
	c.stroke_rect(54, 65, 18, 10, Config.PALETTE_OUTLINE)
	c.fill_rect(32, 64, 16, 14, Config.PALETTE_ISLAND_BASE["wood"])
	c.stroke_rect(32, 64, 16, 14, Config.PALETTE_OUTLINE)
	c.fill_rect(35, 68, 10, 5, city["closed_sign"]) # Closed plaque
	c.fill_rect(37, 70, 6, 1, city["shop_awning_b"])
	return c.to_texture()


## City Bank ("First Avian Bank"): 6x3 footprint, height 3 -> 96x96 px.
static func _draw_city_bank() -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(96, 96)
	var city: Dictionary = Config.PALETTE_CITY
	var marble: Color = city["bank_marble"]
	var roof_col: Color = marble.darkened(0.22)
	var gold: Color = city["bank_gold"]

	c.draw_oblique_box(0, 0, 96, 48, 48, roof_col, marble, true)
	c.stroke_rect(5, 5, 86, 38, roof_col.darkened(0.18))
	# Gold pediment emblem
	c.fill_rect(34, 52, 28, 6, gold)
	c.stroke_rect(34, 52, 28, 6, gold.darkened(0.35))
	# Stone pilasters
	for px: int in [8, 24, 66, 82]:
		c.fill_rect(px, 60, 6, 34, marble.lightened(0.06))
		c.stroke_rect(px, 60, 6, 34, marble.darkened(0.28))
	# Upper windows
	for wx: int in [15, 73]:
		c.fill_rect(wx, 63, 8, 12, city["glass_window"])
	# Centred bank doors + closed plaque
	c.fill_rect(36, 68, 24, 26, Color("#59473A"))
	c.stroke_rect(36, 68, 24, 26, Config.PALETTE_OUTLINE)
	c.draw_vline(48, 69, 24, Config.PALETTE_OUTLINE)
	c.fill_rect(42, 76, 12, 6, city["closed_sign"])
	c.fill_rect(44, 78, 8, 2, marble)
	c.fill_rect(0, 94, 96, 2, Config.PALETTE_CONTACT)
	return c.to_texture()


static func _draw_city_filler(
	w: int,
	h: int,
	wall_col: Color,
	roof_col: Color,
	win_col: Color
) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(w, h)
	var top_h: int = 48
	var front_h: int = h - top_h
	var city: Dictionary = Config.PALETTE_CITY

	c.draw_oblique_box(0, 0, w, top_h, front_h, roof_col, wall_col, true)
	c.stroke_rect(4, 4, w - 8, top_h - 8, roof_col.darkened(0.18))
	# Windows
	var rows: int = 2 if front_h >= 48 else 1
	for r: int in range(rows):
		var wy: int = top_h + 6 + r * 14
		for wx: int in [8, 26, 44, 62]:
			if wx + 10 < w - 4:
				c.fill_rect(wx, wy, 10, 8, win_col)
				c.stroke_rect(wx, wy, 10, 8, wall_col.darkened(0.3))
	# Closed door at bottom centre
	var dx: int = (w >> 1) - 8
	var dy: int = h - 18
	c.fill_rect(dx, dy, 16, 16, Color("#5E4B3C"))
	c.stroke_rect(dx, dy, 16, 16, Config.PALETTE_OUTLINE)
	c.fill_rect(dx + 3, dy + 4, 10, 5, city["closed_sign"])
	c.fill_rect(0, h - 2, w, 2, Config.PALETTE_CONTACT)
	return c.to_texture()
