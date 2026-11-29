extends Control

const DirectorToolsScript: Script = preload("res://scripts/director_tools.gd")

var _podium_view: Control
var _floor_view: Control
var _cart_lot_view: Control
var _cutscene_player: Control
var _director_tools: CanvasLayer
var _viewport_holder: Control
var _top_bar: PanelContainer
var _radio_panel: PanelContainer
var _prev_mode: String = ""

var _clock_label: Label
var _mode_label: Label
var _objective_label: Label
var _stats_label: Label
var _btn_director_note: Button
var _btn_cart_lot: Button
var _btn_chapters: Button
var _radio_status_label: Label
var _walkie_feed: VBoxContainer
var _walkie_scroll: ScrollContainer
var _map_overlay: ColorRect
var _chapters_overlay: ColorRect

# Atmospheric Boot Title Screen Overlay
var _title_overlay: Control
var _btn_start_prologue: Button
var _intro_overlay: ColorRect
var _intro_video: VideoStreamPlayer
var _btn_skip_intro: Button

var _ptt_cycle_idx: int = 0


func _ready() -> void:
	_build_shell()
	ShiftState.mode_changed.connect(_on_mode_changed)
	ShiftState.cutscene_requested.connect(_on_cutscene_requested)
	ShiftState.walkie_received.connect(_on_walkie_received)
	ShiftState.state_updated.connect(_refresh_hud)
	ShiftState.task_updated.connect(_refresh_hud)

	for entry in ShiftState.walkie_log:
		if entry is Dictionary:
			_append_walkie_entry(entry as Dictionary)
	_refresh_hud()
	_on_mode_changed(ShiftState.mode)
	if not ShiftState.active_cutscene_id.is_empty() and ShiftState.mode == "CUTSCENE":
		_cutscene_player.play_scene(ShiftState.active_cutscene_id)


