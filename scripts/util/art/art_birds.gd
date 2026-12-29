class_name ArtBirds
extends RefCounted
## Generates 16x24 oblique pixel bird sprites for the Puffin protagonist and all bird NPCs.
## Follows Section 2.3: feet in bottom rows, 10x6 footprint, crown top band, distinct beak,
## compact rounded body, 4 facings, 25% shadow, 1 px dark outline.

const PixelCanvasScript = preload("res://scripts/util/art/pixel_canvas.gd")

const SPECIES_STYLES: Dictionary = {
	"puffin": {
		"crown": Color("#282B33"),
		"body": Color("#282B33"),
		"belly": Color("#F4F5F7"),
		"cheek": Color("#F4F5F7"),
		"beak": Color("#E8642C"),
		"beak_tip": Color("#F4B942"),
		"feet": Color("#E87A30"),
		"crest": "none",
	},
	"npc_mom": {
		"crown": Color("#303440"),
		"body": Color("#303440"),
		"belly": Color("#F5F2EE"),
		"cheek": Color("#F5F2EE"),
		"beak": Color("#E8642C"),
		"beak_tip": Color("#F4B942"),
		"feet": Color("#E87A30"),
		"crest": "scarf",
		"scarf": Color("#D96B78"),
	},
	"npc_pippa": {
		"crown": Color("#6B4E3D"),
		"body": Color("#7C5B47"),
		"belly": Color("#E86B54"),
		"cheek": Color("#F2A08D"),
		"beak": Color("#E6A93C"),
		"beak_tip": Color("#C98B28"),
		"feet": Color("#C98B44"),
		"crest": "tuft",
	},
	"npc_bram": {
		"crown": Color("#C29D63"),
		"body": Color("#B38C54"),
		"belly": Color("#F2E6CE"),
		"cheek": Color("#F7EFE0"),
		"beak": Color("#8A765C"),
		"beak_tip": Color("#6B5B46"),
		"feet": Color("#9E825E"),
		"crest": "owl_brows",
	},
	"npc_lumi": {
		"crown": Color("#2589A1"),
		"body": Color("#1E758A"),
		"belly": Color("#D97438"),
		"cheek": Color("#F4EFE6"),
		"beak": Color("#303640"),
		"beak_tip": Color("#4A5260"),
		"feet": Color("#D96B38"),
		"crest": "kingfisher",
	},
	"npc_gully": {
		"crown": Color("#F2F4F7"),
		"body": Color("#DCE2E8"),
		"belly": Color("#FFFFFF"),
		"cheek": Color("#F5F7FA"),
		"beak": Color("#F2C249"),
		"beak_tip": Color("#E3A332"),
		"feet": Color("#E89B42"),
		"crest": "pelican_pouch",
	},
	"npc_city_pigeon": {
		"crown": Color("#687482"),
		"body": Color("#7E8A99"),
		"belly": Color("#A9B5C2"),
		"cheek": Color("#5B8E7D"),
		"beak": Color("#4A4F57"),
		"beak_tip": Color("#8F959E"),
		"feet": Color("#C76B6B"),
		"crest": "none",
	},
	"npc_city_sparrow": {
		"crown": Color("#8C6446"),
		"body": Color("#A67C59"),
		"belly": Color("#E3D3BE"),
		"cheek": Color("#D6C1A8"),
		"beak": Color("#5C4A3A"),
		"beak_tip": Color("#7A6450"),
		"feet": Color("#B88B63"),
		"crest": "tuft",
	},
}


