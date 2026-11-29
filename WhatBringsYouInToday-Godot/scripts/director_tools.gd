extends CanvasLayer

## In-Game Director's Red-Pen, Snapshot & Live Script Editor (Desktop / Dev Only)
## - Press [F9] (or click NOTE / EDIT [F9]) on ANY screen (Title, Cutscene, Podium, Floor, Cart Lot)
## - Grabs a clean 1280x720 screenshot BEFORE opening the overlay and freezes gameplay
## - Draw red Freehand, Circle, Box, or Arrow callouts directly on the captured frame
## - Auto-detects active JSON file, scene/customer ID, speaker, portrait, & sprite asset paths
## - Rewrite any dialogue line ("Don't say that - say THIS instead") + add Director Notes
## - Saves structured JSON + Markdown inbox + PNGs into `../director_notes/` for instant agent fixes

const PREVIEW_W: float = 576.0
const PREVIEW_H: float = 324.0

const TAG_OPTIONS: Array[String] = [
	"Dialogue / Script",
	"Art / Face",
	"Physics / Logic",
	"UI / Layout",
	"Pacing / Audio"
]

var _main_node: Control = null
var _enabled: bool = true
var _is_open: bool = false
var _capturing: bool = false
var _prev_tree_paused: bool = false

var _notes_dir: String = ""
var _shots_dir: String = ""
var _manifest_path: String = ""
var _inbox_md_path: String = ""

var _captured_image: Image = null
var _captured_tex: ImageTexture = null
var _active_context: Dictionary = {}

# Red-Pen Markup State (stored in normalized 0..1 coordinates so 576x324 preview maps 1:1 to 1280x720 PNG)
var _draw_tool: String = "PEN" # "PEN", "CIRCLE", "BOX", "ARROW"
var _strokes: Array[Dictionary] = []
var _current_stroke: Dictionary = {}
var _is_drawing: bool = false

# UI Nodes
var _floating_title_btn: Button
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _modal_backdrop: ColorRect
var _header_title: Label
var _context_summary_lbl: Label
var _preview_tex_rect: TextureRect
var _markup_canvas: Control
var _tool_buttons: Dictionary = {}
var _tag_buttons: Dictionary = {}
var _script_edit: TextEdit
var _note_edit: TextEdit
var _status_lbl: Label


func setup(main_ref: Control) -> void:
	_main_node = main_ref


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_enabled = not OS.has_feature("mobile")
	if not _enabled:
		return

	_init_notes_directory()
	_build_ui()
	set_process(true)
	set_process_input(true)


func is_enabled() -> bool:
	return _enabled


func is_modal_open() -> bool:
	return _is_open


func _init_notes_directory() -> void:
	var res_global: String = ProjectSettings.globalize_path("res://")
	_notes_dir = res_global.path_join("../director_notes").simplify_path()
	_shots_dir = _notes_dir.path_join("shots")
	_manifest_path = _notes_dir.path_join("notes_manifest.json")
	_inbox_md_path = _notes_dir.path_join("NOTES_INBOX.md")

	DirAccess.make_dir_recursive_absolute(_shots_dir)
	var readme_path: String = _notes_dir.path_join("README.md")
	if not FileAccess.file_exists(readme_path):
		var f: FileAccess = FileAccess.open(readme_path, FileAccess.WRITE)
		if f != null:
			f.store_string(
				"# Director's Notes & Red-Pen Inbox\n\n"
				+ "Press **F9** (or click **NOTE / EDIT [F9]**) at any moment inside *What Brings You In Today?* to:\n"
				+ "1. Freeze the frame and circle/arrow anything wrong in red pen.\n"
				+ "2. Rewrite the on-screen dialogue line directly (*\"Don't say that, say THIS instead\"*).\n"
				+ "3. Type a quick note on art, faces, physics, UI, or pacing.\n\n"
				+ "Everything saves automatically to `NOTES_INBOX.md`, `notes_manifest.json`, and `shots/`.\n"
				+ "When you finish playing, just tell Antigravity: **\"Check my director_notes folder and make the fixes.\"**\n"
			)
			f.close()