func _build_shell() -> void:
	# Background
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.COL_BG_DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# --- TOP BAR (1280 x 64) ---
	_top_bar = PanelContainer.new()
	_top_bar.position = Vector2(0.0, 0.0)
	_top_bar.size = Vector2(1280.0, 64.0)
	UiTheme.style_panel(_top_bar, Color("#141B29"), UiTheme.COL_BLUE, 3, 10)
	add_child(_top_bar)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	_top_bar.add_child(top_row)

	_clock_label = Label.new()
	_clock_label.custom_minimum_size = Vector2(146.0, 0.0)
	_clock_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_clock_label.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_clock_label)

	_mode_label = Label.new()
	_mode_label.custom_minimum_size = Vector2(148.0, 0.0)
	_mode_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(_mode_label)

	_objective_label = Label.new()
	_objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_objective_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_objective_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(_objective_label)

	_stats_label = Label.new()
	_stats_label.custom_minimum_size = Vector2(214.0, 0.0)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_stats_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(_stats_label)

	if not OS.has_feature("mobile"):
		_btn_director_note = Button.new()
		_btn_director_note.text = "NOTE / EDIT [F9]"
		_btn_director_note.custom_minimum_size = Vector2(136.0, 38.0)
		UiTheme.style_button(_btn_director_note, Color("#7A1F2B"), UiTheme.COL_YELLOW, 12)
		_btn_director_note.pressed.connect(_on_director_note_pressed)
		top_row.add_child(_btn_director_note)

	_btn_cart_lot = Button.new()
	_btn_cart_lot.text = "CART LOT"
	_btn_cart_lot.custom_minimum_size = Vector2(98.0, 38.0)
	UiTheme.style_button(_btn_cart_lot, Color("#8A4F1E"), UiTheme.COL_YELLOW, 12)
	_btn_cart_lot.pressed.connect(_on_jump_cart_lot_pressed)
	top_row.add_child(_btn_cart_lot)

	_btn_chapters = Button.new()
	_btn_chapters.text = "CHAPTERS [C]"
	_btn_chapters.custom_minimum_size = Vector2(124.0, 38.0)
	UiTheme.style_button(_btn_chapters, Color("#243B67"), UiTheme.COL_YELLOW, 12)
	_btn_chapters.pressed.connect(_toggle_chapters)
	top_row.add_child(_btn_chapters)

	var btn_map: Button = Button.new()
	btn_map.text = "MAP [M]"
	btn_map.custom_minimum_size = Vector2(88.0, 38.0)
	UiTheme.style_button(btn_map, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 12)
	btn_map.pressed.connect(_toggle_map)
	btn_map.visible = false  # Static map cut for MVP
	top_row.add_child(btn_map)

	# --- LEFT GAME VIEWPORT (960 x 656 indoors, expands to full 1280 x 656 in CUTSCENE & CART_LOT) ---
	_viewport_holder = Control.new()
	_viewport_holder.position = Vector2(0.0, 64.0)
	_viewport_holder.size = Vector2(960.0, 656.0)
	_viewport_holder.clip_contents = true
	add_child(_viewport_holder)

	var podium_scene: PackedScene = load("res://scenes/podium_view.tscn") as PackedScene
	_podium_view = podium_scene.instantiate() as Control
	_viewport_holder.add_child(_podium_view)

	var floor_scene: PackedScene = load("res://scenes/floor_view.tscn") as PackedScene
	_floor_view = floor_scene.instantiate() as Control
	_floor_view.visible = false
	_viewport_holder.add_child(_floor_view)

	var cart_lot_scene: PackedScene = load("res://scenes/cart_lot_view.tscn") as PackedScene
	_cart_lot_view = cart_lot_scene.instantiate() as Control
	_cart_lot_view.visible = false
	_viewport_holder.add_child(_cart_lot_view)

	var cutscene_scene: PackedScene = load("res://scenes/cutscenes/cutscene_player.tscn") as PackedScene
	_cutscene_player = cutscene_scene.instantiate() as Control
	_cutscene_player.visible = false
	_cutscene_player.scene_finished.connect(_on_cutscene_player_finished)
	_viewport_holder.add_child(_cutscene_player)

	# --- RIGHT WALKIE-TALKIE PANEL (320 x 656) ---
	_radio_panel = PanelContainer.new()
	_radio_panel.position = Vector2(960.0, 64.0)
	_radio_panel.size = Vector2(320.0, 656.0)
	UiTheme.style_panel(_radio_panel, Color("#151C2B"), UiTheme.COL_BLUE, 3, 12)
	add_child(_radio_panel)

	var radio_vbox: VBoxContainer = VBoxContainer.new()
	radio_vbox.add_theme_constant_override("separation", 10)
	_radio_panel.add_child(radio_vbox)

	var radio_header: HBoxContainer = HBoxContainer.new()
	radio_header.add_theme_constant_override("separation", 10)
	radio_vbox.add_child(radio_header)

	var wk_icon: TextureRect = TextureRect.new()
	wk_icon.texture = ShiftState.safe_load_texture("res://assets/sprites/walkie_icon.png")
	wk_icon.custom_minimum_size = Vector2(34.0, 64.0)
	wk_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wk_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	radio_header.add_child(wk_icon)

	var header_text: VBoxContainer = VBoxContainer.new()
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radio_header.add_child(header_text)

	var h1: Label = Label.new()
	h1.text = "WALKIE-TALKIE"
	h1.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	h1.add_theme_font_size_override("font_size", 16)
	header_text.add_child(h1)

	_radio_status_label = Label.new()
	_radio_status_label.text = "CH 01  •  STORE OPS\nSTATUS: SKELETON CREW"
	_radio_status_label.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	_radio_status_label.add_theme_font_size_override("font_size", 12)
	header_text.add_child(_radio_status_label)

	var divider: ColorRect = ColorRect.new()
	divider.color = UiTheme.COL_BLUE
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	radio_vbox.add_child(divider)

	_walkie_scroll = ScrollContainer.new()
	_walkie_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_walkie_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	radio_vbox.add_child(_walkie_scroll)

	_walkie_feed = VBoxContainer.new()
	_walkie_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_walkie_feed.add_theme_constant_override("separation", 8)
	_walkie_scroll.add_child(_walkie_feed)

	var btn_ptt: Button = Button.new()
	btn_ptt.text = "PTT: Radio Floor [CH 01]"
	btn_ptt.custom_minimum_size = Vector2(0.0, 40.0)
	UiTheme.style_button(btn_ptt, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 14)
	btn_ptt.pressed.connect(_on_radio_floor_pressed)
	radio_vbox.add_child(btn_ptt)

	# --- STORE MAP OVERLAY ---
	_build_map_overlay()

	# --- CHAPTER JUMP OVERLAY [C] ---
	_build_chapters_overlay()

	# --- BOOT TITLE SCREEN OVERLAY ---
	_build_title_overlay()

	# --- BOOT INTRO CRAWL (full-screen video + skip) ---
	_build_intro_overlay()

	# --- IN-GAME DIRECTOR'S RED-PEN, SNAPSHOT & LIVE SCRIPT EDITOR [F9] ---
	_director_tools = DirectorToolsScript.new() as CanvasLayer
	_director_tools.call("setup", self)
	add_child(_director_tools)


