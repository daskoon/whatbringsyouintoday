extends Control

const DialogueBoxScript: Script = preload("res://scripts/dialogue_box.gd")

const VIEW_WIDTH: float = 960.0
const VIEW_HEIGHT: float = 656.0
const CUST_FULL_W: float = 220.0
const CUST_FULL_H: float = 310.0
const CUST_DOOR_FEET_Y: float = 422.0
const CUST_PODIUM_FEET_Y: float = 534.0
const DALE_W: float = 260.0
const DALE_H: float = 380.0

const LABEL_LEFT: String = "LOOKING LEFT: MAIN SALES FLOOR  (Portable Audio / Computers / Home Theater)"
const LABEL_CENTER: String = "CENTER: FRONT DOORS & HOST PODIUM"
const LABEL_RIGHT_CALM: String = "LOOKING RIGHT: STORE PICKUP, CHECKOUT & TECH BENCH (~12 Waiting Chairs)"
const LABEL_RIGHT_PICKUP: String = "STORE PICKUP & TECH BENCH — FUMING REGULAR WAITING AT COUNTER (MOD asked for cover!)"

var view_index: int = 1 # 0 = Left (Main Sales Floor), 1 = Center (Front Doors), 2 = Right (Store Pickup & Tech Bench)
var _pan_x: float = -VIEW_WIDTH
var _target_pan_x: float = -VIEW_WIDTH

var _stage: Control
var _left_bg: TextureRect
var _center_bg: TextureRect
var _right_bg: TextureRect
var _right_caption: Label
var _left_caption: Label
var _btn_walk_floor_left: Button
var _btn_walk_pickup: Button

# Dale Sidekick Overlays (visible ONLY on Days 1 & 2 when dale_at_podium == true)
var _dale_center_sprite: TextureRect
var _dale_right_sprite: TextureRect
var _dale_fallback_tex: Texture2D

var _customer_sprite: TextureRect
var _customer_shadow: ColorRect
var _current_customer: Dictionary = {}
var _customer_state: String = "IDLE" # "IDLE", "LULL", "APPROACHING", "WAITING_GREET", "TALKING", "LEAVING"
var _state_timer: float = 1.4
var _approach_t: float = 0.0

# Guided Campaign / Scripted Podium State
var _flow_mode: String = "IDLE" # "IDLE", "SCRIPTED_BEATS", "PAN_LESSON", "DEMO_SHOPPER", "GUIDED_TUTORIAL", "DAY3_OPENING_ANIM", "LIVE_SOLO"
var _configured_phase: String = ""
var _script_beats: Array = []
var _script_beat_idx: int = -1
var _script_after_action: String = ""
var _tutorial_queue: Array = []
var _tutorial_idx: int = 0
var _demo_substep: int = 0
var _pan_saw_left: bool = false
var _pan_saw_right: bool = false
var _walkie_asked_for_current: bool = false
var _pending_dale_praise: String = ""
var _day3_anim_token: int = 0

# Overlay controls
var _btn_look_left: Button
var _btn_look_right: Button
var _view_label: Label
var _queue_badge: Label
var _training_banner: PanelContainer
var _training_banner_label: Label
var _btn_greet: Button
var _btn_leave_desk: Button
var _bottom_hint_label: Label

# Reusable JRPG DialogueBox + Guided & Live Routing controls
var _dialogue_box: Control
var _btn_script_next: Button
var _btn_ask_walkie: Button
var _walkie_hint_label: Label
var _btn_just_looking: Button
var _dept_grid: GridContainer
var _dept_buttons: Dictionary = {}
var _temptation_row: HBoxContainer
var _btn_fetch_self: Button
var _btn_deliver_item: Button

# Day 3 Opening Bell Title Card Overlay (1.8s transparent fade over live podium)
var _day3_title_overlay: Control
var _day3_title_main: Label
var _day3_title_sub: Label

var _tex_pickup_normal: Texture2D
var _tex_pickup_busy: Texture2D


func _ready() -> void:
	clip_contents = true
	_tex_pickup_normal = ShiftState.safe_load_texture("res://assets/rooms/store_pickup.png")
	_tex_pickup_busy = ShiftState.safe_load_texture(
		"res://assets/rooms/store_pickup_karen.png",
		"res://assets/rooms/store_pickup.png"
	)
	_build_ui()
	ShiftState.task_updated.connect(_refresh_dynamic_visuals)
	ShiftState.state_updated.connect(_refresh_dynamic_visuals)
	ShiftState.campaign_phase_changed.connect(_on_campaign_phase_changed)
	ShiftState.ask_floor_walkie_requested.connect(_on_external_ptt_walkie_requested)
	_refresh_dynamic_visuals()
	_set_view(1, true)
	if ShiftState.mode == "PODIUM":
		_configure_for_campaign_phase(ShiftState.campaign_phase)


