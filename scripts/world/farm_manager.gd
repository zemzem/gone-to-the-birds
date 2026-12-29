class_name FarmManager
extends Node
## Manages tilled soil, watering, crop planting/growth, rain auto-watering,
## unplanted soil reversion (3 days), and seasonal withering (Section 10).

const CropScene = preload("res://scenes/crop.tscn")

var grid: WorldGrid = null
var overlay_layer: TileMapLayer = null
var entities_root: Node2D = null
var tile_coords: Dictionary = {}

# key "x_y" -> {watered: bool, dry_days: int}
var soil_state: Dictionary = {}
# key "x_y" -> CropEntity
var crops: Dictionary = {}


func bind(p_grid: WorldGrid, p_overlay: TileMapLayer, p_entities: Node2D, p_coords: Dictionary) -> void:
	grid = p_grid
	overlay_layer = p_overlay
	entities_root = p_entities
	tile_coords = p_coords


func update_tile_coords(p_coords: Dictionary) -> void:
	tile_coords = p_coords
	_repaint_all_soil()


func _key(tile: Vector2i) -> String:
	return "%d_%d" % [tile.x, tile.y]


func is_tilled(tile: Vector2i) -> bool:
	return soil_state.has(_key(tile))


func can_till(tile: Vector2i) -> bool:
	if grid == null or not grid.is_tillable(tile):
		return false
	var k: String = _key(tile)
	if crops.has(k):
		var c: CropEntity = crops[k] as CropEntity
		return c != null and c.withered
	return not soil_state.has(k)


func till(tile: Vector2i) -> bool:
	if not can_till(tile):
		return false
	var k: String = _key(tile)
	if crops.has(k):
		var c: CropEntity = crops[k] as CropEntity
		if c != null and is_instance_valid(c) and c.withered:
			c.queue_free()
			crops.erase(k)
			_spawn_particles(tile, Config.PALETTE_ISLAND_BASE["soil_dry"] as Color)
			AudioManager.play("till")
			return true
		return false

	var is_raining: bool = GameClock.current_weather == "rain"
	soil_state[k] = {"watered": is_raining, "dry_days": 0}
	_paint_soil_tile(tile)
	GameFeelFx.spawn_tile_flash(entities_root, tile, Color(0.95, 0.88, 0.72, 0.55))
	_spawn_particles(tile, Config.PALETTE_ISLAND_BASE["soil_dry"] as Color)
	AudioManager.play("till")
	EventBus.soil_tilled.emit(tile)
	return true


func can_water(tile: Vector2i) -> bool:
	return is_tilled(tile)


func water(tile: Vector2i) -> bool:
	if not can_water(tile):
		return false
	var k: String = _key(tile)
	var st: Dictionary = soil_state[k] as Dictionary
	st["watered"] = true
	st["dry_days"] = 0
	soil_state[k] = st
	_paint_soil_tile(tile)
	GameFeelFx.spawn_tile_flash(entities_root, tile, Color(0.55, 0.82, 1.0, 0.55))
	_spawn_particles(tile, Config.PALETTE_ISLAND_BASE["shallow"] as Color)
	AudioManager.play("water")
	EventBus.crop_watered.emit(tile)
	return true


func find_crop_def_for_seed(seed_item_id: String) -> CropDef:
	for raw_id: Variant in Db.crops.keys():
		var def: CropDef = Db.get_crop(String(raw_id)) as CropDef
		if def != null and def.seed_item == seed_item_id:
			return def
	return null


func can_plant(tile: Vector2i, seed_item_id: String) -> bool:
	var k: String = _key(tile)
	if not soil_state.has(k) or crops.has(k):
		return false
	var def: CropDef = find_crop_def_for_seed(seed_item_id)
	return def != null and def.grows_in_season(GameClock.current_season)


func plant(tile: Vector2i, seed_item_id: String) -> bool:
	var def: CropDef = find_crop_def_for_seed(seed_item_id)
	if def == null:
		return false
	if not def.grows_in_season(GameClock.current_season):
		Inventory.emit_toast("%s won't grow in %s." % [def.id.capitalize(), GameClock.current_season.capitalize()], "")
		return false
	var k: String = _key(tile)
	if not soil_state.has(k) or crops.has(k):
		return false

	var crop: CropEntity = CropScene.instantiate() as CropEntity
	entities_root.add_child(crop)
	crop.setup(def.id, tile, 0, false)
	crop.harvested.connect(_on_crop_harvested)
	crops[k] = crop
	AudioManager.play("till")
	EventBus.crop_planted.emit(def.id, tile)
	return true


