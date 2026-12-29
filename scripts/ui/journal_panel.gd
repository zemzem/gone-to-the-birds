extends Control
## Field Guide & Journal modal (J, Section 15 & 17):
## 3 tabs — Tasks (active + requests), Villagers (hearts, species, known likes), Collection (Field Guide).

signal closed

const COLLECTION_CATEGORIES: Array[Dictionary] = [
	{"label": "Crops", "cats": ["crop"]},
	{"label": "Fruit", "cats": ["fruit"]},
	{"label": "Forage & Shells", "cats": ["forage"]},
	{"label": "Critters", "cats": ["critter"]},
	{"label": "Fish", "cats": ["fish"]},
]

@onready var _panel: PanelContainer = $Center/Panel
@onready var _tab_tasks_btn: Button = $Center/Panel/Margin/VBox/TabRow/TasksBtn
@onready var _tab_villagers_btn: Button = $Center/Panel/Margin/VBox/TabRow/VillagersBtn
@onready var _tab_collection_btn: Button = $Center/Panel/Margin/VBox/TabRow/CollectionBtn
@onready var _content: VBoxContainer = $Center/Panel/Margin/VBox/Scroll/Content
@onready var _close_btn: Button = $Center/Panel/Margin/VBox/CloseBtn

var _current_tab: String = "tasks"


func _ready() -> void:
	visible = false
	_apply_theme()
	_tab_tasks_btn.pressed.connect(_select_tab.bind("tasks"))
	_tab_villagers_btn.pressed.connect(_select_tab.bind("villagers"))
	_tab_collection_btn.pressed.connect(_select_tab.bind("collection"))
	_close_btn.pressed.connect(close_panel)


func open_panel() -> void:
	visible = true
	_render_tab()
	AudioManager.play("ui_open")


func close_panel() -> void:
	visible = false
	closed.emit()


func _select_tab(tab_name: String) -> void:
	_current_tab = tab_name
	AudioManager.play("ui_click")
	_render_tab()


func _render_tab() -> void:
	for c: Node in _content.get_children():
		c.queue_free()

	match _current_tab:
		"tasks":
			_render_tasks_tab()
		"villagers":
			_render_villagers_tab()
		"collection":
			_render_collection_tab()


func _render_tasks_tab() -> void:
	var any_shown: bool = false
	for t: Dictionary in TaskManager.active_tasks:
		any_shown = true
		var prog: int = mini(int(t["required"]), int(t["progress"]))
		var reward: int = int(t.get("reward_coins", 0))
		var r_str: String = " (+%dc)" % reward if reward > 0 else ""
		_add_text_line("[%s] %s (%d/%d)%s\n  %s" % [
			String(t.get("source", "task")).capitalize(),
			String(t["title"]),
			prog,
			int(t["required"]),
			r_str,
			String(t.get("description", "")),
		])

	for nid: String in NpcState.ISLAND_VILLAGERS:
		var st: Dictionary = NpcState.get_state(nid)
		var req: Dictionary = st.get("active_request", {}) as Dictionary
		if not req.is_empty() and bool(req.get("accepted", false)):
			any_shown = true
			var ndef: NpcDef = Db.get_npc(nid) as NpcDef
			var idef: ItemDef = Db.get_item(String(req["item_id"]))
			var have: int = Inventory.count_item(String(req["item_id"]))
			_add_text_line("[Request] %s wants %d %s (Have %d, %d d left)" % [
				ndef.display_name if ndef != null else nid,
				int(req["count"]),
				idef.display_name if idef != null else String(req["item_id"]),
				have,
				int(req.get("days_left", 1)),
			])

	if not any_shown:
		_add_text_line("No active tasks right now. Check the Perch Plaza Notice Board!")


func _render_villagers_tab() -> void:
	for nid: String in ["pippa", "bram", "lumi", "gully"]:
		var ndef: NpcDef = Db.get_npc(nid) as NpcDef
		if ndef == null:
			continue
		var st: Dictionary = NpcState.get_state(nid)
		var hearts: int = NpcState.get_hearts(nid)
		var likes_arr: Array = st.get("known_likes", []) as Array
		var likes_str: String = ", ".join(PackedStringArray(likes_arr)) if not likes_arr.is_empty() else "???"

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var portrait := TextureRect.new()
		portrait.texture = Art.get_texture(ndef.art_key, "down_idle_0")
		portrait.custom_minimum_size = Vector2(14.0, 20.0)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(portrait)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_lbl := _make_label("%s (%s) — Likes: %s" % [ndef.display_name, ndef.species, likes_str])
		col.add_child(name_lbl)

		var heart_row := HBoxContainer.new()
		heart_row.add_theme_constant_override("separation", 1)
		for h_i: int in range(5):
			var h_icon := TextureRect.new()
			h_icon.texture = Art.get_texture("icon_heart_full" if h_i < hearts else "icon_heart_empty")
			h_icon.custom_minimum_size = Vector2(8.0, 8.0)
			h_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			heart_row.add_child(h_icon)
		col.add_child(heart_row)
		row.add_child(col)
		_content.add_child(row)


func _render_collection_tab() -> void:
	for group: Dictionary in COLLECTION_CATEGORIES:
		var cats: Array = group["cats"] as Array
		var items_in_cat: Array[ItemDef] = []
		var found_n: int = 0
		for item_id: String in Db.get_all_item_ids():
			var def: ItemDef = Db.get_item(item_id)
			if def != null and cats.has(def.category):
				items_in_cat.append(def)
				if Inventory.collection_log.has(item_id):
					found_n += 1

		_add_text_line("%s (%d / %d)" % [String(group["label"]), found_n, items_in_cat.size()])
		var grid := GridContainer.new()
		grid.columns = 8
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 2)
		for def: ItemDef in items_in_cat:
			var discovered: bool = Inventory.collection_log.has(def.id)
			var icon := TextureRect.new()
			icon.texture = Art.get_texture(def.art_key)
			icon.custom_minimum_size = Vector2(16.0, 16.0)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.modulate = Color.WHITE if discovered else Color(0.15, 0.12, 0.1, 0.5)
			icon.tooltip_text = ("%s (Found: %s)" % [def.display_name, String(Inventory.collection_log[def.id])]) if discovered else "??? (Undiscovered)"
			grid.add_child(icon)
		_content.add_child(grid)


func _add_text_line(text_str: String) -> void:
	_content.add_child(_make_label(text_str))


func _make_label(text_str: String) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", Config.PALETTE_ISLAND_BASE["ui_text"] as Color)
	return lbl


func _apply_theme() -> void:
	var pal: Dictionary = Config.PALETTE_ISLAND_BASE
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["ui_panel"] as Color
	sb.border_color = pal["ui_border"] as Color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	for b: Button in [_tab_tasks_btn, _tab_villagers_btn, _tab_collection_btn, _close_btn]:
		b.add_theme_font_size_override("font_size", 7)
