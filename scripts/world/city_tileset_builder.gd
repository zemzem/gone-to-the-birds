class_name CityTileSetBuilder
extends RefCounted
## Builds a Godot 4 TileSet in code for City Exterior, High-Rise Apartment, and Interiors.

const CITY_TILE_SPECS: Array[Dictionary] = [
	{"id": "asphalt", "art": "tile_asphalt", "solid": false},
	{"id": "crosswalk", "art": "tile_crosswalk", "solid": false},
	{"id": "sidewalk", "art": "tile_sidewalk", "solid": false},
	{"id": "plaza_stone", "art": "tile_plaza_stone", "solid": false},
	{"id": "seawall", "art": "tile_seawall", "solid": true},
	{"id": "city_hedge", "art": "tile_city_hedge", "solid": true},
	{"id": "shallow_water", "art": "tile_shallow_water", "solid": true},
	{"id": "deep_water", "art": "tile_deep_water", "solid": true},
	{"id": "dock_plank", "art": "tile_dock_plank", "solid": false},
	{"id": "dock_south", "art": "tile_dock_south_edge", "solid": false},
	{"id": "grass", "art": "tile_grass", "solid": false},
	{"id": "apt_wood", "art": "tile_apt_wood", "solid": false},
	{"id": "kitchen_tile", "art": "tile_kitchen_tile", "solid": false},
	{"id": "nest_floor", "art": "tile_nest_floor", "solid": false},
	{"id": "interior_wall_n", "art": "tile_interior_wall_n", "solid": true},
	{"id": "interior_wall_cap", "art": "tile_interior_wall_cap", "solid": true},
	{"id": "interior_wall_ew", "art": "tile_interior_wall_ew", "solid": true},
]


static func build_tileset() -> Dictionary:
	var ts: int = Config.TILE_SIZE
	var count: int = CITY_TILE_SPECS.size()
	var atlas_img: Image = Image.create_empty(count * ts, ts, false, Image.FORMAT_RGBA8)
	atlas_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var coords_by_id: Dictionary = {}
	for i: int in range(count):
		var spec: Dictionary = CITY_TILE_SPECS[i]
		var tex: Texture2D = Art.get_texture(String(spec["art"]), "spring")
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
		if bool(CITY_TILE_SPECS[i]["solid"]):
			var td: TileData = source.get_tile_data(coord, 0)
			if td != null:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_poly)

	tileset.add_source(source, 0)
	return {
		"tileset": tileset,
		"coords": coords_by_id,
	}
