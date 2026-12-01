extends Control

## 16-Bit Narrative Cutscene Runner for "What Brings You In Today?" (Godot 4.5.1)
## - Full-bleed 1280x720 cinema stage (480x270 pixel art scaled cleanly 8/3 with TEXTURE_FILTER_NEAREST, zero game HUD)
## - Smooth camera zoom/pan tweens (e.g., slow_zoom_out_from_van_hood: 1.45x -> 1.0x over 3.5s)
## - Scene 0.1 exterior crash -> van door opening -> 1st-person interior cab + approaching red/blue police lights in rearview mirror
## - Scene 0.2 interactive 4-listing BlueBox Career Portal (inspect filled/frozen/closed jobs -> unlock Front Door Host apply)
## - Scene 0.3 animated UI Rule Callout Cards + 2-option flavor dialogue choice
## - Reusable JRPG DialogueBox (512x640 busts, typewriter blips, inner-thought mode) + [SKIP SCENE >>]

signal scene_finished(scene_id: String, next_scene_id: String, was_skipped: bool)

const DialogueBoxScript: Script = preload("res://scripts/dialogue_box.gd")

const STAGE_W: float = 1280.0
const STAGE_H: float = 720.0
const PLATE_DISPLAY_W: float = 1280.0
const PLATE_DISPLAY_H: float = 720.0
const NATIVE_W: int = 480
const NATIVE_H: int = 270
const SMOKE_FPS: float = 5.0
const POLICE_STROBE_INTERVAL: float = 0.26

var _current_scene_id: String = ""
var _next_scene_id: String = ""
var _scene_data: Dictionary = {}
var _beats: Array = []
var _beat_index: int = -1
var _active: bool = false
var _waiting_portal_apply: bool = false
var _waiting_choice: bool = false
var _apply_sequence_busy: bool = false

# Animation, hazard & rearview police strobe timers
var _smoke_atlas: AtlasTexture
var _smoke_sheet_tex: Texture2D
var _smoke_frame_count: int = 4
var _smoke_frame_w: int = NATIVE_W
var _smoke_frame_h: int = NATIVE_H
var _smoke_accum: float = 0.0
var _smoke_frame_idx: int = 0

var _hazard_enabled: bool = false
var _hazard_interval: float = 0.6
var _hazard_accum: float = 0.0
var _hazard_lit: bool = false

var _police_flash_enabled: bool = false
var _police_accum: float = 0.0
var _police_elapsed: float = 0.0
var _police_red_turn: bool = true

var _camera_tween: Tween
var _callout_tween: Tween
var _fallback_cache: Dictionary = {}

# UI / Stage nodes
var _plate_frame: Control
var _camera_rig: Control
var _bg_rect: TextureRect
var _smoke_rect: TextureRect
var _fg_rect: TextureRect
var _hazards_rect: TextureRect
var _police_red_rect: TextureRect
var _police_blue_rect: TextureRect

# Portal interactive 4-job board (Scene 0.2)
var _portal_jobs: Array = []
var _portal_checked_ids: Dictionary = {}
var _selected_portal_job_idx: int = -1
var _portal_bottom_thought_shown: bool = false
var _portal_holder: Control
var _portal_card: PanelContainer
var _portal_header_lbl: Label
var _portal_list_box: VBoxContainer
var _portal_rows_vbox: VBoxContainer
var _portal_footer_lbl: Label
var _portal_detail_box: VBoxContainer
var _portal_detail_title: Label
var _portal_detail_meta: Label
var _portal_detail_scroll: ScrollContainer
var _portal_detail_status_panel: PanelContainer
var _portal_detail_status_lbl: Label
var _portal_detail_summary: Label
var _portal_scroll_hint_lbl: Label
var _btn_portal_back: Button
var _btn_portal_apply: Button
var _invite_banner_panel: PanelContainer
var _invite_banner_label: Label

# Phone call status pill (Scene 0.1) & Rule Callout Card (Scene 0.3)
var _phone_pill: PanelContainer
var _phone_label: Label
var _callout_card: PanelContainer
var _callout_badge_lbl: Label
var _callout_title_lbl: Label
var _callout_body_lbl: Label
var _callout_image_rect: TextureRect

# Top-right [SKIP SCENE >>] + bottom JRPG DialogueBox + click catcher + fade curtain
var _btn_skip_scene: Button
var _click_catcher: Control
var _dialogue_box: Control
var _btn_continue_hint: Button
var _fade_curtain: ColorRect


func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(STAGE_W, STAGE_H)
	size = Vector2(STAGE_W, STAGE_H)
	_build_ui()
	set_process(true)
	set_process_unhandled_input(true)