func _build_ui() -> void:
	# Floating corner button visible on the Title Screen (where _top_bar is covered by _title_overlay)
	_floating_title_btn = Button.new()
	_floating_title_btn.text = "NOTE / EDIT [F9]"
	_floating_title_btn.position = Vector2(1112.0, 14.0)
	_floating_title_btn.size = Vector2(154.0, 38.0)
	UiTheme.style_button(_floating_title_btn, Color("#7A1F2B"), UiTheme.COL_YELLOW, 12)
	_floating_title_btn.pressed.connect(request_open)
	add_child(_floating_title_btn)

	# Quick Saved Toast Banner
	_toast_panel = PanelContainer.new()
	_toast_panel.position = Vector2(360.0, 70.0)
	_toast_panel.custom_minimum_size = Vector2(560.0, 40.0)
	_toast_panel.visible = false
	UiTheme.style_panel(_toast_panel, Color(0.08, 0.28, 0.16, 0.96), UiTheme.COL_GREEN, 2, 8)
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_panel.add_child(_toast_label)

	# Full-screen Modal Backdrop
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.color = Color(0.02, 0.03, 0.06, 0.90)
	_modal_backdrop.position = Vector2.ZERO
	_modal_backdrop.size = Vector2(1280.0, 720.0)
	_modal_backdrop.visible = false
	add_child(_modal_backdrop)

	var card: PanelContainer = PanelContainer.new()
	card.position = Vector2(24.0, 18.0)
	card.size = Vector2(1232.0, 684.0)
	UiTheme.style_panel(card, Color("#111826"), UiTheme.COL_YELLOW, 3, 14)
	_modal_backdrop.add_child(card)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	card.add_child(root_vb)

	# --- HEADER ROW ---
	var header_hb: HBoxContainer = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(header_hb)

	_header_title = Label.new()
	_header_title.text = "DIRECTOR'S RED-PEN, SNAPSHOT & LIVE SCRIPT EDITOR  [GAME PAUSED]"
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_header_title.add_theme_font_size_override("font_size", 17)
	header_hb.add_child(_header_title)

	var btn_open_folder: Button = Button.new()
	btn_open_folder.text = "Open director_notes/"
	btn_open_folder.custom_minimum_size = Vector2(168.0, 34.0)
	UiTheme.style_button(btn_open_folder, Color("#243B67"), UiTheme.COL_TEXT, 12)
	btn_open_folder.pressed.connect(_on_open_folder_pressed)
	header_hb.add_child(btn_open_folder)

	var btn_close: Button = Button.new()
	btn_close.text = "Cancel [Esc]"
	btn_close.custom_minimum_size = Vector2(118.0, 34.0)
	UiTheme.style_button(btn_close, UiTheme.COL_RED, UiTheme.COL_TEXT, 12)
	btn_close.pressed.connect(close_without_saving)
	header_hb.add_child(btn_close)

	# --- MAIN TWO-COLUMN BODY ---
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.add_theme_constant_override("separation", 14)
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(body_hb)

	# ================= LEFT COLUMN: SNAPSHOT + RED-PEN CANVAS =================
	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(584.0, 0.0)
	left_vb.add_theme_constant_override("separation", 8)
	body_hb.add_child(left_vb)

	var left_lbl: Label = Label.new()
	left_lbl.text = "1. MARK UP SCREENSHOT (Click & drag on frame to point out art/UI issues):"
	left_lbl.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	left_lbl.add_theme_font_size_override("font_size", 13)
	left_vb.add_child(left_lbl)

	# Red-Pen Toolbar
	var tool_hb: HBoxContainer = HBoxContainer.new()
	tool_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(tool_hb)

	_add_draw_tool_btn(tool_hb, "PEN", "Freehand")
	_add_draw_tool_btn(tool_hb, "CIRCLE", "Circle")
	_add_draw_tool_btn(tool_hb, "ARROW", "Arrow")
	_add_draw_tool_btn(tool_hb, "BOX", "Box")

	var spacer_tool: Control = Control.new()
	spacer_tool.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_hb.add_child(spacer_tool)

	var btn_undo: Button = Button.new()
	btn_undo.text = "Undo"
	btn_undo.custom_minimum_size = Vector2(68.0, 30.0)
	UiTheme.style_button(btn_undo, Color("#2A354B"), UiTheme.COL_TEXT, 12)
	btn_undo.pressed.connect(_on_undo_stroke)
	tool_hb.add_child(btn_undo)

	var btn_clear: Button = Button.new()
	btn_clear.text = "Clear"
	btn_clear.custom_minimum_size = Vector2(68.0, 30.0)
	UiTheme.style_button(btn_clear, Color("#4D2329"), UiTheme.COL_TEXT, 12)
	btn_clear.pressed.connect(_on_clear_strokes)
	tool_hb.add_child(btn_clear)

	# Captured 16:9 Frame Container (576 x 324 + 4px border)
	var frame_box: PanelContainer = PanelContainer.new()
	frame_box.custom_minimum_size = Vector2(PREVIEW_W + 6.0, PREVIEW_H + 6.0)
	UiTheme.style_panel(frame_box, Color("#080B12"), UiTheme.COL_RED, 3, 0)
	left_vb.add_child(frame_box)

	var preview_holder: Control = Control.new()
	preview_holder.custom_minimum_size = Vector2(PREVIEW_W, PREVIEW_H)
	preview_holder.size = Vector2(PREVIEW_W, PREVIEW_H)
	preview_holder.clip_contents = true
	frame_box.add_child(preview_holder)

	_preview_tex_rect = TextureRect.new()
	_preview_tex_rect.position = Vector2.ZERO
	_preview_tex_rect.size = Vector2(PREVIEW_W, PREVIEW_H)
	_preview_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(_preview_tex_rect)

	_markup_canvas = Control.new()
	_markup_canvas.position = Vector2.ZERO
	_markup_canvas.size = Vector2(PREVIEW_W, PREVIEW_H)
	_markup_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_markup_canvas.gui_input.connect(_on_markup_canvas_input)
	_markup_canvas.draw.connect(_on_markup_canvas_draw)
	preview_holder.add_child(_markup_canvas)

	# Auto-detected Context Readout Card under Preview
	var ctx_panel: PanelContainer = PanelContainer.new()
	ctx_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.style_panel(ctx_panel, Color("#172133"), UiTheme.COL_BLUE, 2, 10)
	left_vb.add_child(ctx_panel)

	_context_summary_lbl = Label.new()
	_context_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_context_summary_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_context_summary_lbl.add_theme_font_size_override("font_size", 12)
	ctx_panel.add_child(_context_summary_lbl)

	# ================= RIGHT COLUMN: TAGS, LIVE SCRIPT REWRITE & NOTES =================
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	body_hb.add_child(right_vb)

	var tag_lbl: Label = Label.new()
	tag_lbl.text = "2. CATEGORY TAGS (Toggle any that apply):"
	tag_lbl.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	tag_lbl.add_theme_font_size_override("font_size", 13)
	right_vb.add_child(tag_lbl)

	var tag_hb: HBoxContainer = HBoxContainer.new()
	tag_hb.add_theme_constant_override("separation", 6)
	right_vb.add_child(tag_hb)

	for tag_name in TAG_OPTIONS:
		var tb: Button = Button.new()
		tb.text = tag_name
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(0.0, 30.0)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_button(tb, Color("#1D283D"), UiTheme.COL_TEXT, 11)
		tb.toggled.connect(func(_pressed: bool) -> void:
			_refresh_tag_button_styles()
		)
		tag_hb.add_child(tb)
		_tag_buttons[tag_name] = tb

	var script_lbl: Label = Label.new()
	script_lbl.text = "3. SCRIPT LINE REWRITE (\"Don't say that - say THIS instead\" • Updates live on save!):"
	script_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	script_lbl.add_theme_font_size_override("font_size", 13)
	right_vb.add_child(script_lbl)

	_script_edit = TextEdit.new()
	_script_edit.custom_minimum_size = Vector2(0.0, 156.0)
	_script_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_script_edit.placeholder_text = "(No active dialogue box on this frame, leave blank or write desired dialogue here)"
	_script_edit.add_theme_font_size_override("font_size", 14)
	_script_edit.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_script_edit.add_theme_color_override("background_color", Color("#0B111C"))
	right_vb.add_child(_script_edit)

	var note_lbl: Label = Label.new()
	note_lbl.text = "4. DIRECTOR NOTE (What's wrong / What to fix - faces, crash angle, pacing, mechanics, etc.):"
	note_lbl.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	note_lbl.add_theme_font_size_override("font_size", 13)
	right_vb.add_child(note_lbl)

	_note_edit = TextEdit.new()
	_note_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_note_edit.custom_minimum_size = Vector2(0.0, 180.0)
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note_edit.placeholder_text = "Type anything here, e.g., 'Face looks weird', 'Dale shouldn't say this', 'Move button left', 'Add a pause before he answers'..."
	_note_edit.add_theme_font_size_override("font_size", 14)
	_note_edit.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_note_edit.add_theme_color_override("background_color", Color("#0B111C"))
	right_vb.add_child(_note_edit)

	_status_lbl = Label.new()
	_status_lbl.text = "Saves to: %s" % _notes_dir
	_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_status_lbl.add_theme_font_size_override("font_size", 11)
	right_vb.add_child(_status_lbl)

	var save_hb: HBoxContainer = HBoxContainer.new()
	save_hb.add_theme_constant_override("separation", 10)
	right_vb.add_child(save_hb)

	var btn_save: Button = Button.new()
	btn_save.text = "SAVE TO FOLDER & RESUME GAME  [Ctrl+S]"
	btn_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_save.custom_minimum_size = Vector2(0.0, 50.0)
	UiTheme.style_button(btn_save, Color("#1D6B3F"), UiTheme.COL_YELLOW, 15)
	btn_save.pressed.connect(save_note_and_close)
	save_hb.add_child(btn_save)

	_refresh_draw_tool_styles()