func _build_map_overlay() -> void:
	_map_overlay = ColorRect.new()
	_map_overlay.color = Color(0.02, 0.03, 0.06, 0.85)
	_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_overlay.visible = false
	add_child(_map_overlay)

	var map_card: PanelContainer = PanelContainer.new()
	map_card.position = Vector2(290.0, 36.0)
	map_card.size = Vector2(700.0, 648.0)
	UiTheme.style_panel(map_card, UiTheme.COL_PANEL, UiTheme.COL_YELLOW, 3, 14)
	_map_overlay.add_child(map_card)

	var map_vbox: VBoxContainer = VBoxContainer.new()
	map_vbox.add_theme_constant_override("separation", 10)
	map_card.add_child(map_vbox)

	var map_top: HBoxContainer = HBoxContainer.new()
	map_vbox.add_child(map_top)

	var map_title: Label = Label.new()
	map_title.text = "STORE #0412 FLOORPLAN REFERENCE"
	map_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	map_title.add_theme_font_size_override("font_size", 16)
	map_top.add_child(map_title)

	var map_close: Button = Button.new()
	map_close.text = "Close [M / Esc]"
	map_close.custom_minimum_size = Vector2(130.0, 34.0)
	UiTheme.style_button(map_close, UiTheme.COL_RED, UiTheme.COL_TEXT, 13)
	map_close.pressed.connect(_toggle_map)
	map_top.add_child(map_close)

	var map_tex: TextureRect = TextureRect.new()
	map_tex.texture = ShiftState.safe_load_texture("res://assets/ui/store_map.png")
	map_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_vbox.add_child(map_tex)