func _build_ui() -> void:
	# Matte cinema backdrop
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color("#080B11")
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(STAGE_W, STAGE_H)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Full 16:9 pixel plate frame (1280 x 720)
	_plate_frame = Control.new()
	_plate_frame.position = Vector2.ZERO
	_plate_frame.size = Vector2(PLATE_DISPLAY_W, PLATE_DISPLAY_H)
	_plate_frame.clip_contents = true
	_plate_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate_frame)

	_camera_rig = Control.new()
	_camera_rig.position = Vector2.ZERO
	_camera_rig.size = Vector2(PLATE_DISPLAY_W, PLATE_DISPLAY_H)
	_camera_rig.pivot_offset = Vector2(PLATE_DISPLAY_W * 0.52, PLATE_DISPLAY_H * 0.54)
	_camera_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate_frame.add_child(_camera_rig)

	_bg_rect = _make_pixel_layer()
	_camera_rig.add_child(_bg_rect)

	_smoke_rect = _make_pixel_layer()
	_smoke_rect.visible = false
	_camera_rig.add_child(_smoke_rect)

	_fg_rect = _make_pixel_layer()
	_fg_rect.visible = false
	_camera_rig.add_child(_fg_rect)

	_hazards_rect = _make_pixel_layer()
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_hazards_rect.material = add_mat
	_hazards_rect.visible = false
	_camera_rig.add_child(_hazards_rect)

	_police_red_rect = _make_pixel_layer()
	_police_red_rect.visible = false
	_camera_rig.add_child(_police_red_rect)

	_police_blue_rect = _make_pixel_layer()
	_police_blue_rect.visible = false
	_camera_rig.add_child(_police_blue_rect)

	# Subtle bottom vignette so JRPG busts and dialogue pop cleanly over bright office plates
	var bottom_vignette: ColorRect = ColorRect.new()
	bottom_vignette.color = Color(0.03, 0.05, 0.09, 0.36)
	bottom_vignette.position = Vector2(0.0, STAGE_H - 242.0)
	bottom_vignette.size = Vector2(STAGE_W, 242.0)
	bottom_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_vignette)

	# Full-stage click-to-advance catcher (sits behind interactive buttons & DialogueBox)
	_click_catcher = Control.new()
	_click_catcher.position = Vector2.ZERO
	_click_catcher.size = Vector2(STAGE_W, STAGE_H)
	_click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_click_catcher.gui_input.connect(_on_stage_gui_input)
	add_child(_click_catcher)

	# --- SCENE 0.2: INTERACTIVE 4-LISTING BLUEBOX CAREER PORTAL OVERLAY ---
	_portal_holder = Control.new()
	_portal_holder.position = Vector2(0.0, 56.0)
	_portal_holder.size = Vector2(STAGE_W, 434.0)
	_portal_holder.visible = false
	_portal_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portal_holder)

	_portal_card = PanelContainer.new()
	_portal_card.position = Vector2(STAGE_W * 0.5 - 390.0, 0.0)
	_portal_card.size = Vector2(780.0, 422.0)
	_portal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	UiTheme.style_panel(_portal_card, Color(0.06, 0.10, 0.18, 0.97), UiTheme.COL_BLUE, 3, 12)
	_portal_holder.add_child(_portal_card)

	var portal_root_vb: VBoxContainer = VBoxContainer.new()
	portal_root_vb.add_theme_constant_override("separation", 8)
	_portal_card.add_child(portal_root_vb)

	var portal_topbar: PanelContainer = PanelContainer.new()
	UiTheme.style_panel(portal_topbar, Color("#16396B"), UiTheme.COL_YELLOW, 2, 8)
	portal_root_vb.add_child(portal_topbar)

	_portal_header_lbl = Label.new()
	_portal_header_lbl.text = "BLUEBOX INTERNAL CAREER PORTAL  |  STORE #0412 (OAK RIDGE PIKE)  |  NON-DRIVING ROLES"
	_portal_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_header_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_portal_header_lbl.add_theme_font_size_override("font_size", 13)
	portal_topbar.add_child(_portal_header_lbl)

	# Subview A: 4-Job Listings Board
	_portal_list_box = VBoxContainer.new()
	_portal_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portal_list_box.add_theme_constant_override("separation", 6)
	portal_root_vb.add_child(_portal_list_box)

	_portal_rows_vbox = VBoxContainer.new()
	_portal_rows_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portal_rows_vbox.add_theme_constant_override("separation", 6)
	_portal_list_box.add_child(_portal_rows_vbox)

	_portal_footer_lbl = Label.new()
	_portal_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_footer_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_portal_footer_lbl.add_theme_font_size_override("font_size", 12)
	_portal_list_box.add_child(_portal_footer_lbl)

	# Subview B: Individual Job Detail Card (scrollable description with status banner at bottom)
	_portal_detail_box = VBoxContainer.new()
	_portal_detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portal_detail_box.add_theme_constant_override("separation", 8)
	_portal_detail_box.visible = false
	portal_root_vb.add_child(_portal_detail_box)

	_portal_detail_title = Label.new()
	_portal_detail_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_portal_detail_title, 19)
	_portal_detail_box.add_child(_portal_detail_title)

	_portal_detail_meta = Label.new()
	_portal_detail_meta.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_portal_detail_meta.add_theme_font_size_override("font_size", 13)
	_portal_detail_box.add_child(_portal_detail_meta)

	var scroll_frame: PanelContainer = PanelContainer.new()
	scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_panel(scroll_frame, Color(0.04, 0.07, 0.13, 0.96), Color("#263D66"), 2, 10)
	_portal_detail_box.add_child(scroll_frame)

	_portal_detail_scroll = ScrollContainer.new()
	_portal_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portal_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portal_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_portal_detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_portal_detail_scroll.follow_focus = false
	scroll_frame.add_child(_portal_detail_scroll)

	var vbar: VScrollBar = _portal_detail_scroll.get_v_scroll_bar()
	if vbar != null:
		vbar.custom_minimum_size = Vector2(14.0, 0.0)
		vbar.add_theme_stylebox_override("scroll", UiTheme.make_box(Color("#0A1220"), Color("#1E3A63"), 1, 2))
		vbar.add_theme_stylebox_override("grabber", UiTheme.make_box(UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 2, 2))
		vbar.add_theme_stylebox_override("grabber_highlight", UiTheme.make_box(UiTheme.COL_YELLOW, UiTheme.COL_RETAIL_NAVY, 2, 2))
		vbar.add_theme_stylebox_override("grabber_pressed", UiTheme.make_box(UiTheme.COL_YELLOW, UiTheme.COL_RETAIL_NAVY, 2, 2))
		vbar.value_changed.connect(_on_portal_scroll_value_changed)

	var scroll_margin: MarginContainer = MarginContainer.new()
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_theme_constant_override("margin_right", 12)
	scroll_margin.add_theme_constant_override("margin_bottom", 6)
	_portal_detail_scroll.add_child(scroll_margin)

	var scroll_vb: VBoxContainer = VBoxContainer.new()
	scroll_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_vb.add_theme_constant_override("separation", 12)
	scroll_margin.add_child(scroll_vb)

	_portal_detail_summary = Label.new()
	_portal_detail_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portal_detail_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portal_detail_summary.custom_minimum_size = Vector2(0.0, 218.0)
	_portal_detail_summary.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_portal_detail_summary.add_theme_font_size_override("font_size", 14)
	scroll_vb.add_child(_portal_detail_summary)

	var scroll_divider: ColorRect = ColorRect.new()
	scroll_divider.color = Color("#263D66")
	scroll_divider.custom_minimum_size = Vector2(0.0, 2.0)
	scroll_vb.add_child(scroll_divider)

	_portal_detail_status_panel = PanelContainer.new()
	_portal_detail_status_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_panel(_portal_detail_status_panel, Color("#3A1820"), UiTheme.COL_RED, 2, 10)
	scroll_vb.add_child(_portal_detail_status_panel)

	_portal_detail_status_lbl = Label.new()
	_portal_detail_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_detail_status_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_portal_detail_status_lbl, 14)
	_portal_detail_status_panel.add_child(_portal_detail_status_lbl)

	_btn_portal_apply = Button.new()
	_btn_portal_apply.text = "[Apply Now: Front Door Host - Store #0412]"
	_btn_portal_apply.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_portal_apply.custom_minimum_size = Vector2(0.0, 48.0)
	_btn_portal_apply.visible = false
	UiTheme.style_button(_btn_portal_apply, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 15)
	UiTheme.apply_sans_bold_font(_btn_portal_apply, 15)
	_btn_portal_apply.focus_mode = Control.FOCUS_ALL
	_btn_portal_apply.pressed.connect(_on_portal_apply_pressed)
	scroll_vb.add_child(_btn_portal_apply)

	var detail_btn_row: HBoxContainer = HBoxContainer.new()
	detail_btn_row.add_theme_constant_override("separation", 10)
	_portal_detail_box.add_child(detail_btn_row)

	_btn_portal_back = Button.new()
	_btn_portal_back.text = "[< Back to Job Listings]"
	_btn_portal_back.custom_minimum_size = Vector2(218.0, 42.0)
	UiTheme.style_button(_btn_portal_back, Color("#1F2B40"), UiTheme.COL_TEXT, 14)
	_btn_portal_back.pressed.connect(_on_portal_back_pressed)
	detail_btn_row.add_child(_btn_portal_back)

	_portal_scroll_hint_lbl = Label.new()
	_portal_scroll_hint_lbl.text = "Scroll down for requisition status  v"
	_portal_scroll_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portal_scroll_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_portal_scroll_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portal_scroll_hint_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_portal_scroll_hint_lbl.add_theme_font_size_override("font_size", 12)
	detail_btn_row.add_child(_portal_scroll_hint_lbl)

	_invite_banner_panel = PanelContainer.new()
	_invite_banner_panel.custom_minimum_size = Vector2(0.0, 42.0)
	_invite_banner_panel.visible = false
	_invite_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_invite_banner_panel, Color(0.09, 0.25, 0.17, 0.98), UiTheme.COL_GREEN, 3, 8)
	portal_root_vb.add_child(_invite_banner_panel)

	_invite_banner_label = Label.new()
	_invite_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_invite_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_invite_banner_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_invite_banner_label.add_theme_font_size_override("font_size", 13)
	_invite_banner_panel.add_child(_invite_banner_label)

	# --- SCENE 0.1: PHONE CALL PILL ---
	_phone_pill = PanelContainer.new()
	_phone_pill.position = Vector2(STAGE_W * 0.5 - 240.0, 14.0)
	_phone_pill.custom_minimum_size = Vector2(480.0, 36.0)
	_phone_pill.visible = false
	_phone_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_phone_pill, Color(0.07, 0.14, 0.22, 0.94), UiTheme.COL_GREEN, 2, 8)
	add_child(_phone_pill)

	_phone_label = Label.new()
	_phone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_label.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	_phone_label.add_theme_font_size_override("font_size", 13)
	_phone_pill.add_child(_phone_label)

	# --- SCENE 0.3: UI RULE CALLOUT CARD ---
	_callout_card = PanelContainer.new()
	_callout_card.position = Vector2(64.0, 56.0)
	_callout_card.size = Vector2(560.0, 140.0)
	_callout_card.visible = false
	_callout_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_callout_card, Color(0.08, 0.12, 0.21, 0.95), UiTheme.COL_YELLOW, 3, 12)
	add_child(_callout_card)

	var callout_vb: VBoxContainer = VBoxContainer.new()
	callout_vb.add_theme_constant_override("separation", 8)
	callout_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_card.add_child(callout_vb)

	var callout_head: HBoxContainer = HBoxContainer.new()
	callout_head.add_theme_constant_override("separation", 10)
	callout_vb.add_child(callout_head)

	var badge_box: PanelContainer = PanelContainer.new()
	UiTheme.style_panel(badge_box, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 2, 5)
	callout_head.add_child(badge_box)

	_callout_badge_lbl = Label.new()
	_callout_badge_lbl.text = "RULE 1 OF 4"
	_callout_badge_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_callout_badge_lbl, 12)
	badge_box.add_child(_callout_badge_lbl)

	_callout_title_lbl = Label.new()
	_callout_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_callout_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_title_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_callout_title_lbl, 17)
	callout_head.add_child(_callout_title_lbl)

	_callout_body_lbl = Label.new()
	_callout_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_callout_body_lbl.custom_minimum_size = Vector2(520.0, 0.0)
	_callout_body_lbl.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_callout_body_lbl.add_theme_font_size_override("font_size", 13)
	callout_vb.add_child(_callout_body_lbl)

	_callout_image_rect = TextureRect.new()
	_callout_image_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_callout_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_callout_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_callout_image_rect.custom_minimum_size = Vector2(320.0, 176.0)
	_callout_image_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_callout_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_image_rect.visible = false
	callout_vb.add_child(_callout_image_rect)

	# --- TOP-RIGHT [SKIP SCENE >>] (leaves x=1112..1266 clear for NOTE / EDIT [F9]!) ---
	_btn_skip_scene = Button.new()
	_btn_skip_scene.text = "[SKIP SCENE >>]"
	_btn_skip_scene.position = Vector2(938.0, 14.0)
	_btn_skip_scene.custom_minimum_size = Vector2(162.0, 38.0)
	UiTheme.style_button(_btn_skip_scene, Color(0.14, 0.18, 0.28, 0.92), UiTheme.COL_YELLOW, 13)
	_btn_skip_scene.pressed.connect(skip_current_scene)
	add_child(_btn_skip_scene)

	# --- EMBEDDED REUSABLE JRPG DIALOGUE BOX ---
	_dialogue_box = DialogueBoxScript.new()
	_dialogue_box.visible = false
	_dialogue_box.typing_finished.connect(_on_dialogue_typing_finished)
	add_child(_dialogue_box)
	_dialogue_box.pin_bottom(56.0, STAGE_H - 16.0, STAGE_W - 112.0, 182.0)

	_btn_continue_hint = Button.new()
	_btn_continue_hint.text = "Continue  [Space / Click]  ▸"
	_btn_continue_hint.position = Vector2(STAGE_W - 318.0, STAGE_H - 58.0)
	_btn_continue_hint.custom_minimum_size = Vector2(242.0, 34.0)
	_btn_continue_hint.visible = false
	UiTheme.style_button(_btn_continue_hint, Color(0.13, 0.21, 0.36, 0.95), UiTheme.COL_YELLOW, 13)
	_btn_continue_hint.pressed.connect(_advance_or_finish_typing)
	add_child(_btn_continue_hint)

	# --- SMOOTH SCENE FADE CURTAIN ---
	_fade_curtain = ColorRect.new()
	_fade_curtain.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_curtain.position = Vector2.ZERO
	_fade_curtain.size = Vector2(STAGE_W, STAGE_H)
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_curtain.visible = false
	add_child(_fade_curtain)