func _build_ui() -> void:
	# 3-panel panoramic stage (Left | Center | Right)
	_stage = Control.new()
	_stage.size = Vector2(VIEW_WIDTH * 3.0, VIEW_HEIGHT)
	add_child(_stage)

	# --- LEFT PANEL (0): Glancing left down the Main Sales Floor ---
	var left_panel: Control = Control.new()
	left_panel.position = Vector2(0.0, 0.0)
	left_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(left_panel)

	_left_bg = TextureRect.new()
	_left_bg.texture = ShiftState.safe_load_texture("res://assets/rooms/computers.png")
	_left_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_left_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_left_bg.modulate = Color(0.72, 0.78, 0.88, 1.0)
	left_panel.add_child(_left_bg)

	var left_banner: PanelContainer = PanelContainer.new()
	left_banner.position = Vector2(24.0, 56.0)
	left_banner.visible = false
	UiTheme.style_panel(left_banner, Color(0.08, 0.11, 0.17, 0.9), UiTheme.COL_BLUE, 3, 10)
	left_panel.add_child(left_banner)
	_left_caption = Label.new()
	_left_caption.text = LABEL_LEFT
	_left_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_left_caption.add_theme_font_size_override("font_size", 14)
	left_banner.add_child(_left_caption)

	_btn_walk_floor_left = Button.new()
	_btn_walk_floor_left.text = "Walk onto Main Sales Floor ->"
	_btn_walk_floor_left.position = Vector2(VIEW_WIDTH * 0.5 - 160.0, VIEW_HEIGHT * 0.5 - 24.0)
	_btn_walk_floor_left.custom_minimum_size = Vector2(320.0, 48.0)
	UiTheme.style_button(_btn_walk_floor_left, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 15)
	_btn_walk_floor_left.pressed.connect(func() -> void: ShiftState.enter_floor_mode("portable_audio"))
	left_panel.add_child(_btn_walk_floor_left)

	# --- CENTER PANEL (1): Real 1st-person Host Podium looking at ENTER doors ---
	var center_panel: Control = Control.new()
	center_panel.position = Vector2(VIEW_WIDTH, 0.0)
	center_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(center_panel)

	_center_bg = TextureRect.new()
	_center_bg.texture = ShiftState.safe_load_texture("res://assets/podium/front_doors_pov.png")
	_center_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_center_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_center_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	center_panel.add_child(_center_bg)

	# Customer standing on the front entrance carpet right in front of the wooden Host Podium
	_customer_shadow = ColorRect.new()
	_customer_shadow.color = Color(0.0, 0.0, 0.0, 0.45)
	_customer_shadow.size = Vector2(118.0, 15.0)
	_customer_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_customer_shadow.visible = false
	center_panel.add_child(_customer_shadow)

	_customer_sprite = TextureRect.new()
	_customer_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_customer_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_customer_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_customer_sprite.size = Vector2(CUST_FULL_W, CUST_FULL_H)
	_customer_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_customer_sprite.visible = false
	center_panel.add_child(_customer_sprite)

	# Dale sidekick overlay anchored cleanly on the right side of the podium (Center POV)
	_dale_center_sprite = TextureRect.new()
	_dale_center_sprite.texture = _get_dale_sidekick_texture()
	_dale_center_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dale_center_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dale_center_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dale_center_sprite.size = Vector2(DALE_W, DALE_H)
	_dale_center_sprite.position = Vector2(VIEW_WIDTH - DALE_W - 12.0, VIEW_HEIGHT - DALE_H - 58.0)
	_dale_center_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dale_center_sprite.visible = false
	center_panel.add_child(_dale_center_sprite)

	# Subtle dark vignette at very bottom so bottom controls read crisply over the podium wood
	var podium_shade: ColorRect = ColorRect.new()
	podium_shade.color = Color(0.05, 0.06, 0.09, 0.45)
	podium_shade.position = Vector2(0.0, VIEW_HEIGHT - 86.0)
	podium_shade.size = Vector2(VIEW_WIDTH, 86.0)
	podium_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_panel.add_child(podium_shade)

	# --- RIGHT PANEL (2): Glancing right at Store Pickup, Checkout & Tech Bench (~12 Waiting Chairs) ---
	var right_panel: Control = Control.new()
	right_panel.position = Vector2(VIEW_WIDTH * 2.0, 0.0)
	right_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(right_panel)

	_right_bg = TextureRect.new()
	_right_bg.texture = _tex_pickup_normal
	_right_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_right_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_right_bg.modulate = Color(0.84, 0.86, 0.92, 1.0)
	right_panel.add_child(_right_bg)

	# Dale sidekick presence when glancing Right (so his empty spot on Day 3 hits visually!)
	_dale_right_sprite = TextureRect.new()
	_dale_right_sprite.texture = _get_dale_sidekick_texture()
	_dale_right_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dale_right_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dale_right_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dale_right_sprite.size = Vector2(DALE_W, DALE_H)
	_dale_right_sprite.position = Vector2(22.0, VIEW_HEIGHT - DALE_H - 58.0)
	_dale_right_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dale_right_sprite.visible = false
	right_panel.add_child(_dale_right_sprite)

	var right_banner: PanelContainer = PanelContainer.new()
	right_banner.position = Vector2(24.0, 56.0)
	right_banner.visible = false
	UiTheme.style_panel(right_banner, Color(0.08, 0.11, 0.17, 0.9), UiTheme.COL_BLUE, 3, 10)
	right_panel.add_child(right_banner)
	_right_caption = Label.new()
	_right_caption.text = LABEL_RIGHT_CALM
	_right_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_right_caption.add_theme_font_size_override("font_size", 14)
	right_banner.add_child(_right_caption)

	_btn_walk_pickup = Button.new()
	_btn_walk_pickup.text = "Head Over to Store Pickup ->"
	_btn_walk_pickup.position = Vector2(VIEW_WIDTH * 0.5 - 160.0, VIEW_HEIGHT * 0.5 - 24.0)
	_btn_walk_pickup.custom_minimum_size = Vector2(320.0, 48.0)
	UiTheme.style_button(_btn_walk_pickup, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 15)
	_btn_walk_pickup.pressed.connect(func() -> void: ShiftState.enter_floor_mode("store_pickup"))
	right_panel.add_child(_btn_walk_pickup)

	# --- FIXED 1ST-PERSON HUD OVERLAY ---
	var top_center: CenterContainer = CenterContainer.new()
	top_center.position = Vector2(0.0, 10.0)
	top_center.size = Vector2(VIEW_WIDTH, 36.0)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_center)

	var view_pill: PanelContainer = PanelContainer.new()
	view_pill.custom_minimum_size = Vector2(300.0, 34.0)
	view_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(view_pill, Color(0.07, 0.10, 0.16, 0.90), UiTheme.COL_BORDER, 2, 7)
	top_center.add_child(view_pill)

	_view_label = Label.new()
	_view_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_view_label.add_theme_font_size_override("font_size", 13)
	view_pill.add_child(_view_label)

	# Interactive Pan Lesson Banner (Day 1 Shadow)
	_training_banner = PanelContainer.new()
	_training_banner.position = Vector2(VIEW_WIDTH * 0.5 - 350.0, 54.0)
	_training_banner.custom_minimum_size = Vector2(700.0, 46.0)
	_training_banner.visible = false
	_training_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_training_banner, Color(0.08, 0.14, 0.25, 0.95), UiTheme.COL_YELLOW, 3, 10)
	add_child(_training_banner)

	_training_banner_label = Label.new()
	_training_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_training_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_training_banner_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_training_banner_label.add_theme_font_size_override("font_size", 14)
	_training_banner.add_child(_training_banner_label)

	# Waiting queue badge (shows if people piled up while you were away)
	_queue_badge = Label.new()
	_queue_badge.position = Vector2(20.0, 56.0)
	_queue_badge.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_queue_badge.add_theme_font_size_override("font_size", 14)
	_queue_badge.visible = false
	add_child(_queue_badge)

	# Look Left / Look Right buttons
	_btn_look_left = Button.new()
	_btn_look_left.text = "<\nA"
	_btn_look_left.position = Vector2(14.0, 232.0)
	_btn_look_left.custom_minimum_size = Vector2(48.0, 82.0)
	UiTheme.style_button(_btn_look_left, Color(0.11, 0.16, 0.25, 0.92), UiTheme.COL_YELLOW, 16)
	_btn_look_left.pressed.connect(func() -> void: _set_view(maxi(0, view_index - 1)))
	add_child(_btn_look_left)

	_btn_look_right = Button.new()
	_btn_look_right.text = ">\nD"
	_btn_look_right.position = Vector2(VIEW_WIDTH - 62.0, 232.0)
	_btn_look_right.custom_minimum_size = Vector2(48.0, 82.0)
	UiTheme.style_button(_btn_look_right, Color(0.11, 0.16, 0.25, 0.92), UiTheme.COL_YELLOW, 16)
	_btn_look_right.pressed.connect(func() -> void: _set_view(mini(2, view_index + 1)))
	add_child(_btn_look_right)

	# Greet prompt button (appears over podium front when shopper arrives)
	_btn_greet = Button.new()
	_btn_greet.text = "\"What brings you in today?\"  [Space]"
	_btn_greet.position = Vector2(VIEW_WIDTH * 0.5 - 195.0, VIEW_HEIGHT - 130.0)
	_btn_greet.custom_minimum_size = Vector2(390.0, 52.0)
	UiTheme.style_button(_btn_greet, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 18)
	_btn_greet.visible = false
	_btn_greet.pressed.connect(_on_greet_pressed)
	add_child(_btn_greet)

	# Reusable JRPG DialogueBox + embedded controls
	_dialogue_box = DialogueBoxScript.new()
	_dialogue_box.visible = false
	add_child(_dialogue_box)

	_btn_script_next = Button.new()
	_btn_script_next.text = "Continue  [Space]  ▸"
	_btn_script_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_script_next.custom_minimum_size = Vector2(0.0, 42.0)
	_btn_script_next.visible = false
	UiTheme.style_button(_btn_script_next, Color("#173663"), UiTheme.COL_YELLOW, 14)
	_btn_script_next.pressed.connect(_on_script_next_pressed)
	_dialogue_box.actions_container.add_child(_btn_script_next)

	_btn_ask_walkie = Button.new()
	_btn_ask_walkie.text = "[Ask Floor on Walkie]"
	_btn_ask_walkie.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ask_walkie.custom_minimum_size = Vector2(0.0, 42.0)
	_btn_ask_walkie.visible = false
	UiTheme.style_button(_btn_ask_walkie, Color("#1B4D4A"), UiTheme.COL_YELLOW, 14)
	_btn_ask_walkie.pressed.connect(_on_ask_walkie_pressed)
	_dialogue_box.actions_container.add_child(_btn_ask_walkie)

	_walkie_hint_label = Label.new()
	_walkie_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_walkie_hint_label.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	_walkie_hint_label.add_theme_font_size_override("font_size", 13)
	_walkie_hint_label.visible = false
	_dialogue_box.actions_container.add_child(_walkie_hint_label)

	_btn_just_looking = Button.new()
	_btn_just_looking.text = "Say: \"No problem, holler if you need anything!\""
	_btn_just_looking.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_just_looking.custom_minimum_size = Vector2(0.0, 46.0)
	_btn_just_looking.visible = false
	UiTheme.style_button(_btn_just_looking, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 15)
	_btn_just_looking.pressed.connect(_on_just_looking_pressed)
	_dialogue_box.actions_container.add_child(_btn_just_looking)

	_dept_grid = GridContainer.new()
	_dept_grid.columns = 5
	_dept_grid.add_theme_constant_override("h_separation", 6)
	_dept_grid.add_theme_constant_override("v_separation", 6)
	_dialogue_box.actions_container.add_child(_dept_grid)

	_dept_buttons.clear()
	for dept in ShiftState.departments:
		var dept_name: String = str(dept)
		var b: Button = Button.new()
		b.text = dept_name
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 38.0)
		UiTheme.style_button(b, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 13)
		b.pressed.connect(_on_department_selected.bind(dept_name))
		_dept_grid.add_child(b)
		_dept_buttons[dept_name] = b

	_temptation_row = HBoxContainer.new()
	_temptation_row.add_theme_constant_override("separation", 10)
	_dialogue_box.actions_container.add_child(_temptation_row)

	_btn_fetch_self = Button.new()
	_btn_fetch_self.text = "\"Wait here, I'll leave the podium and grab it myself\" (Risky)"
	_btn_fetch_self.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fetch_self.custom_minimum_size = Vector2(0.0, 36.0)
	UiTheme.style_button(_btn_fetch_self, Color("#4D3518"), UiTheme.COL_YELLOW, 13)
	_btn_fetch_self.pressed.connect(_on_fetch_self_pressed)
	_temptation_row.add_child(_btn_fetch_self)

	_btn_deliver_item = Button.new()
	_btn_deliver_item.text = "Hand over item to waiting customer!"
	_btn_deliver_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_deliver_item.custom_minimum_size = Vector2(0.0, 42.0)
	UiTheme.style_button(_btn_deliver_item, UiTheme.COL_GREEN, UiTheme.COL_BORDER, 15)
	_btn_deliver_item.visible = false
	_btn_deliver_item.pressed.connect(_on_deliver_item_pressed)
	_dialogue_box.actions_container.add_child(_btn_deliver_item)

	_dialogue_box.pin_bottom(28.0, VIEW_HEIGHT - 68.0, VIEW_WIDTH - 56.0, 198.0)

	# Persistent bottom bar: Always-visible "LEAVE DESK" button (locked during Days 1-2 training)
	var bottom_bar: HBoxContainer = HBoxContainer.new()
	bottom_bar.position = Vector2(20.0, VIEW_HEIGHT - 58.0)
	bottom_bar.size = Vector2(VIEW_WIDTH - 40.0, 46.0)
	bottom_bar.add_theme_constant_override("separation", 12)
	add_child(bottom_bar)

	_bottom_hint_label = Label.new()
	_bottom_hint_label.text = "[A / D] Look Left & Right   |   [Space] Greet / Continue   |   [Tab] Leave Desk"
	_bottom_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bottom_hint_label.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_bottom_hint_label.add_theme_font_size_override("font_size", 13)
	bottom_bar.add_child(_bottom_hint_label)

	_btn_leave_desk = Button.new()
	_btn_leave_desk.text = "LEAVE DESK (Walk Floor) [Tab]"
	_btn_leave_desk.custom_minimum_size = Vector2(276.0, 44.0)
	UiTheme.style_button(_btn_leave_desk, Color("#7A2828"), UiTheme.COL_YELLOW, 14)
	_btn_leave_desk.pressed.connect(func() -> void: ShiftState.enter_floor_mode("store_pickup"))
	bottom_bar.add_child(_btn_leave_desk)

	# --- DAY 3 SOLO SHIFT 1.8s TRANSPARENT TITLE CARD OVERLAY ---
	_day3_title_overlay = Control.new()
	_day3_title_overlay.position = Vector2.ZERO
	_day3_title_overlay.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_day3_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_day3_title_overlay.visible = false
	add_child(_day3_title_overlay)

	var d3_band: PanelContainer = PanelContainer.new()
	d3_band.position = Vector2(VIEW_WIDTH * 0.5 - 350.0, 172.0)
	d3_band.size = Vector2(700.0, 136.0)
	d3_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(d3_band, Color(0.05, 0.09, 0.16, 0.88), UiTheme.COL_YELLOW, 3, 16)
	_day3_title_overlay.add_child(d3_band)

	var d3_vb: VBoxContainer = VBoxContainer.new()
	d3_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	d3_vb.add_theme_constant_override("separation", 6)
	d3_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d3_band.add_child(d3_vb)

	_day3_title_main = Label.new()
	_day3_title_main.text = "WHAT BRINGS YOU IN TODAY?"
	_day3_title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day3_title_main.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_day3_title_main.add_theme_font_size_override("font_size", 28)
	d3_vb.add_child(_day3_title_main)

	_day3_title_sub = Label.new()
	_day3_title_sub.text = "Day 3 — Solo Shift  •  Store #0412"
	_day3_title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day3_title_sub.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_day3_title_sub.add_theme_font_size_override("font_size", 17)
	d3_vb.add_child(_day3_title_sub)


