class_name GameFeelFx
extends RefCounted
## Reusable game-feel juice helpers: tile hit flashes and wood/stone/dust impact bursts (Section 3).


static func spawn_tile_flash(parent: Node, tile: Vector2i, col: Color = Color(1.0, 1.0, 1.0, 0.72)) -> void:
	if parent == null:
		return
	var rect := ColorRect.new()
	rect.position = GridUtil.tile_to_world_origin(tile)
	rect.size = Vector2(float(Config.TILE_SIZE), float(Config.TILE_SIZE))
	rect.color = col
	rect.z_index = 300
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)

	var tw: Tween = rect.create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.14)
	tw.tween_callback(rect.queue_free)


static func spawn_hit_burst(parent: Node, world_pos: Vector2, col: Color, amount: int = 5) -> void:
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = Vector2(round(world_pos.x), round(world_pos.y))
	p.emitting = true
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.32
	p.explosiveness = 0.92
	p.direction = Vector2(0.0, -1.0)
	p.spread = 85.0
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 36.0
	p.gravity = Vector2(0.0, 72.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 2.5
	p.color = col
	p.z_index = 300
	parent.add_child(p)
	parent.get_tree().create_timer(0.45).timeout.connect(p.queue_free)