func _make_pixel_layer() -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.position = Vector2.ZERO
	tr.size = Vector2(PLATE_DISPLAY_W, PLATE_DISPLAY_H)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


# ==============================================================================
# SCENE PLAYBACK & ANIMATION LIFECYCLE
# ==============================================================================

func play_scene(scene_id: String) -> void:
	var sdata: Dictionary = ShiftState.get_intro_scene_data(scene_id)
	if sdata.is_empty():
		push_warning("CutscenePlayer: unknown scene_id '%s'" % scene_id)
		scene_finished.emit(scene_id, "", true)
		return
	play_scene_dict(sdata)


func play_scene_dict(sdata: Dictionary) -> void:
	_scene_data = sdata
	_current_scene_id = str(sdata.get("id", ""))
	_next_scene_id = str(sdata.get("next_scene", ""))
	_beats = sdata.get("beats", []) if sdata.get("beats") is Array else []
	_beat_index = -1
	_active = true
	_waiting_portal_apply = false
	_waiting_choice = false
	_apply_sequence_busy = false

	# Reset optional UI & strobe overlays
	_portal_holder.visible = false
	_portal_list_box.visible = true
	_portal_detail_box.visible = false
	_btn_portal_apply.visible = false
	_invite_banner_panel.visible = false
	_phone_pill.visible = false
	_callout_card.visible = false
	_btn_continue_hint.visible = false
	_dialogue_box.clear_actions()

	_police_flash_enabled = false
	_police_accum = 0.0
	_police_elapsed = 0.0
	_police_red_turn = true
	_police_red_rect.visible = false
	_police_blue_rect.visible = false

	_portal_jobs = sdata.get("portal_jobs", []) if sdata.get("portal_jobs") is Array else []
	_portal_checked_ids.clear()
	_selected_portal_job_idx = -1

	# Configure visual plates + procedural fallbacks so runtime NEVER sees null textures
	var assets: Dictionary = sdata.get("assets", {}) if sdata.get("assets") is Dictionary else {}
	var mood: String = ""
	if sdata.get("lighting") is Dictionary:
		var ldict: Dictionary = sdata.get("lighting") as Dictionary
		mood = str(ldict.get("mood", ""))

	_apply_bg_plate(str(assets.get("bg", "")), mood)

	var fg_path: String = str(assets.get("fg", ""))
	if not fg_path.is_empty():
		var fg_tex: Texture2D = ShiftState.safe_load_texture(fg_path)
		if fg_tex != null:
			_fg_rect.texture = fg_tex
			_fg_rect.visible = true
		else:
			_fg_rect.texture = null
			_fg_rect.visible = false
	else:
		_fg_rect.texture = null
		_fg_rect.visible = false

	# Smoke 4-frame horizontal sheet (1920x270 -> 4 x 480x270 at 5 FPS)
	var smoke_path: String = str(assets.get("smoke_sheet", ""))
	if not smoke_path.is_empty():
		_setup_smoke_sheet(smoke_path)
	else:
		_smoke_rect.visible = false
		_smoke_atlas = null

	# Hazard lights 0.6s blink overlay
	var haz_path: String = str(assets.get("hazards_overlay", ""))
	if not haz_path.is_empty():
		var haz_tex: Texture2D = ShiftState.safe_load_texture(haz_path)
		if haz_tex == null:
			haz_tex = _get_hazard_fallback_texture()
		_hazards_rect.texture = haz_tex
		_hazard_enabled = true
		_hazard_interval = maxf(0.2, float(sdata.get("hazard_blink_sec", 0.6)))
		_hazard_accum = 0.0
		_hazard_lit = true
		_hazards_rect.visible = true
	else:
		_hazard_enabled = false
		_hazards_rect.visible = false

	# Preload rearview mirror police strobe overlays if configured (Scene 0.1)
	var pred_path: String = str(assets.get("police_flash_red", ""))
	var pblue_path: String = str(assets.get("police_flash_blue", ""))
	_police_red_rect.texture = ShiftState.safe_load_texture(pred_path) if not pred_path.is_empty() else null
	_police_blue_rect.texture = ShiftState.safe_load_texture(pblue_path) if not pblue_path.is_empty() else null

	# Camera motion tween
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	var cam_motion: String = str(sdata.get("camera_motion", ""))
	if cam_motion == "slow_zoom_out_from_van_hood":
		_camera_rig.scale = Vector2(1.45, 1.45)
		_camera_rig.position = Vector2(-36.0, -24.0)
		_camera_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_camera_tween.tween_property(_camera_rig, "scale", Vector2.ONE, 3.5)
		_camera_tween.tween_property(_camera_rig, "position", Vector2.ZERO, 3.5)
	else:
		_camera_rig.scale = Vector2.ONE
		_camera_rig.position = Vector2.ZERO

	# Scene-level audio setup
	var aud: Dictionary = sdata.get("audio", {}) if sdata.get("audio") is Dictionary else {}
	var amb_arr: Array = aud.get("ambience", []) if aud.get("ambience") is Array else []
	Sfx.play_cutscene_ambience(amb_arr)

	var scene_bgm: String = str(aud.get("bgm", ""))
	if not scene_bgm.is_empty():
		Sfx.play_cutscene_bgm(scene_bgm)
	elif _current_scene_id == "scene_0_1_strike_three":
		Sfx.stop_cutscene_bgm()

	# Fade in from black
	_fade_curtain.visible = true
	_fade_curtain.color = Color(0.0, 0.0, 0.0, 1.0)
	var ftw: Tween = create_tween()
	ftw.tween_property(_fade_curtain, "color:a", 0.0, 0.35)
	ftw.tween_callback(func() -> void:
		_fade_curtain.visible = false
	)

	_advance_to_next_beat()


