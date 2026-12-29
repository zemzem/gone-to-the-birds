class_name PixelCanvas
extends RefCounted
## Lightweight RGBA8 pixel drawing helper enforcing Section 2 oblique art rules.

var image: Image
var width: int
var height: int


func _init(w: int, h: int) -> void:
	width = w
	height = h
	image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))


func set_px(x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= width or y >= height:
		return
	if col.a >= 0.999:
		image.set_pixel(x, y, col)
	elif col.a > 0.0:
		var dst: Color = image.get_pixel(x, y)
		image.set_pixel(x, y, dst.blend(col))


func fill_rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	for py: int in range(y, y + h):
		for px: int in range(x, x + w):
			set_px(px, py, col)


func stroke_rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	if w <= 0 or h <= 0:
		return
	for px: int in range(x, x + w):
		set_px(px, y, col)
		set_px(px, y + h - 1, col)
	for py: int in range(y, y + h):
		set_px(x, py, col)
		set_px(x + w - 1, py, col)


func draw_hline(x: int, y: int, length: int, col: Color) -> void:
	for i: int in range(length):
		set_px(x + i, y, col)


func draw_vline(x: int, y: int, length: int, col: Color) -> void:
	for i: int in range(length):
		set_px(x, y + i, col)


func fill_ellipse(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var min_x: int = maxi(0, int(floor(cx - rx)))
	var max_x: int = mini(width - 1, int(ceil(cx + rx)))
	var min_y: int = maxi(0, int(floor(cy - ry)))
	var max_y: int = mini(height - 1, int(ceil(cy + ry)))
	for py: int in range(min_y, max_y + 1):
		var dy: float = (float(py) + 0.5 - cy) / ry
		for px: int in range(min_x, max_x + 1):
			var dx: float = (float(px) + 0.5 - cx) / rx
			if dx * dx + dy * dy <= 1.0:
				set_px(px, py, col)


func stroke_ellipse(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var min_x: int = maxi(0, int(floor(cx - rx - 1.0)))
	var max_x: int = mini(width - 1, int(ceil(cx + rx + 1.0)))
	var min_y: int = maxi(0, int(floor(cy - ry - 1.0)))
	var max_y: int = mini(height - 1, int(ceil(cy + ry + 1.0)))
	for py: int in range(min_y, max_y + 1):
		for px: int in range(min_x, max_x + 1):
			var dx: float = (float(px) + 0.5 - cx) / rx
			var dy: float = (float(py) + 0.5 - cy) / ry
			var d: float = dx * dx + dy * dy
			if d <= 1.0 and d >= 0.62:
				set_px(px, py, col)


func draw_shadow(cx: float, cy: float, rx: float, ry: float) -> void:
	fill_ellipse(cx, cy, rx, ry, Config.PALETTE_SHADOW)


## Draws a strict 2-face oblique box (Section 2.1):
## Top face (brightest) stacked directly above Front face (darker),
## 1 px dark outline, 2 px dark contact line at base. Never draws side faces.
func draw_oblique_box(
	x: int,
	y: int,
	w: int,
	top_h: int,
	front_h: int,
	top_col: Color,
	front_col: Color,
	outline: bool = true
) -> void:
	var total_h: int = top_h + front_h
	# Top face
	fill_rect(x, y, w, top_h, top_col)
	# Subtle upper-left top highlight
	draw_hline(x + 1, y + 1, maxi(0, w - 2), top_col.lightened(0.12))
	# Front face
	fill_rect(x, y + top_h, w, front_h, front_col)
	# Seam between top and front
	draw_hline(x, y + top_h, w, front_col.darkened(0.18))
	# 2 px dark contact line along bottom edge (Section 2.2)
	if front_h >= 2:
		fill_rect(x, y + total_h - 2, w, 2, Config.PALETTE_CONTACT)
	if outline:
		stroke_rect(x, y, w, total_h, Config.PALETTE_OUTLINE)


## Draws a strict oblique round prop (Section 2.2):
## Elliptical top whose height is half its width, above a straight-sided front.
func draw_oblique_cylinder(
	cx: int,
	top_cy: int,
	radius_x: int,
	front_h: int,
	top_col: Color,
	front_col: Color
) -> void:
	var ry: float = maxf(2.0, float(radius_x) * 0.5)
	var base_y: int = top_cy + front_h
	draw_shadow(float(cx), float(base_y) + ry * 0.5, float(radius_x) + 1.0, ry * 0.7)
	# Straight-sided front body
	fill_rect(cx - radius_x, top_cy, radius_x * 2, front_h, front_col)
	# Rounded bottom curve of cylinder front
	fill_ellipse(float(cx), float(base_y), float(radius_x), ry, front_col)
	# 2 px dark contact arc along bottom edge
	for px: int in range(cx - radius_x, cx + radius_x):
		var dx: float = (float(px) + 0.5 - float(cx)) / float(radius_x)
		if absf(dx) <= 1.0:
			var edge_y: int = int(round(float(base_y) + ry * sqrt(maxf(0.0, 1.0 - dx * dx))))
			set_px(px, edge_y, Config.PALETTE_CONTACT)
			set_px(px, edge_y - 1, Config.PALETTE_CONTACT)
	# Side vertical outlines
	draw_vline(cx - radius_x, top_cy, front_h + 1, Config.PALETTE_OUTLINE)
	draw_vline(cx + radius_x - 1, top_cy, front_h + 1, Config.PALETTE_OUTLINE)
	# Elliptical top face (height = width / 2)
	fill_ellipse(float(cx), float(top_cy), float(radius_x), ry, top_col)
	stroke_ellipse(float(cx), float(top_cy), float(radius_x), ry, Config.PALETTE_OUTLINE)


## Adds a 1 px dark outline around any opaque pixel bordering transparency.
func apply_outline(outline_col: Color = Config.PALETTE_OUTLINE) -> void:
	var src: Image = image.duplicate()
	for py: int in range(height):
		for px: int in range(width):
			if src.get_pixel(px, py).a > 0.5:
				continue
			var near_opaque: bool = false
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = px + offset.x
				var ny: int = py + offset.y
				if nx >= 0 and ny >= 0 and nx < width and ny < height:
					if src.get_pixel(nx, ny).a > 0.5:
						near_opaque = true
						break
			if near_opaque:
				image.set_pixel(px, py, outline_col)


func to_texture() -> ImageTexture:
	return ImageTexture.create_from_image(image)