func _get_dale_sidekick_texture() -> Texture2D:
	var real_tex: Texture2D = ShiftState.safe_load_texture("res://assets/podium/dale_sidekick_overlay.png")
	if real_tex != null:
		return real_tex
	if _dale_fallback_tex != null:
		return _dale_fallback_tex
	# Crisp 260x380 pixel-art fallback of glasses-wearing Blue-Shirt Dale so he is ALWAYS visible even while importing
	var img: Image = Image.create(260, 380, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	# Hair & head
	img.fill_rect(Rect2i(96, 36, 68, 24), Color("#3B281E"))
	img.fill_rect(Rect2i(98, 58, 64, 58), Color("#F1C29B"))
	# Glasses
	img.fill_rect(Rect2i(104, 74, 22, 14), Color("#1E293B"))
	img.fill_rect(Rect2i(134, 74, 22, 14), Color("#1E293B"))
	img.fill_rect(Rect2i(126, 78, 8, 4), Color("#1E293B"))
	img.fill_rect(Rect2i(108, 78, 14, 6), Color("#BAE6FD"))
	img.fill_rect(Rect2i(138, 78, 14, 6), Color("#BAE6FD"))
	# Better Buy Blue Shirt + yellow nametag
	img.fill_rect(Rect2i(66, 120, 128, 168), Color("#1E4C8A"))
	img.fill_rect(Rect2i(142, 146, 26, 12), Color("#F7D02C"))
	# Khakis / dark slacks
	img.fill_rect(Rect2i(78, 288, 46, 92), Color("#1F2937"))
	img.fill_rect(Rect2i(136, 288, 46, 92), Color("#1F2937"))
	_dale_fallback_tex = ImageTexture.create_from_image(img)
	return _dale_fallback_tex


# ==============================================================================
# CAMPAIGN PHASE ORCHESTRATION ON THE PODIUM
# ==============================================================================

func _on_campaign_phase_changed(new_phase: String) -> void:
	if ShiftState.mode == "PODIUM":
		_configure_for_campaign_phase(new_phase)


func on_entered_podium() -> void:
	_set_view(1, true)
	_refresh_dynamic_visuals()

	if _configured_phase != ShiftState.campaign_phase:
		_configure_for_campaign_phase(ShiftState.campaign_phase)
		return

	# If player returned from a fetch mission with the item, restore that customer immediately
	if ShiftState.fetch_stage == "HAS_ITEM" and not ShiftState.fetch_customer.is_empty():
		_current_customer = ShiftState.fetch_customer
		_show_customer_at_podium(_current_customer)
		_customer_state = "TALKING"
		_hide_all_dialogue_actions()
		_btn_deliver_item.visible = true
		_btn_deliver_item.text = "Hand over %s" % ShiftState.fetch_item_name
		_dialogue_box.set_portrait_side("right")
		_show_customer_line(
			str(_current_customer.get("name", "Shopper")) + "  (Been waiting...)",
			"\"Whoa, you actually found the %s?! Half the blue shirts here won't even check the back.\"" % ShiftState.fetch_item_name
		)
		return

	if _flow_mode == "LIVE_SOLO" and _customer_state == "LULL" and ShiftState.waiting_at_door > 0:
		_state_timer = 0.6


func _configure_for_campaign_phase(phase_name: String) -> void:
	_configured_phase = phase_name
	_day3_anim_token += 1
	_stage.modulate = Color.WHITE
	_training_banner.visible = false
	_day3_title_overlay.visible = false
	_btn_greet.visible = false
	_dialogue_box.visible = false
	_customer_sprite.visible = false
	_customer_shadow.visible = false
	_customer_state = "IDLE"
	_pending_dale_praise = ""
	_walkie_asked_for_current = false
	_reset_dept_button_styles()
	_set_view(1, true)
	_refresh_dynamic_visuals()

	match phase_name:
		"DAY_1_SHADOW":
			_tutorial_queue = ShiftState.get_tutorial_pool("day1_dale_demo")
			_tutorial_idx = 0
			var s1: Dictionary = ShiftState.get_intro_scene_data("scene_1_1_day1_shadow_dale")
			var ibeats: Array = s1.get("intro_beats", []) if s1.get("intro_beats") is Array else []
			_start_scripted_beats(ibeats, "START_PAN_LESSON")

		"DAY_1_BREAK":
			_tutorial_queue = ShiftState.get_tutorial_pool("day1_break_solo")
			_tutorial_idx = 0
			var s2: Dictionary = ShiftState.get_intro_scene_data("scene_1_2_day1_dales_break")
			var bbeats: Array = s2.get("intro_beats", []) if s2.get("intro_beats") is Array else []
			_start_scripted_beats(bbeats, "START_GUIDED_QUEUE")

		"DAY_2_RHYTHM":
			_tutorial_queue = ShiftState.get_tutorial_pool("day2_training")
			_tutorial_idx = 0
			var s3: Dictionary = ShiftState.get_intro_scene_data("scene_1_3_day2_rhythm")
			var rbeats: Array = s3.get("intro_beats", []) if s3.get("intro_beats") is Array else []
			_start_scripted_beats(rbeats, "START_GUIDED_QUEUE")

		"DAY_1_SOLO_CLOSE", "DAY_2_SOLO_CLOSE":
			_flow_mode = "LIVE_SOLO"
			_customer_state = "LULL"
			_state_timer = 1.1

		"DAY_3_SOLO":
			if ShiftState.day3_opening_pending:
				_run_day3_opening_bell(_day3_anim_token)
			else:
				_flow_mode = "LIVE_SOLO"
				_customer_state = "LULL"
				_state_timer = 1.2

		_:
			_flow_mode = "IDLE"


func _hide_all_dialogue_actions() -> void:
	_btn_script_next.visible = false
	_btn_ask_walkie.visible = false
	_walkie_hint_label.visible = false
	_btn_just_looking.visible = false
	_dept_grid.visible = false
	_temptation_row.visible = false
	_btn_deliver_item.visible = false


func _reset_dept_button_styles() -> void:
	for k in _dept_buttons.keys():
		var b: Button = _dept_buttons[k] as Button
		UiTheme.style_button(b, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 13)


func _highlight_dept_button(target_dept: String) -> void:
	_reset_dept_button_styles()
	if _dept_buttons.has(target_dept):
		var b: Button = _dept_buttons[target_dept] as Button
		UiTheme.style_button(b, Color("#1D5E3A"), UiTheme.COL_YELLOW, 13)


# ==============================================================================
# SCRIPTED DIALOGUE SEQUENCES, PAN LESSON & DALE DEMO SHOPPERS
# ==============================================================================

func _start_scripted_beats(beats: Array, after_action: String) -> void:
	_flow_mode = "SCRIPTED_BEATS"
	_script_beats = beats
	_script_beat_idx = -1
	_script_after_action = after_action
	_customer_state = "IDLE"
	_btn_greet.visible = false
	_advance_script_beat()


func _advance_script_beat() -> void:
	_script_beat_idx += 1
	if _script_beat_idx >= _script_beats.size():
		_dialogue_box.visible = false
		_finish_scripted_sequence(_script_after_action)
		return

	var raw_b: Variant = _script_beats[_script_beat_idx]
	if not (raw_b is Dictionary):
		_advance_script_beat()
		return
	var beat: Dictionary = raw_b as Dictionary

	if beat.has("set_clock_minutes"):
		ShiftState.shift_minutes = int(beat.get("set_clock_minutes", ShiftState.shift_minutes))
		ShiftState.state_updated.emit()

	if beat.get("walkie_call") is Dictionary:
		var wc: Dictionary = beat.get("walkie_call") as Dictionary
		ShiftState.add_walkie(
			str(wc.get("sender", "CH 01")),
			str(wc.get("text", "")),
			str(wc.get("level", "normal"))
		)

	_hide_all_dialogue_actions()
	_btn_script_next.visible = true
	_btn_script_next.text = "Continue  [Space]  ▸"

	var side: String = str(beat.get("side", "left"))
	_dialogue_box.set_portrait_side(side)
	var speaker: String = str(beat.get("speaker", ""))
	var text: String = str(beat.get("text", ""))
	var ppath: String = str(beat.get("portrait", ""))
	var is_thought: bool = bool(beat.get("inner_thought", false))
	var voice_id: String = str(beat.get("voice", Sfx.voice_for_speaker(speaker)))
	var fb: String = _fallback_portrait_for_speaker(ppath, speaker)

	_dialogue_box.show_dialogue(speaker, text, ppath, voice_id, is_thought, fb)
	_dialogue_box.visible = (view_index == 1)
	_dialogue_box.refresh_layout()


func _fallback_portrait_for_speaker(ppath: String, speaker: String) -> String:
	var p: String = ppath.to_lower()
	var s: String = speaker.to_upper()
	if "player" in p or "YOU" in s or "THOUGHT" in s:
		return "res://assets/portraits/player_neutral.png"
	if "dale" in p or "DALE" in s:
		return "res://assets/portraits/dale_neutral.png"
	if "gm" in p or "mod" in p or "MANAGER" in s or "MOD" in s:
		return "res://assets/portraits/mod_neutral.png"
	return ""


func _finish_scripted_sequence(action: String) -> void:
	match action:
		"START_PAN_LESSON":
			_flow_mode = "PAN_LESSON"
			_pan_saw_left = false
			_pan_saw_right = false
			_update_pan_lesson_banner()
			_training_banner.visible = true

		"START_DEMO_SHOPPERS":
			_flow_mode = "DEMO_SHOPPER"
			_spawn_next_demo_shopper()

		"TO_DAY1_BREAK":
			ShiftState.start_day1_break()

		"START_GUIDED_QUEUE":
			_flow_mode = "GUIDED_TUTORIAL"
			_customer_state = "LULL"
			_state_timer = 0.75

		"TO_DAY1_SOLO_CLOSE":
			ShiftState.start_day1_solo_close()

		"AFTER_BROWSE_NOTE", "AFTER_DALE_PRAISE":
			_flow_mode = "GUIDED_TUTORIAL"
			_customer_state = "LULL"
			_state_timer = 0.85

		"TO_DAY2_OFFICE":
			ShiftState.start_day2_office_cutscene()

		"START_DAY3_TITLE_CARD":
			ShiftState.day3_opening_pending = false
			Sfx.set_crowd_level("light")
			_show_day3_title_card()
			_flow_mode = "LIVE_SOLO"
			_customer_state = "LULL"
			_state_timer = 1.6


func _update_pan_lesson_banner() -> void:
	var l_mark: String = "✓" if _pan_saw_left else " "
	var r_mark: String = "✓" if _pan_saw_right else " "
	_training_banner_label.text = "TRAINING STEP: Pan Left [< A] [%s]  &  Pan Right [D >] [%s] to inspect the front of house!" % [l_mark, r_mark]


func _check_pan_lesson_progress() -> void:
	if _flow_mode != "PAN_LESSON":
		return
	if view_index == 0:
		_pan_saw_left = true
	elif view_index == 2:
		_pan_saw_right = true
	_update_pan_lesson_banner()
	if _pan_saw_left and _pan_saw_right:
		_flow_mode = "IDLE"
		_training_banner.visible = false
		Sfx.play_confirm()
		if is_inside_tree():
			get_tree().create_timer(0.45).timeout.connect(func() -> void:
				if not is_inside_tree() or ShiftState.campaign_phase != "DAY_1_SHADOW":
					return
				_set_view(1, false)
				var s1: Dictionary = ShiftState.get_intro_scene_data("scene_1_1_day1_shadow_dale")
				var pbeats: Array = s1.get("post_pan_beats", []) if s1.get("post_pan_beats") is Array else []
				_start_scripted_beats(pbeats, "START_DEMO_SHOPPERS")
			)
		else:
			_set_view(1, true)
			var s1_now: Dictionary = ShiftState.get_intro_scene_data("scene_1_1_day1_shadow_dale")
			var pbeats_now: Array = s1_now.get("post_pan_beats", []) if s1_now.get("post_pan_beats") is Array else []
			_start_scripted_beats(pbeats_now, "START_DEMO_SHOPPERS")


func _spawn_next_demo_shopper() -> void:
	if _tutorial_idx >= _tutorial_queue.size():
		_customer_sprite.visible = false
		_customer_shadow.visible = false
		var s1: Dictionary = ShiftState.get_intro_scene_data("scene_1_1_day1_shadow_dale")
		var dbeats: Array = s1.get("post_demo_beats", []) if s1.get("post_demo_beats") is Array else []
		_start_scripted_beats(dbeats, "TO_DAY1_BREAK")
		return

	_set_view(1, false)
	_current_customer = (_tutorial_queue[_tutorial_idx] as Dictionary).duplicate(true)
	_show_customer_at_podium(_current_customer)
	_approach_t = 0.0
	_demo_substep = 0
	_customer_state = "APPROACHING"
	Sfx.play_door_chime()


func _present_demo_shopper_substep() -> void:
	_hide_all_dialogue_actions()
	_btn_script_next.visible = true
	var cname: String = str(_current_customer.get("name", "Shopper"))

	if _demo_substep == 0:
		# Dale ALWAYS greets first when the customer walks up!
		_btn_script_next.text = "Customer Replies  [Space]  ▸"
		_dialogue_box.set_portrait_side("right")
		_dialogue_box.show_dialogue(
			"DALE",
			"\"" + str(_current_customer.get("dale_opener", "Morning! What brings you in today?")) + "\"",
			"res://assets/portraits/dale_neutral.png",
			"dale",
			false,
			"res://assets/portraits/dale_neutral.png"
		)
	elif _demo_substep == 1:
		_btn_script_next.text = "Watch Dale Answer  [Space]  ▸"
		_dialogue_box.set_portrait_side("left")
		_dialogue_box.show_dialogue(
			cname,
			"\"" + str(_current_customer.get("greeting", "")) + "\"",
			"",
			Sfx.voice_for_speaker(cname),
			false
		)
	elif _demo_substep == 2:
		_btn_script_next.text = "Continue  [Space]  ▸"
		if _current_customer.has("dale_walkie_call"):
			ShiftState.add_walkie("DALE", str(_current_customer.get("dale_walkie_call", "")), "normal")
		if _current_customer.has("floor_walkie_reply"):
			ShiftState.add_walkie(
				str(_current_customer.get("floor_walkie_sender", "FLOOR")),
				str(_current_customer.get("floor_walkie_reply", "")),
				"normal"
			)
			Sfx.play_walkie_roger()
		_dialogue_box.set_portrait_side("right")
		_dialogue_box.show_dialogue(
			"DALE",
			"\"" + str(_current_customer.get("dale_callout", "")) + "\"",
			"res://assets/portraits/dale_grin.png",
			"dale",
			false,
			"res://assets/portraits/dale_neutral.png"
		)
	else:
		_btn_script_next.text = "Next Shopper  [Space]  ▸"
		_dialogue_box.set_portrait_side("left")
		_dialogue_box.show_dialogue(
			cname + "  [ROUTED BY DALE]",
			"\"" + str(_current_customer.get("reply", "Thanks!")) + "\"",
			"",
			Sfx.voice_for_speaker(cname),
			false
		)

	_dialogue_box.visible = (view_index == 1)
	_dialogue_box.refresh_layout()


func _on_script_next_pressed() -> void:
	if _dialogue_box.is_typing():
		_dialogue_box.finish_typing()
		return
	Sfx.play_click()
	if _flow_mode == "SCRIPTED_BEATS":
		_advance_script_beat()
	elif _flow_mode == "DEMO_SHOPPER":
		_demo_substep += 1
		if _demo_substep <= 3:
			_present_demo_shopper_substep()
		else:
			_dialogue_box.visible = false
			_customer_sprite.visible = false
			_customer_shadow.visible = false
			_tutorial_idx += 1
			_spawn_next_demo_shopper()


# ==============================================================================
# SCENE 2.1: DAY 3 OPENING BELL & TITLE OVERLAY
# ==============================================================================

func _run_day3_opening_bell(token: int) -> void:
	_flow_mode = "DAY3_OPENING_ANIM"
	_stage.modulate = Color(0.42, 0.46, 0.58, 1.0)
	_set_view(1, true)

	if not is_inside_tree():
		_stage.modulate = Color.WHITE
		ShiftState.shift_minutes = 600
		var s_imm: Dictionary = ShiftState.get_intro_scene_data("scene_2_1_day3_all_alone")
		var ob_imm: Array = s_imm.get("opening_beats", []) if s_imm.get("opening_beats") is Array else []
		_start_scripted_beats(ob_imm, "START_DAY3_TITLE_CARD")
		return

	# Beat 1 (0.55s): Overhead fluorescent bank relay THUNK -> full brightness + 10:00 AM + PA click
	get_tree().create_timer(0.55).timeout.connect(func() -> void:
		if not is_inside_tree() or token != _day3_anim_token:
			return
		Sfx.play_sfx("sfx_lights_relay", 0.01)
		_stage.modulate = Color.WHITE
		ShiftState.shift_minutes = 600
		Sfx.set_muzak_enabled(true, true, "day3_open")
		ShiftState.state_updated.emit()

		# Beat 2 (+0.55s): Front door deadbolt unlock + camera glances Right at empty Dale spot
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if not is_inside_tree() or token != _day3_anim_token:
				return
			Sfx.play_sfx("sfx_door_unlock", 0.01)
			_set_view(2, false)

			# Beat 3 (+0.95s): Return to Center & play Player breath + MOD walkie call
			get_tree().create_timer(0.95).timeout.connect(func() -> void:
				if not is_inside_tree() or token != _day3_anim_token:
					return
				_set_view(1, false)
				var s_d3: Dictionary = ShiftState.get_intro_scene_data("scene_2_1_day3_all_alone")
				var obeats: Array = s_d3.get("opening_beats", []) if s_d3.get("opening_beats") is Array else []
				_start_scripted_beats(obeats, "START_DAY3_TITLE_CARD")
			)
		)
	)