func _apply_bg_plate(bg_path: String, mood_hint: String) -> void:
	var tex: Texture2D = ShiftState.safe_load_texture(bg_path)
	if tex == null:
		tex = _get_plate_fallback_texture(mood_hint if not mood_hint.is_empty() else bg_path)
	_bg_rect.texture = tex


func _setup_smoke_sheet(smoke_path: String) -> void:
	var raw_tex: Texture2D = ShiftState.safe_load_texture(smoke_path)
	if raw_tex == null:
		raw_tex = _get_smoke_sheet_fallback_texture()
	_smoke_sheet_tex = raw_tex
	var tw: int = maxi(4, raw_tex.get_width())
	var th: int = maxi(1, raw_tex.get_height())
	_smoke_frame_count = 4
	_smoke_frame_w = maxi(1, int(tw / _smoke_frame_count))
	_smoke_frame_h = th
	_smoke_atlas = AtlasTexture.new()
	_smoke_atlas.atlas = _smoke_sheet_tex
	_smoke_frame_idx = 0
	_smoke_accum = 0.0
	_smoke_atlas.region = Rect2(0.0, 0.0, float(_smoke_frame_w), float(_smoke_frame_h))
	_smoke_rect.texture = _smoke_atlas
	_smoke_rect.visible = true


func _process(delta: float) -> void:
	if not _active or not visible:
		return

	# 1. 5 FPS radiator smoke sheet loop
	if _smoke_rect.visible and _smoke_atlas != null:
		_smoke_accum += delta
		var frame_dur: float = 1.0 / SMOKE_FPS
		if _smoke_accum >= frame_dur:
			_smoke_accum = fmod(_smoke_accum, frame_dur)
			_smoke_frame_idx = (_smoke_frame_idx + 1) % _smoke_frame_count
			_smoke_atlas.region = Rect2(
				float(_smoke_frame_idx * _smoke_frame_w),
				0.0,
				float(_smoke_frame_w),
				float(_smoke_frame_h)
			)

	# 2. 0.6s amber hazard flasher + relay click
	if _hazard_enabled:
		_hazard_accum += delta
		if _hazard_accum >= _hazard_interval:
			_hazard_accum = fmod(_hazard_accum, _hazard_interval)
			_hazard_lit = not _hazard_lit
			_hazards_rect.visible = _hazard_lit
			if _hazard_lit:
				Sfx.play_sfx("sfx_hazard_blink", 0.01, -5.0)

	# 3. Approaching Police Cruiser Red/Blue Rearview Mirror Flasher (Scene 0.1)
	if _police_flash_enabled:
		_police_elapsed += delta
		_police_accum += delta
		if _police_accum >= POLICE_STROBE_INTERVAL:
			_police_accum = fmod(_police_accum, POLICE_STROBE_INTERVAL)
			_police_red_turn = not _police_red_turn
		var approach_alpha: float = clampf(0.55 + (_police_elapsed / 2.8) * 0.45, 0.55, 1.0)
		_police_red_rect.modulate = Color(1.0, 1.0, 1.0, approach_alpha)
		_police_blue_rect.modulate = Color(1.0, 1.0, 1.0, approach_alpha)
		_police_red_rect.visible = _police_red_turn and (_police_red_rect.texture != null)
		_police_blue_rect.visible = (not _police_red_turn) and (_police_blue_rect.texture != null)