func _build_chapters_overlay() -> void:
	_chapters_overlay = ColorRect.new()
	_chapters_overlay.color = Color(0.02, 0.04, 0.08, 0.88)
	_chapters_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chapters_overlay.visible = false
	add_child(_chapters_overlay)

	var ch_card: PanelContainer = PanelContainer.new()
	ch_card.position = Vector2(280.0, 76.0)
	ch_card.size = Vector2(720.0, 568.0)
	UiTheme.style_panel(ch_card, UiTheme.COL_PANEL, UiTheme.COL_YELLOW, 3, 18)
	_chapters_overlay.add_child(ch_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	ch_card.add_child(vb)

	var top_h: HBoxContainer = HBoxContainer.new()
	vb.add_child(top_h)

	var ch_title: Label = Label.new()
	ch_title.text = "CHAPTER SELECT - EARLY DEMO QUICK JUMP"
	ch_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	ch_title.add_theme_font_size_override("font_size", 18)
	top_h.add_child(ch_title)

	var btn_close: Button = Button.new()
	btn_close.text = "Close [C / Esc]"
	btn_close.custom_minimum_size = Vector2(132.0, 36.0)
	UiTheme.style_button(btn_close, UiTheme.COL_RED, UiTheme.COL_TEXT, 13)
	btn_close.pressed.connect(_toggle_chapters)
	top_h.add_child(btn_close)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Jump instantly to any narrative scene, training shift, or closing cart sweep:"
	sub_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	sub_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(sub_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)

	_add_chapter_jump_btn(grid, "Prologue 0.1 - Van Crash (Oak Ridge)", Color("#1D5E3A"), func() -> void: ShiftState.start_new_game_prologue())
	_add_chapter_jump_btn(grid, "Prologue 0.2 - Career Portal (Unpaid)", UiTheme.COL_BLUE, func() -> void: ShiftState.play_cutscene_id("scene_0_2_thirty_days_unpaid"))
	_add_chapter_jump_btn(grid, "Prologue 0.3 - GM Host Interview", UiTheme.COL_BLUE, func() -> void: ShiftState.play_cutscene_id("scene_0_3_the_interview"))
	_add_chapter_jump_btn(grid, "Day 1 - Shadowing Dale (10:00 AM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day1_shadow())
	_add_chapter_jump_btn(grid, "Day 1 - Dale's 30-Min Break (1:00 PM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day1_break())
	_add_chapter_jump_btn(grid, "Night 1 - Closing Cart Lot (10 Out)", Color("#6B3F16"), func() -> void: ShiftState.start_cart_lot_night(1))
	_add_chapter_jump_btn(grid, "Day 2 - With Dale (10:00 AM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day2_rhythm())
	_add_chapter_jump_btn(grid, "Day 2 - GM Office Transfer Bomb", Color("#4A2B5E"), func() -> void: ShiftState.start_day2_office_cutscene())
	_add_chapter_jump_btn(grid, "Night 2 - Closing Cart Lot (15 Out)", Color("#6B3F16"), func() -> void: ShiftState.start_cart_lot_night(2))
	_add_chapter_jump_btn(grid, "Day 3 - Solo Shift Opening Bell", Color("#7A2828"), func() -> void: ShiftState.start_day3_solo(true))
	_add_chapter_jump_btn(grid, "Night 3 - Cart Lot Finale (20 Out)", Color("#8A4F1E"), func() -> void: ShiftState.start_cart_lot_night(3))
	_add_chapter_jump_btn(grid, "Return to Title Screen", Color("#28354D"), func() -> void: ShiftState.go_to_title())


func _add_chapter_jump_btn(parent: GridContainer, label_text: String, col: Color, action: Callable) -> void:
	var b: Button = Button.new()
	b.text = label_text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 48.0)
	UiTheme.style_button(b, col, UiTheme.COL_YELLOW, 13)
	b.pressed.connect(func() -> void:
		Sfx.play_click()
		_chapters_overlay.visible = false
		action.call()
	)
	parent.add_child(b)


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.visible = true
	add_child(_title_overlay)

	# Darkened Storefront / Host Podium Backdrop
	var bg_tex: TextureRect = TextureRect.new()
	bg_tex.texture = ShiftState.safe_load_texture("res://assets/podium/front_doors_pov.png")
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.modulate = Color(0.24, 0.30, 0.42, 1.0)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(bg_tex)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.04, 0.06, 0.11, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(shade)

	var hero_card: PanelContainer = PanelContainer.new()
	hero_card.position = Vector2(160.0, 96.0)
	hero_card.size = Vector2(960.0, 528.0)
	UiTheme.style_panel(hero_card, Color(0.07, 0.10, 0.17, 0.95), UiTheme.COL_YELLOW, 3, 28)
	_title_overlay.add_child(hero_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	hero_card.add_child(vb)

	var kicker_pill: PanelContainer = PanelContainer.new()
	kicker_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_panel(kicker_pill, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 2, 8)
	vb.add_child(kicker_pill)

	var kicker_lbl: Label = Label.new()
	kicker_lbl.text = "BETTER BUY  •  STORE #0412  •  EARLY DEMO"
	kicker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	kicker_lbl.add_theme_font_size_override("font_size", 14)
	kicker_pill.add_child(kicker_lbl)

	var title_lbl: Label = Label.new()
	title_lbl.text = "WHAT BRINGS YOU IN TODAY?"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	title_lbl.add_theme_font_size_override("font_size", 38)
	vb.add_child(title_lbl)

	var spacer_top: Control = Control.new()
	spacer_top.custom_minimum_size = Vector2(0.0, 10.0)
	vb.add_child(spacer_top)

	_btn_start_prologue = Button.new()
	_btn_start_prologue.text = "START NEW GAME (PROLOGUE)"
	_btn_start_prologue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_start_prologue.custom_minimum_size = Vector2(460.0, 62.0)
	UiTheme.style_button(_btn_start_prologue, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 20)
	_btn_start_prologue.focus_mode = Control.FOCUS_ALL
	_btn_start_prologue.pressed.connect(func() -> void:
		Sfx.play_confirm()
		ShiftState.start_new_game_prologue()
	)
	vb.add_child(_btn_start_prologue)

	var spacer_mid: Control = Control.new()
	spacer_mid.custom_minimum_size = Vector2(0.0, 14.0)
	vb.add_child(spacer_mid)

	var btn_watch_intro: Button = Button.new()
	btn_watch_intro.text = "[Watch Intro Crawl]"
	btn_watch_intro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_watch_intro.custom_minimum_size = Vector2(260.0, 44.0)
	UiTheme.style_button(btn_watch_intro, Color("#1C273B"), UiTheme.COL_TEXT, 14)
	btn_watch_intro.pressed.connect(func() -> void:
		Sfx.play_click()
		ShiftState.start_intro_crawl()
	)
	vb.add_child(btn_watch_intro)

	var btn_dev_jumps: Button = Button.new()
	btn_dev_jumps.text = "[DEV: Chapter Jumps]"
	btn_dev_jumps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_dev_jumps.custom_minimum_size = Vector2(220.0, 34.0)
	UiTheme.style_button(btn_dev_jumps, Color("#141B29"), UiTheme.COL_MUTED, 12)
	vb.add_child(btn_dev_jumps)

	var jump_row: HBoxContainer = HBoxContainer.new()
	jump_row.alignment = BoxContainer.ALIGNMENT_CENTER
	jump_row.add_theme_constant_override("separation", 10)
	jump_row.visible = false
	vb.add_child(jump_row)
	btn_dev_jumps.pressed.connect(func() -> void:
		Sfx.play_click()
		jump_row.visible = not jump_row.visible
	)

	_add_title_quick_btn(jump_row, "[Day 1 - Training w/ Dale]", func() -> void: ShiftState.start_day1_shadow())
	_add_title_quick_btn(jump_row, "[Day 2 - With Dale]", func() -> void: ShiftState.start_day2_rhythm())
	_add_title_quick_btn(jump_row, "[Day 3 - Solo Shift]", func() -> void: ShiftState.start_day3_solo(true))
	_add_title_quick_btn(jump_row, "[Closing Cart Lot]", func() -> void: ShiftState.start_cart_lot_night(3))


func _build_intro_overlay() -> void:
	_intro_overlay = ColorRect.new()
	_intro_overlay.color = Color.BLACK
	_intro_overlay.position = Vector2.ZERO
	_intro_overlay.size = Vector2(1280.0, 720.0)
	_intro_overlay.visible = false
	add_child(_intro_overlay)

	_intro_video = VideoStreamPlayer.new()
	_intro_video.position = Vector2.ZERO
	_intro_video.size = Vector2(1280.0, 720.0)
	_intro_video.expand = true
	_intro_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_video.finished.connect(_finish_intro_crawl)
	_intro_overlay.add_child(_intro_video)

	_btn_skip_intro = Button.new()
	_btn_skip_intro.text = "[SKIP INTRO >>]"
	_btn_skip_intro.position = Vector2(930.0, 14.0)
	_btn_skip_intro.custom_minimum_size = Vector2(170.0, 38.0)
	UiTheme.style_button(_btn_skip_intro, Color(0.14, 0.18, 0.28, 0.92), UiTheme.COL_YELLOW, 13)
	_btn_skip_intro.pressed.connect(_finish_intro_crawl)
	_intro_overlay.add_child(_btn_skip_intro)


func _start_intro_video() -> void:
	var stream: VideoStream = load("res://assets/cutscenes/intro_crawl.ogv") as VideoStream
	if stream == null:
		_finish_intro_crawl()
		return
	_intro_video.stream = stream
	_intro_video.play()


func _finish_intro_crawl() -> void:
	if ShiftState.mode != "INTRO_CRAWL":
		return
	if _intro_video != null:
		_intro_video.stop()
	ShiftState.go_to_title()


func _add_title_quick_btn(row: HBoxContainer, label_text: String, action: Callable) -> void:
	var b: Button = Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(204.0, 46.0)
	UiTheme.style_button(b, Color("#1C273B"), UiTheme.COL_TEXT, 13)
	b.pressed.connect(func() -> void:
		Sfx.play_click()
		action.call()
	)
	row.add_child(b)


# ==============================================================================
# INPUT, MODE SWITCHING & HUD SYNC
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ShiftState.mode == "INTRO_CRAWL":
				if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
					_finish_intro_crawl()
					get_viewport().set_input_as_handled()
				return

			if ShiftState.mode == "TITLE":
				if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
					Sfx.play_confirm()
					ShiftState.start_new_game_prologue()
					get_viewport().set_input_as_handled()
				return

			if ke.keycode == KEY_C and ShiftState.mode not in ["CUTSCENE", "TITLE", "INTRO_CRAWL"]:
				_toggle_chapters()
			elif ke.keycode == KEY_ESCAPE:
				if _chapters_overlay.visible:
					_toggle_chapters()
				elif _map_overlay.visible:
					_toggle_map()


func _on_director_note_pressed() -> void:
	if _director_tools != null and _director_tools.has_method("request_open"):
		_director_tools.call("request_open")


func _on_jump_cart_lot_pressed() -> void:
	if ShiftState.mode == "CART_LOT":
		ShiftState.return_to_podium()
	else:
		ShiftState.start_cart_lot_night(-1)


func _toggle_map() -> void:
	Sfx.play_click()
	_chapters_overlay.visible = false
	_map_overlay.visible = not _map_overlay.visible


func _toggle_chapters() -> void:
	Sfx.play_click()
	_map_overlay.visible = false
	_chapters_overlay.visible = not _chapters_overlay.visible


func _on_cutscene_requested(scene_id: String) -> void:
	if _cutscene_player != null:
		_cutscene_player.play_scene(scene_id)


func _on_cutscene_player_finished(scene_id: String, next_scene_id: String, was_skipped: bool) -> void:
	ShiftState.on_cutscene_finished(scene_id, next_scene_id, was_skipped)


func _on_mode_changed(new_mode: String) -> void:
	var is_intro: bool = (new_mode == "INTRO_CRAWL")
	var is_title: bool = (new_mode == "TITLE")
	var is_cutscene: bool = (new_mode == "CUTSCENE")
	var cinema: bool = is_intro or is_title or is_cutscene

	if _intro_overlay != null:
		_intro_overlay.visible = is_intro
		if is_intro:
			Sfx.stop_shift_audio()
			_start_intro_video()
		elif _intro_video != null and _intro_video.is_playing():
			_intro_video.stop()
	if _top_bar != null:
		_top_bar.visible = not cinema
	if _viewport_holder != null:
		_viewport_holder.position = Vector2(0.0, 0.0 if cinema else 64.0)
	var is_podium: bool = (new_mode == "PODIUM")
	var is_floor: bool = (new_mode == "FLOOR")
	var is_lot: bool = (new_mode == "CART_LOT")

	if _title_overlay != null:
		_title_overlay.visible = is_title
		if is_title and _btn_start_prologue != null:
			_btn_start_prologue.call_deferred("grab_focus")

	_map_overlay.visible = false
	_chapters_overlay.visible = false

	if is_lot or is_cutscene:
		if _radio_panel != null:
			_radio_panel.visible = false
		if _viewport_holder != null:
			_viewport_holder.size = Vector2(1280.0, 720.0 if is_cutscene else 656.0)
		if _cart_lot_view != null:
			_cart_lot_view.size = Vector2(1280.0, 656.0)
		if _cutscene_player != null:
			_cutscene_player.size = Vector2(1280.0, 720.0)
	else:
		if _viewport_holder != null:
			_viewport_holder.size = Vector2(960.0, 656.0)
		if _radio_panel != null:
			_radio_panel.visible = not is_title

	_podium_view.visible = is_podium
	_floor_view.visible = is_floor
	_cart_lot_view.visible = is_lot
	_cutscene_player.visible = is_cutscene

	if is_lot:
		Sfx.start_cart_lot_audio()
		_cart_lot_view.on_entered_cart_lot()
	else:
		if _prev_mode == "CART_LOT":
			Sfx.stop_cart_lot_audio(not is_title and not is_cutscene)
		if is_podium:
			_podium_view.on_entered_podium()
		elif is_floor:
			_floor_view.on_entered_floor(ShiftState.current_room)

	_prev_mode = new_mode
	_refresh_hud()


func _refresh_hud() -> void:
	_clock_label.text = "%s  •  %s" % [ShiftState.calendar_label, ShiftState.format_clock()]

	match ShiftState.mode:
		"PODIUM":
			_mode_label.text = "[1ST-PERSON PODIUM]"
			_mode_label.add_theme_color_override("font_color", UiTheme.COL_GREEN)
		"CART_LOT":
			_mode_label.text = "CLOSING: CART LOT"
			_mode_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		"CUTSCENE":
			_mode_label.text = "[STORY CUTSCENE]"
			_mode_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		"INTRO_CRAWL", "TITLE":
			_mode_label.text = "[TITLE SCREEN]"
			_mode_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		_:
			_mode_label.text = "[FLOOR: DESK EMPTY!]"
			_mode_label.add_theme_color_override("font_color", UiTheme.COL_RED)

	_objective_label.text = ShiftState.get_active_objective_text()

	if ShiftState.mode == "CART_LOT":
		_stats_label.text = "CARTS: %d/%d  •  MOD AT DESK" % [
			ShiftState.carts_in_vestibule,
			ShiftState.TOTAL_STORE_CARTS
		]
		if _btn_cart_lot != null:
			_btn_cart_lot.text = "PODIUM"
			UiTheme.style_button(_btn_cart_lot, Color("#1D5E3A"), UiTheme.COL_YELLOW, 12)
		if _radio_status_label != null:
			_radio_status_label.text = "CH 01  •  NIGHT LOT\nSTATUS: MOD AT PODIUM"
	else:
		_stats_label.text = "SALES/HR: $%d  |  ROUTED: %d  |  CSAT: %d%%" % [
			ShiftState.sales_per_hour,
			ShiftState.routed_correct,
			ShiftState.csat_score
		]
		if _btn_cart_lot != null:
			_btn_cart_lot.text = "CART LOT"
			UiTheme.style_button(_btn_cart_lot, Color("#8A4F1E"), UiTheme.COL_YELLOW, 12)
		if _radio_status_label != null:
			if ShiftState.dale_at_podium:
				_radio_status_label.text = "CH 01  •  STORE OPS\nSTATUS: TRAINING W/ DALE"
			elif ShiftState.campaign_phase == "DAY_1_BREAK":
				_radio_status_label.text = "CH 01  •  STORE OPS\nSTATUS: DALE ON BREAK"
			else:
				_radio_status_label.text = "CH 01  •  STORE OPS\nSTATUS: SKELETON CREW"


func _on_walkie_received(entry: Dictionary) -> void:
	_append_walkie_entry(entry)
	if _cart_lot_view != null and _cart_lot_view.visible:
		_cart_lot_view.on_earpiece_message(entry)


func _append_walkie_entry(entry: Dictionary) -> void:
	var card: PanelContainer = PanelContainer.new()
	var level: String = str(entry.get("level", "normal"))
	var border_col: Color = UiTheme.COL_BLUE
	var bg_col: Color = Color("#1C2538")
	if level == "warn":
		border_col = UiTheme.COL_YELLOW
		bg_col = Color("#2C2618")
	elif level == "urgent":
		border_col = UiTheme.COL_RED
		bg_col = Color("#361B1F")
	UiTheme.style_panel(card, bg_col, border_col, 2, 8)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var meta: Label = Label.new()
	meta.text = "%s  •  %s" % [str(entry.get("sender", "RADIO")), str(entry.get("time", ""))]
	meta.add_theme_color_override("font_color", UiTheme.COL_YELLOW if level != "urgent" else UiTheme.COL_RED)
	meta.add_theme_font_size_override("font_size", 12)
	vb.add_child(meta)

	var body: Label = Label.new()
	body.text = str(entry.get("text", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	body.add_theme_font_size_override("font_size", 13)
	vb.add_child(body)

	_walkie_feed.add_child(card)
	await get_tree().process_frame
	if is_instance_valid(_walkie_scroll):
		_walkie_scroll.scroll_vertical = int(_walkie_scroll.get_v_scroll_bar().max_value)


func _on_radio_floor_pressed() -> void:
	# If a customer is currently waiting at the podium with an un-asked walkie query, fulfill that first!
	if ShiftState.mode == "PODIUM":
		var before_size: int = ShiftState.walkie_log.size()
		ShiftState.ask_floor_walkie_requested.emit()
		if ShiftState.walkie_log.size() > before_size:
			return

	var step: int = _ptt_cycle_idx
	_ptt_cycle_idx += 1

	if ShiftState.mode == "CART_LOT":
		var rem: int = ShiftState.TOTAL_STORE_CARTS - ShiftState.carts_in_vestibule
		match step % 3:
			0:
				ShiftState.add_walkie(
					"MOD",
					"I'm holding down the podium, Host. Count's %d/25 in the bay, check the striped cinderblock wall and the Oak Ridge Pike grass berm for stragglers." % ShiftState.carts_in_vestibule,
					"normal"
				)
			1:
				ShiftState.add_walkie(
					"WAREHOUSE",
					"Pro tip from closing crew: none of those five fleet cart models nest together, and don't try jumping the 6-inch curb with more than one cart!",
					"normal"
				)
			_:
				ShiftState.add_walkie(
					"STORE PICKUP",
					("All 25 carts are in! Come lock the doors!" if rem <= 0 else "%d carts still out in the dark, check the far stalls and grass berm!" % rem),
					"warn" if rem > 0 else "normal"
				)
		return

	if ShiftState.tutorial_safe_mode:
		if ShiftState.dale_at_podium:
			ShiftState.add_walkie(
				"DALE",
				"Channel 1's loud and clear! Wait till a guest asks for something specific, then key the floor if you need an aisle.",
				"normal"
			)
		else:
			ShiftState.add_walkie(
				"COMPUTERS",
				"Copy Host! Greet the next shopper at the podium and let us know what item you're looking for!",
				"normal"
			)
		return

	if ShiftState.pickup_task_active and (step % 2 == 0):
		ShiftState.add_walkie(
			"STORE PICKUP",
			"Rachel's still fuming right next to the twelve Tech Bench waiting chairs while our phones ring off the hook! Look right toward Pickup or walk over and scan her order!",
			"warn"
		)
		return
	if ShiftState.fetch_stage == "CHECK_SHELF" and (step % 2 == 0):
		ShiftState.add_walkie(
			"COMPUTERS",
			"You abandoned the podium to grab a %s in %s?! Five bucks says closing crew never downstocked it." % [
				ShiftState.fetch_item_name,
				ShiftState.fetch_target_room.replace("_", " ").capitalize()
			],
			"normal"
		)
		return
	if ShiftState.fetch_stage == "CHECK_WAREHOUSE" and (step % 2 == 0):
		ShiftState.add_walkie(
			"WAREHOUSE",
			"Warehouse door's on the left side of Portable Audio. Dig the shrink-wrapped pallet by the baler and sprint back up front!",
			"warn"
		)
		return
	if ShiftState.mode == "FLOOR" and (step % 3 == 0):
		ShiftState.add_walkie(
			"MOD",
			"Host, unless I called you to cover Pickup, you stay planted at the front doors. Head back through Store Pickup.",
			"warn"
		)
		return

	match step % 5:
		0:
			ShiftState.add_walkie(
				"COMPUTERS",
				"Six of us covering a floor built for twenty, and half the crew is hiding behind endcaps on their phones. Keep 'em queued, Host.",
				"normal"
			)
		1:
			ShiftState.add_walkie(
				"TECH BENCH",
				"Only two of us behind the counter and twelve people glaring from the waiting chairs on the right...give check-ins a heads-up!",
				"warn"
			)
		2:
			ShiftState.add_walkie(
				"CH 01",
				"[Static... GM didn't answer Channel 1.]",
				"warn"
			)
		3:
			ShiftState.add_walkie(
				"WAREHOUSE",
				"Heads up at the podium...two kids are racing a cart past Home Theater and MOD's prowling for Better Buy Card apps.",
				"normal"
			)
		_:
			ShiftState.add_walkie(
				"STORE PICKUP",
				"Pickup phones will not stop ringing. If somebody ordered in the parking lot two minutes ago, tell 'em to wait for the Ready email!",
				"normal"
			)
