class_name PlaceholderArt
extends RefCounted
## Central placeholder texture registry and generator router.
## Every visual in Gone to the Birds is registered here with its category, seasonal flag,
## and 3/4 oblique footprint + Y-sort line metadata for F3 debug verification (Section 2.5).

const ArtBirdsScript = preload("res://scripts/util/art/art_birds.gd")
const ArtTilesIslandScript = preload("res://scripts/util/art/art_tiles_island.gd")
const ArtTilesCityScript = preload("res://scripts/util/art/art_tiles_city.gd")
const ArtBuildingsScript = preload("res://scripts/util/art/art_buildings.gd")
const ArtNatureScript = preload("res://scripts/util/art/art_nature.gd")
const ArtPropsScript = preload("res://scripts/util/art/art_props.gd")
const ArtItemsScript = preload("res://scripts/util/art/art_items.gd")
const ArtCrittersScript = preload("res://scripts/util/art/art_critters.gd")

const REGISTRY: Dictionary = {
	# --- Birds (16x24, 10x6 feet footprint, sort at bottom edge y=23) ---
	"puffin": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_mom": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_pippa": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_bram": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_lumi": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_gully": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_city_pigeon": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},
	"npc_city_sparrow": {"category": "Birds", "module": "birds", "seasonal": false, "footprint": Rect2i(3, 17, 10, 6), "sort_y": 23},

	# --- Buildings (footprint = base rectangle only, sort at south edge) ---
	"house_uncle": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},
	"house_pippa": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},
	"house_bram": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},
	"house_lumi": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},
	"city_highrise": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 64, 96, 48), "sort_y": 112},
	"city_shop": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},
	"city_bank": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 48, 96, 48), "sort_y": 96},
	"city_cafe": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},
	"city_post": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 48, 80, 48), "sort_y": 96},
	"city_harbor": {"category": "Buildings", "module": "buildings", "seasonal": false, "footprint": Rect2i(0, 32, 80, 48), "sort_y": 80},

	# --- Docks ---
	"dock_city": {"category": "Docks", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(0, 0, 64, 54), "sort_y": -1},
	"dock_island": {"category": "Docks", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(0, 0, 48, 54), "sort_y": -1},
	"tile_dock_plank": {"category": "Docks", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_dock_south_edge": {"category": "Docks", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},

	# --- Island & Cliff Tiles ---
	"tile_grass": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_grass_alt": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_path": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_paving": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_sand": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_wet_sand": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_foam": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_shallow_water": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_deep_water": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_water_bank_n": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_soil_dry": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_soil_wet": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_cliff_top": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_cliff_lip_n": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_cliff_face_upper": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_face_base": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_side_w": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_side_e": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_outer_sw": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_outer_se": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_outer_nw": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_outer_ne": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_inner_sw": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_inner_se": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_inner_nw": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_cliff_inner_ne": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_stairs": {"category": "Island Tiles", "module": "tiles_island", "seasonal": true, "footprint": Rect2i(), "sort_y": -1},
	"tile_waterfall": {"category": "Island Tiles", "module": "tiles_island", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},

	# --- City & Interior Tiles ---
	"tile_asphalt": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_crosswalk": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_sidewalk": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_plaza_stone": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_seawall": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_city_hedge": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_apt_wood": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_kitchen_tile": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_nest_floor": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tile_interior_wall_n": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_interior_wall_cap": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},
	"tile_interior_wall_ew": {"category": "City & Interior Tiles", "module": "tiles_city", "seasonal": false, "footprint": Rect2i(0, 0, 16, 16), "sort_y": -1},

	# --- Nature ---
	"tree_leaf": {"category": "Nature", "module": "nature", "seasonal": true, "footprint": Rect2i(16, 48, 16, 16), "sort_y": 62},
	"tree_fruit": {"category": "Nature", "module": "nature", "seasonal": true, "footprint": Rect2i(16, 48, 16, 16), "sort_y": 62},
	"stump": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(2, 4, 12, 8), "sort_y": 11},
	"rock": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(2, 10, 12, 9), "sort_y": 19},
	"bush": {"category": "Nature", "module": "nature", "seasonal": true, "footprint": Rect2i(1, 8, 14, 9), "sort_y": 17},
	"flower": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 8},
	"forage_herb": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 9},
	"forage_berry": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 9},
	"forage_mushroom": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 9},
	"forage_pinecone": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 9},
	"shell_spiral": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 9},
	"shell_flat": {"category": "Nature", "module": "nature", "seasonal": false, "footprint": Rect2i(), "sort_y": 9},

	# --- Props & Furniture ---
	"crate": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 14, 12), "sort_y": 20},
	"table": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 30, 16), "sort_y": 24},
	"shipping_crate": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 14, 12), "sort_y": 20},
	"mailbox": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(3, 12, 10, 8), "sort_y": 19},
	"welcome_pack": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 6, 12, 9), "sort_y": 15},
	"notice_board": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 16, 14, 8), "sort_y": 23},
	"market_stall": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 16, 44, 16), "sort_y": 32},
	"birdbath": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 14, 12, 9), "sort_y": 23},
	"lamp_post": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(4, 24, 8, 8), "sort_y": 31},
	"bench": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 6, 28, 10), "sort_y": 15},
	"fountain": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 14, 28, 16), "sort_y": 30},
	"fence_h": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(0, 8, 16, 8), "sort_y": 16},
	"fence_v": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(5, 0, 6, 16), "sort_y": 16},
	"barrel": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 10, 12, 9), "sort_y": 19},
	"elevator_doors": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(0, 24, 32, 8), "sort_y": 32},
	"apt_window": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"nest_bed": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(2, 8, 28, 14), "sort_y": 22},
	"apt_bed": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 30, 16), "sort_y": 24},
	"desk": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 22, 12), "sort_y": 20},
	"sofa": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 46, 16), "sort_y": 24},
	"kitchen_counter": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(0, 8, 48, 16), "sort_y": 24},
	"fridge": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 16, 14, 15), "sort_y": 31},
	"dresser": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 10, 22, 13), "sort_y": 23},
	"potted_plant": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(3, 14, 10, 9), "sort_y": 22},
	"rug": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"chest": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(1, 8, 14, 11), "sort_y": 19},
	"doormat": {"category": "Props & Furniture", "module": "props", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},

	# --- Items, Tools, Crops, Critters, Fish, Icons ---
	"tool_hoe": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tool_watering_can": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tool_axe": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tool_pickaxe": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tool_net": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"tool_fishing_rod": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"seed_turnip": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"seed_bean": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"seed_pumpkin": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"crop_turnip": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": 15},
	"crop_bean": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": 15},
	"crop_pumpkin": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": 15},
	"fruit_cherry": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"fruit_peach": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"fruit_apple": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"fruit_citrus": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"mat_wood": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"mat_stick": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"mat_stone": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"coin_pouch": {"category": "Items & Icons", "module": "items", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"critter_meadow_butterfly": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_grasshopper": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_bark_beetle": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_firefly": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_pond_skater": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_dragonfly": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_cricket": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"critter_snow_moth": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 14},
	"fish_shore_minnow": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"fish_pond_carp": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"fish_silver_darter": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"fish_night_eel": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"bobber": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": 7},
	"icon_sun": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"icon_rain": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"icon_snow": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"icon_heart_full": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"icon_heart_empty": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
	"icon_coin": {"category": "Items & Icons", "module": "critters", "seasonal": false, "footprint": Rect2i(), "sort_y": -1},
}