# ==============================================================================
# BEAT STEPPER, INTERACTIVE 4-JOB PORTAL, CALLOUT CARDS & FLAVOR CHOICES
# ==============================================================================

func _advance_or_finish_typing() -> void:
	if not _active or _apply_sequence_busy:
		return
	if _dialogue_box.is_typing():
		_dialogue_box.finish_typing()
		return
	if _waiting_portal_apply or _waiting_choice:
		return
	Sfx.play_click()
	_advance_to_next_beat()


func _advance_to_next_beat() -> void:
	_beat_index += 1
	if _beat_index >= _beats.size():
		_complete_scene(false)
		return

	var raw_beat: Variant = _beats[_beat_index]
	if not (raw_beat is Dictionary):
		_advance_to_next_beat()
		return
	var beat: Dictionary = raw_beat as Dictionary

	_waiting_portal_apply = false
	_waiting_choice = false
	_btn_continue_hint.visible = false
	_dialogue_box.clear_actions()

	var assets: Dictionary = _scene_data.get("assets", {}) if _scene_data.get("assets") is Dictionary else {}

	# Optional plate swap mid-scene (Scene 0.1 van door -> interior cab, Scene 1.4 GM Office -> Side Exit)
	if beat.has("bg_key"):
		var bg_key: String = str(beat.get("bg_key", "bg"))
		var new_bg_path: String = str(assets.get(bg_key, ""))
		if not new_bg_path.is_empty():
			if _camera_tween != null and _camera_tween.is_valid():
				_camera_tween.kill()
			_camera_rig.scale = Vector2.ONE
			_camera_rig.position = Vector2.ZERO
			_apply_bg_plate(new_bg_path, bg_key)

	if bool(beat.get("hide_exterior_layers", false)):
		_fg_rect.visible = false
		_smoke_rect.visible = false
		_hazard_enabled = false
		_hazards_rect.visible = false

	if bool(beat.get("interior_mode", false)):
		_fg_rect.visible = false
		_smoke_rect.visible = false
		var int_haz_path: String = str(assets.get("interior_hazards_overlay", ""))
		if not int_haz_path.is_empty():
			var int_haz_tex: Texture2D = ShiftState.safe_load_texture(int_haz_path)
			if int_haz_tex != null:
				_hazards_rect.texture = int_haz_tex
				_hazard_enabled = true
				_hazard_accum = 0.0
				_hazard_lit = true
				_hazards_rect.visible = true

	if bool(beat.get("police_rearview_start", false)):
		_police_flash_enabled = true
		_police_accum = 0.0
		_police_elapsed = 0.0
		_police_red_turn = true
		_police_red_rect.visible = (_police_red_rect.texture != null)
		_police_blue_rect.visible = false

	# Optional audio cues on beat
	if bool(beat.get("bgm_stop", false)):
		Sfx.stop_cutscene_bgm()
	var bgm_start: String = str(beat.get("bgm_start", ""))
	if not bgm_start.is_empty():
		Sfx.play_cutscene_bgm(bgm_start)

	var one_sfx: String = str(beat.get("sfx", ""))
	if not one_sfx.is_empty():
		Sfx.play_sfx(one_sfx, 0.02)

	if beat.get("sfx_seq") is Array:
		var seq: Array = beat.get("sfx_seq") as Array
		if seq.size() >= 1:
			Sfx.play_sfx(str(seq[0]), 0.01)
		if seq.size() >= 2 and is_inside_tree():
			var second_sfx: String = str(seq[1])
			get_tree().create_timer(0.55).timeout.connect(func() -> void:
				if _active and is_inside_tree():
					Sfx.play_sfx(second_sfx, 0.01)
			)

	# Phone call badge
	if beat.has("phone_badge"):
		var pbadge: String = str(beat.get("phone_badge", ""))
		if pbadge.is_empty():
			_phone_pill.visible = false
		else:
			_phone_label.text = pbadge
			_phone_pill.visible = true

	# Career Portal overlay (Scene 0.2)
	if beat.has("show_portal"):
		_portal_holder.visible = bool(beat.get("show_portal", false))
	if bool(beat.get("show_invite_banner", false)):
		_invite_banner_panel.visible = true

	if bool(beat.get("portal_apply", false)):
		_waiting_portal_apply = true
		_portal_holder.visible = true
		_btn_portal_apply.text = str(beat.get("apply_button_label", "[Apply Now: Front Door Host - Store #0412]"))
		_invite_banner_label.text = str(beat.get("invite_banner", "INBOX (1): INTERVIEW INVITE RECEIVED"))
		_invite_banner_panel.visible = false
		_show_portal_listings_view()
	else:
		_btn_portal_apply.visible = false

	# Rule Callout Card (Scene 0.3)
	if bool(beat.get("clear_callout", false)):
		_callout_card.visible = false
	elif beat.get("callout") is Dictionary:
		var cdict: Dictionary = beat.get("callout") as Dictionary
		_show_callout_card(
			str(cdict.get("badge", "HOST RULE")),
			str(cdict.get("title", "")),
			str(cdict.get("body", "")),
			str(cdict.get("image", ""))
		)

	# Interactive 2-option flavor choice (Scene 0.3)
	if beat.get("choices") is Array:
		var choices_arr: Array = beat.get("choices") as Array
		if not choices_arr.is_empty():
			_waiting_choice = true
			for raw_opt in choices_arr:
				var opt_text: String = str(raw_opt)
				var cb: Button = Button.new()
				cb.text = opt_text
				cb.custom_minimum_size = Vector2(0.0, 48.0)
				cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				UiTheme.style_button(cb, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 14)
				cb.pressed.connect(_on_flavor_choice_selected.bind(opt_text))
				_dialogue_box.actions_container.add_child(cb)

	# Portrait side, fallback & dialogue text
	var side: String = str(beat.get("side", "left"))
	_dialogue_box.set_portrait_side(side)

	var speaker: String = str(beat.get("speaker", ""))
	var text: String = str(beat.get("text", ""))
	var portrait_path: String = str(beat.get("portrait", ""))
	var is_thought: bool = bool(beat.get("inner_thought", false))
	var voice_id: String = str(beat.get("voice", Sfx.voice_for_speaker(speaker)))
	var fallback_portrait: String = _fallback_portrait_for(portrait_path, speaker)

	_dialogue_box.show_dialogue(speaker, text, portrait_path, voice_id, is_thought, fallback_portrait)


