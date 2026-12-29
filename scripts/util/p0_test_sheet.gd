extends Node2D
## P0 Placeholder Art Test Sheet & Section 2.5 Perspective Self-Check Showcase.
## Displays every texture from Art.get_texture(key, variant) with its key label,
## plus a live Y-sorted occlusion strip (Puffin north vs south of crate, table, tree, house).

const DebugSpriteItemScript = preload("res://scripts/util/debug_sprite_item.gd")

const SHEET_PADDING_X: int = 8
const CELL_GAP_X: int = 8
const CELL_GAP_Y: int = 16
const SCROLL_SPEED: float = 160.0
const WHEEL_SCROLL_STEP: float = 28.0
const CATEGORY_ORDER: Array[String] = [
	"Birds",
	"Buildings",
	"Docks",
	"Island Tiles",
	"City & Interior Tiles",
	"Nature",
	"Props & Furniture",
	"Items & Icons",
]

@onready var _camera: Camera2D = $Camera2D
@onready var _content: Node2D = $Content

var _max_scroll_y: float = 0.0
var _scroll_y: float = 0.0
var _items: Array[Node] = []


func _ready() -> void:
	Game.set_area_id("p0_test_sheet")
	EventBus.season_changed.connect(_on_season_changed)
	_build_sheet()
	_run_self_test()
	_camera.position = Vector2(float(Config.VIEW_W) * 0.5, float(Config.VIEW_H) * 0.5)