func _add_draw_tool_btn(parent: HBoxContainer, tool_id: String, label_text: String) -> void:
	var b: Button = Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(78.0, 30.0)
	b.pressed.connect(func() -> void:
		_draw_tool = tool_id
		_refresh_draw_tool_styles()
	)
	parent.add_child(b)
	_tool_buttons[tool_id] = b


func _refresh_draw_tool_styles() -> void:
	for k in _tool_buttons.keys():
		var key_str: String = str(k)
		var btn: Button = _tool_buttons[key_str] as Button
		if btn == null:
			continue
		if key_str == _draw_tool:
			UiTheme.style_button(btn, Color("#A8242F"), UiTheme.COL_YELLOW, 12)
		else:
			UiTheme.style_button(btn, Color("#1F2A3E"), UiTheme.COL_TEXT, 12)


func _refresh_tag_button_styles() -> void:
	for k in _tag_buttons.keys():
		var key_str: String = str(k)
		var btn: Button = _tag_buttons[key_str] as Button
		if btn == null:
			continue
		if btn.button_pressed:
			UiTheme.style_button(btn, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 11)
		else:
			UiTheme.style_button(btn, Color("#1D283D"), UiTheme.COL_TEXT, 11)


func _process(delta: float) -> void:
	if not _enabled:
		return
	if _floating_title_btn != null:
		_floating_title_btn.visible = (not _is_open) and (not _capturing) and (ShiftState.mode in ["TITLE", "CUTSCENE", "INTRO_CRAWL"])
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _input(event: InputEvent) -> void:
	if not _enabled:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_F9 or ke.keycode == KEY_F12:
				if _is_open:
					close_without_saving()
				else:
					request_open()
				get_viewport().set_input_as_handled()
				return
			if _is_open:
				if ke.keycode == KEY_ESCAPE:
					close_without_saving()
					get_viewport().set_input_as_handled()
					return
				if ke.keycode == KEY_S and ke.ctrl_pressed:
					save_note_and_close()
					get_viewport().set_input_as_handled()
					return


func request_open() -> void:
	if not _enabled or _is_open or _capturing:
		return
	_open_async()