# ==============================================================================
# INTERACTIVE 4-LISTING BLUEBOX CAREER PORTAL (SCENE 0.2)
# ==============================================================================

func _count_unavailable_total() -> int:
	var total: int = 0
	for raw_j in _portal_jobs:
		if raw_j is Dictionary and not bool((raw_j as Dictionary).get("available", false)):
			total += 1
	return total


func _count_unavailable_checked() -> int:
	var checked: int = 0
	for raw_j in _portal_jobs:
		if raw_j is Dictionary:
			var jd: Dictionary = raw_j as Dictionary
			if not bool(jd.get("available", false)) and _portal_checked_ids.has(str(jd.get("id", ""))):
				checked += 1
	return checked


func _show_portal_listings_view() -> void:
	_selected_portal_job_idx = -1
	_portal_list_box.visible = true
	_portal_detail_box.visible = false
	_rebuild_portal_rows()


func _rebuild_portal_rows() -> void:
	for ch in _portal_rows_vbox.get_children():
		ch.queue_free()

	var unavail_total: int = _count_unavailable_total()
	var unavail_checked: int = _count_unavailable_checked()
	var all_dead_ends_checked: bool = (unavail_checked >= unavail_total)

	for i in range(_portal_jobs.size()):
		var raw_j: Variant = _portal_jobs[i]
		if not (raw_j is Dictionary):
			continue
		var job: Dictionary = raw_j as Dictionary
		var jid: String = str(job.get("id", "job_%d" % i))
		var is_avail: bool = bool(job.get("available", false))
		var was_checked: bool = _portal_checked_ids.has(jid)

		var row_card: PanelContainer = PanelContainer.new()
		row_card.custom_minimum_size = Vector2(0.0, 68.0)
		var row_bg: Color = Color("#132036")
		var row_border: Color = UiTheme.COL_BLUE
		if was_checked and not is_avail:
			row_bg = Color("#181B26")
			row_border = Color("#475569")
		elif is_avail and all_dead_ends_checked:
			row_bg = Color("#13302A")
			row_border = UiTheme.COL_GREEN
		UiTheme.style_panel(row_card, row_bg, row_border, 2, 10)
		_portal_rows_vbox.add_child(row_card)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row_card.add_child(hb)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var title_lbl: Label = Label.new()
		title_lbl.text = str(job.get("title", "Store Role"))
		title_lbl.add_theme_font_size_override("font_size", 15)
		if was_checked and not is_avail:
			title_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
		elif is_avail and all_dead_ends_checked:
			title_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		else:
			title_lbl.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		info_vb.add_child(title_lbl)

		var dept_lbl: Label = Label.new()
		dept_lbl.text = str(job.get("dept", "Store #0412"))
		dept_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
		dept_lbl.add_theme_font_size_override("font_size", 12)
		info_vb.add_child(dept_lbl)

		var status_pill: PanelContainer = PanelContainer.new()
		status_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status_pill.custom_minimum_size = Vector2(118.0, 30.0)
		var pill_lbl: Label = Label.new()
		pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pill_lbl.add_theme_font_size_override("font_size", 12)

		if not was_checked and not (is_avail and all_dead_ends_checked):
			UiTheme.style_panel(status_pill, Color("#1B2B45"), UiTheme.COL_BLUE, 1, 6)
			pill_lbl.text = "POSTED"
			pill_lbl.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		elif is_avail:
			UiTheme.style_panel(status_pill, Color("#113826"), UiTheme.COL_GREEN, 2, 6)
			pill_lbl.text = str(job.get("status_short", "1 OPEN"))
			pill_lbl.add_theme_color_override("font_color", UiTheme.COL_GREEN)
		else:
			UiTheme.style_panel(status_pill, Color("#3A1A22"), UiTheme.COL_RED, 1, 6)
			pill_lbl.text = str(job.get("status_short", "CLOSED"))
			pill_lbl.add_theme_color_override("font_color", UiTheme.COL_RED)
		status_pill.add_child(pill_lbl)
		hb.add_child(status_pill)

		var btn_details: Button = Button.new()
		btn_details.custom_minimum_size = Vector2(146.0, 40.0)
		btn_details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_avail and all_dead_ends_checked:
			btn_details.text = "[Details / Apply]"
			UiTheme.style_button(btn_details, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 13)
		elif was_checked:
			btn_details.text = "[Checked]"
			UiTheme.style_button(btn_details, Color("#253042"), UiTheme.COL_MUTED, 13)
		else:
			btn_details.text = "[Details]"
			UiTheme.style_button(btn_details, Color("#1E4C8A"), UiTheme.COL_YELLOW, 13)
		btn_details.pressed.connect(_on_portal_job_details_pressed.bind(i))
		hb.add_child(btn_details)

	if all_dead_ends_checked:
		_portal_footer_lbl.text = "0 of %d Tech Bench, Sales & Warehouse spots open. Click [Details / Apply] on Front Door Host." % unavail_total
		_portal_footer_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	else:
		_portal_footer_lbl.text = "Click [Details] on Store #0412 listings to check availability (%d/%d tech & floor spots checked)." % [
			unavail_checked,
			unavail_total
		]
		_portal_footer_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)


