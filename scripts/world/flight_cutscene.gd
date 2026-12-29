extends Node2D
## Transition: Flying Cutscene (384x216, ~5 seconds, skippable after 1.5 s, Section 4.3).
## Scrolls deep ocean ripples, passing oblique islands, cloud puffs, wind streaks,
## and the flapping Puffin with water shadow 24 px below before landing on Bird Island.

const SEA_SCROLL_SPEED: float = 54.0
const ISLAND_SCROLL_SPEED: float = 44.0
const CLOUD_SCROLL_SPEED: float = 78.0
const STREAK_SCROLL_SPEED: float = 160.0
const PUFFIN_BASE_POS: Vector2 = Vector2(118.0, 96.0)
const PUFFIN_SHADOW_OFFSET_Y: float = 24.0
const FLAP_FPS: float = 10.0

var _elapsed: float = 0.0
var _flap_timer: float = 0.0
var _flap_frame: int = 0
var _finished: bool = false
var _sea_offset: float = 0.0
var _islands: Array[Dictionary] = []
var _clouds: Array[Vector2] = []
var _streaks: Array[Vector2] = []
var _puffin_sprite: Sprite2D = null
var _skip_label: Label = null


func _ready() -> void:
	Game.set_area_id("flight_cutscene")
	AudioManager.play("wind_whoosh")
	_setup_props()
	_setup_puffin_and_ui()


func _setup_props() -> void:
	_islands = [
		{"pos": Vector2(140.0, 148.0), "w": 42.0, "h": 18.0, "trees": 2},
		{"pos": Vector2(280.0, 74.0), "w": 36.0, "h": 16.0, "trees": 1},
		{"pos": Vector2(410.0, 156.0), "w": 52.0, "h": 22.0, "trees": 3},
		{"pos": Vector2(540.0, 96.0), "w": 38.0, "h": 16.0, "trees": 2},
	]
	_clouds = [
		Vector2(60.0, 32.0),
		Vector2(210.0, 46.0),
		Vector2(340.0, 26.0),
		Vector2(470.0, 178.0),
	]
	_streaks = [
		Vector2(80.0, 62.0),
		Vector2(220.0, 112.0),
		Vector2(310.0, 84.0),
		Vector2(150.0, 140.0),
		Vector2(370.0, 128.0),
	]


func _setup_puffin_and_ui() -> void:
	_puffin_sprite = Sprite2D.new()
	_puffin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_puffin_sprite.texture = Art.get_texture("puffin", "right_fly_0")
	_puffin_sprite.position = PUFFIN_BASE_POS
	add_child(_puffin_sprite)

	_skip_label = Label.new()
	_skip_label.position = Vector2(float(Config.VIEW_W) - 110.0, float(Config.VIEW_H) - 16.0)
	_skip_label.text = "[Space / E] Skip"
	_skip_label.visible = false
	_skip_label.add_theme_font_size_override("font_size", 7)
	_skip_label.add_theme_color_override("font_color", Color("#F4E9D0"))
	add_child(_skip_label)