func _process(delta: float) -> void:
	var dir: float = Input.get_axis("move_up", "move_down")
	if absf(dir) > 0.01:
		_set_scroll(_scroll_y + dir * SCROLL_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hotbar_next"):
		_set_scroll(_scroll_y + WHEEL_SCROLL_STEP)
	elif event.is_action_pressed("hotbar_prev"):
		_set_scroll(_scroll_y - WHEEL_SCROLL_STEP)


func _set_scroll(new_y: float) -> void:
	_scroll_y = clampf(new_y, 0.0, _max_scroll_y)
	_camera.position = Vector2(
		float(Config.VIEW_W) * 0.5,
		round(float(Config.VIEW_H) * 0.5 + _scroll_y)
	)


func _on_season_changed(_season: String) -> void:
	for item: Node in _items:
		if item.has_method("refresh_texture"):
			item.call("refresh_texture")


func _build_sheet() -> void:
	var cursor_y: int = 8

	# Header banner
	_add_label(
		Vector2(SHEET_PADDING_X, cursor_y),
		"P0 PLACEHOLDER ART SHEET (384x216) | W/S or Wheel: Scroll | F3: Footprints/YSort | F5: Season",
		Color("#F4E9D0")
	)
	cursor_y += 14

	# Section 2.5 live Y-sort occlusion self-check strip
	cursor_y = _build_perspective_check_strip(cursor_y)

	# Full gallery of every registered placeholder key
	var grouped: Dictionary = Art.get_keys_by_category()
	for cat: String in CATEGORY_ORDER:
		if not grouped.has(cat):
			continue
		var keys: Array = grouped[cat]
		_add_label(Vector2(SHEET_PADDING_X, cursor_y), "=== %s (%d) ===" % [cat, keys.size()], Color("#FFD98A"))
		cursor_y += 12

		var x: int = SHEET_PADDING_X
		var row_max_h: int = 0
		for raw_key: Variant in keys:
			var key: String = String(raw_key)
			var tex: Texture2D = Art.get_texture(key)
			var tw: int = tex.get_width()
			var th: int = tex.get_height()
			var label_w: int = maxi(tw, key.length() * 4 + 4)
			var cell_w: int = mini(label_w, Config.VIEW_W - SHEET_PADDING_X * 2)

			if x + cell_w > Config.VIEW_W - SHEET_PADDING_X and x > SHEET_PADDING_X:
				x = SHEET_PADDING_X
				cursor_y += row_max_h + CELL_GAP_Y
				row_max_h = 0

			var spr_item: Node2D = DebugSpriteItemScript.new()
			spr_item.position = Vector2(x, cursor_y)
			_content.add_child(spr_item)
			spr_item.call("setup", key, "")
			_items.append(spr_item)

			_add_label(Vector2(x, cursor_y + th + 1), key, Color("#D8CFC0"))

			x += cell_w + CELL_GAP_X
			row_max_h = maxi(row_max_h, th)

		cursor_y += row_max_h + CELL_GAP_Y + 6

	_max_scroll_y = maxf(0.0, float(cursor_y - Config.VIEW_H + 16))


## Demonstrates Section 2.5 rule #5: walking north of an object hides the puffin behind it,
## and standing south of the object covers the object's front.
func _build_perspective_check_strip(start_y: int) -> int:
	_add_label(
		Vector2(SHEET_PADDING_X, start_y),
		"=== Section 2.5 Y-Sort Check (North=Behind, South=In Front) ===",
		Color("#9EE8B5")
	)
	var strip_y: int = start_y + 12
	var bg := ColorRect.new()
	bg.position = Vector2(SHEET_PADDING_X, strip_y)
	bg.size = Vector2(Config.VIEW_W - SHEET_PADDING_X * 2, 108)
	bg.color = Config.PALETTE_ISLAND_BASE["grass"]
	_content.add_child(bg)

	var ysort := Node2D.new()
	ysort.y_sort_enabled = true
	_content.add_child(ysort)

	var demos: Array[Dictionary] = [
		{"key": "crate", "x": 28, "base_y": strip_y + 62},
		{"key": "table", "x": 86, "base_y": strip_y + 62},
		{"key": "tree_leaf", "x": 168, "base_y": strip_y + 84},
		{"key": "house_uncle", "x": 274, "base_y": strip_y + 94},
	]
	for d: Dictionary in demos:
		var key: String = String(d["key"])
		var tex: Texture2D = Art.get_texture(key)
		var base_y: int = int(d["base_y"])
		var cx: int = int(d["x"])

		# Standing object anchored at sort line
		var obj_holder := Node2D.new()
		obj_holder.position = Vector2(cx, base_y)
		ysort.add_child(obj_holder)
		var obj_item: Node2D = DebugSpriteItemScript.new()
		obj_item.position = Vector2(-(tex.get_width() >> 1), -tex.get_height())
		obj_holder.add_child(obj_item)
		obj_item.call("setup", key, "")
		_items.append(obj_item)

		# Puffin NORTH of sort line (should be hidden behind object)
		var p_north := Node2D.new()
		p_north.position = Vector2(cx - 10, base_y - 12)
		ysort.add_child(p_north)
		var pn_item: Node2D = DebugSpriteItemScript.new()
		pn_item.position = Vector2(-8, -23)
		p_north.add_child(pn_item)
		pn_item.call("setup", "puffin", "down_idle_0")
		_items.append(pn_item)

		# Puffin SOUTH of sort line (should draw in front of object)
		var p_south := Node2D.new()
		p_south.position = Vector2(cx + 10, base_y + 8)
		ysort.add_child(p_south)
		var ps_item: Node2D = DebugSpriteItemScript.new()
		ps_item.position = Vector2(-8, -23)
		p_south.add_child(ps_item)
		ps_item.call("setup", "puffin", "up_idle_0")
		_items.append(ps_item)

	return strip_y + 116


func _add_label(pos: Vector2, text_str: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.position = pos
	lbl.text = text_str
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", col)
	_content.add_child(lbl)


func _run_self_test() -> void:
	var all_keys: Array[String] = Art.get_all_keys()
	var checked: int = 0
	for k: String in all_keys:
		var t: Texture2D = Art.get_texture(k)
		assert(t != null and t.get_width() > 0 and t.get_height() > 0, "Invalid texture for key: " + k)
		checked += 1

	# Verify key variants (animations, seasons, night windows, crop stages)
	for v: String in ["down_idle_0", "down_walk_1", "up_idle_0", "left_walk_2", "right_tool_1", "down_hold_up_0", "right_fly_0", "right_fly_2"]:
		var pt: Texture2D = Art.get_texture("puffin", v)
		assert(pt != null and pt.get_width() > 0, "Invalid puffin variant: " + v)
	assert(Art.get_texture("house_uncle", "night") != null)
	for s: String in Config.SEASONS:
		assert(Art.get_texture("tile_grass", s) != null)
	for st: String in ["0", "1", "2", "3"]:
		assert(Art.get_texture("crop_turnip", st) != null)

	print("[P0] Verified %d placeholder textures across %d categories." % [checked, CATEGORY_ORDER.size()])