func _on_portal_job_details_pressed(job_idx: int) -> void:
	if _apply_sequence_busy or job_idx < 0 or job_idx >= _portal_jobs.size():
		return
	var raw_j: Variant = _portal_jobs[job_idx]
	if not (raw_j is Dictionary):
		return
	var job: Dictionary = raw_j as Dictionary
	var jid: String = str(job.get("id", "job_%d" % job_idx))
	var is_avail: bool = bool(job.get("available", false))

	Sfx.play_sfx("sfx_mouse_click", 0.02)
	if not is_avail:
		_portal_checked_ids[jid] = true

	var unavail_total: int = _count_unavailable_total()
	var unavail_checked: int = _count_unavailable_checked()
	var all_dead_ends_checked: bool = (unavail_checked >= unavail_total)
	if is_avail and all_dead_ends_checked:
		_portal_checked_ids[jid] = true

	_selected_portal_job_idx = job_idx
	_portal_list_box.visible = false
	_portal_detail_box.visible = true

	_portal_detail_title.text = str(job.get("title", "Store Role"))
	_portal_detail_meta.text = "%s   |   %s" % [
		str(job.get("dept", "Store #0412")),
		str(job.get("pay_band", "Full-Time"))
	]
	_portal_detail_status_lbl.text = str(job.get("status_badge", "STATUS: UNAVAILABLE"))
	_portal_detail_summary.text = str(job.get("summary", ""))

	if is_avail:
		UiTheme.style_panel(_portal_detail_status_panel, Color("#113826"), UiTheme.COL_GREEN, 2, 10)
		_portal_detail_status_lbl.add_theme_color_override("font_color", UiTheme.COL_GREEN)
		_btn_portal_apply.visible = true
		if all_dead_ends_checked:
			var cur_beat: Dictionary = _beats[_beat_index] as Dictionary if (_beat_index >= 0 and _beat_index < _beats.size() and _beats[_beat_index] is Dictionary) else {}
			_btn_portal_apply.text = str(cur_beat.get("apply_button_label", "[Apply Now: Front Door Host - Store #0412]"))
			_btn_portal_apply.disabled = false
			UiTheme.style_button(_btn_portal_apply, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 15)
		else:
			_btn_portal_apply.text = "[Check Tech Bench, Sales & Warehouse First (%d/%d)]" % [unavail_checked, unavail_total]
			_btn_portal_apply.disabled = true
			UiTheme.style_button(_btn_portal_apply, Color("#243044"), UiTheme.COL_MUTED, 13)
	else:
		UiTheme.style_panel(_portal_detail_status_panel, Color("#3A1820"), UiTheme.COL_RED, 2, 10)
		_portal_detail_status_lbl.add_theme_color_override("font_color", UiTheme.COL_RED)
		_btn_portal_apply.visible = false

	_portal_bottom_thought_shown = false
	_reset_portal_detail_scroll()
	call_deferred("_reset_portal_detail_scroll")

	# Update bottom DialogueBox with the player's initial reaction at the top of the posting
	var thought_line: String = str(job.get("open_thought", job.get("thought", "")))
	if is_avail and not all_dead_ends_checked:
		thought_line = str(job.get("early_thought", thought_line))
		_portal_bottom_thought_shown = true
	if not thought_line.is_empty():
		_dialogue_box.set_portrait_side("left")
		_dialogue_box.show_dialogue(
			"INNER THOUGHT",
			thought_line,
			"res://assets/portraits/player_tech_tired.png",
			"player",
			true,
			"res://assets/portraits/player_neutral.png"
		)


func _on_portal_back_pressed() -> void:
	if _apply_sequence_busy:
		return
	Sfx.play_sfx("sfx_mouse_click", 0.02)
	_show_portal_listings_view()


func _fallback_portrait_for(portrait_path: String, speaker: String) -> String:
	var p: String = portrait_path.to_lower()
	var s: String = speaker.to_upper()
	if "player" in p or "YOU" in s or "THOUGHT" in s:
		return "res://assets/portraits/player_neutral.png"
	if "dale" in p or "DALE" in s:
		return "res://assets/portraits/dale_neutral.png"
	if "gm" in p or "field_mgr" in p or "mod" in p or "MANAGER" in s or "MARCUS" in s:
		return "res://assets/portraits/mod_neutral.png"
	if "other_driver" in p or "DRIVER" in s:
		return "res://assets/portraits/impatient_shopper_neutral.png"
	return ""


func _reset_portal_detail_scroll() -> void:
	if _portal_detail_scroll != null:
		_portal_detail_scroll.scroll_vertical = 0
	if _portal_scroll_hint_lbl != null:
		_portal_scroll_hint_lbl.visible = true


func _on_portal_scroll_value_changed(val: float) -> void:
	if _portal_detail_scroll == null or _portal_scroll_hint_lbl == null:
		return
	var vbar: VScrollBar = _portal_detail_scroll.get_v_scroll_bar()
	if vbar == null:
		return
	var max_scroll: float = maxf(0.0, vbar.max_value - vbar.page)
	_portal_scroll_hint_lbl.visible = (max_scroll > 8.0 and val < max_scroll - 16.0)
	if not _portal_bottom_thought_shown and max_scroll > 8.0 and val >= max_scroll * 0.62:
		if _selected_portal_job_idx >= 0 and _selected_portal_job_idx < _portal_jobs.size():
			var raw_j: Variant = _portal_jobs[_selected_portal_job_idx]
			if raw_j is Dictionary:
				var bottom_line: String = str((raw_j as Dictionary).get("thought", ""))
				if not bottom_line.is_empty():
					_portal_bottom_thought_shown = true
					_dialogue_box.set_portrait_side("left")
					_dialogue_box.show_dialogue(
						"INNER THOUGHT",
						bottom_line,
						"res://assets/portraits/player_tech_tired.png",
						"player",
						true,
						"res://assets/portraits/player_neutral.png"
					)


func _show_callout_card(badge: String, title: String, body: String, image_path: String = "") -> void:
	_callout_badge_lbl.text = badge
	_callout_title_lbl.text = title
	_callout_body_lbl.text = body

	if not image_path.is_empty():
		var ctex: Texture2D = ShiftState.safe_load_texture(image_path, "res://assets/podium/front_doors_pov.png")
		if ctex != null:
			_callout_image_rect.texture = ctex
			_callout_image_rect.visible = true
		else:
			_callout_image_rect.texture = null
			_callout_image_rect.visible = false
	else:
		_callout_image_rect.texture = null
		_callout_image_rect.visible = false

	_callout_card.visible = true
	_sync_callout_card_height()
	call_deferred("_sync_callout_card_height")

	if _callout_tween != null and _callout_tween.is_valid():
		_callout_tween.kill()
	_callout_card.position = Vector2(32.0, 56.0)
	_callout_card.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_callout_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_callout_tween.tween_property(_callout_card, "position:x", 64.0, 0.28)
	_callout_tween.tween_property(_callout_card, "modulate:a", 1.0, 0.24)


func _sync_callout_card_height() -> void:
	if _callout_card == null or not _callout_card.visible:
		return
	_callout_card.custom_minimum_size = Vector2(560.0, 0.0)
	_callout_card.reset_size()
	var min_sz: Vector2 = _callout_card.get_combined_minimum_size()
	var max_h: float = 344.0 if _callout_image_rect.visible else 210.0
	_callout_card.size = Vector2(560.0, clampf(min_sz.y, 92.0, max_h))


func _on_portal_apply_pressed() -> void:
	if _apply_sequence_busy or not _waiting_portal_apply or _btn_portal_apply.disabled:
		return
	if _dialogue_box.is_typing():
		_dialogue_box.finish_typing()
	_apply_sequence_busy = true
	_btn_portal_apply.disabled = true
	_btn_portal_back.disabled = true
	_btn_portal_apply.text = "APPLICATION SUBMITTED... CHECKING INBOX"

	var cur_beat: Dictionary = _beats[_beat_index] as Dictionary if (_beat_index >= 0 and _beat_index < _beats.size() and _beats[_beat_index] is Dictionary) else {}
	var click_sfx: String = str(cur_beat.get("click_sfx", "sfx_mouse_click"))
	var ding_sfx: String = str(cur_beat.get("ding_sfx", "sfx_email_ding"))
	Sfx.play_sfx(click_sfx, 0.02)

	if not is_inside_tree():
		_btn_portal_back.disabled = false
		_apply_sequence_busy = false
		_waiting_portal_apply = false
		_advance_to_next_beat()
		return

	get_tree().create_timer(0.38).timeout.connect(func() -> void:
		if not _active or not is_inside_tree():
			return
		Sfx.play_sfx(ding_sfx, 0.01)
		_btn_portal_back.disabled = false
		_btn_portal_apply.visible = false
		_invite_banner_panel.visible = true
		_apply_sequence_busy = false
		_waiting_portal_apply = false
		_advance_to_next_beat()
	)


