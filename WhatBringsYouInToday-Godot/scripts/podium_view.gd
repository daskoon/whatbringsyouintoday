extends Control

const VIEW_WIDTH: float = 960.0
const VIEW_HEIGHT: float = 656.0

var view_index: int = 1 # 0 = Left (Store Floor), 1 = Center (Front Doors), 2 = Right (Store Pickup)
var _pan_x: float = -VIEW_WIDTH
var _target_pan_x: float = -VIEW_WIDTH

var _stage: Control
var _left_bg: TextureRect
var _center_bg: TextureRect
var _right_bg: TextureRect
var _right_caption: Label
var _left_caption: Label

var _customer_sprite: TextureRect
var _customer_shadow: ColorRect
var _current_customer: Dictionary = {}
var _customer_state: String = "LULL" # "LULL", "APPROACHING", "WAITING_GREET", "TALKING", "LEAVING"
var _state_timer: float = 1.6
var _approach_t: float = 0.0

# Overlay controls
var _btn_look_left: Button
var _btn_look_right: Button
var _view_label: Label
var _queue_badge: Label
var _btn_greet: Button
var _btn_leave_desk: Button

# Dialogue & Routing panel
var _dialog_panel: PanelContainer
var _speaker_label: Label
var _dialog_text: Label
var _actions_box: VBoxContainer
var _dept_grid: GridContainer
var _btn_fetch_self: Button
var _btn_deliver_item: Button

var _tex_pickup_normal: Texture2D
var _tex_pickup_karen: Texture2D

func _ready() -> void:
	clip_contents = true
	_tex_pickup_normal = load("res://assets/rooms/store_pickup.png")
	_tex_pickup_karen = load("res://assets/rooms/store_pickup_karen.png")
	_build_ui()
	ShiftState.task_updated.connect(_refresh_dynamic_visuals)
	ShiftState.state_updated.connect(_refresh_dynamic_visuals)
	_refresh_dynamic_visuals()
	_set_view(1, true)

