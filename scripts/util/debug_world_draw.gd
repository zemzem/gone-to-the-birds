extends Node2D
## World-space F3 debug renderer (Section 2.5).
## Draws every entity's footprint rectangle, Y-sort line, and optional tile grid.

const COLOR_FOOTPRINT_FILL: Color = Color(0.1, 0.9, 0.95, 0.22)
const COLOR_FOOTPRINT_BORDER: Color = Color(0.1, 0.95, 1.0, 0.95)
const COLOR_SORT_LINE: Color = Color(1.0, 0.2, 0.75, 0.95)
const COLOR_GRID: Color = Color(1.0, 1.0, 1.0, 0.08)

var enabled: bool = false
var last_drawn_count: int = 0


func _ready() -> void:
	z_index = 4096
	EventBus.debug_overlay_toggled.connect(_on_toggled)
	enabled = Game.debug_overlay_enabled
	visible = enabled


func _process(_delta: float) -> void:
	if enabled:
		queue_redraw()


func _on_toggled(is_on: bool) -> void:
	enabled = is_on
	visible = is_on
	queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	_draw_tile_grid()
	last_drawn_count = 0

	# 1. Explicit debug_footprint nodes (used by P0 test sheet and custom entities)
	var nodes: Array[Node] = get_tree().get_nodes_in_group("debug_footprint")
	for n: Node in nodes:
		if not (n is Node2D):
			continue
		var n2d: Node2D = n as Node2D
		if not n2d.is_visible_in_tree():
			continue
		if n2d.has_method("get_debug_footprint"):
			var fp_rect: Rect2 = n2d.call("get_debug_footprint") as Rect2
			if fp_rect.size.x > 0.0 and fp_rect.size.y > 0.0:
				var local_rect: Rect2 = Rect2(to_local(fp_rect.position), fp_rect.size)
				draw_rect(local_rect, COLOR_FOOTPRINT_FILL, true)
				draw_rect(local_rect, COLOR_FOOTPRINT_BORDER, false, 1.0)
				last_drawn_count += 1
		if n2d.has_method("get_debug_sort_line"):
			var line_data: PackedVector2Array = n2d.call("get_debug_sort_line") as PackedVector2Array
			if line_data.size() == 2:
				draw_line(to_local(line_data[0]), to_local(line_data[1]), COLOR_SORT_LINE, 1.0)

	# 2. Automatic inspection for PhysicsBody2D entities (CharacterBody2D / StaticBody2D)
	var bodies: Array[Node] = get_tree().get_nodes_in_group("y_sorted_entity")
	for b: Node in bodies:
		if not (b is Node2D):
			continue
		var b2d: Node2D = b as Node2D
		if not b2d.is_visible_in_tree():
			continue
		_draw_body_footprint(b2d)


func _draw_body_footprint(body: Node2D) -> void:
	for child: Node in body.get_children():
		if child is CollisionShape2D:
			var cs: CollisionShape2D = child as CollisionShape2D
			if cs.disabled or cs.shape == null:
				continue
			if cs.shape is RectangleShape2D:
				var rect_shape: RectangleShape2D = cs.shape as RectangleShape2D
				var sz: Vector2 = rect_shape.size
				var top_left: Vector2 = to_local(cs.global_position - sz * 0.5)
				draw_rect(Rect2(top_left, sz), COLOR_FOOTPRINT_FILL, true)
				draw_rect(Rect2(top_left, sz), COLOR_FOOTPRINT_BORDER, false, 1.0)
				var sort_pos: Vector2 = to_local(body.global_position)
				draw_line(
					Vector2(top_left.x - 2.0, sort_pos.y),
					Vector2(top_left.x + sz.x + 2.0, sort_pos.y),
					COLOR_SORT_LINE,
					1.0
				)
				last_drawn_count += 1


func _draw_tile_grid() -> void:
	var vp_rect: Rect2 = get_viewport_rect()
	var cam: Camera2D = get_viewport().get_camera_2d()
	var origin: Vector2 = Vector2.ZERO
	if cam != null:
		origin = cam.get_screen_center_position() - vp_rect.size * 0.5
	var start_x: int = int(floor(origin.x / float(Config.TILE_SIZE))) * Config.TILE_SIZE
	var start_y: int = int(floor(origin.y / float(Config.TILE_SIZE))) * Config.TILE_SIZE
	var end_x: int = int(ceil((origin.x + vp_rect.size.x) / float(Config.TILE_SIZE))) * Config.TILE_SIZE
	var end_y: int = int(ceil((origin.y + vp_rect.size.y) / float(Config.TILE_SIZE))) * Config.TILE_SIZE

	for x: int in range(start_x, end_x + Config.TILE_SIZE, Config.TILE_SIZE):
		draw_line(to_local(Vector2(x, start_y)), to_local(Vector2(x, end_y)), COLOR_GRID, 1.0)
	for y: int in range(start_y, end_y + Config.TILE_SIZE, Config.TILE_SIZE):
		draw_line(to_local(Vector2(start_x, y)), to_local(Vector2(end_x, y)), COLOR_GRID, 1.0)