static func generate(key: String, variant: String) -> Texture2D:
	var style: Dictionary = SPECIES_STYLES.get(key, SPECIES_STYLES["puffin"])
	var parsed: Dictionary = _parse_variant(variant)
	var facing: String = String(parsed["facing"])
	var anim: String = String(parsed["anim"])
	var frame: int = int(parsed["frame"])

	if anim == "fly":
		return _draw_flying_bird(style, frame)

	var c: PixelCanvas = PixelCanvasScript.new(16, 24)
	var bob_y: int = 0
	if anim == "idle" and frame == 1:
		bob_y = 1
	elif anim == "walk" and (frame == 1 or frame == 3):
		bob_y = -1

	var left_foot_dy: int = 0
	var right_foot_dy: int = 0
	if anim == "walk":
		if frame == 1:
			left_foot_dy = -1
		elif frame == 3:
			right_foot_dy = -1

	# Shadow directly beneath feet (25% alpha)
	c.draw_shadow(8.0, 22.0, 5.5, 2.0)

	# Webbed/clawed feet at bottom rows (y 20..22)
	var feet_col: Color = style["feet"]
	if facing == "left" or facing == "right":
		c.fill_rect(6, 21 + left_foot_dy, 4, 2, feet_col)
		c.fill_rect(8, 21 + right_foot_dy, 3, 2, feet_col.darkened(0.15))
	else:
		c.fill_rect(4, 21 + left_foot_dy, 3, 2, feet_col)
		c.fill_rect(9, 21 + right_foot_dy, 3, 2, feet_col)

	# Compact rounded body (top & front oblique shading)
	var body_y: int = 12 + bob_y
	var body_col: Color = style["body"]
	var belly_col: Color = style["belly"]
	c.fill_rect(4, body_y, 8, 9, body_col)
	c.fill_rect(3, body_y + 2, 10, 6, body_col)

	if facing == "down":
		# Bright belly front + folded wings on sides
		c.fill_rect(5, body_y + 1, 6, 7, belly_col)
		c.fill_rect(3, body_y + 2, 2, 6, body_col.darkened(0.12))
		c.fill_rect(11, body_y + 2, 2, 6, body_col.darkened(0.12))
	elif facing == "up":
		# Back plumage + tail feathers at bottom
		c.fill_rect(5, body_y + 1, 6, 6, body_col.lightened(0.08))
		c.fill_rect(6, body_y + 7, 4, 3, body_col.darkened(0.2))
	elif facing == "left":
		c.fill_rect(4, body_y + 1, 4, 7, belly_col)
		c.fill_rect(7, body_y + 2, 5, 5, body_col.darkened(0.1))
		c.fill_rect(12, body_y + 5, 2, 3, body_col.darkened(0.22))
	elif facing == "right":
		c.fill_rect(8, body_y + 1, 4, 7, belly_col)
		c.fill_rect(4, body_y + 2, 5, 5, body_col.darkened(0.1))
		c.fill_rect(2, body_y + 5, 2, 3, body_col.darkened(0.22))

	# Raised wings for hold_up or use_tool
	if anim == "hold_up":
		c.fill_rect(1, body_y - 2, 3, 5, body_col)
		c.fill_rect(12, body_y - 2, 3, 5, body_col)
	elif anim == "tool":
		var swing_x: int = 12 if facing != "left" else 1
		var swing_y: int = body_y - 1 + frame
		c.fill_rect(swing_x, swing_y, 3, 4, body_col.lightened(0.1))

	# Scarf accent for Mom
	if String(style["crest"]) == "scarf":
		var scarf_col: Color = style["scarf"]
		c.fill_rect(4, body_y, 8, 2, scarf_col)
		c.fill_rect(10, body_y + 2, 2, 3, scarf_col.darkened(0.12))

	# Large expressive head (y 3..12): crown plumage top band + front face
	var head_y: int = 3 + bob_y
	var crown_col: Color = style["crown"]
	var cheek_col: Color = style["cheek"]
	c.fill_rect(4, head_y, 8, 2, crown_col.lightened(0.14)) # Top crown band (oblique top face)
	c.fill_rect(3, head_y + 2, 10, 7, crown_col)

	_draw_crest(c, String(style["crest"]), head_y, crown_col, cheek_col)
	_draw_face_and_beak(c, facing, head_y, style)

	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _draw_crest(
	c: PixelCanvas,
	crest: String,
	head_y: int,
	crown_col: Color,
	cheek_col: Color
) -> void:
	if crest == "tuft":
		c.fill_rect(7, head_y - 2, 2, 2, crown_col.lightened(0.18))
	elif crest == "kingfisher":
		c.fill_rect(5, head_y - 2, 5, 2, crown_col.lightened(0.15))
		c.fill_rect(9, head_y - 1, 3, 2, crown_col)
	elif crest == "owl_brows":
		c.fill_rect(4, head_y + 2, 3, 2, cheek_col)
		c.fill_rect(9, head_y + 2, 3, 2, cheek_col)