func _show_day3_title_card() -> void:
	_day3_title_overlay.visible = true
	_day3_title_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if not is_inside_tree():
		_day3_title_overlay.visible = false
		return
	var tw: Tween = create_tween()
	tw.tween_property(_day3_title_overlay, "modulate:a", 1.0, 0.30)
	tw.tween_interval(1.15)
	tw.tween_property(_day3_title_overlay, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		if _day3_title_overlay != null:
			_day3_title_overlay.visible = false
	)


# ==============================================================================
# DYNAMIC VISUALS, PANNING & INPUT
# ==============================================================================

func _refresh_dynamic_visuals() -> void:
	if _right_bg == null:
		return

	# Toggle Dale visibly standing beside the podium on Days 1 & 2!
	var show_dale: bool = ShiftState.dale_at_podium
	if _dale_center_sprite != null:
		_dale_center_sprite.texture = _get_dale_sidekick_texture()
		_dale_center_sprite.visible = show_dale
	if _dale_right_sprite != null:
		_dale_right_sprite.texture = _get_dale_sidekick_texture()
		_dale_right_sprite.visible = show_dale

	# Lock/Unlock Leave Desk & Side Walk buttons cleanly during Days 1 & 2 training
	var locked: bool = ShiftState.leave_desk_locked
	if _btn_leave_desk != null:
		_btn_leave_desk.disabled = locked
		if locked:
			_btn_leave_desk.text = "STAY AT PODIUM (Training)" if show_dale else "STAY AT PODIUM (Dale's Break)"
			_btn_leave_desk.tooltip_text = "Stick with Dale at the podium during training."
		else:
			_btn_leave_desk.text = "LEAVE DESK (Walk Floor) [Tab]"
			_btn_leave_desk.tooltip_text = ""

	if _btn_walk_floor_left != null:
		_btn_walk_floor_left.disabled = locked
		_btn_walk_floor_left.text = "Main Sales Floor (Stay at Podium)" if locked else "Walk onto Main Sales Floor ->"
	if _btn_walk_pickup != null:
		_btn_walk_pickup.disabled = locked
		_btn_walk_pickup.text = "Store Pickup & Tech Bench (Stay at Podium)" if locked else "Head Over to Store Pickup ->"

	if ShiftState.pickup_task_active:
		_right_bg.texture = _tex_pickup_busy
		_right_caption.text = LABEL_RIGHT_PICKUP
		_right_caption.add_theme_color_override("font_color", UiTheme.COL_RED)
		_btn_look_right.text = ">!\nD"
	else:
		_right_bg.texture = _tex_pickup_normal
		_right_caption.text = LABEL_RIGHT_CALM
		_right_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		_btn_look_right.text = ">\nD"

	_update_view_header_text()

	if ShiftState.waiting_at_door > 0:
		_queue_badge.text = "WAITING AT DOORS: %d shopper(s)" % ShiftState.waiting_at_door
		_queue_badge.visible = true
	else:
		_queue_badge.visible = false


