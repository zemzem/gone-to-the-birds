extends Node
## Central configuration and tuning constants for Gone to the Birds.
## All gameplay, display, palette, clock, and balance numbers live here.

const DEBUG: bool = true

# --- Display & Grid ---
const VIEW_W: int = 384
const VIEW_H: int = 216
const TILE_SIZE: int = 16
const DEFAULT_WIN_W: int = 1152
const DEFAULT_WIN_H: int = 648
const FADE_DURATION_SEC: float = 0.3
const TALL_SPRITE_FADE_ALPHA: float = 0.45

# --- Collision Layer Bits ---
const LAYER_TERRAIN: int = 1
const LAYER_PLAYER: int = 2
const LAYER_NPC: int = 3
const LAYER_INTERACTABLE: int = 4
const LAYER_GROUND_ITEM: int = 5
const LAYER_CRITTER: int = 6

# --- Area Dimensions (in tiles) ---
const APT_WIDTH: int = 24
const APT_HEIGHT: int = 16
const CITY_WIDTH: int = 48
const CITY_HEIGHT: int = 40
const ISLAND_WIDTH: int = 80
const ISLAND_HEIGHT: int = 60
const INTERIOR_WIDTH: int = 12
const INTERIOR_HEIGHT: int = 9

# --- Bird Island Fixed Geography (Section 4.4) ---
const ISLAND_NORTH_TOP_END: int = 2
const ISLAND_NORTH_FACE_END: int = 5
const ISLAND_WEST_CLIFF_END: int = 3
const ISLAND_EAST_CLIFF_START: int = 76
const ISLAND_HEADLAND_END_Y: int = 56
const ISLAND_TERRACE_FACE_Y: int = 18
const ISLAND_TERRACE_HEIGHT: int = 2
const ISLAND_STAIR_WEST_X: int = 20
const ISLAND_STAIR_EAST_X: int = 58
const ISLAND_STAIR_WIDTH: int = 2
const ISLAND_BEACH_START_Y: int = 50
const ISLAND_WET_SAND_Y: int = 55
const ISLAND_FOAM_Y: int = 56
const ISLAND_SHALLOW_Y: int = 57
const ISLAND_DEEP_START_Y: int = 58
const ISLAND_DOCK_RECT: Rect2i = Rect2i(40, 54, 3, 4)
const ISLAND_ARRIVAL_SPAWN: Vector2i = Vector2i(41, 56)
const ISLAND_FLOOD_START: Vector2i = Vector2i(41, 55)
const ISLAND_POND_RECT: Rect2i = Rect2i(40, 6, 9, 7)
const ISLAND_WATERFALL_X: int = 43
const ISLAND_WATERFALL_WIDTH: int = 2
const ISLAND_UNCLE_RECT: Rect2i = Rect2i(14, 24, 5, 3)
const ISLAND_UNCLE_DOOR: Vector2i = Vector2i(16, 26)
const ISLAND_UNCLE_SPAWN: Vector2i = Vector2i(16, 27)
const ISLAND_CRATE_TILE: Vector2i = Vector2i(19, 27)
const ISLAND_MAILBOX_TILE: Vector2i = Vector2i(13, 27)
const ISLAND_WELCOME_PACK_TILE: Vector2i = Vector2i(15, 27)
const ISLAND_FARM_RECT: Rect2i = Rect2i(10, 30, 13, 9)
const ISLAND_FARM_GATE: Vector2i = Vector2i(16, 30)
const ISLAND_PLAZA_RECT: Rect2i = Rect2i(38, 30, 8, 6)
const ISLAND_NOTICE_BOARD_TILE: Vector2i = Vector2i(39, 30)
const ISLAND_MARKET_STALL_RECT: Rect2i = Rect2i(42, 30, 3, 1)
const ISLAND_BIRDBATH_TILE: Vector2i = Vector2i(41, 33)
const ISLAND_VILLAGER_LOTS: Array[Vector2i] = [
	Vector2i(32, 23),
	Vector2i(50, 23),
	Vector2i(62, 23),
	Vector2i(32, 40),
	Vector2i(52, 40),
	Vector2i(64, 40),
]
const ISLAND_VILLAGER_LOT_SIZE: Vector2i = Vector2i(5, 3)
const ISLAND_VILLAGER_PICK_COUNT: int = 3
const ISLAND_CLIFF_MIN_RUN: int = 4
const ISLAND_CLIFF_STAIR_MARGIN: int = 3
const ISLAND_CLIFF_POND_LOCK_MIN_X: int = 38
const ISLAND_CLIFF_POND_LOCK_MAX_X: int = 50
const ISLAND_VERIFY_SEED_COUNT: int = 20

