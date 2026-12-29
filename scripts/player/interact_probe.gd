class_name InteractProbe
extends RefCounted
## Queries Area2D interactables in a 20x20 px box ahead of the player (Section 6).
## Priority: ground_item (2) > npc (1) > object (0); ties broken by nearest distance.


static func find_best(player: Player) -> Node2D:
	var probe_center: Vector2 = player.global_position + player.get_facing_vector() * Config.PLAYER_TARGET_REACH_PX
	var half: float = Config.INTERACT_BOX_SIZE_PX * 0.5
	var probe_rect := Rect2(probe_center - Vector2(half, half), Vector2(Config.INTERACT_BOX_SIZE_PX, Config.INTERACT_BOX_SIZE_PX))

	var best: Node2D = null
	var best_prio: int = -1
	var best_dist: float = INF

	for raw: Node in player.get_tree().get_nodes_in_group("interactable"):
		if not (raw is Node2D):
			continue
		var node: Node2D = raw as Node2D
		if not node.is_visible_in_tree():
			continue
		var node_rect: Rect2 = _get_interact_rect(node)
		if not probe_rect.intersects(node_rect):
			continue
		var prio: int = _get_priority(node)
		var dist: float = player.global_position.distance_squared_to(node.global_position)
		if prio > best_prio or (prio == best_prio and dist < best_dist):
			best = node
			best_prio = prio
			best_dist = dist
	return best


static func _get_interact_rect(node: Node2D) -> Rect2:
	for child: Node in node.get_children():
		if child is CollisionShape2D:
			var cs: CollisionShape2D = child as CollisionShape2D
			if cs.shape is RectangleShape2D:
				var sz: Vector2 = (cs.shape as RectangleShape2D).size
				return Rect2(cs.global_position - sz * 0.5, sz)
	return Rect2(node.global_position - Vector2(8.0, 8.0), Vector2(16.0, 16.0))


static func _get_priority(node: Node2D) -> int:
	if node.get("priority") != null:
		return int(node.get("priority"))
	if node.is_in_group("ground_item"):
		return 2
	if node.is_in_group("npc"):
		return 1
	return 0


static func create_prompt_bubble() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.z_index = 200
	panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Config.PALETTE_ISLAND_BASE["ui_panel"] as Color
	sb.border_color = Config.PALETTE_ISLAND_BASE["ui_border"] as Color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	panel.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.name = "PromptLabel"
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", Config.PALETTE_ISLAND_BASE["ui_text"] as Color)
	panel.add_child(lbl)
	return panel
