extends Control
## Screen-space F3 Debug Overlay HUD panel (fits cleanly within 384x216, anchored).

@onready var _panel: PanelContainer = $Panel
@onready var _info_label: Label = $Panel/Margin/InfoLabel

var _world_drawer: Node = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.debug_overlay_toggled.connect(_on_toggled)
	visible = Game.debug_overlay_enabled
	_apply_style()


func bind_world_drawer(drawer: Node) -> void:
	_world_drawer = drawer


func _process(_delta: float) -> void:
	if not visible:
		return
	var fps: int = int(Engine.get_frames_per_second())
	var mouse_tile: Vector2i = _get_mouse_tile()
	var fp_count: int = 0
	if _world_drawer != null and _world_drawer.get("last_drawn_count") != null:
		fp_count = int(_world_drawer.get("last_drawn_count"))
	_info_label.text = (
		"F3 DEBUG | %s | %dx%d | FPS:%d\n"
		+ "Season(F5):%s | Tile:(%d,%d) | Cyan=Footprint Magenta=YSort (%d)"
	) % [
		Game.current_area_id,
		Config.VIEW_W,
		Config.VIEW_H,
		fps,
		GameClock.current_season,
		mouse_tile.x,
		mouse_tile.y,
		fp_count,
	]


func _on_toggled(enabled: bool) -> void:
	visible = enabled


func _get_mouse_tile() -> Vector2i:
	var vp: Viewport = get_viewport()
	if vp == null:
		return Vector2i.ZERO
	var screen_pos: Vector2 = vp.get_mouse_position()
	var cam: Camera2D = vp.get_camera_2d()
	var world_pos: Vector2 = screen_pos
	if cam != null:
		world_pos = cam.get_screen_center_position() - vp.get_visible_rect().size * 0.5 + screen_pos
	return Vector2i(
		int(floor(world_pos.x / float(Config.TILE_SIZE))),
		int(floor(world_pos.y / float(Config.TILE_SIZE)))
	)


func _apply_style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.06, 0.84)
	sb.border_color = Config.PALETTE_ISLAND_BASE["ui_border"]
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	_panel.add_theme_stylebox_override("panel", sb)
	_info_label.add_theme_font_size_override("font_size", 8)
	_info_label.add_theme_color_override("font_color", Color("#F4E9D0"))
