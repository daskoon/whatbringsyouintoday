extends Control

var _podium_view: Control
var _floor_view: Control

var _clock_label: Label
var _mode_label: Label
var _objective_label: Label
var _stats_label: Label
var _walkie_feed: VBoxContainer
var _walkie_scroll: ScrollContainer
var _map_overlay: ColorRect

func _ready() -> void:
	_build_shell()
	ShiftState.mode_changed.connect(_on_mode_changed)
	ShiftState.walkie_received.connect(_on_walkie_received)
	ShiftState.state_updated.connect(_refresh_hud)
	ShiftState.task_updated.connect(_refresh_hud)

	# Populate initial walkie messages
	for entry in ShiftState.walkie_log:
		_append_walkie_entry(entry)
	_refresh_hud()
	_on_mode_changed(ShiftState.mode)

func _build_shell() -> void:
	# Background
	var bg := ColorRect.new()
	bg.color = UiTheme.COL_BG_DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# --- TOP BAR (1280 x 64) ---
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(1280, 64)
	UiTheme.style_panel(top_bar, Color("#141B29"), UiTheme.COL_BLUE, 3, 10)
	add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_row)

	_clock_label = Label.new()
	_clock_label.custom_minimum_size = Vector2(96, 0)
	_clock_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_clock_label.add_theme_font_size_override("font_size", 18)
	top_row.add_child(_clock_label)

	_mode_label = Label.new()
	_mode_label.custom_minimum_size = Vector2(180, 0)
	_mode_label.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_mode_label)

	_objective_label = Label.new()
	_objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_objective_label.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_objective_label)

	_stats_label = Label.new()
	_stats_label.custom_minimum_size = Vector2(190, 0)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_stats_label.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_stats_label)

	var btn_map := Button.new()
	btn_map.text = "STORE MAP [M]"
	btn_map.custom_minimum_size = Vector2(130, 38)
	UiTheme.style_button(btn_map, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 13)
	btn_map.pressed.connect(_toggle_map)
	top_row.add_child(btn_map)

	# --- LEFT GAME VIEWPORT (960 x 656) ---
	var viewport_holder := Control.new()
	viewport_holder.position = Vector2(0, 64)
	viewport_holder.size = Vector2(960, 656)
	viewport_holder.clip_contents = true
	add_child(viewport_holder)

	var podium_scene: PackedScene = load("res://scenes/podium_view.tscn")
	_podium_view = podium_scene.instantiate()
	viewport_holder.add_child(_podium_view)

	var floor_scene: PackedScene = load("res://scenes/floor_view.tscn")
	_floor_view = floor_scene.instantiate()
	_floor_view.visible = false
	viewport_holder.add_child(_floor_view)

	# --- RIGHT WALKIE-TALKIE PANEL (320 x 656) ---
	var radio_panel := PanelContainer.new()
	radio_panel.position = Vector2(960, 64)
	radio_panel.size = Vector2(320, 656)
	UiTheme.style_panel(radio_panel, Color("#151C2B"), UiTheme.COL_BLUE, 3, 12)
	add_child(radio_panel)

	var radio_vbox := VBoxContainer.new()
	radio_vbox.add_theme_constant_override("separation", 10)
	radio_panel.add_child(radio_vbox)

	var radio_header := HBoxContainer.new()
	radio_header.add_theme_constant_override("separation", 10)
	radio_vbox.add_child(radio_header)

	var wk_icon := TextureRect.new()
	wk_icon.texture = load("res://assets/sprites/walkie_icon.png")
	wk_icon.custom_minimum_size = Vector2(34, 64)
	wk_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wk_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	radio_header.add_child(wk_icon)

	var header_text := VBoxContainer.new()
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radio_header.add_child(header_text)

	var h1 := Label.new()
	h1.text = "WALKIE-TALKIE"
	h1.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	h1.add_theme_font_size_override("font_size", 16)
	header_text.add_child(h1)

	var h2 := Label.new()
	h2.text = "CH 01  •  STORE OPS\nSTATUS: LISTENING"
	h2.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	h2.add_theme_font_size_override("font_size", 12)
	header_text.add_child(h2)

	var divider := ColorRect.new()
	divider.color = UiTheme.COL_BLUE
	divider.custom_minimum_size = Vector2(0, 2)
	radio_vbox.add_child(divider)

	_walkie_scroll = ScrollContainer.new()
	_walkie_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_walkie_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	radio_vbox.add_child(_walkie_scroll)

	_walkie_feed = VBoxContainer.new()
	_walkie_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_walkie_feed.add_theme_constant_override("separation", 8)
	_walkie_scroll.add_child(_walkie_feed)

	var btn_ptt := Button.new()
	btn_ptt.text = "PTT: Radio Dale"
	btn_ptt.custom_minimum_size = Vector2(0, 40)
	UiTheme.style_button(btn_ptt, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 14)
	btn_ptt.pressed.connect(_on_radio_dale_pressed)
	radio_vbox.add_child(btn_ptt)

	# --- STORE MAP OVERLAY ---
	_map_overlay = ColorRect.new()
	_map_overlay.color = Color(0.02, 0.03, 0.06, 0.85)
	_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_overlay.visible = false
	add_child(_map_overlay)

	var map_card := PanelContainer.new()
	map_card.position = Vector2(290, 36)
	map_card.size = Vector2(700, 648)
	UiTheme.style_panel(map_card, UiTheme.COL_PANEL, UiTheme.COL_YELLOW, 3, 14)
	_map_overlay.add_child(map_card)

	var map_vbox := VBoxContainer.new()
	map_vbox.add_theme_constant_override("separation", 10)
	map_card.add_child(map_vbox)

	var map_top := HBoxContainer.new()
	map_vbox.add_child(map_top)

	var map_title := Label.new()
	map_title.text = "STORE FLOORPLAN REFERENCE"
	map_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	map_title.add_theme_font_size_override("font_size", 16)
	map_top.add_child(map_title)

	var map_close := Button.new()
	map_close.text = "Close [M / Esc]"
	map_close.custom_minimum_size = Vector2(130, 34)
	UiTheme.style_button(map_close, UiTheme.COL_RED, UiTheme.COL_TEXT, 13)
	map_close.pressed.connect(_toggle_map)
	map_top.add_child(map_close)

	var map_tex := TextureRect.new()
	map_tex.texture = load("res://assets/ui/store_map.png")
	map_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_vbox.add_child(map_tex)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			_toggle_map()
		elif event.keycode == KEY_ESCAPE and _map_overlay.visible:
			_toggle_map()

