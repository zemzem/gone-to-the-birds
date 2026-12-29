class_name TileSetBuilder
extends RefCounted
## Builds a Godot 4 TileSet + packed atlas texture in code from Art.get_texture(key, season).
## Solid cliffs, water, foam, waterfall, and fence tiles carry Layer 1 full-tile collision.

const TILE_SPECS: Array[Dictionary] = [
	{"id": "grass", "art": "tile_grass", "solid": false},
	{"id": "grass_alt", "art": "tile_grass_alt", "solid": false},
	{"id": "path", "art": "tile_path", "solid": false},
	{"id": "paving", "art": "tile_paving", "solid": false},
	{"id": "sand", "art": "tile_sand", "solid": false},
	{"id": "wet_sand", "art": "tile_wet_sand", "solid": false},
	{"id": "foam", "art": "tile_foam", "solid": true},
	{"id": "shallow_water", "art": "tile_shallow_water", "solid": true},
	{"id": "deep_water", "art": "tile_deep_water", "solid": true},
	{"id": "water_bank_n", "art": "tile_water_bank_n", "solid": false},
	{"id": "soil_dry", "art": "tile_soil_dry", "solid": false},
	{"id": "soil_wet", "art": "tile_soil_wet", "solid": false},
	{"id": "dock_plank", "art": "tile_dock_plank", "solid": false},
	{"id": "dock_south", "art": "tile_dock_south_edge", "solid": false},
	{"id": "cliff_top", "art": "tile_cliff_top", "solid": true},
	{"id": "cliff_lip_n", "art": "tile_cliff_lip_n", "solid": false},
	{"id": "cliff_face_upper", "art": "tile_cliff_face_upper", "solid": true},
	{"id": "cliff_face_base", "art": "tile_cliff_face_base", "solid": true},
	{"id": "cliff_side_w", "art": "tile_cliff_side_w", "solid": true},
	{"id": "cliff_side_e", "art": "tile_cliff_side_e", "solid": true},
	{"id": "cliff_outer_sw", "art": "tile_cliff_outer_sw", "solid": true},
	{"id": "cliff_outer_se", "art": "tile_cliff_outer_se", "solid": true},
	{"id": "cliff_outer_nw", "art": "tile_cliff_outer_nw", "solid": true},
	{"id": "cliff_outer_ne", "art": "tile_cliff_outer_ne", "solid": true},
	{"id": "cliff_inner_sw", "art": "tile_cliff_inner_sw", "solid": true},
	{"id": "cliff_inner_se", "art": "tile_cliff_inner_se", "solid": true},
	{"id": "cliff_inner_nw", "art": "tile_cliff_inner_nw", "solid": true},
	{"id": "cliff_inner_ne", "art": "tile_cliff_inner_ne", "solid": true},
	{"id": "stairs", "art": "tile_stairs", "solid": false},
	{"id": "waterfall", "art": "tile_waterfall", "solid": true},
	{"id": "fence_h", "art": "fence_h", "solid": true},
	{"id": "fence_v", "art": "fence_v", "solid": true},
]


static func build_island_tileset(season: String = "spring") -> Dictionary:
	var ts: int = Config.TILE_SIZE
	var count: int = TILE_SPECS.size()
	var atlas_img: Image = Image.create_empty(count * ts, ts, false, Image.FORMAT_RGBA8)
	atlas_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var coords_by_id: Dictionary = {}
	for i: int in range(count):
		var spec: Dictionary = TILE_SPECS[i]
		var art_key: String = String(spec["art"])
		var tex: Texture2D = Art.get_texture(art_key, season)
		if tex != null:
			var src_img: Image = tex.get_image()
			if src_img != null:
				atlas_img.blit_rect(src_img, Rect2i(0, 0, ts, ts), Vector2i(i * ts, 0))
		coords_by_id[String(spec["id"])] = Vector2i(i, 0)

	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(ts, ts)
	tileset.add_physics_layer(0)
	tileset.set_physics_layer_collision_layer(0, 1 << (Config.LAYER_TERRAIN - 1))
	tileset.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(atlas_img)
	source.texture_region_size = Vector2i(ts, ts)

	var half: float = float(ts) * 0.5
	var full_poly := PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])

	for i: int in range(count):
		var coord := Vector2i(i, 0)
		source.create_tile(coord)
		if bool(TILE_SPECS[i]["solid"]):
			var tile_data: TileData = source.get_tile_data(coord, 0)
			if tile_data != null:
				tile_data.add_collision_polygon(0)
				tile_data.set_collision_polygon_points(0, 0, full_poly)

	tileset.add_source(source, 0)
	return {
		"tileset": tileset,
		"coords": coords_by_id,
	}