# --- Player & Movement ---
const PLAYER_WALK_SPEED: float = 90.0
const PLAYER_SNEAK_SPEED: float = 40.0
const PLAYER_EXHAUSTED_SPEED: float = 50.0
const PLAYER_CORNER_SLIDE_PX: float = 4.0
const PLAYER_TARGET_REACH_PX: float = 14.0
const INTERACT_BOX_SIZE_PX: float = 20.0
const PLAYER_FOOTPRINT_W: int = 10
const PLAYER_FOOTPRINT_H: int = 6
const TOOL_LOCK_SEC: float = 0.35
const HOLD_UP_LOCK_SEC: float = 0.6
const PICKUP_ZIP_SEC: float = 0.15
const TREE_WOBBLE_SEC: float = 0.3
const FLIGHT_CUTSCENE_SEC: float = 5.0
const FLIGHT_SKIP_AFTER_SEC: float = 1.5

# --- Energy & Economy ---
const MAX_ENERGY: int = 100
const WELCOME_PACK_COINS: int = 200
const WELCOME_PACK_SEEDS: int = 5
const WATERING_CAN_MAX_CHARGES: int = 20
const SHOP_SELL_RATE: float = 0.8
const REQUEST_REWARD_MULT: float = 2.0
const TOOL_ENERGY_COST: Dictionary = {
	"hoe": 2,
	"watering_can": 1,
	"axe": 3,
	"pickaxe": 3,
	"net": 1,
	"fishing_rod": 2,
}

# --- Inventory ---
const HOTBAR_SLOTS: int = 8
const BACKPACK_SLOTS: int = 24
const TOTAL_INVENTORY_SLOTS: int = 32
const CHEST_SLOTS: int = 24
const DEFAULT_MAX_STACK: int = 99
const MAX_TOASTS: int = 3

# --- Nature, Farming & Collecting ---
const TREE_LEAF_HITS: int = 3
const TREE_STUMP_HITS: int = 1
const TREE_REGROW_DAYS: int = 7
const TREE_MAX_FRUIT: int = 3
const ROCK_HITS: int = 2
const ROCK_WEEKLY_TARGET: int = 8
const SOIL_REVERT_DAYS: int = 3
const DAILY_FORAGE_COUNT: int = 6
const DAILY_SHELL_COUNT: int = 3
const CRITTER_SPAWN_INTERVAL_SEC: float = 10.0
const CRITTER_MAX_ALIVE: int = 6
const CRITTER_MIN_SPAWN_DIST_TILES: int = 6
const CRITTER_DESPAWN_SEC: float = 120.0
const FISH_WAIT_MIN_SEC: float = 2.0
const FISH_WAIT_MAX_SEC: float = 6.0
const FISH_WAIT_RAIN_MIN_SEC: float = 1.0
const FISH_WAIT_RAIN_MAX_SEC: float = 3.0
const FISH_BITE_WINDOW_SEC: float = 0.8

# --- NPCs & Friendship ---
const NPC_WALK_SPEED: float = 40.0
const NPC_IDLE_MIN_SEC: float = 2.0
const NPC_IDLE_MAX_SEC: float = 5.0
const NPC_FACE_PLAYER_DIST_TILES: float = 1.5
const FRIENDSHIP_MAX: int = 100
const FRIENDSHIP_PER_HEART: int = 20
const FRIENDSHIP_CHAT_GAIN: int = 2
const FRIENDSHIP_GIFT_LIKED: int = 8
const FRIENDSHIP_GIFT_NEUTRAL: int = 3
const FRIENDSHIP_GIFT_DISLIKED: int = -4
const FRIENDSHIP_REQUEST_GAIN: int = 10
const REQUEST_EXPIRY_DAYS: int = 3

# --- Clock, Seasons & Weather ---
const TIME_MODE: String = "realtime" # "realtime" or "accelerated"
const ROLLOVER_HOUR: int = 5
const ACCEL_SEC_PER_GAME_MIN: float = 0.7
const ACCEL_DAYS_PER_SEASON: int = 28
const SEASONS: Array[String] = ["spring", "summer", "fall", "winter"]
const INTRO_HOUR: int = 8
const INTRO_MINUTE: int = 0
const INTRO_WEEKDAY: String = "Sunday"
const INTRO_SEASON: String = "spring"
const DUSK_WINDOW_GLOW_START_HOUR: int = 18
const DUSK_WINDOW_GLOW_END_HOUR: int = 6
const WEATHER_CHANCE: Dictionary = {
	"spring": 0.25,
	"summer": 0.15,
	"fall": 0.30,
	"winter": 0.25,
}
const RAIN_TINT_DARKEN: float = 0.15

# --- 24-Hour Outdoor Lighting Keyframes (minutes from midnight -> Color) ---
const LIGHTING_KEYFRAMES: Array[Dictionary] = [
	{"minute": 0, "color": Color("#232B58")},
	{"minute": 270, "color": Color("#2A3566")},
	{"minute": 360, "color": Color("#FFD9B0")},
	{"minute": 480, "color": Color("#FFFFFF")},
	{"minute": 1020, "color": Color("#FFF1DC")},
	{"minute": 1140, "color": Color("#FFA877")},
	{"minute": 1230, "color": Color("#5A5FA8")},
	{"minute": 1350, "color": Color("#2A3566")},
	{"minute": 1440, "color": Color("#232B58")},
]
const INTERIOR_WARM_TINT: Color = Color("#FFF7EB")