func on_rollover(days_elapsed: int) -> void:
	var raining_now: bool = GameClock.current_weather == "rain"
	var to_revert: Array[String] = []

	for k: String in soil_state.keys():
		var st: Dictionary = soil_state[k] as Dictionary
		var was_watered: bool = bool(st.get("watered", false))
		if crops.has(k):
			var crop: CropEntity = crops[k] as CropEntity
			if crop != null and is_instance_valid(crop):
				if was_watered:
					crop.advance_one_day()
				crop.check_season_wither(GameClock.current_season)
			st["dry_days"] = 0
		else:
			var dry_n: int = int(st.get("dry_days", 0)) + days_elapsed
			st["dry_days"] = dry_n
			if dry_n >= Config.SOIL_REVERT_DAYS:
				to_revert.append(k)
		st["watered"] = raining_now
		soil_state[k] = st

	for k: String in to_revert:
		soil_state.erase(k)
		var t: Vector2i = _parse_key(k)
		if overlay_layer != null:
			overlay_layer.erase_cell(t)
		if grid != null:
			grid.set_overlay(t, WorldGrid.OverlayKind.NONE)

	_repaint_all_soil()


func on_weather_changed(kind: String) -> void:
	if kind == "rain":
		for k: String in soil_state.keys():
			var st: Dictionary = soil_state[k] as Dictionary
			st["watered"] = true
			soil_state[k] = st
		_repaint_all_soil()


func on_season_changed(season: String) -> void:
	for k: String in crops.keys():
		var c: CropEntity = crops[k] as CropEntity
		if c != null and is_instance_valid(c):
			c.check_season_wither(season)


func export_state() -> Dictionary:
	var crops_out: Dictionary = {}
	for k: String in crops.keys():
		var c: CropEntity = crops[k] as CropEntity
		if c != null and is_instance_valid(c):
			crops_out[k] = c.serialize_state()
	return {
		"soil": soil_state.duplicate(true),
		"crops": crops_out,
	}


func import_state(soil_in: Dictionary, crops_in: Dictionary) -> void:
	soil_state = soil_in.duplicate(true)
	_repaint_all_soil()
	for k: String in crops_in.keys():
		var d: Dictionary = crops_in[k] as Dictionary
		var t_arr: Array = d.get("tile", []) as Array
		if t_arr.size() != 2:
			continue
		var tile := Vector2i(int(t_arr[0]), int(t_arr[1]))
		var crop: CropEntity = CropScene.instantiate() as CropEntity
		entities_root.add_child(crop)
		crop.setup(String(d.get("crop_id", "turnip")), tile, int(d.get("days_grown", 0)), bool(d.get("withered", false)))
		crop.harvested.connect(_on_crop_harvested)
		crops[k] = crop


func _on_crop_harvested(crop: CropEntity, removed: bool) -> void:
	if removed:
		crops.erase(_key(crop.tile_pos))


func _repaint_all_soil() -> void:
	for k: String in soil_state.keys():
		_paint_soil_tile(_parse_key(k))


func _paint_soil_tile(tile: Vector2i) -> void:
	if overlay_layer == null or grid == null:
		return
	var k: String = _key(tile)
	if not soil_state.has(k):
		return
	var watered: bool = bool((soil_state[k] as Dictionary).get("watered", false))
	var ov_kind: int = WorldGrid.OverlayKind.SOIL_WET if watered else WorldGrid.OverlayKind.SOIL_DRY
	grid.set_overlay(tile, ov_kind)
	var id_str: String = "soil_wet" if watered else "soil_dry"
	if tile_coords.has(id_str):
		overlay_layer.set_cell(tile, 0, tile_coords[id_str] as Vector2i)


func _spawn_particles(tile: Vector2i, col: Color) -> void:
	if entities_root == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = GridUtil.tile_to_world_center(tile)
	p.emitting = true
	p.one_shot = true
	p.amount = 6
	p.lifetime = 0.35
	p.explosiveness = 0.9
	p.direction = Vector2(0.0, -1.0)
	p.spread = 80.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 28.0
	p.gravity = Vector2(0.0, 60.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 2.0
	p.color = col
	entities_root.add_child(p)
	entities_root.get_tree().create_timer(0.5).timeout.connect(p.queue_free)


func _parse_key(k: String) -> Vector2i:
	var parts: PackedStringArray = k.split("_")
	if parts.size() == 2:
		return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO

# TODO(HOOK): fertilizer, sprinklers, quality tiers, scarecrows.