func _toggle_map() -> void:
	Sfx.play_click()
	_map_overlay.visible = not _map_overlay.visible

func _on_mode_changed(new_mode: String) -> void:
	var is_podium := (new_mode == "PODIUM")
	_podium_view.visible = is_podium
	_floor_view.visible = not is_podium
	if is_podium:
		_podium_view.on_entered_podium()
	else:
		_floor_view.on_entered_floor(ShiftState.current_room)
	_refresh_hud()

func _refresh_hud() -> void:
	_clock_label.text = ShiftState.format_clock()
	if ShiftState.mode == "PODIUM":
		_mode_label.text = "[1ST-PERSON PODIUM]"
		_mode_label.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	else:
		_mode_label.text = "[FLOOR: DESK EMPTY!]"
		_mode_label.add_theme_color_override("font_color", UiTheme.COL_RED)
	_objective_label.text = ShiftState.get_active_objective_text()
	_stats_label.text = "ROUTED: %d  |  CSAT: %d%%" % [ShiftState.routed_correct, ShiftState.csat_score]

func _on_walkie_received(entry: Dictionary) -> void:
	_append_walkie_entry(entry)

func _append_walkie_entry(entry: Dictionary) -> void:
	var card := PanelContainer.new()
	var level: String = entry.get("level", "normal")
	var border_col := UiTheme.COL_BLUE
	var bg_col := Color("#1C2538")
	if level == "warn":
		border_col = UiTheme.COL_YELLOW
		bg_col = Color("#2C2618")
	elif level == "urgent":
		border_col = UiTheme.COL_RED
		bg_col = Color("#361B1F")
	UiTheme.style_panel(card, bg_col, border_col, 2, 8)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var meta := Label.new()
	meta.text = "%s  •  %s" % [entry.get("sender", "RADIO"), entry.get("time", "")]
	meta.add_theme_color_override("font_color", UiTheme.COL_YELLOW if level != "urgent" else UiTheme.COL_RED)
	meta.add_theme_font_size_override("font_size", 12)
	vb.add_child(meta)

	var body := Label.new()
	body.text = entry.get("text", "")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	body.add_theme_font_size_override("font_size", 13)
	vb.add_child(body)

	_walkie_feed.add_child(card)
	# Auto-scroll to newest radio call
	await get_tree().process_frame
	if is_instance_valid(_walkie_scroll):
		_walkie_scroll.scroll_vertical = int(_walkie_scroll.get_v_scroll_bar().max_value)

func _on_radio_dale_pressed() -> void:
	if ShiftState.pickup_task_active:
		ShiftState.add_walkie("DALE", "Karen's still glaring at Store Pickup. Look right from the podium or walk over and hand her the box.", "warn")
	elif ShiftState.fetch_stage == "CHECK_SHELF":
		ShiftState.add_walkie("DALE", "You volunteered to grab %s. Check %s—bet you five bucks it's not downstocked." % [ShiftState.fetch_item_name, ShiftState.fetch_target_room.replace("_", " ").capitalize()], "normal")
	elif ShiftState.fetch_stage == "CHECK_WAREHOUSE":
		ShiftState.add_walkie("DALE", "Warehouse is through the left door in Portable Audio. Dig the pallet and sprint back.", "warn")
	elif ShiftState.mode == "FLOOR":
		ShiftState.add_walkie("DALE", "Unless MOD sent you, leaving the podium is a trap. Head back through Store Pickup.", "normal")
	else:
		ShiftState.add_walkie("DALE", "All quiet on channel one. Remember: you can look left/right with A/D, or leave the desk anytime with Tab.", "normal")