func _build_ui() -> void:
	# 3-panel panoramic stage (Left | Center | Right)
	_stage = Control.new()
	_stage.size = Vector2(VIEW_WIDTH * 3.0, VIEW_HEIGHT)
	add_child(_stage)

	# --- LEFT PANEL (0): Glancing down the main store floor ---
	var left_panel := Control.new()
	left_panel.position = Vector2(0, 0)
	left_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(left_panel)

	_left_bg = TextureRect.new()
	_left_bg.texture = load("res://assets/rooms/computers.png")
	_left_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_left_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_left_bg.modulate = Color(0.72, 0.78, 0.88, 1.0)
	left_panel.add_child(_left_bg)

	var left_banner := PanelContainer.new()
	left_banner.position = Vector2(24, 56)
	UiTheme.style_panel(left_banner, Color(0.08, 0.11, 0.17, 0.9), UiTheme.COL_BLUE, 3, 10)
	left_panel.add_child(left_banner)
	_left_caption = Label.new()
	_left_caption.text = "MAIN FLOOR AISLES  (Portable Audio / Computers / Home Theater)"
	_left_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_left_caption.add_theme_font_size_override("font_size", 15)
	left_banner.add_child(_left_caption)

	var btn_walk_floor_left := Button.new()
	btn_walk_floor_left.text = "Walk onto Main Floor ->"
	btn_walk_floor_left.position = Vector2(VIEW_WIDTH * 0.5 - 130, VIEW_HEIGHT * 0.5 - 24)
	btn_walk_floor_left.custom_minimum_size = Vector2(260, 48)
	UiTheme.style_button(btn_walk_floor_left, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 16)
	btn_walk_floor_left.pressed.connect(func(): ShiftState.enter_floor_mode("portable_audio"))
	left_panel.add_child(btn_walk_floor_left)

	# --- CENTER PANEL (1): Real 1st-person Host Podium looking at ENTER doors ---
	var center_panel := Control.new()
	center_panel.position = Vector2(VIEW_WIDTH, 0)
	center_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(center_panel)

	_center_bg = TextureRect.new()
	_center_bg.texture = load("res://assets/podium/front_doors_pov.png")
	_center_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_center_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_center_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	center_panel.add_child(_center_bg)

	# Subtle dark vignette at very bottom so bottom controls read crisply over the podium wood
	var podium_shade := ColorRect.new()
	podium_shade.color = Color(0.05, 0.06, 0.09, 0.45)
	podium_shade.position = Vector2(0, VIEW_HEIGHT - 86)
	podium_shade.size = Vector2(VIEW_WIDTH, 86)
	center_panel.add_child(podium_shade)

	# Customer standing at the front doors / podium
	_customer_shadow = ColorRect.new()
	_customer_shadow.color = Color(0, 0, 0, 0.45)
	_customer_shadow.size = Vector2(90, 16)
	_customer_shadow.visible = false
	center_panel.add_child(_customer_shadow)

	_customer_sprite = TextureRect.new()
	_customer_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_customer_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_customer_sprite.size = Vector2(180, 260)
	_customer_sprite.visible = false
	center_panel.add_child(_customer_sprite)

	# --- RIGHT PANEL (2): Glancing over at Store Pickup & Checkout ---
	var right_panel := Control.new()
	right_panel.position = Vector2(VIEW_WIDTH * 2.0, 0)
	right_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(right_panel)

	_right_bg = TextureRect.new()
	_right_bg.texture = _tex_pickup_normal
	_right_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_right_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_right_bg.modulate = Color(0.84, 0.86, 0.92, 1.0)
	right_panel.add_child(_right_bg)

	var right_banner := PanelContainer.new()
	right_banner.position = Vector2(24, 56)
	UiTheme.style_panel(right_banner, Color(0.08, 0.11, 0.17, 0.9), UiTheme.COL_BLUE, 3, 10)
	right_panel.add_child(right_banner)
	_right_caption = Label.new()
	_right_caption.text = "STORE PICKUP & CHECKOUT  (Looking calm for now)"
	_right_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_right_caption.add_theme_font_size_override("font_size", 15)
	right_banner.add_child(_right_caption)

	var btn_walk_pickup := Button.new()
	btn_walk_pickup.text = "Head Over to Store Pickup ->"
	btn_walk_pickup.position = Vector2(VIEW_WIDTH * 0.5 - 140, VIEW_HEIGHT * 0.5 - 24)
	btn_walk_pickup.custom_minimum_size = Vector2(280, 48)
	UiTheme.style_button(btn_walk_pickup, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 16)
	btn_walk_pickup.pressed.connect(func(): ShiftState.enter_floor_mode("store_pickup"))
	right_panel.add_child(btn_walk_pickup)

	# --- FIXED 1ST-PERSON HUD OVERLAY ---
	# Top-center view indicator
	var view_pill := PanelContainer.new()
	view_pill.position = Vector2(VIEW_WIDTH * 0.5 - 145, 12)
	view_pill.custom_minimum_size = Vector2(290, 34)
	UiTheme.style_panel(view_pill, Color(0.07, 0.10, 0.16, 0.88), UiTheme.COL_BORDER, 2, 6)
	add_child(view_pill)
	_view_label = Label.new()
	_view_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_view_label.add_theme_font_size_override("font_size", 14)
	view_pill.add_child(_view_label)

	# Waiting queue badge (shows if people piled up while you were away)
	_queue_badge = Label.new()
	_queue_badge.position = Vector2(20, 56)
	_queue_badge.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_queue_badge.add_theme_font_size_override("font_size", 14)
	_queue_badge.visible = false
	add_child(_queue_badge)

	# Look Left / Look Right buttons
	_btn_look_left = Button.new()
	_btn_look_left.text = "<\nA"
	_btn_look_left.position = Vector2(14, VIEW_HEIGHT * 0.44)
	_btn_look_left.custom_minimum_size = Vector2(48, 86)
	UiTheme.style_button(_btn_look_left, Color(0.11, 0.16, 0.25, 0.92), UiTheme.COL_YELLOW, 16)
	_btn_look_left.pressed.connect(func(): _set_view(maxi(0, view_index - 1)))
	add_child(_btn_look_left)

	_btn_look_right = Button.new()
	_btn_look_right.text = ">\nD"
	_btn_look_right.position = Vector2(VIEW_WIDTH - 62, VIEW_HEIGHT * 0.44)
	_btn_look_right.custom_minimum_size = Vector2(48, 86)
	UiTheme.style_button(_btn_look_right, Color(0.11, 0.16, 0.25, 0.92), UiTheme.COL_YELLOW, 16)
	_btn_look_right.pressed.connect(func(): _set_view(mini(2, view_index + 1)))
	add_child(_btn_look_right)

	# Greet prompt button (appears when shopper is at podium)
	_btn_greet = Button.new()
	_btn_greet.text = "\"What brings you in today?\"  [Space]"
	_btn_greet.position = Vector2(VIEW_WIDTH * 0.5 - 190, VIEW_HEIGHT - 165)
	_btn_greet.custom_minimum_size = Vector2(380, 54)
	UiTheme.style_button(_btn_greet, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 18)
	_btn_greet.visible = false
	_btn_greet.pressed.connect(_on_greet_pressed)
	add_child(_btn_greet)

	# Dialogue + Routing panel
	_dialog_panel = PanelContainer.new()
	_dialog_panel.position = Vector2(76, VIEW_HEIGHT - 290)
	_dialog_panel.custom_minimum_size = Vector2(VIEW_WIDTH - 152, 204)
	UiTheme.style_panel(_dialog_panel, Color(0.09, 0.12, 0.18, 0.96), UiTheme.COL_BLUE, 3, 14)
	_dialog_panel.visible = false
	add_child(_dialog_panel)

	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 8)
	_dialog_panel.add_child(dbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_speaker_label.add_theme_font_size_override("font_size", 16)
	dbox.add_child(_speaker_label)

	_dialog_text = Label.new()
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_dialog_text.add_theme_font_size_override("font_size", 15)
	_dialog_text.custom_minimum_size = Vector2(0, 52)
	dbox.add_child(_dialog_text)

	_actions_box = VBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 6)
	dbox.add_child(_actions_box)

	_dept_grid = GridContainer.new()
	_dept_grid.columns = 5
	_dept_grid.add_theme_constant_override("h_separation", 8)
	_dept_grid.add_theme_constant_override("v_separation", 6)
	_actions_box.add_child(_dept_grid)

	for dept in ShiftState.departments:
		var b := Button.new()
		b.text = str(dept)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		UiTheme.style_button(b, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 13)
		b.pressed.connect(_on_department_selected.bind(str(dept)))
		_dept_grid.add_child(b)

	var temptation_row := HBoxContainer.new()
	temptation_row.add_theme_constant_override("separation", 10)
	_actions_box.add_child(temptation_row)

	_btn_fetch_self = Button.new()
	_btn_fetch_self.text = "\"Wait here, I'll leave the desk and grab it myself\" (Risky)"
	_btn_fetch_self.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fetch_self.custom_minimum_size = Vector2(0, 36)
	UiTheme.style_button(_btn_fetch_self, Color("#4D3518"), UiTheme.COL_YELLOW, 13)
	_btn_fetch_self.pressed.connect(_on_fetch_self_pressed)
	temptation_row.add_child(_btn_fetch_self)

	_btn_deliver_item = Button.new()
	_btn_deliver_item.text = "Hand over item to waiting customer!"
	_btn_deliver_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_deliver_item.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(_btn_deliver_item, UiTheme.COL_GREEN, UiTheme.COL_BORDER, 15)
	_btn_deliver_item.visible = false
	_btn_deliver_item.pressed.connect(_on_deliver_item_pressed)
	_actions_box.add_child(_btn_deliver_item)

	# Persistent bottom bar: Always-available "LEAVE DESK" button
	var bottom_bar := HBoxContainer.new()
	bottom_bar.position = Vector2(20, VIEW_HEIGHT - 64)
	bottom_bar.size = Vector2(VIEW_WIDTH - 40, 48)
	bottom_bar.add_theme_constant_override("separation", 12)
	add_child(bottom_bar)

	var hint := Label.new()
	hint.text = "[A / D] Look Left & Right   |   [Space] Greet   |   [Tab] Leave Desk"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	hint.add_theme_font_size_override("font_size", 13)
	bottom_bar.add_child(hint)

	_btn_leave_desk = Button.new()
	_btn_leave_desk.text = "LEAVE DESK (Walk Floor) [Tab]"
	_btn_leave_desk.custom_minimum_size = Vector2(270, 44)
	UiTheme.style_button(_btn_leave_desk, Color("#7A2828"), UiTheme.COL_YELLOW, 14)
	_btn_leave_desk.pressed.connect(func(): ShiftState.enter_floor_mode("store_pickup"))
	bottom_bar.add_child(_btn_leave_desk)