func _open_async() -> void:
	_capturing = true
	if _floating_title_btn != null:
		_floating_title_btn.visible = false
	if _toast_panel != null:
		_toast_panel.visible = false

	# Wait for clean frame render before showing modal so screenshot has zero overlay clutter
	await RenderingServer.frame_post_draw
	var vp_tex: ViewportTexture = get_viewport().get_texture()
	if vp_tex != null:
		_captured_image = vp_tex.get_image()
	if _captured_image == null:
		_captured_image = Image.create(1280, 720, false, Image.FORMAT_RGBA8)
		_captured_image.fill(Color("#101622"))

	_captured_tex = ImageTexture.create_from_image(_captured_image)
	_preview_tex_rect.texture = _captured_tex

	_prev_tree_paused = get_tree().paused
	get_tree().paused = true

	_strokes.clear()
	_current_stroke.clear()
	_is_drawing = false
	_markup_canvas.queue_redraw()

	_active_context = _collect_live_context()
	_populate_fields_from_context(_active_context)

	_capturing = false
	_is_open = true
	_modal_backdrop.visible = true
	Sfx.play_click()
	_note_edit.call_deferred("grab_focus")


func close_without_saving() -> void:
	if not _is_open:
		return
	_modal_backdrop.visible = false
	_is_open = false
	get_tree().paused = _prev_tree_paused
	Sfx.play_click()


# ==============================================================================
# AUTO-DETECT LIVE SCENE, JSON FILE, SPEAKER, PORTRAIT & DIALOGUE LINE
# ==============================================================================

func _collect_live_context() -> Dictionary:
	var ctx: Dictionary = {
		"mode": ShiftState.mode,
		"campaign_phase": ShiftState.campaign_phase,
		"calendar_label": ShiftState.calendar_label,
		"clock": ShiftState.format_clock(),
		"source_json": "",
		"record_id": "",
		"beat_index": -1,
		"speaker": "",
		"original_text": "",
		"portrait_path": "",
		"scene_asset_path": "",
		"dialogue_box_ref": null,
		"mutable_dict_ref": null,
		"mutable_dict_key": ""
	}
	if _main_node == null:
		return ctx

	match ShiftState.mode:
		"TITLE":
			ctx["source_json"] = "res://scripts/main.gd"
			ctx["record_id"] = "title_screen"
			ctx["scene_asset_path"] = "res://assets/podium/front_doors_pov.png"

		"CUTSCENE":
			var cp: Control = _main_node.get("_cutscene_player") as Control
			ctx["source_json"] = "res://data/story/intro_manifest.json"
			if cp != null:
				ctx["record_id"] = str(cp.get("_current_scene_id"))
				var b_idx: int = int(cp.get("_beat_index"))
				ctx["beat_index"] = b_idx
				var bg_rect: TextureRect = cp.get("_bg_rect") as TextureRect
				if bg_rect != null and bg_rect.texture != null:
					ctx["scene_asset_path"] = bg_rect.texture.resource_path
				var dbox: Control = cp.get("_dialogue_box") as Control
				_extract_dbox_into_ctx(dbox, ctx)
				var beats_arr: Variant = cp.get("_beats")
				if beats_arr is Array and b_idx >= 0 and b_idx < (beats_arr as Array).size():
					var beat_v: Variant = (beats_arr as Array)[b_idx]
					if beat_v is Dictionary:
						ctx["mutable_dict_ref"] = beat_v
						ctx["mutable_dict_key"] = "text"

		"PODIUM":
			var pv: Control = _main_node.get("_podium_view") as Control
			if pv != null:
				var flow_mode: String = str(pv.get("_flow_mode"))
				var cust_spr: TextureRect = pv.get("_customer_sprite") as TextureRect
				if cust_spr != null and cust_spr.visible and cust_spr.texture != null:
					ctx["scene_asset_path"] = cust_spr.texture.resource_path
				else:
					var v_idx: int = int(pv.get("view_index"))
					if v_idx == 0:
						ctx["scene_asset_path"] = "res://assets/rooms/main_sales_floor_pov.png"
					elif v_idx == 2:
						ctx["scene_asset_path"] = "res://assets/rooms/store_pickup.png"
					else:
						ctx["scene_asset_path"] = "res://assets/podium/front_doors_pov.png"

				var dbox_p: Control = pv.get("_dialogue_box") as Control
				_extract_dbox_into_ctx(dbox_p, ctx)

				if flow_mode == "SCRIPTED_BEATS":
					ctx["source_json"] = "res://data/story/intro_manifest.json"
					ctx["record_id"] = ShiftState.campaign_phase.to_lower()
					var sb_idx: int = int(pv.get("_script_beat_idx"))
					ctx["beat_index"] = sb_idx
					var sb_arr: Variant = pv.get("_script_beats")
					if sb_arr is Array and sb_idx >= 0 and sb_idx < (sb_arr as Array).size():
						var sb_v: Variant = (sb_arr as Array)[sb_idx]
						if sb_v is Dictionary:
							ctx["mutable_dict_ref"] = sb_v
							ctx["mutable_dict_key"] = "text"
				elif flow_mode in ["DEMO_SHOPPER", "GUIDED_TUTORIAL"]:
					ctx["source_json"] = "res://data/story/tutorial_customers.json"
					var cur_c: Variant = pv.get("_current_customer")
					if cur_c is Dictionary:
						var cdict: Dictionary = cur_c as Dictionary
						ctx["record_id"] = str(cdict.get("id", ""))
						ctx["beat_index"] = int(pv.get("_demo_substep"))
						ctx["mutable_dict_ref"] = cdict
						if flow_mode == "DEMO_SHOPPER":
							var sub: int = int(pv.get("_demo_substep"))
							var sub_keys: Array[String] = ["dale_opener", "greeting", "dale_callout", "reply"]
							if sub >= 0 and sub < sub_keys.size():
								ctx["mutable_dict_key"] = sub_keys[sub]
						else:
							ctx["mutable_dict_key"] = "greeting"
				else:
					ctx["source_json"] = "res://data/customers.json"
					var cur_live: Variant = pv.get("_current_customer")
					if cur_live is Dictionary:
						var ldict: Dictionary = cur_live as Dictionary
						ctx["record_id"] = str(ldict.get("id", ""))
						ctx["mutable_dict_ref"] = ldict
						ctx["mutable_dict_key"] = "opener"

		"FLOOR":
			var fv: Control = _main_node.get("_floor_view") as Control
			ctx["source_json"] = "res://data/floor_events.json"
			ctx["record_id"] = ShiftState.current_room
			if fv != null:
				var r_bg: TextureRect = fv.get("_room_bg") as TextureRect
				if r_bg != null and r_bg.texture != null:
					ctx["scene_asset_path"] = r_bg.texture.resource_path
				var f_dbox: Control = fv.get("_floor_dialogue") as Control
				_extract_dbox_into_ctx(f_dbox, ctx)

		"CART_LOT":
			ctx["source_json"] = "res://data/cart_lot_config.json"
			ctx["record_id"] = "night_%d_cart_lot" % ShiftState.current_night_index
			ctx["scene_asset_path"] = "res://scenes/cart_lot_view.tscn"
			var clv: Control = _main_node.get("_cart_lot_view") as Control
			if clv != null:
				var w_dbox: Control = clv.get("_writeup_dialogue_box") as Control
				_extract_dbox_into_ctx(w_dbox, ctx)

	return ctx