func _update_view_header_text() -> void:
	if _view_label == null:
		return
	match view_index:
		0:
			_view_label.text = LABEL_LEFT
			_view_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		1:
			_view_label.text = LABEL_CENTER + ("  •  DALE AT STAND" if ShiftState.dale_at_podium else "")
			_view_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		2:
			if ShiftState.pickup_task_active:
				_view_label.text = LABEL_RIGHT_PICKUP
				_view_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
			else:
				_view_label.text = LABEL_RIGHT_CALM
				_view_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)


func _set_view(idx: int, instant: bool = false) -> void:
	view_index = clampi(idx, 0, 2)
	_target_pan_x = -float(view_index) * VIEW_WIDTH
	if instant:
		_pan_x = _target_pan_x
		_stage.position.x = _pan_x
	_btn_look_left.visible = view_index > 0
	_btn_look_right.visible = view_index < 2
	_update_view_header_text()

	var at_center: bool = (view_index == 1)
	if not at_center:
		_btn_greet.visible = false
		_dialogue_box.visible = false
	else:
		if _flow_mode in ["SCRIPTED_BEATS", "DEMO_SHOPPER"] and _btn_script_next.visible:
			_dialogue_box.visible = true
		elif _customer_state == "WAITING_GREET":
			_btn_greet.visible = true
		elif _customer_state == "TALKING" or _customer_state == "LEAVING":
			_dialogue_box.visible = true

	_check_pan_lesson_progress()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			match ke.keycode:
				KEY_A, KEY_LEFT:
					_set_view(view_index - 1)
				KEY_D, KEY_RIGHT:
					_set_view(view_index + 1)
				KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER:
					if view_index == 1:
						if _flow_mode in ["SCRIPTED_BEATS", "DEMO_SHOPPER"] and _dialogue_box.visible:
							_on_script_next_pressed()
							get_viewport().set_input_as_handled()
						elif _customer_state == "WAITING_GREET":
							_on_greet_pressed()
							get_viewport().set_input_as_handled()
				KEY_TAB:
					ShiftState.enter_floor_mode("store_pickup")