static func tile_kind_to_id(kind: int) -> String:
	match kind:
		WorldGrid.TileKind.GRASS:
			return "grass"
		WorldGrid.TileKind.GRASS_ALT:
			return "grass_alt"
		WorldGrid.TileKind.SAND:
			return "sand"
		WorldGrid.TileKind.WET_SAND:
			return "wet_sand"
		WorldGrid.TileKind.FOAM:
			return "foam"
		WorldGrid.TileKind.SHALLOW_WATER:
			return "shallow_water"
		WorldGrid.TileKind.DEEP_WATER:
			return "deep_water"
		WorldGrid.TileKind.POND_WATER:
			return "shallow_water"
		WorldGrid.TileKind.DOCK_PLANK:
			return "dock_plank"
		WorldGrid.TileKind.DOCK_SOUTH:
			return "dock_south"
		WorldGrid.TileKind.CLIFF_TOP:
			return "cliff_top"
		WorldGrid.TileKind.CLIFF_LIP_N:
			return "cliff_lip_n"
		WorldGrid.TileKind.CLIFF_FACE_UPPER:
			return "cliff_face_upper"
		WorldGrid.TileKind.CLIFF_FACE_BASE:
			return "cliff_face_base"
		WorldGrid.TileKind.CLIFF_SIDE_W:
			return "cliff_side_w"
		WorldGrid.TileKind.CLIFF_SIDE_E:
			return "cliff_side_e"
		WorldGrid.TileKind.CLIFF_OUTER_SW:
			return "cliff_outer_sw"
		WorldGrid.TileKind.CLIFF_OUTER_SE:
			return "cliff_outer_se"
		WorldGrid.TileKind.CLIFF_OUTER_NW:
			return "cliff_outer_nw"
		WorldGrid.TileKind.CLIFF_OUTER_NE:
			return "cliff_outer_ne"
		WorldGrid.TileKind.CLIFF_INNER_SW:
			return "cliff_inner_sw"
		WorldGrid.TileKind.CLIFF_INNER_SE:
			return "cliff_inner_se"
		WorldGrid.TileKind.CLIFF_INNER_NW:
			return "cliff_inner_nw"
		WorldGrid.TileKind.CLIFF_INNER_NE:
			return "cliff_inner_ne"
		WorldGrid.TileKind.STAIRS:
			return "stairs"
		WorldGrid.TileKind.WATERFALL:
			return "waterfall"
	return ""


static func overlay_kind_to_id(kind: int) -> String:
	match kind:
		WorldGrid.OverlayKind.PATH:
			return "path"
		WorldGrid.OverlayKind.PAVING:
			return "paving"
		WorldGrid.OverlayKind.SOIL_DRY:
			return "soil_dry"
		WorldGrid.OverlayKind.SOIL_WET:
			return "soil_wet"
		WorldGrid.OverlayKind.WATER_BANK_N:
			return "water_bank_n"
		WorldGrid.OverlayKind.FENCE_H:
			return "fence_h"
		WorldGrid.OverlayKind.FENCE_V:
			return "fence_v"
	return ""