func _extract_dbox_into_ctx(dbox: Control, ctx: Dictionary) -> void:
	if dbox == null or not dbox.has_method("get_debug_snapshot"):
		return
	var snap: Dictionary = dbox.call("get_debug_snapshot") as Dictionary
	if not bool(snap.get("visible", false)):
		return
	ctx["dialogue_box_ref"] = dbox
	ctx["speaker"] = str(snap.get("speaker", ""))
	ctx["original_text"] = str(snap.get("text", ""))
	ctx["portrait_path"] = str(snap.get("portrait_path", ""))


func _populate_fields_from_context(ctx: Dictionary) -> void:
	var orig_line: String = str(ctx.get("original_text", ""))
	_script_edit.text = orig_line
	_note_edit.text = ""

	for k in _tag_buttons.keys():
		var b: Button = _tag_buttons[str(k)] as Button
		if b != null:
			b.button_pressed = false
	if not orig_line.is_empty():
		var dlg_btn: Button = _tag_buttons.get("Dialogue / Script") as Button
		if dlg_btn != null:
			dlg_btn.button_pressed = true
	_refresh_tag_button_styles()

	var lines: Array[String] = []
	lines.append("AUTO-DETECTED SCENE CONTEXT:")
	lines.append("• Mode / Phase: %s  (%s  •  %s %s)" % [
		str(ctx.get("mode", "")),
		str(ctx.get("campaign_phase", "")),
		str(ctx.get("calendar_label", "")),
		str(ctx.get("clock", ""))
	])
	lines.append("• Data Source: %s   |   ID: %s (beat %d)" % [
		str(ctx.get("source_json", "(n/a)")),
		str(ctx.get("record_id", "(n/a)")),
		int(ctx.get("beat_index", -1))
	])
	var spk: String = str(ctx.get("speaker", ""))
	var prt: String = str(ctx.get("portrait_path", ""))
	var ast: String = str(ctx.get("scene_asset_path", ""))
	lines.append("• Speaker: %s   |   Portrait: %s" % [
		(spk if not spk.is_empty() else "(none)"),
		(prt.get_file() if not prt.is_empty() else "(none)")
	])
	lines.append("• Visual Plate / Sprite: %s" % (ast if not ast.is_empty() else "(procedural)"))
	_context_summary_lbl.text = "\n".join(lines)


# ==============================================================================
# RED-PEN INTERACTIVE DRAWING & NATIVE 1280x720 IMAGE BAKING
# ==============================================================================

func _on_markup_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var norm_pt: Vector2 = _clamp_norm(mb.position)
			if mb.pressed:
				_is_drawing = true
				_current_stroke = {
					"tool": _draw_tool,
					"points": [norm_pt],
					"start": norm_pt,
					"end": norm_pt
				}
				# Auto-enable Art / Face tag if user circles something
				var art_btn: Button = _tag_buttons.get("Art / Face") as Button
				if art_btn != null and not art_btn.button_pressed and _strokes.is_empty():
					art_btn.button_pressed = true
					_refresh_tag_button_styles()
				_markup_canvas.queue_redraw()
			elif _is_drawing:
				_is_drawing = false
				_current_stroke["end"] = norm_pt
				if _draw_tool == "PEN":
					var pts: Array = _current_stroke["points"] as Array
					pts.append(norm_pt)
				_strokes.append(_current_stroke.duplicate(true))
				_current_stroke.clear()
				_markup_canvas.queue_redraw()

	elif event is InputEventMouseMotion and _is_drawing:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var norm_m: Vector2 = _clamp_norm(mm.position)
		_current_stroke["end"] = norm_m
		if _draw_tool == "PEN":
			var pts_m: Array = _current_stroke["points"] as Array
			if pts_m.is_empty() or (pts_m[pts_m.size() - 1] as Vector2).distance_to(norm_m) > 0.004:
				pts_m.append(norm_m)
		_markup_canvas.queue_redraw()


func _clamp_norm(local_pos: Vector2) -> Vector2:
	return Vector2(
		clampf(local_pos.x / PREVIEW_W, 0.0, 1.0),
		clampf(local_pos.y / PREVIEW_H, 0.0, 1.0)
	)


