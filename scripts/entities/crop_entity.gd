class_name CropEntity
extends Node2D
## Planted crop entity displaying 4 evenly spaced growth stages + withered state (Section 10).

const SimpleInteractableScript = preload("res://scripts/entities/simple_interactable.gd")

signal harvested(crop: CropEntity, removed: bool)

var crop_id: String = ""
var tile_pos: Vector2i = Vector2i.ZERO
var days_grown: int = 0
var withered: bool = false

var _sprite: Sprite2D = null
var _interact_area: Area2D = null


func setup(p_crop_id: String, tile: Vector2i, p_days_grown: int = 0, p_withered: bool = false) -> void:
	crop_id = p_crop_id
	tile_pos = tile
	days_grown = p_days_grown
	withered = p_withered
	var center: Vector2 = GridUtil.tile_to_world_center(tile)
	global_position = Vector2(round(center.x), round(center.y + 4.0))

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.position = Vector2(-8.0, -15.0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

	_interact_area = SimpleInteractableScript.new()
	_interact_area.position = Vector2(0.0, -4.0)
	_interact_area.call("setup", "Harvest", _on_harvest, Vector2(16.0, 16.0), 0)
	add_child(_interact_area)
	refresh_visual()


func get_def() -> CropDef:
	return Db.get_crop(crop_id) as CropDef


func is_ripe() -> bool:
	if withered:
		return false
	var def: CropDef = get_def()
	if def == null:
		return false
	return days_grown >= def.days_to_mature


func get_stage() -> int:
	var def: CropDef = get_def()
	if def == null or def.days_to_mature <= 0:
		return 0
	if days_grown >= def.days_to_mature:
		return 3
	var ratio: float = float(days_grown) / float(def.days_to_mature)
	if ratio >= 0.66:
		return 2
	if ratio >= 0.33:
		return 1
	return 0


func advance_one_day() -> void:
	if withered:
		return
	var def: CropDef = get_def()
	if def == null:
		return
	days_grown = mini(def.days_to_mature, days_grown + 1)
	refresh_visual()


func check_season_wither(season: String) -> void:
	var def: CropDef = get_def()
	if def != null and not def.grows_in_season(season):
		withered = true
		refresh_visual()


func refresh_visual() -> void:
	var def: CropDef = get_def()
	var art_k: String = def.art_key if def != null else "crop_turnip"
	_sprite.texture = Art.get_texture(art_k, str(get_stage()))
	_sprite.modulate = Color("#7A6754") if withered else Color.WHITE
	var can_harvest: bool = is_ripe()
	_interact_area.visible = can_harvest
	_interact_area.monitorable = can_harvest


func _on_harvest(_player: Node) -> void:
	if not is_ripe():
		return
	var def: CropDef = get_def()
	if def == null:
		return
	var left: int = Inventory.add_item(def.yield_item, 1, true)
	if left > 0:
		return
	AudioManager.play("pickup")
	EventBus.crop_harvested.emit(crop_id)
	if def.regrow_days > 0:
		days_grown = maxi(0, def.days_to_mature - def.regrow_days)
		refresh_visual()
		harvested.emit(self, false)
	else:
		harvested.emit(self, true)
		queue_free()


func serialize_state() -> Dictionary:
	return {
		"crop_id": crop_id,
		"tile": [tile_pos.x, tile_pos.y],
		"days_grown": days_grown,
		"withered": withered,
	}
