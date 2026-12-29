class_name FishingBobber
extends Node2D
## Fishing bobber (Section 11): waits 2-6 s (1-3 s in rain), dips + "!" for 0.8 s,
## Space catches weighted valid FishDef; early/late loses fish; moving cancels.

signal finished

var water_kind: String = "sea"
var player: Player = null

var _sprite: Sprite2D = null
var _alert_label: Label = null
var _wait_timer: float = 3.0
var _bite_timer: float = 0.0
var _biting: bool = false
var _done: bool = false
var _bob_t: float = 0.0


func setup(p_player: Player, cast_pos: Vector2, p_water_kind: String) -> void:
	player = p_player
	water_kind = p_water_kind
	global_position = Vector2(round(cast_pos.x), round(cast_pos.y))
	if player != null:
		player.state = Player.State.FISHING

	_sprite = Sprite2D.new()
	_sprite.texture = Art.get_texture("bobber")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

	_alert_label = Label.new()
	_alert_label.text = "!"
	_alert_label.position = Vector2(-3.0, -18.0)
	_alert_label.visible = false
	_alert_label.add_theme_font_size_override("font_size", 10)
	_alert_label.add_theme_color_override("font_color", Color("#FF5252"))
	add_child(_alert_label)

	var is_rain: bool = GameClock.current_weather == "rain"
	_wait_timer = randf_range(
		Config.FISH_WAIT_RAIN_MIN_SEC if is_rain else Config.FISH_WAIT_MIN_SEC,
		Config.FISH_WAIT_RAIN_MAX_SEC if is_rain else Config.FISH_WAIT_MAX_SEC
	)
	AudioManager.play("cast")


func _process(delta: float) -> void:
	if _done or GameClock.sim_paused:
		return
	queue_redraw()

	# Moving cancels fishing cleanly
	if (
		absf(Input.get_axis("move_left", "move_right")) > 0.1
		or absf(Input.get_axis("move_up", "move_down")) > 0.1
	):
		_end_fishing()
		return

	_bob_t += delta
	if not _biting:
		_sprite.position.y = round(sin(_bob_t * 4.0) * 1.0)
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_biting = true
			_bite_timer = Config.FISH_BITE_WINDOW_SEC
			_alert_label.visible = true
			_sprite.position.y = 3.0
			AudioManager.play("bite")
	else:
		_bite_timer -= delta
		if _bite_timer <= 0.0:
			Inventory.emit_toast("The fish got away...", "")
			_end_fishing()


func _unhandled_input(event: InputEvent) -> void:
	if _done or GameClock.sim_paused:
		return
	if event.is_action_pressed("use_item"):
		get_viewport().set_input_as_handled()
		if _biting:
			_catch_fish()
		else:
			Inventory.emit_toast("Reeled in too early!", "")
			_end_fishing()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_end_fishing()


func _catch_fish() -> void:
	var fish_def: FishDef = _roll_valid_fish()
	if fish_def != null:
		Inventory.add_item(fish_def.id, 1, true)
		AudioManager.play("catch")
		EventBus.fish_caught.emit(fish_def.id)
	_end_fishing()


func _roll_valid_fish() -> FishDef:
	var d: Dictionary = GameClock.get_date_dict()
	var season: String = String(d["season"])
	var hr: int = int(d["hour"])
	var valid: Array[FishDef] = []
	var total_weight: int = 0
	for raw_id: Variant in Db.fish.keys():
		var fdef: FishDef = Db.get_fish(String(raw_id)) as FishDef
		if fdef != null and fdef.is_valid_now(water_kind, season, hr):
			valid.append(fdef)
			total_weight += fdef.weight
	if valid.is_empty():
		return null
	var roll: int = randi_range(1, maxi(1, total_weight))
	var acc: int = 0
	for fdef: FishDef in valid:
		acc += fdef.weight
		if roll <= acc:
			return fdef
	return valid[0]


func _end_fishing() -> void:
	if _done:
		return
	_done = true
	if player != null and is_instance_valid(player) and player.state == Player.State.FISHING:
		player.state = Player.State.IDLE
	finished.emit()
	queue_free()


func _draw() -> void:
	if player != null and is_instance_valid(player):
		var rod_tip: Vector2 = to_local(player.global_position + Vector2(0.0, -14.0))
		draw_line(rod_tip, Vector2.ZERO, Color("#DCE6F0"), 1.0)

# TODO(HOOK): visible fish shadows, bait, size records, Island Sanctuary Museum donations.