func _on_undo_stroke() -> void:
	if not _strokes.is_empty():
		_strokes.pop_back()
		_markup_canvas.queue_redraw()


func _on_clear_strokes() -> void:
	_strokes.clear()
	_current_stroke.clear()
	_is_drawing = false
	_markup_canvas.queue_redraw()


func _on_markup_canvas_draw() -> void:
	for s in _strokes:
		_draw_stroke_on_control(_markup_canvas, s)
	if _is_drawing and not _current_stroke.is_empty():
		_draw_stroke_on_control(_markup_canvas, _current_stroke)


func _draw_stroke_on_control(c: Control, stroke: Dictionary) -> void:
	var kind: String = str(stroke.get("tool", "PEN"))
	var outline_col: Color = Color(0.12, 0.0, 0.0, 0.92)
	var red_col: Color = Color(1.0, 0.16, 0.18, 0.98)
	var scale_vec: Vector2 = Vector2(PREVIEW_W, PREVIEW_H)

	if kind == "PEN":
		var pts: Array = stroke.get("points", []) as Array
		if pts.size() == 1:
			var p0: Vector2 = (pts[0] as Vector2) * scale_vec
			c.draw_circle(p0, 4.5, outline_col)
			c.draw_circle(p0, 3.0, red_col)
		else:
			for i in range(pts.size() - 1):
				var a: Vector2 = (pts[i] as Vector2) * scale_vec
				var b: Vector2 = (pts[i + 1] as Vector2) * scale_vec
				c.draw_line(a, b, outline_col, 6.0)
				c.draw_line(a, b, red_col, 3.5)

	elif kind == "BOX":
		var p_start: Vector2 = (stroke.get("start", Vector2.ZERO) as Vector2) * scale_vec
		var p_end: Vector2 = (stroke.get("end", Vector2.ZERO) as Vector2) * scale_vec
		var r: Rect2 = Rect2(p_start, p_end - p_start).abs()
		c.draw_rect(r, outline_col, false, 6.0)
		c.draw_rect(r, red_col, false, 3.2)

	elif kind == "CIRCLE":
		var c_start: Vector2 = (stroke.get("start", Vector2.ZERO) as Vector2) * scale_vec
		var c_end: Vector2 = (stroke.get("end", Vector2.ZERO) as Vector2) * scale_vec
		var box: Rect2 = Rect2(c_start, c_end - c_start).abs()
		var center: Vector2 = box.position + box.size * 0.5
		var rx: float = maxf(box.size.x * 0.5, 4.0)
		var ry: float = maxf(box.size.y * 0.5, 4.0)
		var segs: int = 40
		var prev_pt: Vector2 = Vector2.ZERO
		for i in range(segs + 1):
			var ang: float = TAU * float(i) / float(segs)
			var cur_pt: Vector2 = center + Vector2(cos(ang) * rx, sin(ang) * ry)
			if i > 0:
				c.draw_line(prev_pt, cur_pt, outline_col, 6.0)
				c.draw_line(prev_pt, cur_pt, red_col, 3.4)
			prev_pt = cur_pt

	elif kind == "ARROW":
		var a_start: Vector2 = (stroke.get("start", Vector2.ZERO) as Vector2) * scale_vec
		var a_end: Vector2 = (stroke.get("end", Vector2.ZERO) as Vector2) * scale_vec
		c.draw_line(a_start, a_end, outline_col, 6.5)
		c.draw_line(a_start, a_end, red_col, 3.6)
		var dir: Vector2 = (a_end - a_start)
		if dir.length() > 6.0:
			var u: Vector2 = dir.normalized()
			var head_len: float = 16.0
			var wing1: Vector2 = a_end - u.rotated(0.48) * head_len
			var wing2: Vector2 = a_end - u.rotated(-0.48) * head_len
			c.draw_line(a_end, wing1, outline_col, 6.5)
			c.draw_line(a_end, wing2, outline_col, 6.5)
			c.draw_line(a_end, wing1, red_col, 3.6)
			c.draw_line(a_end, wing2, red_col, 3.6)