func on_entered_podium() -> void:
	_set_view(1, true)
	_refresh_dynamic_visuals()
	# If player returned from a fetch mission with the item, restore that customer immediately
	if ShiftState.fetch_stage == "HAS_ITEM" and not ShiftState.fetch_customer.is_empty():
		_current_customer = ShiftState.fetch_customer
		_show_customer_at_podium(_current_customer)
		_customer_state = "TALKING"
		_btn_greet.visible = false
		_dialog_panel.visible = true
		_speaker_label.text = _current_customer.get("name", "Shopper") + "  (Been waiting...)"
		_dialog_text.text = "\"Whoa, you actually found the %s?! I thought you quit and walked out the back.\"" % ShiftState.fetch_item_name
		_dept_grid.visible = false
		_btn_fetch_self.visible = false
		_btn_deliver_item.visible = true
		_btn_deliver_item.text = "Hand over %s" % ShiftState.fetch_item_name
		return
	# If people piled up while away, bring the next one in faster
	if _customer_state == "LULL" and ShiftState.waiting_at_door > 0:
		_state_timer = 0.6

func _refresh_dynamic_visuals() -> void:
	if _right_bg == null:
		return
	if ShiftState.pickup_task_active:
		_right_bg.texture = _tex_pickup_karen
		_right_caption.text = "STORE PICKUP  —  KAREN IS GLARING AT THE COUNTER (MOD asked for cover!)"
		_right_caption.add_theme_color_override("font_color", UiTheme.COL_RED)
		_btn_look_right.text = ">!\nD"
	else:
		_right_bg.texture = _tex_pickup_normal
		_right_caption.text = "STORE PICKUP & CHECKOUT  (Looking calm for now)"
		_right_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		_btn_look_right.text = ">\nD"

	if ShiftState.waiting_at_door > 0:
		_queue_badge.text = "WAITING AT DOORS: %d shopper(s)" % ShiftState.waiting_at_door
		_queue_badge.visible = true
	else:
		_queue_badge.visible = false