# --- Saving ---
const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 1

# --- Palettes (Section 3) ---
const PALETTE_OUTLINE: Color = Color("#241C16")
const PALETTE_CONTACT: Color = Color("#1F1813")
const PALETTE_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.25)

const PALETTE_ISLAND_BASE: Dictionary = {
	"grass": Color("#79A85A"),
	"grass_dark": Color("#5E8C47"),
	"path": Color("#C2A878"),
	"paving": Color("#B7B2A6"),
	"sand": Color("#E6CC96"),
	"wet_sand": Color("#CDB27E"),
	"foam": Color("#EAF6F8"),
	"shallow": Color("#6FB3DC"),
	"deep": Color("#4A86C5"),
	"cliff_face": Color("#9A9384"),
	"cliff_side": Color("#857E71"),
	"cliff_shadow": Color("#7C7568"),
	"cliff_lip": Color("#B5D68C"),
	"wood": Color("#8B5E3C"),
	"dock_wood": Color("#9C7248"),
	"roof": Color("#C45B45"),
	"wall_plaster": Color("#EADBC0"),
	"soil_dry": Color("#9B7653"),
	"soil_wet": Color("#6B4E37"),
	"ui_panel": Color("#F4E9D0"),
	"ui_border": Color("#6B4F2A"),
	"ui_text": Color("#3A2A18"),
	"canopy_top": Color("#6AA64F"),
	"canopy_front": Color("#4F843C"),
	"canopy_fruit_top": Color("#82BC5E"),
	"canopy_fruit_front": Color("#639945"),
	"blossom": Color("#F5B8C8"),
	"window_day": Color("#7FA8C4"),
	"window_night": Color("#FFE07A"),
}

const PALETTE_SEASON_OVERRIDES: Dictionary = {
	"spring": {},
	"summer": {
		"grass": Color("#5F9C48"),
		"grass_dark": Color("#487E36"),
		"cliff_lip": Color("#8EC26A"),
		"canopy_top": Color("#4E923E"),
		"canopy_front": Color("#39732D"),
		"canopy_fruit_top": Color("#68AD4E"),
		"canopy_fruit_front": Color("#4D8C39"),
	},
	"fall": {
		"grass": Color("#B8984C"),
		"grass_dark": Color("#997B3A"),
		"cliff_lip": Color("#D4B56A"),
		"canopy_top": Color("#D97438"),
		"canopy_front": Color("#B05328"),
		"canopy_fruit_top": Color("#E3A33B"),
		"canopy_fruit_front": Color("#BD7B26"),
	},
	"winter": {
		"grass": Color("#DCE8F0"),
		"grass_dark": Color("#C2D4E2"),
		"path": Color("#B8AFA2"),
		"sand": Color("#D6C9A8"),
		"cliff_lip": Color("#F2F7FA"),
		"canopy_top": Color("#E8F0F5"),
		"canopy_front": Color("#8A7B70"),
		"canopy_fruit_top": Color("#EEF4F8"),
		"canopy_fruit_front": Color("#9A8B7E"),
	},
}

const PALETTE_CITY: Dictionary = {
	"asphalt": Color("#6A6E78"),
	"crosswalk": Color("#D8D4C8"),
	"sidewalk": Color("#C4BFB4"),
	"plaza_stone": Color("#B4AFA4"),
	"tower_wall": Color("#D2CBBF"),
	"tower_roof": Color("#8B919C"),
	"glass_window": Color("#7FA8C4"),
	"bank_marble": Color("#E3DFD5"),
	"bank_gold": Color("#D4A942"),
	"shop_awning_a": Color("#C95B48"),
	"shop_awning_b": Color("#F2E8D5"),
	"planter": Color("#7E6954"),
	"elevator_metal": Color("#9FA8B2"),
	"apt_floor_wood": Color("#B88E62"),
	"kitchen_tile": Color("#DDD7C8"),
	"closed_sign": Color("#8C3B32"),
}

const PALETTE_PUFFIN: Dictionary = {
	"dark": Color("#282B33"),
	"white": Color("#F4F5F7"),
	"beak_orange": Color("#E8642C"),
	"beak_yellow": Color("#F4B942"),
	"feet": Color("#E87A30"),
}


static func get_island_palette(season: String = "spring") -> Dictionary:
	var pal: Dictionary = PALETTE_ISLAND_BASE.duplicate()
	if PALETTE_SEASON_OVERRIDES.has(season):
		var overrides: Dictionary = PALETTE_SEASON_OVERRIDES[season]
		for k: String in overrides.keys():
			pal[k] = overrides[k]
	return pal