func _bake_marked_image(raw_img: Image) -> Image:
	var out: Image = raw_img.duplicate() as Image
	if out.is_compressed():
		out.decompress()
	if out.get_format() != Image.FORMAT_RGBA8:
		out.convert(Image.FORMAT_RGBA8)

	var w: float = float(out.get_width())
	var h: float = float(out.get_height())
	var scale_vec: Vector2 = Vector2(w, h)
	var outline_col: Color = Color(0.12, 0.0, 0.0, 1.0)
	var red_col: Color = Color(1.0, 0.14, 0.16, 1.0)

	for stroke in _strokes:
		var kind: String = str(stroke.get("tool", "PEN"))
		if kind == "PEN":
			var pts: Array = stroke.get("points", []) as Array
			if pts.size() == 1:
				_stamp_disc(out, (pts[0] as Vector2) * scale_vec, 7, outline_col)
				_stamp_disc(out, (pts[0] as Vector2) * scale_vec, 4, red_col)
			else:
				for i in range(pts.size() - 1):
					var p0: Vector2 = (pts[i] as Vector2) * scale_vec
					var p1: Vector2 = (pts[i + 1] as Vector2) * scale_vec
					_raster_line(out, p0, p1, 6, outline_col)
					_raster_line(out, p0, p1, 3, red_col)

		elif kind == "BOX":
			var b0: Vector2 = (stroke.get("start", Vector2.ZERO) as Vector2) * scale_vec
			var b1: Vector2 = (stroke.get("end", Vector2.ZERO) as Vector2) * scale_vec
			var r: Rect2 = Rect2(b0, b1 - b0).abs()
			var tl: Vector2 = r.position
			var tr: Vector2 = Vector2(r.end.x, r.position.y)
			var br: Vector2 = r.end
			var bl: Vector2 = Vector2(r.position.x, r.end.y)
			for pass_idx in range(2):
				var rad: int = 6 if pass_idx == 0 else 3
				var col: Color = outline_col if pass_idx == 0 else red_col
				_raster_line(out, tl, tr, rad, col)
				_raster_line(out, tr, br, rad, col)
				_raster_line(out, br, bl, rad, col)
				_raster_line(out, bl, tl, rad, col)

		elif kind == "CIRCLE":
			var c0: Vector2 = (stroke.get("start", Vector2.ZERO) as Vector2) * scale_vec
			var c1: Vector2 = (stroke.get("end", Vector2.ZERO) as Vector2) * scale_vec
			var box: Rect2 = Rect2(c0, c1 - c0).abs()
			var center: Vector2 = box.position + box.size * 0.5
			var rx: float = maxf(box.size.x * 0.5, 8.0)
			var ry: float = maxf(box.size.y * 0.5, 8.0)
			var segs: int = 56
			for pass_idx in range(2):
				var rad_c: int = 6 if pass_idx == 0 else 3
				var col_c: Color = outline_col if pass_idx == 0 else red_col
				var prev_pt: Vector2 = Vector2.ZERO
				for i in range(segs + 1):
					var ang: float = TAU * float(i) / float(segs)
					var cur_pt: Vector2 = center + Vector2(cos(ang) * rx, sin(ang) * ry)
					if i > 0:
						_raster_line(out, prev_pt, cur_pt, rad_c, col_c)
					prev_pt = cur_pt

		elif kind == "ARROW":
			var a0: Vector2 = (stroke.get("start", Vector2.ZERO) as Vector2) * scale_vec
			var a1: Vector2 = (stroke.get("end", Vector2.ZERO) as Vector2) * scale_vec
			var dir: Vector2 = a1 - a0
			for pass_idx in range(2):
				var rad_a: int = 6 if pass_idx == 0 else 3
				var col_a: Color = outline_col if pass_idx == 0 else red_col
				_raster_line(out, a0, a1, rad_a, col_a)
				if dir.length() > 10.0:
					var u: Vector2 = dir.normalized()
					var w1: Vector2 = a1 - u.rotated(0.48) * 32.0
					var w2: Vector2 = a1 - u.rotated(-0.48) * 32.0
					_raster_line(out, a1, w1, rad_a, col_a)
					_raster_line(out, a1, w2, rad_a, col_a)

	return out


func _raster_line(img: Image, p0: Vector2, p1: Vector2, radius: int, col: Color) -> void:
	var dist: float = p0.distance_to(p1)
	var steps: int = maxi(1, int(ceil(dist / 2.0)))
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		_stamp_disc(img, p0.lerp(p1, t), radius, col)


func _stamp_disc(img: Image, center: Vector2, radius: int, col: Color) -> void:
	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	var cx: int = int(round(center.x))
	var cy: int = int(round(center.y))
	var r2: int = radius * radius
	for dy in range(-radius, radius + 1):
		var py: int = cy + dy
		if py < 0 or py >= img_h:
			continue
		for dx in range(-radius, radius + 1):
			if dx * dx + dy * dy > r2:
				continue
			var px: int = cx + dx
			if px >= 0 and px < img_w:
				img.set_pixel(px, py, col)


# ==============================================================================
# SAVE TO `director_notes/` + LIVE ON-SCREEN SCRIPT OVERRIDE
# ==============================================================================

func save_note_and_close() -> void:
	if not _is_open:
		return
	DirAccess.make_dir_recursive_absolute(_shots_dir)

	var entries: Array = _load_manifest_entries()
	var next_num: int = entries.size() + 1
	var note_id: String = "note_%04d" % next_num

	var raw_rel: String = "shots/%s_raw.png" % note_id
	var marked_rel: String = "shots/%s_marked.png" % note_id
	if _captured_image != null:
		_captured_image.save_png(_notes_dir.path_join(raw_rel))
		if not _strokes.is_empty():
			var marked_img: Image = _bake_marked_image(_captured_image)
			marked_img.save_png(_notes_dir.path_join(marked_rel))
		else:
			marked_rel = raw_rel

	var orig_text: String = str(_active_context.get("original_text", ""))
	var new_text: String = _script_edit.text.strip_edges()
	var line_was_rewritten: bool = (new_text != orig_text.strip_edges()) and (not new_text.is_empty() or not orig_text.is_empty())

	var selected_tags: Array[String] = []
	for tag_name in TAG_OPTIONS:
		var tb: Button = _tag_buttons.get(tag_name) as Button
		if tb != null and tb.button_pressed:
			selected_tags.append(tag_name)
	if line_was_rewritten and not selected_tags.has("Dialogue / Script"):
		selected_tags.append("Dialogue / Script")
	if not _strokes.is_empty() and selected_tags.is_empty():
		selected_tags.append("Art / Face")

	var entry: Dictionary = {
		"id": note_id,
		"created_at": Time.get_datetime_string_from_system(false, true),
		"status": "OPEN",
		"tags": selected_tags,
		"mode": str(_active_context.get("mode", "")),
		"campaign_phase": str(_active_context.get("campaign_phase", "")),
		"calendar_label": str(_active_context.get("calendar_label", "")),
		"clock": str(_active_context.get("clock", "")),
		"source_json": str(_active_context.get("source_json", "")),
		"record_id": str(_active_context.get("record_id", "")),
		"beat_index": int(_active_context.get("beat_index", -1)),
		"speaker": str(_active_context.get("speaker", "")),
		"portrait_path": str(_active_context.get("portrait_path", "")),
		"scene_asset_path": str(_active_context.get("scene_asset_path", "")),
		"original_text": orig_text,
		"replacement_text": (new_text if line_was_rewritten else ""),
		"line_rewritten": line_was_rewritten,
		"director_note": _note_edit.text.strip_edges(),
		"has_red_pen_markup": (not _strokes.is_empty()),
		"raw_screenshot": raw_rel,
		"marked_screenshot": marked_rel
	}
	entries.append(entry)
	_save_manifest_and_inbox(entries)

	# Apply live script rewrite on-screen right away so Tom sees his edit immediately!
	if line_was_rewritten and not new_text.is_empty():
		var dbox_ref: Control = _active_context.get("dialogue_box_ref") as Control
		if dbox_ref != null and is_instance_valid(dbox_ref) and dbox_ref.has_method("replace_text_live"):
			dbox_ref.call("replace_text_live", new_text)
		var mut_dict_v: Variant = _active_context.get("mutable_dict_ref")
		var mut_key: String = str(_active_context.get("mutable_dict_key", ""))
		if mut_dict_v is Dictionary and not mut_key.is_empty():
			(mut_dict_v as Dictionary)[mut_key] = new_text

	_modal_backdrop.visible = false
	_is_open = false
	get_tree().paused = _prev_tree_paused
	Sfx.play_confirm()
	_show_saved_toast("SAVED %s -> director_notes/  (%s)" % [
		note_id.to_upper(),
		"Live script updated + snapshot saved!" if line_was_rewritten else "Snapshot & note saved!"
	])