func _on_flavor_choice_selected(chosen_line: String) -> void:
	if not _waiting_choice:
		return
	if _dialogue_box.is_typing():
		_dialogue_box.finish_typing()
	Sfx.play_click()
	_waiting_choice = false
	_dialogue_box.clear_actions()
	_dialogue_box.set_portrait_side("left")
	_dialogue_box.show_dialogue(
		"YOU",
		chosen_line,
		"res://assets/portraits/player_tech_composed.png",
		"player",
		false,
		"res://assets/portraits/player_neutral.png"
	)


func _on_dialogue_typing_finished() -> void:
	if not _active:
		return
	_btn_continue_hint.visible = (not _waiting_portal_apply) and (not _waiting_choice)


func skip_current_scene() -> void:
	if not _active:
		return
	Sfx.play_click()
	_complete_scene(true)


func _complete_scene(was_skipped: bool) -> void:
	if not _active:
		return
	_active = false
	_hazard_enabled = false
	_police_flash_enabled = false
	_police_red_rect.visible = false
	_police_blue_rect.visible = false
	_waiting_portal_apply = false
	_waiting_choice = false
	_apply_sequence_busy = false
	_btn_continue_hint.visible = false
	var finished_id: String = _current_scene_id
	var next_id: String = _next_scene_id
	scene_finished.emit(finished_id, next_id, was_skipped)


func _on_stage_gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_advance_or_finish_typing()
			_click_catcher.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or not is_visible_in_tree():
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				if _waiting_portal_apply and _portal_detail_box.visible and _btn_portal_apply.visible and not _btn_portal_apply.disabled and not _dialogue_box.is_typing():
					_on_portal_apply_pressed()
				else:
					_advance_or_finish_typing()
				get_viewport().set_input_as_handled()


# ==============================================================================
# PROCEDURAL 16-BIT FALLBACK PLATES (ENSURES ZERO NULL TEXTURES DURING IMPORT)
# ==============================================================================

func _get_plate_fallback_texture(kind: String) -> Texture2D:
	if _fallback_cache.has(kind):
		return _fallback_cache[kind] as Texture2D

	var img: Image = Image.create(NATIVE_W, NATIVE_H, false, Image.FORMAT_RGBA8)
	var k: String = kind.to_lower()
	if "overcast" in k or "crash" in k:
		img.fill(Color("#7A8694"))
		img.fill_rect(Rect2i(0, 152, NATIVE_W, 118), Color("#3A3F47"))
		img.fill_rect(Rect2i(0, 146, NATIVE_W, 6), Color("#59626E"))
		img.fill_rect(Rect2i(110, 134, 110, 44), Color("#94A3B8"))
		img.fill_rect(Rect2i(218, 112, 168, 72), Color("#1E2430"))
		img.fill_rect(Rect2i(224, 120, 156, 26), Color("#E2E8F0"))
		img.fill_rect(Rect2i(230, 150, 42, 12), Color("#F59E0B"))
	elif "dusk" in k or "apartment" in k:
		img.fill(Color("#1A2233"))
		img.fill_rect(Rect2i(0, 188, NATIVE_W, 82), Color("#2D241E"))
		img.fill_rect(Rect2i(356, 36, 76, 84), Color("#E2E8F0"))
		img.fill_rect(Rect2i(356, 36, 76, 18), Color("#B91C1C"))
		img.fill_rect(Rect2i(184, 116, 116, 74), Color("#1E4C8A"))
		img.fill_rect(Rect2i(192, 124, 100, 58), Color("#DBEAFE"))
	elif "portal" in k:
		img.fill(Color("#0F172A"))
		img.fill_rect(Rect2i(0, 0, NATIVE_W, 34), Color("#1E4C8A"))
		img.fill_rect(Rect2i(24, 52, 432, 38), Color("#1E293B"))
		img.fill_rect(Rect2i(24, 100, 432, 38), Color("#1E293B"))
		img.fill_rect(Rect2i(24, 152, 432, 54), Color("#1E3A8A"))
		img.fill_rect(Rect2i(24, 152, 8, 54), Color("#F7D02C"))
	elif "exit" in k:
		img.fill(Color("#252D3D"))
		img.fill_rect(Rect2i(0, 206, NATIVE_W, 64), Color("#1B202B"))
		img.fill_rect(Rect2i(204, 48, 86, 158), Color("#475569"))
		img.fill_rect(Rect2i(230, 26, 34, 14), Color("#DC2626"))
	elif "blinds" in k or "evening" in k:
		img.fill(Color("#3B2F2F"))
		img.fill_rect(Rect2i(44, 28, 150, 106), Color("#D97706"))
		img.fill_rect(Rect2i(236, 34, 188, 96), Color("#6B4F3A"))
		img.fill_rect(Rect2i(0, 178, NATIVE_W, 92), Color("#2B211E"))
	else:
		img.fill(Color("#CFD8E3"))
		img.fill_rect(Rect2i(60, 8, 360, 14), Color("#F8FAFC"))
		img.fill_rect(Rect2i(230, 42, 196, 98), Color("#9C7A54"))
		img.fill_rect(Rect2i(244, 54, 72, 46), Color("#1E4C8A"))
		img.fill_rect(Rect2i(0, 180, NATIVE_W, 90), Color("#475569"))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_fallback_cache[kind] = tex
	return tex


func _get_smoke_sheet_fallback_texture() -> Texture2D:
	var key: String = "__smoke_sheet_fallback"
	if _fallback_cache.has(key):
		return _fallback_cache[key] as Texture2D
	var img: Image = Image.create(NATIVE_W * 4, NATIVE_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for f in range(4):
		var ox: int = f * NATIVE_W + 228
		var lift: int = f * 7
		img.fill_rect(Rect2i(ox, 108 - lift, 26, 18), Color(0.82, 0.85, 0.90, 0.38))
		img.fill_rect(Rect2i(ox + 10, 90 - lift, 34, 20), Color(0.78, 0.82, 0.88, 0.28))
		img.fill_rect(Rect2i(ox + 4, 72 - lift, 42, 22), Color(0.74, 0.79, 0.86, 0.18))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_fallback_cache[key] = tex
	return tex


func _get_hazard_fallback_texture() -> Texture2D:
	var key: String = "__hazard_fallback"
	if _fallback_cache.has(key):
		return _fallback_cache[key] as Texture2D
	var img: Image = Image.create(NATIVE_W, NATIVE_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	img.fill_rect(Rect2i(214, 146, 36, 22), Color(0.96, 0.65, 0.14, 0.52))
	img.fill_rect(Rect2i(104, 150, 28, 18), Color(0.96, 0.65, 0.14, 0.42))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_fallback_cache[key] = tex
	return tex