func _process(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	_sea_offset = fmod(_sea_offset + SEA_SCROLL_SPEED * delta, 32.0)

	for isl: Dictionary in _islands:
		var pos: Vector2 = isl["pos"] as Vector2
		pos.x -= ISLAND_SCROLL_SPEED * delta
		if pos.x < -70.0:
			pos.x = float(Config.VIEW_W) + 80.0
		isl["pos"] = pos

	for i: int in range(_clouds.size()):
		var cp: Vector2 = _clouds[i]
		cp.x -= CLOUD_SCROLL_SPEED * delta
		if cp.x < -50.0:
			cp.x = float(Config.VIEW_W) + 50.0
		_clouds[i] = cp

	for i: int in range(_streaks.size()):
		var sp: Vector2 = _streaks[i]
		sp.x -= STREAK_SCROLL_SPEED * delta
		if sp.x < -30.0:
			sp.x = float(Config.VIEW_W) + 20.0
		_streaks[i] = sp

	_flap_timer += delta
	if _flap_timer >= 1.0 / FLAP_FPS:
		_flap_timer -= 1.0 / FLAP_FPS
		_flap_frame = (_flap_frame + 1) % 4
		_puffin_sprite.texture = Art.get_texture("puffin", "right_fly_%d" % _flap_frame)
		if _flap_frame == 0:
			AudioManager.play("wing_flap")

	var bob_y: float = sin(_elapsed * 4.5) * 4.0
	_puffin_sprite.position = Vector2(round(PUFFIN_BASE_POS.x), round(PUFFIN_BASE_POS.y + bob_y))

	if _elapsed >= Config.FLIGHT_SKIP_AFTER_SEC:
		_skip_label.visible = true

	queue_redraw()

	if _elapsed >= Config.FLIGHT_CUTSCENE_SEC:
		_finish_flight()


func _unhandled_input(event: InputEvent) -> void:
	if _finished or _elapsed < Config.FLIGHT_SKIP_AFTER_SEC:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("use_item") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_finish_flight()


func _finish_flight() -> void:
	if _finished:
		return
	_finished = true
	GameClock.intro_completed = true
	EventBus.flight_finished.emit()
	EventBus.intro_completed.emit()
	Game.request_area_transition(
		"res://scenes/bird_island.tscn",
		"bird_island",
		Config.ISLAND_ARRIVAL_SPAWN,
		"up"
	)


func _draw() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var deep: Color = pal["deep"] as Color
	var shallow: Color = pal["shallow"] as Color
	var foam: Color = pal["foam"] as Color
	var sand: Color = pal["sand"] as Color
	var grass: Color = pal["grass"] as Color
	var cliff: Color = pal["cliff_face"] as Color

	# Deep ocean backdrop
	draw_rect(Rect2(0.0, 0.0, float(Config.VIEW_W), float(Config.VIEW_H)), deep)

	# Animated whitecap ocean ripples with gentle wave motion
	for row: int in range(0, Config.VIEW_H, 16):
		for col_x: int in range(-32, Config.VIEW_W + 32, 32):
			var rx: float = round(float(col_x) - _sea_offset + float((row >> 4) % 2) * 16.0)
			var wave_y: float = round(sin(_elapsed * 3.0 + float(col_x) * 0.05) * 1.2)
			draw_rect(Rect2(rx, float(row + 6) + wave_y, 8.0, 1.0), shallow)
			draw_rect(Rect2(rx + 2.0, float(row + 5) + wave_y, 4.0, 1.0), foam * Color(1, 1, 1, 0.55))

	# Passing oblique islands below (top face grass + front cliff edge + sand rim)
	for isl: Dictionary in _islands:
		var p: Vector2 = isl["pos"] as Vector2
		var iw: float = float(isl["w"])
		var ih: float = float(isl["h"])
		draw_rect(Rect2(p.x - 3.0, p.y - 2.0, iw + 6.0, ih + 8.0), shallow)
		draw_rect(Rect2(p.x - 1.0, p.y + ih + 2.0, iw + 2.0, 3.0), sand)
		draw_rect(Rect2(p.x, p.y, iw, ih * 0.6), grass)
		draw_rect(Rect2(p.x, p.y + ih * 0.6, iw, ih * 0.4), cliff)
		var tree_n: int = int(isl["trees"])
		for t: int in range(tree_n):
			var tx: float = p.x + 8.0 + float(t) * 12.0
			draw_circle(Vector2(tx, p.y + 3.0), 4.0, pal["canopy_top"] as Color)

	# Puffin shadow projected onto water 24 px below
	var sh_pos: Vector2 = Vector2(PUFFIN_BASE_POS.x, PUFFIN_BASE_POS.y + PUFFIN_SHADOW_OFFSET_Y)
	draw_rect(Rect2(sh_pos.x - 7.0, sh_pos.y - 2.0, 14.0, 4.0), Config.PALETTE_SHADOW)

	# Subtle wind streaks
	for sp: Vector2 in _streaks:
		draw_rect(Rect2(round(sp.x), round(sp.y), 18.0, 1.0), Color(1.0, 1.0, 1.0, 0.45))

	# Foreground soft cloud puffs
	for cp: Vector2 in _clouds:
		draw_rect(Rect2(round(cp.x), round(cp.y), 32.0, 10.0), Color(1.0, 1.0, 1.0, 0.65))
		draw_rect(Rect2(round(cp.x + 6.0), round(cp.y - 4.0), 20.0, 6.0), Color(1.0, 1.0, 1.0, 0.72))