func _load_manifest_entries() -> Array:
	if not FileAccess.file_exists(_manifest_path):
		return []
	var txt: String = FileAccess.get_file_as_string(_manifest_path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		var arr_v: Variant = (parsed as Dictionary).get("notes", [])
		if arr_v is Array:
			return arr_v as Array
	elif parsed is Array:
		return parsed as Array
	return []


func _save_manifest_and_inbox(entries: Array) -> void:
	var root_payload: Dictionary = {
		"project": "What Brings You In Today?",
		"updated_at": Time.get_datetime_string_from_system(false, true),
		"total_notes": entries.size(),
		"notes": entries
	}
	var jf: FileAccess = FileAccess.open(_manifest_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(root_payload, "\t"))
		jf.close()

	var md_lines: Array[String] = []
	md_lines.append("# Director's Red-Pen & Script Edit Inbox")
	md_lines.append("")
	md_lines.append("- **Total Notes Logged:** `%d`" % entries.size())
	md_lines.append("- **Manifest JSON:** `notes_manifest.json`")
	md_lines.append("")
	md_lines.append("---")
	md_lines.append("")

	for i in range(entries.size() - 1, -1, -1):
		var e_v: Variant = entries[i]
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v as Dictionary
		var status_str: String = str(e.get("status", "OPEN"))
		var id_str: String = str(e.get("id", "note"))
		var tags_v: Variant = e.get("tags", [])
		var tag_str: String = ""
		if tags_v is Array and not (tags_v as Array).is_empty():
			var parts: PackedStringArray = PackedStringArray()
			for t in (tags_v as Array):
				parts.append(str(t))
			tag_str = " • [" + ", ".join(parts) + "]"

		md_lines.append("## `%s` [%s], %s (`%s`)%s" % [
			id_str,
			status_str,
			str(e.get("mode", "")),
			str(e.get("record_id", "")),
			tag_str
		])
		md_lines.append("- **Logged:** `%s` | **Phase:** `%s` (`%s %s`)" % [
			str(e.get("created_at", "")),
			str(e.get("campaign_phase", "")),
			str(e.get("calendar_label", "")),
			str(e.get("clock", ""))
		])
		md_lines.append("- **Source File:** `%s` (beat `%d`)" % [
			str(e.get("source_json", "")),
			int(e.get("beat_index", -1))
		])
		md_lines.append("- **Assets:** Portrait=`%s` | Plate/Sprite=`%s`" % [
			str(e.get("portrait_path", "")),
			str(e.get("scene_asset_path", ""))
		])
		md_lines.append("- **Screenshot:** `%s`%s" % [
			str(e.get("marked_screenshot", "")),
			(" *(with Red-Pen markup)*" if bool(e.get("has_red_pen_markup", false)) else "")
		])
		var d_note: String = str(e.get("director_note", ""))
		if not d_note.is_empty():
			md_lines.append("- **Director Note:** %s" % d_note)
		var orig_t: String = str(e.get("original_text", ""))
		var repl_t: String = str(e.get("replacement_text", ""))
		if bool(e.get("line_rewritten", false)):
			md_lines.append("- **Original Line (`%s`):** > %s" % [str(e.get("speaker", "")), orig_t])
			md_lines.append("- **SAY THIS INSTEAD:** > **%s**" % repl_t)
		elif not orig_t.is_empty():
			md_lines.append("- **On-Screen Line (`%s`):** > %s" % [str(e.get("speaker", "")), orig_t])
		md_lines.append("")

	var mf: FileAccess = FileAccess.open(_inbox_md_path, FileAccess.WRITE)
	if mf != null:
		mf.store_string("\n".join(md_lines))
		mf.close()


func _show_saved_toast(msg: String) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = 3.2


func _on_open_folder_pressed() -> void:
	DirAccess.make_dir_recursive_absolute(_notes_dir)
	OS.shell_open(_notes_dir)
