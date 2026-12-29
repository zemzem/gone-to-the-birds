class_name WorldGrid
extends RefCounted
## Logical 2D tile grid serving as single source of truth for every game area (Section 4).

enum TileKind {
	NONE = 0,
	GRASS,
	GRASS_ALT,
	SAND,
	WET_SAND,
	FOAM,
	SHALLOW_WATER,
	DEEP_WATER,
	POND_WATER,
	DOCK_PLANK,
	DOCK_SOUTH,
	CLIFF_TOP,
	CLIFF_LIP_N,
	CLIFF_FACE_UPPER,
	CLIFF_FACE_BASE,
	CLIFF_SIDE_W,
	CLIFF_SIDE_E,
	CLIFF_OUTER_SW,
	CLIFF_OUTER_SE,
	CLIFF_OUTER_NW,
	CLIFF_OUTER_NE,
	CLIFF_INNER_SW,
	CLIFF_INNER_SE,
	CLIFF_INNER_NW,
	CLIFF_INNER_NE,
	STAIRS,
	WATERFALL,
}

enum OverlayKind {
	NONE = 0,
	PATH,
	PAVING,
	SOIL_DRY,
	SOIL_WET,
	WATER_BANK_N,
	FENCE_H,
	FENCE_V,
}

enum WaterKind {
	NONE = 0,
	SEA = 1,
	POND = 2,
}

var width: int = 0
var height: int = 0
var seed_used: int = 0
var chosen_lots: Array[Vector2i] = []

var _ground: PackedInt32Array = PackedInt32Array()
var _overlay: PackedInt32Array = PackedInt32Array()
var _cliff: PackedInt32Array = PackedInt32Array()
var _walkable: PackedByteArray = PackedByteArray()
var _tillable: PackedByteArray = PackedByteArray()
var _reserved: PackedByteArray = PackedByteArray()
var _water: PackedByteArray = PackedByteArray()
var _elevation: PackedByteArray = PackedByteArray()


func _init(w: int, h: int) -> void:
	width = w
	height = h
	var count: int = w * h
	_ground.resize(count)
	_overlay.resize(count)
	_cliff.resize(count)
	_walkable.resize(count)
	_tillable.resize(count)
	_reserved.resize(count)
	_water.resize(count)
	_elevation.resize(count)
	_ground.fill(TileKind.GRASS)
	_overlay.fill(OverlayKind.NONE)
	_cliff.fill(TileKind.NONE)
	_walkable.fill(1)
	_tillable.fill(0)
	_reserved.fill(0)
	_water.fill(WaterKind.NONE)
	_elevation.fill(1)


func in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < width and tile.y < height


func _idx(tile: Vector2i) -> int:
	return tile.y * width + tile.x


func get_ground(tile: Vector2i) -> int:
	if not in_bounds(tile):
		return TileKind.NONE
	return _ground[_idx(tile)]


func set_ground(tile: Vector2i, kind: int) -> void:
	if in_bounds(tile):
		_ground[_idx(tile)] = kind


func get_overlay(tile: Vector2i) -> int:
	if not in_bounds(tile):
		return OverlayKind.NONE
	return _overlay[_idx(tile)]


func set_overlay(tile: Vector2i, kind: int) -> void:
	if in_bounds(tile):
		_overlay[_idx(tile)] = kind


func get_cliff(tile: Vector2i) -> int:
	if not in_bounds(tile):
		return TileKind.NONE
	return _cliff[_idx(tile)]


func set_cliff(tile: Vector2i, kind: int) -> void:
	if in_bounds(tile):
		_cliff[_idx(tile)] = kind


func is_walkable(tile: Vector2i) -> bool:
	if not in_bounds(tile):
		return false
	return _walkable[_idx(tile)] == 1


func set_walkable(tile: Vector2i, value: bool) -> void:
	if in_bounds(tile):
		_walkable[_idx(tile)] = 1 if value else 0


func is_tillable(tile: Vector2i) -> bool:
	if not in_bounds(tile):
		return false
	return _tillable[_idx(tile)] == 1


func set_tillable(tile: Vector2i, value: bool) -> void:
	if in_bounds(tile):
		_tillable[_idx(tile)] = 1 if value else 0


func is_reserved(tile: Vector2i) -> bool:
	if not in_bounds(tile):
		return true
	return _reserved[_idx(tile)] == 1


func set_reserved(tile: Vector2i, value: bool) -> void:
	if in_bounds(tile):
		_reserved[_idx(tile)] = 1 if value else 0


func get_water_kind(tile: Vector2i) -> int:
	if not in_bounds(tile):
		return WaterKind.NONE
	return _water[_idx(tile)]


func set_water_kind(tile: Vector2i, kind: int) -> void:
	if in_bounds(tile):
		_water[_idx(tile)] = kind


func get_elevation(tile: Vector2i) -> int:
	if not in_bounds(tile):
		return 0
	return _elevation[_idx(tile)]


func set_elevation(tile: Vector2i, elev: int) -> void:
	if in_bounds(tile):
		_elevation[_idx(tile)] = elev


static func is_cliff_face_or_side(kind: int) -> bool:
	return kind in [
		TileKind.CLIFF_FACE_UPPER,
		TileKind.CLIFF_FACE_BASE,
		TileKind.CLIFF_SIDE_W,
		TileKind.CLIFF_SIDE_E,
		TileKind.CLIFF_OUTER_SW,
		TileKind.CLIFF_OUTER_SE,
		TileKind.CLIFF_OUTER_NW,
		TileKind.CLIFF_OUTER_NE,
		TileKind.CLIFF_INNER_SW,
		TileKind.CLIFF_INNER_SE,
		TileKind.CLIFF_INNER_NW,
		TileKind.CLIFF_INNER_NE,
		TileKind.WATERFALL,
	]


static func is_diagonal_cliff(kind: int) -> bool:
	return kind in [
		TileKind.CLIFF_OUTER_SW,
		TileKind.CLIFF_OUTER_SE,
		TileKind.CLIFF_OUTER_NW,
		TileKind.CLIFF_OUTER_NE,
		TileKind.CLIFF_INNER_SW,
		TileKind.CLIFF_INNER_SE,
		TileKind.CLIFF_INNER_NW,
		TileKind.CLIFF_INNER_NE,
	]