static func generate(key: String, variant: String, season: String) -> Texture2D:
	var meta: Dictionary = REGISTRY.get(key, {})
	if meta.is_empty():
		push_warning("PlaceholderArt: unknown art key '%s'" % key)
		var fallback := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		fallback.fill(Color.MAGENTA)
		return ImageTexture.create_from_image(fallback)

	match String(meta["module"]):
		"birds":
			return ArtBirdsScript.generate(key, variant)
		"tiles_island":
			return ArtTilesIslandScript.generate(key, variant, season)
		"tiles_city":
			return ArtTilesCityScript.generate(key)
		"buildings":
			return ArtBuildingsScript.generate(key, variant)
		"nature":
			return ArtNatureScript.generate(key, variant, season)
		"props":
			return ArtPropsScript.generate(key, season)
		"items":
			return ArtItemsScript.generate(key, variant)
		"critters":
			return ArtCrittersScript.generate(key)
	return ImageTexture.new()


static func get_metadata(key: String) -> Dictionary:
	return REGISTRY.get(key, {})


static func get_all_keys() -> Array[String]:
	var result: Array[String] = []
	for k: String in REGISTRY.keys():
		result.append(k)
	return result


static func get_keys_by_category() -> Dictionary:
	var grouped: Dictionary = {}
	for k: String in REGISTRY.keys():
		var meta: Dictionary = REGISTRY[k]
		var cat: String = String(meta["category"])
		if not grouped.has(cat):
			var empty_list: Array[String] = []
			grouped[cat] = empty_list
		var arr: Array[String] = grouped[cat]
		arr.append(k)
	return grouped
