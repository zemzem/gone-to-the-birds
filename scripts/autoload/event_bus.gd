extends Node
## Global signal bus decoupling all game systems.
## Systems communicate strictly through EventBus signals.

@warning_ignore("unused_signal")
signal minute_tick(hour: int, minute: int)
@warning_ignore("unused_signal")
signal hour_changed(hour: int)
@warning_ignore("unused_signal")
signal day_ended
@warning_ignore("unused_signal")
signal day_started(date_dict: Dictionary)
@warning_ignore("unused_signal")
signal rollover_triggered(days_elapsed: int)
@warning_ignore("unused_signal")
signal season_changed(season: String)
@warning_ignore("unused_signal")
signal weather_changed(kind: String)

@warning_ignore("unused_signal")
signal intro_completed
@warning_ignore("unused_signal")
signal flight_started
@warning_ignore("unused_signal")
signal flight_finished
@warning_ignore("unused_signal")
signal area_changed(area_id: String)

@warning_ignore("unused_signal")
signal item_gained(id: String, count: int)
@warning_ignore("unused_signal")
signal item_lost(id: String, count: int)
@warning_ignore("unused_signal")
signal coins_changed(total: int)
@warning_ignore("unused_signal")
signal energy_changed(value: int)

@warning_ignore("unused_signal")
signal tree_shaken(id: String)
@warning_ignore("unused_signal")
signal tree_chopped(id: String)
@warning_ignore("unused_signal")
signal rock_broken(id: String)
@warning_ignore("unused_signal")
signal soil_tilled(tile: Vector2i)
@warning_ignore("unused_signal")
signal crop_planted(id: String, tile: Vector2i)
@warning_ignore("unused_signal")
signal crop_watered(tile: Vector2i)
@warning_ignore("unused_signal")
signal crop_harvested(id: String)

@warning_ignore("unused_signal")
signal critter_caught(id: String)
@warning_ignore("unused_signal")
signal fish_caught(id: String)
@warning_ignore("unused_signal")
signal forage_picked(id: String)
@warning_ignore("unused_signal")
signal item_shipped(id: String, count: int)

@warning_ignore("unused_signal")
signal npc_talked(id: String)
@warning_ignore("unused_signal")
signal gift_given(npc_id: String, item_id: String)
@warning_ignore("unused_signal")
signal request_completed(npc_id: String)

@warning_ignore("unused_signal")
signal task_updated(id: String)
@warning_ignore("unused_signal")
signal task_completed(id: String)
@warning_ignore("unused_signal")
signal rested

@warning_ignore("unused_signal")
signal debug_overlay_toggled(enabled: bool)