func _set_view(idx: int, instant: bool = false) -> void:
	view_index = clampi(idx, 0, 2)
	_target_pan_x = -float(view_index) * VIEW_WIDTH
	if instant:
		_pan_x = _target_pan_x
		_stage.position.x = _pan_x
	_btn_look_left.visible = view_index > 0
	_btn_look_right.visible = view_index < 2
	match view_index:
		0:
			_view_label.text = "LOOKING LEFT: MAIN STORE FLOOR"
		1:
			_view_label.text = "CENTER: FRONT DOORS & HOST PODIUM"
		2:
			_view_label.text = "LOOKING RIGHT: STORE PICKUP"
	# Only show podium greeting/dialogue when facing Center
	var at_center := (view_index == 1)
	if not at_center:
		_btn_greet.visible = false
		_dialog_panel.visible = false
	else:
		if _customer_state == "WAITING_GREET":
			_btn_greet.visible = true
		elif _customer_state == "TALKING":
			_dialog_panel.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_A, KEY_LEFT:
				_set_view(view_index - 1)
			KEY_D, KEY_RIGHT:
				_set_view(view_index + 1)
			KEY_SPACE, KEY_E:
				if view_index == 1 and _customer_state == "WAITING_GREET":
					_on_greet_pressed()
			KEY_TAB:
				ShiftState.enter_floor_mode("store_pickup")

