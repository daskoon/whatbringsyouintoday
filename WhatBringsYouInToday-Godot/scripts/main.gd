extends Control

const DirectorToolsScript: Script = preload("res://scripts/director_tools.gd")
const WalkieHudScript: Script = preload("res://scripts/walkie_hud.gd")

var _podium_view: Control
var _floor_view: Control
var _cart_lot_view: Control
var _cutscene_player: Control
var _walkie_hud: Control
var _director_tools: CanvasLayer
var _viewport_holder: Control
var _top_bar: PanelContainer
var _prev_mode: String = ""

var _clock_label: Label
var _mode_label: Label
var _objective_label: Label
var _stats_label: Label
var _btn_director_note: Button
var _btn_cart_lot: Button
var _btn_chapters: Button
var _map_overlay: ColorRect
var _chapters_overlay: ColorRect

# Atmospheric Boot Title Screen Overlay
var _title_overlay: Control
var _btn_start_prologue: Button


func _ready() -> void:
	_build_shell()
	ShiftState.mode_changed.connect(_on_mode_changed)
	ShiftState.cutscene_requested.connect(_on_cutscene_requested)
	ShiftState.walkie_received.connect(_on_walkie_received)
	ShiftState.state_updated.connect(_refresh_hud)
	ShiftState.task_updated.connect(_refresh_hud)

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
	UiTheme.style_panel(_top_bar, UiTheme.COL_RETAIL_NAVY, UiTheme.COL_YELLOW, 3, 10)
	add_child(_top_bar)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	_top_bar.add_child(top_row)

	var brand_tag: PanelContainer = PanelContainer.new()
	brand_tag.custom_minimum_size = Vector2(124.0, 38.0)
	brand_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_panel(brand_tag, UiTheme.COL_YELLOW, UiTheme.COL_RETAIL_NAVY, 2, 6)
	top_row.add_child(brand_tag)

	var brand_lbl: Label = Label.new()
	brand_lbl.text = "BETTER BUY"
	brand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand_lbl.add_theme_color_override("font_color", UiTheme.COL_RETAIL_NAVY)
	UiTheme.apply_display_font(brand_lbl, 14)
	brand_tag.add_child(brand_lbl)

	_clock_label = Label.new()
	_clock_label.custom_minimum_size = Vector2(148.0, 0.0)
	_clock_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_clock_label, 14)
	top_row.add_child(_clock_label)

	_mode_label = Label.new()
	_mode_label.custom_minimum_size = Vector2(152.0, 0.0)
	UiTheme.apply_sans_bold_font(_mode_label, 13)
	top_row.add_child(_mode_label)

	_objective_label = Label.new()
	_objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_objective_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	UiTheme.apply_sans_bold_font(_objective_label, 13)
	top_row.add_child(_objective_label)

	_stats_label = Label.new()
	_stats_label.custom_minimum_size = Vector2(218.0, 0.0)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	UiTheme.apply_sans_bold_font(_stats_label, 12)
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
	_btn_cart_lot.visible = false # Accessible via CHAPTERS [C] and 8:45 PM shift close
	UiTheme.style_button(_btn_cart_lot, Color("#8A4F1E"), UiTheme.COL_YELLOW, 12)
	_btn_cart_lot.pressed.connect(_on_jump_cart_lot_pressed)
	top_row.add_child(_btn_cart_lot)

	_btn_chapters = Button.new()
	_btn_chapters.text = "CHAPTERS [C]"
	_btn_chapters.custom_minimum_size = Vector2(124.0, 38.0)
	UiTheme.style_button(_btn_chapters, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 12)
	_btn_chapters.pressed.connect(_toggle_chapters)
	top_row.add_child(_btn_chapters)

	var btn_map: Button = Button.new()
	btn_map.text = "MAP [M]"
	btn_map.custom_minimum_size = Vector2(88.0, 38.0)
	UiTheme.style_button(btn_map, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 12)
	btn_map.pressed.connect(_toggle_map)
	btn_map.visible = false  # Static map cut for MVP
	top_row.add_child(btn_map)

	# --- FULL 1280-WIDE GAME VIEWPORT (1280 x 656 shifts, 1280 x 720 cinema) ---
	_viewport_holder = Control.new()
	_viewport_holder.position = Vector2(0.0, 64.0)
	_viewport_holder.size = Vector2(1280.0, 656.0)
	_viewport_holder.clip_contents = true
	add_child(_viewport_holder)

	var podium_scene: PackedScene = load("res://scenes/podium_view.tscn") as PackedScene
	_podium_view = podium_scene.instantiate() as Control
	_podium_view.size = Vector2(1280.0, 656.0)
	_viewport_holder.add_child(_podium_view)

	var floor_scene: PackedScene = load("res://scenes/floor_view.tscn") as PackedScene
	_floor_view = floor_scene.instantiate() as Control
	_floor_view.size = Vector2(1280.0, 656.0)
	_floor_view.visible = false
	_viewport_holder.add_child(_floor_view)

	var cart_lot_scene: PackedScene = load("res://scenes/cart_lot_view.tscn") as PackedScene
	_cart_lot_view = cart_lot_scene.instantiate() as Control
	_cart_lot_view.size = Vector2(1280.0, 656.0)
	_cart_lot_view.visible = false
	_viewport_holder.add_child(_cart_lot_view)

	var cutscene_scene: PackedScene = load("res://scenes/cutscenes/cutscene_player.tscn") as PackedScene
	_cutscene_player = cutscene_scene.instantiate() as Control
	_cutscene_player.size = Vector2(1280.0, 720.0)
	_cutscene_player.visible = false
	_cutscene_player.scene_finished.connect(_on_cutscene_player_finished)
	_viewport_holder.add_child(_cutscene_player)

	# --- DIEGETIC CORNER WALKIE-TALKIE HARDWARE HUD (PODIUM & FLOOR ONLY) ---
	_walkie_hud = WalkieHudScript.new() as Control
	_walkie_hud.visible = false
	add_child(_walkie_hud)

	# --- STORE MAP OVERLAY ---
	_build_map_overlay()

	# --- CHAPTER JUMP OVERLAY [C] ---
	_build_chapters_overlay()

	# --- BOOT TITLE SCREEN OVERLAY ---
	_build_title_overlay()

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
	UiTheme.apply_display_font(map_title, 16)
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
	UiTheme.apply_display_font(ch_title, 18)
	top_h.add_child(ch_title)

	var btn_to_title: Button = Button.new()
	btn_to_title.text = "Title Screen"
	btn_to_title.custom_minimum_size = Vector2(118.0, 36.0)
	UiTheme.style_button(btn_to_title, Color("#28354D"), UiTheme.COL_YELLOW, 13)
	btn_to_title.pressed.connect(func() -> void:
		Sfx.play_click()
		_chapters_overlay.visible = false
		ShiftState.go_to_title()
	)
	top_h.add_child(btn_to_title)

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

	_add_chapter_jump_btn(grid, "Prologue 0.1: Van Crash (Oak Ridge)", Color("#1D5E3A"), func() -> void: ShiftState.start_new_game_prologue())
	_add_chapter_jump_btn(grid, "Prologue 0.2: Career Portal (Unpaid)", UiTheme.COL_BLUE, func() -> void: ShiftState.play_cutscene_id("scene_0_2_thirty_days_unpaid"))
	_add_chapter_jump_btn(grid, "Prologue 0.3: GM Host Interview", UiTheme.COL_BLUE, func() -> void: ShiftState.play_cutscene_id("scene_0_3_the_interview"))
	_add_chapter_jump_btn(grid, "Day 1: Shadowing Dale (12:30 PM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day1_shadow())
	_add_chapter_jump_btn(grid, "Day 1: Dale's 30-Min Break (2:00 PM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day1_break())
	_add_chapter_jump_btn(grid, "Day 1: Afternoon Rush w/ Dale (2:30 PM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day1_afternoon())
	_add_chapter_jump_btn(grid, "Night 1: Closing Cart Lot (6 Out)", Color("#6B3F16"), func() -> void: ShiftState.start_cart_lot_night(1))
	_add_chapter_jump_btn(grid, "Day 2: With Dale (12:30 PM)", Color("#1E4C8A"), func() -> void: ShiftState.start_day2_rhythm())
	_add_chapter_jump_btn(grid, "Day 2: GM Office Transfer Talk (6:15 PM)", Color("#4A2B5E"), func() -> void: ShiftState.start_day2_office_cutscene())
	_add_chapter_jump_btn(grid, "Night 2: Closing Cart Lot (10 Out)", Color("#6B3F16"), func() -> void: ShiftState.start_cart_lot_night(2))
	_add_chapter_jump_btn(grid, "Day 3: Solo Shift Opening Bell (10:00 AM)", Color("#7A2828"), func() -> void: ShiftState.start_day3_solo(true))
	_add_chapter_jump_btn(grid, "Night 3: Cart Lot Finale (15 Out)", Color("#8A4F1E"), func() -> void: ShiftState.start_cart_lot_night(3))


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
	bg_tex.texture = ShiftState.safe_load_texture("res://assets/podium/front_doors_wide.png", "res://assets/podium/front_doors_pov.png")
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.modulate = Color(0.28, 0.36, 0.52, 1.0)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(bg_tex)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.13, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(shade)

	# Big-box Royal Blue top fascia band + Yellow bottom trim across hero sign
	var hero_card: PanelContainer = PanelContainer.new()
	hero_card.position = Vector2(160.0, 104.0)
	hero_card.size = Vector2(960.0, 512.0)
	UiTheme.style_panel(hero_card, Color(0.04, 0.08, 0.16, 0.96), UiTheme.COL_YELLOW, 4, 26)
	_title_overlay.add_child(hero_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	hero_card.add_child(vb)

	# Royal-blue Better Buy retail awning stripe
	var blue_fascia: PanelContainer = PanelContainer.new()
	blue_fascia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	blue_fascia.custom_minimum_size = Vector2(840.0, 12.0)
	UiTheme.style_panel(blue_fascia, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_RETAIL_BLUE, 0, 0)
	vb.add_child(blue_fascia)

	# Iconic angled/notched Yellow Retail Price-Tag Sign Badge (BETTER BUY only)
	var tag_canvas: Control = Control.new()
	tag_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag_canvas.custom_minimum_size = Vector2(264.0, 56.0)
	tag_canvas.size = Vector2(264.0, 56.0)
	tag_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_canvas.draw.connect(func() -> void:
		UiTheme.draw_retail_price_tag(tag_canvas, UiTheme.COL_YELLOW, UiTheme.COL_RETAIL_NAVY, Vector2(5.0, 5.0))
	)
	vb.add_child(tag_canvas)

	var kicker_lbl: Label = Label.new()
	kicker_lbl.text = "BETTER BUY"
	kicker_lbl.position = Vector2(24.0, 0.0)
	kicker_lbl.size = Vector2(230.0, 56.0)
	kicker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kicker_lbl.add_theme_color_override("font_color", UiTheme.COL_RETAIL_NAVY)
	UiTheme.apply_display_font(kicker_lbl, 23)
	tag_canvas.add_child(kicker_lbl)

	# Huge Heavy Geometric Retail Display Title
	var title_lbl: Label = Label.new()
	title_lbl.text = "WHAT BRINGS YOU IN TODAY?"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	title_lbl.add_theme_color_override("font_outline_color", UiTheme.COL_RETAIL_NAVY)
	title_lbl.add_theme_constant_override("outline_size", 10)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.03, 0.07, 0.95))
	title_lbl.add_theme_constant_override("shadow_offset_x", 4)
	title_lbl.add_theme_constant_override("shadow_offset_y", 5)
	UiTheme.apply_display_font(title_lbl, 46)
	vb.add_child(title_lbl)

	var spacer_top: Control = Control.new()
	spacer_top.custom_minimum_size = Vector2(0.0, 10.0)
	vb.add_child(spacer_top)

	_btn_start_prologue = Button.new()
	_btn_start_prologue.text = "START NEW GAME"
	_btn_start_prologue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_start_prologue.custom_minimum_size = Vector2(460.0, 66.0)
	UiTheme.style_button(_btn_start_prologue, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 22)
	UiTheme.apply_display_font(_btn_start_prologue, 22)
	_btn_start_prologue.focus_mode = Control.FOCUS_ALL
	_btn_start_prologue.pressed.connect(func() -> void:
		Sfx.play_confirm()
		ShiftState.start_new_game_prologue()
	)
	vb.add_child(_btn_start_prologue)

	var spacer_mid: Control = Control.new()
	spacer_mid.custom_minimum_size = Vector2(0.0, 10.0)
	vb.add_child(spacer_mid)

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


func _add_title_quick_btn(row: HBoxContainer, label_text: String, action: Callable) -> void:
	var b: Button = Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(204.0, 44.0)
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
	var is_title: bool = (new_mode == "TITLE" or new_mode == "INTRO_CRAWL")
	var is_cutscene: bool = (new_mode == "CUTSCENE")
	var cinema: bool = is_title or is_cutscene
	var is_podium: bool = (new_mode == "PODIUM")
	var is_floor: bool = (new_mode == "FLOOR")
	var is_lot: bool = (new_mode == "CART_LOT")

	if _top_bar != null:
		_top_bar.visible = not cinema

	if _viewport_holder != null:
		_viewport_holder.position = Vector2(0.0, 0.0 if cinema else 64.0)
		_viewport_holder.size = Vector2(1280.0, 720.0 if cinema else 656.0)

	if _podium_view != null:
		_podium_view.size = Vector2(1280.0, 656.0)
	if _floor_view != null:
		_floor_view.size = Vector2(1280.0, 656.0)
	if _cart_lot_view != null:
		_cart_lot_view.size = Vector2(1280.0, 656.0)
	if _cutscene_player != null:
		_cutscene_player.size = Vector2(1280.0, 720.0)

	if _title_overlay != null:
		_title_overlay.visible = is_title
		if is_title and _btn_start_prologue != null:
			_btn_start_prologue.call_deferred("grab_focus")

	if _walkie_hud != null:
		_walkie_hud.visible = is_podium or is_floor
		if is_podium or is_floor:
			_walkie_hud.call("refresh_hardware_texture_if_needed")

	_map_overlay.visible = false
	_chapters_overlay.visible = false

	_podium_view.visible = is_podium
	_floor_view.visible = is_floor
	_cart_lot_view.visible = is_lot
	_cutscene_player.visible = is_cutscene

	if is_title:
		if _prev_mode == "CART_LOT":
			Sfx.stop_cart_lot_audio(false)
		if Sfx.has_method("play_title_bgm"):
			Sfx.call("play_title_bgm")
		else:
			Sfx.play_cutscene_bgm("bgm_title_theme")
	elif is_lot:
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
			_mode_label.text = "[HOST PODIUM]"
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
			_mode_label.text = "[FLOOR: PODIUM EMPTY!]"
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
	else:
		_stats_label.text = "SALES/HR: $%d  |  ROUTED: %d  |  CSAT: %d%%" % [
			ShiftState.sales_per_hour,
			ShiftState.routed_correct,
			ShiftState.csat_score
		]
		if _btn_cart_lot != null:
			_btn_cart_lot.text = "CART LOT"
			UiTheme.style_button(_btn_cart_lot, Color("#8A4F1E"), UiTheme.COL_YELLOW, 12)


func _on_walkie_received(entry: Dictionary) -> void:
	if _cart_lot_view != null and _cart_lot_view.visible:
		_cart_lot_view.on_earpiece_message(entry)