static func _draw_face_and_beak(
	c: PixelCanvas,
	facing: String,
	head_y: int,
	style: Dictionary
) -> void:
	var cheek_col: Color = style["cheek"]
	var beak_col: Color = style["beak"]
	var tip_col: Color = style["beak_tip"]
	var eye_col: Color = Config.PALETTE_OUTLINE
	var is_pelican: bool = String(style["crest"]) == "pelican_pouch"

	if facing == "down":
		c.fill_rect(4, head_y + 3, 8, 6, cheek_col)
		c.set_px(5, head_y + 5, eye_col)
		c.set_px(10, head_y + 5, eye_col)
		# Centred beak
		c.fill_rect(6, head_y + 6, 4, 2, beak_col)
		c.fill_rect(7, head_y + 8, 2, 1, tip_col)
		if is_pelican:
			c.fill_rect(6, head_y + 8, 4, 3, tip_col)
	elif facing == "up":
		# Back of head only
		c.fill_rect(4, head_y + 3, 8, 5, (style["crown"] as Color).darkened(0.08))
	elif facing == "left":
		c.fill_rect(3, head_y + 3, 6, 6, cheek_col)
		c.set_px(5, head_y + 5, eye_col)
		var beak_w: int = 4 if is_pelican else 3
		c.fill_rect(3 - beak_w + 1, head_y + 6, beak_w, 2, beak_col)
		c.set_px(3 - beak_w + 1, head_y + 7, tip_col)
		if is_pelican:
			c.fill_rect(1, head_y + 8, 3, 2, tip_col)
	elif facing == "right":
		c.fill_rect(7, head_y + 3, 6, 6, cheek_col)
		c.set_px(10, head_y + 5, eye_col)
		var beak_w: int = 4 if is_pelican else 3
		c.fill_rect(12, head_y + 6, beak_w, 2, beak_col)
		c.set_px(12 + beak_w - 1, head_y + 7, tip_col)
		if is_pelican:
			c.fill_rect(12, head_y + 8, 3, 2, tip_col)


static func _draw_flying_bird(style: Dictionary, frame: int) -> Texture2D:
	var c: PixelCanvas = PixelCanvasScript.new(20, 20)
	var body_col: Color = style["body"]
	var belly_col: Color = style["belly"]
	var beak_col: Color = style["beak"]
	var tip_col: Color = style["beak_tip"]

	# Horizontal puffin silhouette facing right for flight cutscene
	c.fill_rect(5, 8, 9, 5, body_col)
	c.fill_rect(6, 10, 7, 3, belly_col)
	# Head & cheek
	c.fill_rect(12, 6, 4, 5, body_col)
	c.fill_rect(13, 8, 3, 3, style["cheek"])
	c.set_px(14, 8, Config.PALETTE_OUTLINE)
	# Beak
	c.fill_rect(16, 8, 3, 2, beak_col)
	c.set_px(18, 8, tip_col)
	# Tail & trailing feet
	c.fill_rect(2, 9, 3, 2, body_col.darkened(0.15))
	c.fill_rect(3, 11, 2, 1, style["feet"])
	# Flapping wing across 4 frames
	var wing_phase: int = frame % 4
	if wing_phase == 0:
		c.fill_rect(7, 3, 5, 5, body_col.lightened(0.1))
	elif wing_phase == 1:
		c.fill_rect(7, 6, 5, 3, body_col.lightened(0.08))
	elif wing_phase == 2:
		c.fill_rect(7, 11, 5, 5, body_col.darkened(0.12))
	else:
		c.fill_rect(7, 7, 5, 3, body_col.lightened(0.06))

	c.apply_outline(Config.PALETTE_OUTLINE)
	return c.to_texture()


static func _parse_variant(variant: String) -> Dictionary:
	var result: Dictionary = {"facing": "down", "anim": "idle", "frame": 0}
	if variant.is_empty():
		return result
	var parts: PackedStringArray = variant.split("_")
	var idx: int = 0
	if parts[0] in ["down", "up", "left", "right"]:
		result["facing"] = parts[0]
		idx = 1
	if idx < parts.size():
		if parts[idx] == "hold" and idx + 1 < parts.size() and parts[idx + 1] == "up":
			result["anim"] = "hold_up"
			idx += 2
		else:
			result["anim"] = parts[idx]
			idx += 1
	if idx < parts.size() and parts[idx].is_valid_int():
		result["frame"] = int(parts[idx])
	return result
