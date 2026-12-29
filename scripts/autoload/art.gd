extends Node
## Single entry point for loading every texture in Gone to the Birds.
## All placeholder visuals are generated in code via PlaceholderArt so real
## sprites can swap in later by key without touching gameplay code.

const PlaceholderArt = preload("res://scripts/util/placeholder_art.gd")

var _cache: Dictionary = {}
var _current_season: String = "spring"


func _ready() -> void:
	EventBus.season_changed.connect(_on_season_changed)


func get_texture(key: String, variant: String = "") -> Texture2D:
	var resolved_variant: String = _resolve_variant(key, variant)
	var cache_key: String = "%s::%s" % [key, resolved_variant]
	if _cache.has(cache_key):
		return _cache[cache_key] as Texture2D

	var tex: Texture2D = PlaceholderArt.generate(key, resolved_variant, _current_season)
	_cache[cache_key] = tex
	return tex


func get_metadata(key: String) -> Dictionary:
	return PlaceholderArt.get_metadata(key)


func get_all_keys() -> Array[String]:
	return PlaceholderArt.get_all_keys()


func get_keys_by_category() -> Dictionary:
	return PlaceholderArt.get_keys_by_category()


func get_current_season() -> String:
	return _current_season


func set_season(season: String) -> void:
	if not Config.SEASONS.has(season):
		return
	if _current_season == season:
		return
	_current_season = season
	_invalidate_seasonal_cache()


func clear_cache() -> void:
	_cache.clear()


func _resolve_variant(key: String, variant: String) -> String:
	var meta: Dictionary = PlaceholderArt.get_metadata(key)
	var is_seasonal: bool = bool(meta.get("seasonal", false))
	if is_seasonal and variant.is_empty():
		return _current_season
	return variant


func _on_season_changed(season: String) -> void:
	set_season(season)


func _invalidate_seasonal_cache() -> void:
	var to_remove: Array[String] = []
	for cache_key: String in _cache.keys():
		var parts: PackedStringArray = cache_key.split("::")
		if parts.size() > 0:
			var meta: Dictionary = PlaceholderArt.get_metadata(parts[0])
			if bool(meta.get("seasonal", false)):
				to_remove.append(cache_key)
	for k: String in to_remove:
		_cache.erase(k)