func _process(delta: float) -> void:
	if not visible:
		return
	_pan_x = lerpf(_pan_x, _target_pan_x, minf(1.0, delta * 11.0))
	_stage.position.x = _pan_x

	# Hide standing Dale backdrop only while Dale's own JRPG portrait card is actively displayed on the right
	if _dale_center_sprite != null:
		var dale_portrait_up: bool = false
		if _dialogue_box != null and _dialogue_box.visible and _dialogue_box.has_method("get_debug_snapshot"):
			var dsnap: Dictionary = _dialogue_box.call("get_debug_snapshot") as Dictionary
			var p_str: String = str(dsnap.get("portrait_path", ""))
			if p_str.find("dale_") != -1:
				dale_portrait_up = true
		_dale_center_sprite.visible = ShiftState.dale_at_podium and not dale_portrait_up

	match _customer_state:
		"LULL":
			if _flow_mode not in ["GUIDED_TUTORIAL", "LIVE_SOLO"]:
				return
			_state_timer -= delta
			if _state_timer <= 0.0:
				_spawn_next_customer()
		"APPROACHING":
			_approach_t += delta * 1.35
			var t: float = clampf(_approach_t, 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
			var scale_val: float = lerpf(0.46, 1.0, ease_t)
			var w: float = CUST_FULL_W * scale_val
			var h: float = CUST_FULL_H * scale_val
			var feet_y: float = lerpf(CUST_DOOR_FEET_Y, CUST_PODIUM_FEET_Y, ease_t)
			_customer_sprite.size = Vector2(w, h)
			_customer_sprite.position = Vector2(VIEW_WIDTH * 0.5 - w * 0.5 - (36.0 if ShiftState.dale_at_podium else 0.0), feet_y - h)
			_customer_shadow.size = Vector2(w * 0.54, 15.0 * scale_val)
			_customer_shadow.position = Vector2(_customer_sprite.position.x + w * 0.23, feet_y - 10.0 * scale_val)
			if t >= 1.0:
				if _flow_mode == "DEMO_SHOPPER":
					_customer_state = "TALKING"
					_present_demo_shopper_substep()
				else:
					_customer_state = "WAITING_GREET"
					if view_index == 1:
						_btn_greet.visible = true
		"LEAVING":
			_state_timer -= delta
			if _state_timer <= 0.0:
				_on_customer_finished_leaving()


# ==============================================================================
# GUIDED TUTORIAL & LIVE CUSTOMER SPAWNING, WALKIE ASK & ROUTING
# ==============================================================================

func _spawn_next_customer() -> void:
	_walkie_asked_for_current = false
	_pending_dale_praise = ""
	_reset_dept_button_styles()

	if _flow_mode == "GUIDED_TUTORIAL":
		if _tutorial_idx >= _tutorial_queue.size():
			_on_guided_queue_completed()
			return
		_current_customer = (_tutorial_queue[_tutorial_idx] as Dictionary).duplicate(true)
	else:
		_current_customer = ShiftState.get_next_customer()

	if _current_customer.is_empty():
		return
	_show_customer_at_podium(_current_customer)
	_approach_t = 0.0
	_customer_state = "APPROACHING"
	Sfx.play_door_chime()


func _on_guided_queue_completed() -> void:
	_customer_state = "IDLE"
	if ShiftState.campaign_phase == "DAY_1_BREAK":
		ShiftState.shift_minutes = 810 # 1:30 PM — Dale returns from break!
		ShiftState.dale_at_podium = true
		ShiftState.state_updated.emit()
		_refresh_dynamic_visuals()
		var s2: Dictionary = ShiftState.get_intro_scene_data("scene_1_2_day1_dales_break")
		var rbeats: Array = s2.get("return_beats", []) if s2.get("return_beats") is Array else []
		_start_scripted_beats(rbeats, "TO_DAY1_SOLO_CLOSE")
	elif ShiftState.campaign_phase == "DAY_2_RHYTHM":
		var s3: Dictionary = ShiftState.get_intro_scene_data("scene_1_3_day2_rhythm")
		var obeats: Array = s3.get("outro_beats", []) if s3.get("outro_beats") is Array else []
		_start_scripted_beats(obeats, "TO_DAY2_OFFICE")


func _show_customer_at_podium(cust: Dictionary) -> void:
	var primary_sprite: String = str(cust.get("podium_art", cust.get("sprite", "res://assets/podium/customers/confused_husband.png")))
	var fallback_sprite: String = str(cust.get("floor_sprite", cust.get("sprite", "res://assets/sprites/customer_cap.png")))
	var tex: Texture2D = ShiftState.safe_load_texture(primary_sprite, fallback_sprite)
	if tex == null:
		tex = ShiftState.safe_load_texture("res://assets/podium/customers/confused_husband.png", "res://assets/sprites/customer_cap.png")
	_customer_sprite.texture = tex
	_customer_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var x_shift: float = -36.0 if ShiftState.dale_at_podium else 0.0
	_customer_sprite.size = Vector2(CUST_FULL_W, CUST_FULL_H)
	_customer_sprite.position = Vector2(VIEW_WIDTH * 0.5 - CUST_FULL_W * 0.5 + x_shift, CUST_PODIUM_FEET_Y - CUST_FULL_H)
	_customer_sprite.visible = true
	_customer_shadow.size = Vector2(CUST_FULL_W * 0.54, 15.0)
	_customer_shadow.position = Vector2(_customer_sprite.position.x + CUST_FULL_W * 0.23, CUST_PODIUM_FEET_Y - 10.0)
	_customer_shadow.visible = true


func _show_customer_line(speaker_title: String, body_text: String) -> void:
	var portrait_path: String = str(_current_customer.get("portrait", ""))
	var speaker_name: String = str(_current_customer.get("name", "Shopper"))
	var voice_id: String = str(_current_customer.get("voice", Sfx.voice_for_speaker(speaker_name)))
	_dialogue_box.set_portrait_side("left")
	_dialogue_box.show_dialogue(speaker_title, body_text, portrait_path, voice_id, false)
	_dialogue_box.visible = (view_index == 1)
	_dialogue_box.refresh_layout()


func _on_greet_pressed() -> void:
	Sfx.play_click()
	_customer_state = "TALKING"
	_btn_greet.visible = false
	_hide_all_dialogue_actions()
	_reset_dept_button_styles()

	var ctype: String = str(_current_customer.get("type", ""))
	if ctype == "no_route_browse":
		_btn_just_looking.text = str(_current_customer.get("browse_button_label", "Say: \"No problem, holler if you need anything!\""))
		_btn_just_looking.visible = true
	else:
		_dept_grid.visible = true
		var q_label: String = str(_current_customer.get("walkie_query_label", ""))
		if not q_label.is_empty():
			_btn_ask_walkie.text = "[Ask Floor on Walkie: %s]" % q_label
			_btn_ask_walkie.disabled = false
			_btn_ask_walkie.visible = true
		elif not ShiftState.tutorial_safe_mode:
			_btn_ask_walkie.text = "[Ask Floor on Walkie: Department Check]"
			_btn_ask_walkie.disabled = false
			_btn_ask_walkie.visible = true

		_temptation_row.visible = (not ShiftState.tutorial_safe_mode) and (not ShiftState.leave_desk_locked)

	_show_customer_line(
		str(_current_customer.get("name", "Shopper")),
		"\"" + str(_current_customer.get("greeting", "...")) + "\""
	)


func _on_external_ptt_walkie_requested() -> void:
	if visible and _customer_state == "TALKING" and _btn_ask_walkie.visible and not _btn_ask_walkie.disabled:
		_on_ask_walkie_pressed()


func _on_ask_walkie_pressed() -> void:
	if _walkie_asked_for_current or _current_customer.is_empty():
		return
	_walkie_asked_for_current = true
	_btn_ask_walkie.disabled = true

	var target_dept: String = str(_current_customer.get("correct_department", "Computers"))
	var ask_line: String = str(_current_customer.get(
		"player_walkie_ask",
		"Host to floor — quick location check for a guest up at the front doors?"
	))
	var rep_sender: String = str(_current_customer.get("floor_walkie_reply_sender", target_dept.to_upper()))
	var rep_line: String = str(_current_customer.get(
		"floor_walkie_reply",
		"Send 'em over to %s — I'm finishing a Better Buy Card pitch right now!" % target_dept
	))

	ShiftState.add_walkie("HOST", ask_line, "normal")
	ShiftState.add_walkie(rep_sender, rep_line, "normal")
	Sfx.play_walkie_roger()

	_btn_ask_walkie.text = "Walkie Confirmed  •  %s" % target_dept
	_walkie_hint_label.text = "[CH 01 • %s]: \"%s\"" % [rep_sender, rep_line]
	_walkie_hint_label.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	_walkie_hint_label.visible = true
	_highlight_dept_button(target_dept)
	_dialogue_box.refresh_layout()


func _on_just_looking_pressed() -> void:
	Sfx.play_confirm()
	ShiftState.phase_routed_count += 1
	ShiftState.routed_correct += 1
	ShiftState.active_customer = {}
	ShiftState.state_updated.emit()

	var dale_note: String = str(_current_customer.get("dale_note", ""))
	var after_radio: String = str(_current_customer.get("radio_after_browse", ""))
	if not after_radio.is_empty():
		ShiftState.add_walkie(
			str(_current_customer.get("radio_after_browse_sender", "MOD")),
			after_radio,
			"warn"
		)

	if _flow_mode == "GUIDED_TUTORIAL":
		_tutorial_idx += 1
	_dialogue_box.visible = false
	_customer_sprite.visible = false
	_customer_shadow.visible = false
	_customer_state = "IDLE"

	if not dale_note.is_empty():
		var note_beats: Array = [
			{
				"speaker": "DALE",
				"portrait": "res://assets/portraits/dale_knowing.png",
				"side": "right",
				"voice": "dale",
				"text": "\"" + dale_note + "\""
			}
		]
		_start_scripted_beats(note_beats, "AFTER_BROWSE_NOTE")
	else:
		if _flow_mode == "LIVE_SOLO" and ShiftState.check_solo_phase_closing_ready():
			return
		_customer_state = "LULL"
		_state_timer = 0.8


func _on_department_selected(dept: String) -> void:
	var correct_dept: String = str(_current_customer.get("correct_department", ""))
	var is_right: bool = (dept == correct_dept)

	# During Days 1 & 2 guided training: gentle retry hint, zero CSAT loss!
	if _flow_mode == "GUIDED_TUTORIAL":
		if not is_right:
			Sfx.play_click()
			var hint_str: String = str(_current_customer.get(
				"gentle_retry_hint",
				"Hmm, key [Ask Floor on Walkie] to double-check which department stocks that — no rush!"
			))
			_walkie_hint_label.text = hint_str
			_walkie_hint_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
			_walkie_hint_label.visible = true
			_dialogue_box.refresh_layout()
			return

		Sfx.play_confirm()
		ShiftState.routed_correct += 1
		ShiftState.phase_routed_count += 1
		ShiftState.state_updated.emit()
		_pending_dale_praise = str(_current_customer.get("dale_correct", ""))
		_tutorial_idx += 1
		_hide_all_dialogue_actions()
		_show_customer_line(
			str(_current_customer.get("name", "Shopper")) + "  [CLEAN ROUTE!]",
			"\"" + str(_current_customer.get("correct_reply", "Awesome, thank you!")) + "\""
		)
		_customer_state = "LEAVING"
		_state_timer = 1.6
		return

	# Live Solo Shift (Day 1 Close, Day 2 Close, Day 3 Solo)
	ShiftState.record_route_result(is_right, _current_customer)
	_hide_all_dialogue_actions()
	var reply_key: String = "correct_reply" if is_right else "wrong_reply"
	var tag: String = "  [ROUTED!]" if is_right else "  [MISROUTED]"
	_show_customer_line(
		str(_current_customer.get("name", "Shopper")) + tag,
		"\"" + str(_current_customer.get(reply_key, "Okay.")) + "\""
	)
	_customer_state = "LEAVING"
	_state_timer = 2.2


func _on_customer_finished_leaving() -> void:
	_customer_sprite.visible = false
	_customer_shadow.visible = false
	_dialogue_box.visible = false

	if _flow_mode == "GUIDED_TUTORIAL" and not _pending_dale_praise.is_empty():
		var praise: String = _pending_dale_praise
		_pending_dale_praise = ""
		var pbeats: Array = [
			{
				"speaker": "DALE",
				"portrait": "res://assets/portraits/dale_grin.png",
				"side": "right",
				"voice": "dale",
				"text": "\"" + praise + "\""
			}
		]
		_start_scripted_beats(pbeats, "AFTER_DALE_PRAISE")
		return

	if _flow_mode == "LIVE_SOLO":
		if ShiftState.check_solo_phase_closing_ready():
			_customer_state = "IDLE"
			return

	_customer_state = "LULL"
	if _flow_mode == "GUIDED_TUTORIAL":
		_state_timer = 0.85
	else:
		_state_timer = 1.0 if ShiftState.waiting_at_door > 0 else randf_range(2.2, 3.6)


func _on_fetch_self_pressed() -> void:
	if ShiftState.leave_desk_locked:
		return
	var cust: Dictionary = _current_customer
	_dialogue_box.visible = false
	_customer_sprite.visible = false
	_customer_shadow.visible = false
	_customer_state = "LULL"
	_state_timer = 2.0
	ShiftState.start_fetch_mission(cust)


func _on_deliver_item_pressed() -> void:
	ShiftState.complete_fetch_at_podium()
	_hide_all_dialogue_actions()
	_show_customer_line(
		str(_current_customer.get("name", "Shopper")) + "  [DELIVERED!]",
		"\"You're an actual lifesaver! Tell your manager you're the only one in here who knows what they're doing!\""
	)
	_customer_state = "LEAVING"
	_state_timer = 2.2