func _process(delta: float) -> void:
	if not visible:
		return
	# Smooth camera pan
	_pan_x = lerpf(_pan_x, _target_pan_x, minf(1.0, delta * 11.0))
	_stage.position.x = _pan_x

	# Shopper arrival pacing
	match _customer_state:
		"LULL":
			_state_timer -= delta
			if _state_timer <= 0.0:
				_spawn_next_customer()
		"APPROACHING":
			_approach_t += delta * 1.15
			var t := clampf(_approach_t, 0.0, 1.0)
			var ease_t := 1.0 - pow(1.0 - t, 3.0)
			var scale_val := lerpf(0.45, 1.0, ease_t)
			var w := 170.0 * scale_val
			var h := 250.0 * scale_val
			_customer_sprite.size = Vector2(w, h)
			_customer_sprite.position = Vector2(VIEW_WIDTH * 0.5 - w * 0.5, lerpf(210.0, 225.0, ease_t))
			_customer_shadow.size = Vector2(w * 0.6, 14.0 * scale_val)
			_customer_shadow.position = Vector2(VIEW_WIDTH * 0.5 - (w * 0.3), _customer_sprite.position.y + h - 8.0)
			if t >= 1.0:
				_customer_state = "WAITING_GREET"
				if view_index == 1:
					_btn_greet.visible = true
		"LEAVING":
			_state_timer -= delta
			if _state_timer <= 0.0:
				_customer_sprite.visible = false
				_customer_shadow.visible = false
				_dialog_panel.visible = false
				_customer_state = "LULL"
				# Natural retail breathing room (shorter if people are queued up)
				_state_timer = 1.0 if ShiftState.waiting_at_door > 0 else randf_range(2.8, 4.5)

func _spawn_next_customer() -> void:
	_current_customer = ShiftState.get_next_customer()
	if _current_customer.is_empty():
		return
	_show_customer_at_podium(_current_customer)
	_approach_t = 0.0
	_customer_state = "APPROACHING"
	Sfx.play_door_chime()

func _show_customer_at_podium(cust: Dictionary) -> void:
	var tex_path: String = cust.get("sprite", "res://assets/sprites/customer_cap.png")
	_customer_sprite.texture = load(tex_path)
	_customer_sprite.size = Vector2(170, 250)
	_customer_sprite.position = Vector2(VIEW_WIDTH * 0.5 - 85, 225)
	_customer_sprite.visible = true
	_customer_shadow.size = Vector2(102, 14)
	_customer_shadow.position = Vector2(VIEW_WIDTH * 0.5 - 51, 467)
	_customer_shadow.visible = true

func _on_greet_pressed() -> void:
	Sfx.play_click()
	_customer_state = "TALKING"
	_btn_greet.visible = false
	_dialog_panel.visible = true
	_speaker_label.text = _current_customer.get("name", "Shopper")
	_dialog_text.text = "\"" + _current_customer.get("greeting", "...") + "\""
	_dept_grid.visible = true
	_btn_fetch_self.visible = true
	_btn_deliver_item.visible = false

func _on_department_selected(dept: String) -> void:
	var correct_dept: String = _current_customer.get("correct_department", "")
	var is_right: bool = (dept == correct_dept)
	ShiftState.record_route_result(is_right, _current_customer)
	_dept_grid.visible = false
	_btn_fetch_self.visible = false
	_dialog_text.text = "\"" + _current_customer.get("correct_reply" if is_right else "wrong_reply", "Okay.") + "\""
	_speaker_label.text = _current_customer.get("name", "Shopper") + ("  [ROUTED!]" if is_right else "  [MISROUTED]")
	_customer_state = "LEAVING"
	_state_timer = 2.0

func _on_fetch_self_pressed() -> void:
	var cust := _current_customer
	_dialog_panel.visible = false
	_customer_sprite.visible = false
	_customer_shadow.visible = false
	_customer_state = "LULL"
	_state_timer = 2.0
	ShiftState.start_fetch_mission(cust)

func _on_deliver_item_pressed() -> void:
	ShiftState.complete_fetch_at_podium()
	_btn_deliver_item.visible = false
	_dialog_text.text = "\"You're a lifesaver! Five-star survey, I swear!\""
	_speaker_label.text = _current_customer.get("name", "Shopper") + "  [DELIVERED!]"
	_customer_state = "LEAVING"
	_state_timer = 2.0
