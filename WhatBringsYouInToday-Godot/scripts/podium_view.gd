extends Control

const DialogueBoxScript := preload("res://scripts/dialogue_box.gd")

const VIEW_WIDTH: float = 960.0
const VIEW_HEIGHT: float = 656.0
const CUST_FULL_W: float = 220.0
const CUST_FULL_H: float = 310.0
const CUST_DOOR_FEET_Y: float = 422.0
const CUST_PODIUM_FEET_Y: float = 534.0

const LABEL_LEFT := "LOOKING LEFT: MAIN SALES FLOOR  (Portable Audio / Computers / Home Theater)"
const LABEL_CENTER := "CENTER: FRONT DOORS & HOST PODIUM"
const LABEL_RIGHT_CALM := "LOOKING RIGHT: STORE PICKUP, CHECKOUT & TECH BENCH (~12 Waiting Chairs)"
const LABEL_RIGHT_PICKUP := "STORE PICKUP & TECH BENCH — FUMING REGULAR WAITING AT COUNTER (MOD asked for cover!)"

var view_index: int = 1 # 0 = Left (Main Sales Floor), 1 = Center (Front Doors), 2 = Right (Store Pickup & Tech Bench)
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

# Reusable JRPG DialogueBox + Department Routing controls
var _dialogue_box: Control
var _dept_grid: GridContainer
var _temptation_row: HBoxContainer
var _btn_fetch_self: Button
var _btn_deliver_item: Button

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
	_refresh_dynamic_visuals()
	_set_view(1, true)


func _build_ui() -> void:
	# 3-panel panoramic stage (Left | Center | Right)
	_stage = Control.new()
	_stage.size = Vector2(VIEW_WIDTH * 3.0, VIEW_HEIGHT)
	add_child(_stage)

	# --- LEFT PANEL (0): Glancing left down the Main Sales Floor ---
	var left_panel := Control.new()
	left_panel.position = Vector2(0, 0)
	left_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(left_panel)

	_left_bg = TextureRect.new()
	_left_bg.texture = ShiftState.safe_load_texture("res://assets/rooms/computers.png")
	_left_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_left_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_left_bg.modulate = Color(0.72, 0.78, 0.88, 1.0)
	left_panel.add_child(_left_bg)

	var left_banner := PanelContainer.new()
	left_banner.position = Vector2(24, 56)
	left_banner.visible = false
	UiTheme.style_panel(left_banner, Color(0.08, 0.11, 0.17, 0.9), UiTheme.COL_BLUE, 3, 10)
	left_panel.add_child(left_banner)
	_left_caption = Label.new()
	_left_caption.text = LABEL_LEFT
	_left_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_left_caption.add_theme_font_size_override("font_size", 14)
	left_banner.add_child(_left_caption)

	var btn_walk_floor_left := Button.new()
	btn_walk_floor_left.text = "Walk onto Main Sales Floor ->"
	btn_walk_floor_left.position = Vector2(VIEW_WIDTH * 0.5 - 140, VIEW_HEIGHT * 0.5 - 24)
	btn_walk_floor_left.custom_minimum_size = Vector2(280, 48)
	UiTheme.style_button(btn_walk_floor_left, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 16)
	btn_walk_floor_left.pressed.connect(func(): ShiftState.enter_floor_mode("portable_audio"))
	left_panel.add_child(btn_walk_floor_left)

	# --- CENTER PANEL (1): Real 1st-person Host Podium looking at ENTER doors ---
	var center_panel := Control.new()
	center_panel.position = Vector2(VIEW_WIDTH, 0)
	center_panel.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_stage.add_child(center_panel)

	_center_bg = TextureRect.new()
	_center_bg.texture = ShiftState.safe_load_texture("res://assets/podium/front_doors_pov.png")
	_center_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_center_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_center_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	center_panel.add_child(_center_bg)

	# Subtle dark vignette at very bottom so bottom controls read crisply over the podium wood
	var podium_shade := ColorRect.new()
	podium_shade.color = Color(0.05, 0.06, 0.09, 0.45)
	podium_shade.position = Vector2(0, VIEW_HEIGHT - 86)
	podium_shade.size = Vector2(VIEW_WIDTH, 86)
	podium_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_panel.add_child(podium_shade)

	# Customer standing on the front entrance carpet right in front of the wooden Host Podium
	_customer_shadow = ColorRect.new()
	_customer_shadow.color = Color(0, 0, 0, 0.45)
	_customer_shadow.size = Vector2(118, 15)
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

	# --- RIGHT PANEL (2): Glancing right at Store Pickup, Checkout & Tech Bench (~12 Waiting Chairs) ---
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
	right_banner.visible = false
	UiTheme.style_panel(right_banner, Color(0.08, 0.11, 0.17, 0.9), UiTheme.COL_BLUE, 3, 10)
	right_panel.add_child(right_banner)
	_right_caption = Label.new()
	_right_caption.text = LABEL_RIGHT_CALM
	_right_caption.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_right_caption.add_theme_font_size_override("font_size", 14)
	right_banner.add_child(_right_caption)

	var btn_walk_pickup := Button.new()
	btn_walk_pickup.text = "Head Over to Store Pickup ->"
	btn_walk_pickup.position = Vector2(VIEW_WIDTH * 0.5 - 140, VIEW_HEIGHT * 0.5 - 24)
	btn_walk_pickup.custom_minimum_size = Vector2(280, 48)
	UiTheme.style_button(btn_walk_pickup, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 16)
	btn_walk_pickup.pressed.connect(func(): ShiftState.enter_floor_mode("store_pickup"))
	right_panel.add_child(btn_walk_pickup)

	# --- FIXED 1ST-PERSON HUD OVERLAY ---
	# Auto-centered top view indicator pill
	var top_center := CenterContainer.new()
	top_center.position = Vector2(0, 10)
	top_center.size = Vector2(VIEW_WIDTH, 36)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_center)

	var view_pill := PanelContainer.new()
	view_pill.custom_minimum_size = Vector2(300, 34)
	view_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(view_pill, Color(0.07, 0.10, 0.16, 0.90), UiTheme.COL_BORDER, 2, 7)
	top_center.add_child(view_pill)

	_view_label = Label.new()
	_view_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_view_label.add_theme_font_size_override("font_size", 13)
	view_pill.add_child(_view_label)

	# Waiting queue badge (shows if people piled up while you were away)
	_queue_badge = Label.new()
	_queue_badge.position = Vector2(20, 56)
	_queue_badge.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_queue_badge.add_theme_font_size_override("font_size", 14)
	_queue_badge.visible = false
	add_child(_queue_badge)

	# Look Left / Look Right buttons (positioned cleanly above JRPG portrait overhang)
	_btn_look_left = Button.new()
	_btn_look_left.text = "<\nA"
	_btn_look_left.position = Vector2(14, 232)
	_btn_look_left.custom_minimum_size = Vector2(48, 82)
	UiTheme.style_button(_btn_look_left, Color(0.11, 0.16, 0.25, 0.92), UiTheme.COL_YELLOW, 16)
	_btn_look_left.pressed.connect(func(): _set_view(maxi(0, view_index - 1)))
	add_child(_btn_look_left)

	_btn_look_right = Button.new()
	_btn_look_right.text = ">\nD"
	_btn_look_right.position = Vector2(VIEW_WIDTH - 62, 232)
	_btn_look_right.custom_minimum_size = Vector2(48, 82)
	UiTheme.style_button(_btn_look_right, Color(0.11, 0.16, 0.25, 0.92), UiTheme.COL_YELLOW, 16)
	_btn_look_right.pressed.connect(func(): _set_view(mini(2, view_index + 1)))
	add_child(_btn_look_right)

	# Greet prompt button (appears over podium front when shopper arrives)
	_btn_greet = Button.new()
	_btn_greet.text = "\"What brings you in today?\"  [Space]"
	_btn_greet.position = Vector2(VIEW_WIDTH * 0.5 - 195, VIEW_HEIGHT - 130)
	_btn_greet.custom_minimum_size = Vector2(390, 52)
	UiTheme.style_button(_btn_greet, UiTheme.COL_BLUE, UiTheme.COL_YELLOW, 18)
	_btn_greet.visible = false
	_btn_greet.pressed.connect(_on_greet_pressed)
	add_child(_btn_greet)

	# Reusable JRPG DialogueBox + embedded department routing buttons
	_dialogue_box = DialogueBoxScript.new()
	_dialogue_box.visible = false
	add_child(_dialogue_box)

	_dept_grid = GridContainer.new()
	_dept_grid.columns = 5
	_dept_grid.add_theme_constant_override("h_separation", 6)
	_dept_grid.add_theme_constant_override("v_separation", 6)
	_dialogue_box.actions_container.add_child(_dept_grid)

	for dept in ShiftState.departments:
		var b := Button.new()
		b.text = str(dept)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		UiTheme.style_button(b, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 13)
		b.pressed.connect(_on_department_selected.bind(str(dept)))
		_dept_grid.add_child(b)

	_temptation_row = HBoxContainer.new()
	_temptation_row.add_theme_constant_override("separation", 10)
	_dialogue_box.actions_container.add_child(_temptation_row)

	_btn_fetch_self = Button.new()
	_btn_fetch_self.text = "\"Wait here, I'll leave the podium and grab it myself\" (Risky)"
	_btn_fetch_self.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fetch_self.custom_minimum_size = Vector2(0, 36)
	UiTheme.style_button(_btn_fetch_self, Color("#4D3518"), UiTheme.COL_YELLOW, 13)
	_btn_fetch_self.pressed.connect(_on_fetch_self_pressed)
	_temptation_row.add_child(_btn_fetch_self)

	_btn_deliver_item = Button.new()
	_btn_deliver_item.text = "Hand over item to waiting customer!"
	_btn_deliver_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_deliver_item.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(_btn_deliver_item, UiTheme.COL_GREEN, UiTheme.COL_BORDER, 15)
	_btn_deliver_item.visible = false
	_btn_deliver_item.pressed.connect(_on_deliver_item_pressed)
	_dialogue_box.actions_container.add_child(_btn_deliver_item)

	_dialogue_box.pin_bottom(28.0, VIEW_HEIGHT - 68.0, VIEW_WIDTH - 56.0, 208.0)

	# Persistent bottom bar: Always-available "LEAVE DESK" button
	var bottom_bar := HBoxContainer.new()
	bottom_bar.position = Vector2(20, VIEW_HEIGHT - 58)
	bottom_bar.size = Vector2(VIEW_WIDTH - 40, 46)
	bottom_bar.add_theme_constant_override("separation", 12)
	add_child(bottom_bar)

	var hint := Label.new()
	hint.text = "[A / D] Look Left & Right   |   [Space] Greet / Skip Text   |   [Tab] Leave Desk"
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
		_dept_grid.visible = false
		_temptation_row.visible = false
		_btn_deliver_item.visible = true
		_btn_deliver_item.text = "Hand over %s" % ShiftState.fetch_item_name
		_show_customer_line(
			str(_current_customer.get("name", "Shopper")) + "  (Been waiting...)",
			"\"Whoa, you actually found the %s?! Half the blue shirts here won't even check the back.\"" % ShiftState.fetch_item_name
		)
		return
	# If people piled up while away, bring the next one in faster
	if _customer_state == "LULL" and ShiftState.waiting_at_door > 0:
		_state_timer = 0.6


func _refresh_dynamic_visuals() -> void:
	if _right_bg == null:
		return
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
			_view_label.text = LABEL_CENTER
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

	# Only show podium greeting/dialogue when facing Center
	var at_center := (view_index == 1)
	if not at_center:
		_btn_greet.visible = false
		_dialogue_box.visible = false
	else:
		if _customer_state == "WAITING_GREET":
			_btn_greet.visible = true
		elif _customer_state == "TALKING" or _customer_state == "LEAVING":
			_dialogue_box.visible = true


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
					get_viewport().set_input_as_handled()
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
			var scale_val := lerpf(0.46, 1.0, ease_t)
			var w := CUST_FULL_W * scale_val
			var h := CUST_FULL_H * scale_val
			var feet_y := lerpf(CUST_DOOR_FEET_Y, CUST_PODIUM_FEET_Y, ease_t)
			_customer_sprite.size = Vector2(w, h)
			_customer_sprite.position = Vector2(VIEW_WIDTH * 0.5 - w * 0.5, feet_y - h)
			_customer_shadow.size = Vector2(w * 0.54, 15.0 * scale_val)
			_customer_shadow.position = Vector2(VIEW_WIDTH * 0.5 - w * 0.27, feet_y - 10.0 * scale_val)
			if t >= 1.0:
				_customer_state = "WAITING_GREET"
				if view_index == 1:
					_btn_greet.visible = true
		"LEAVING":
			_state_timer -= delta
			if _state_timer <= 0.0:
				_customer_sprite.visible = false
				_customer_shadow.visible = false
				_dialogue_box.visible = false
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
	var primary_sprite := str(cust.get("sprite", "res://assets/podium/customers/confused_husband.png"))
	var fallback_sprite := str(cust.get("floor_sprite", "res://assets/sprites/customer_cap.png"))
	_customer_sprite.texture = ShiftState.safe_load_texture(primary_sprite, fallback_sprite)
	_customer_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_customer_sprite.size = Vector2(CUST_FULL_W, CUST_FULL_H)
	_customer_sprite.position = Vector2(VIEW_WIDTH * 0.5 - CUST_FULL_W * 0.5, CUST_PODIUM_FEET_Y - CUST_FULL_H)
	_customer_sprite.visible = true
	_customer_shadow.size = Vector2(CUST_FULL_W * 0.54, 15.0)
	_customer_shadow.position = Vector2(VIEW_WIDTH * 0.5 - CUST_FULL_W * 0.27, CUST_PODIUM_FEET_Y - 10.0)
	_customer_shadow.visible = true


func _show_customer_line(speaker_title: String, body_text: String) -> void:
	var portrait_path := str(_current_customer.get("portrait", ""))
	var speaker_name := str(_current_customer.get("name", "Shopper"))
	var voice_id := str(_current_customer.get("voice", Sfx.voice_for_speaker(speaker_name)))
	_dialogue_box.show_dialogue(speaker_title, body_text, portrait_path, voice_id, false)
	_dialogue_box.visible = (view_index == 1)
	_dialogue_box.refresh_layout()


func _on_greet_pressed() -> void:
	Sfx.play_click()
	_customer_state = "TALKING"
	_btn_greet.visible = false
	_dept_grid.visible = true
	_temptation_row.visible = true
	_btn_deliver_item.visible = false
	_show_customer_line(
		str(_current_customer.get("name", "Shopper")),
		"\"" + str(_current_customer.get("greeting", "...")) + "\""
	)


func _on_department_selected(dept: String) -> void:
	var correct_dept := str(_current_customer.get("correct_department", ""))
	var is_right := (dept == correct_dept)
	ShiftState.record_route_result(is_right, _current_customer)
	_dept_grid.visible = false
	_temptation_row.visible = false
	_btn_deliver_item.visible = false
	var reply_key := "correct_reply" if is_right else "wrong_reply"
	var tag := "  [ROUTED!]" if is_right else "  [MISROUTED]"
	_show_customer_line(
		str(_current_customer.get("name", "Shopper")) + tag,
		"\"" + str(_current_customer.get(reply_key, "Okay.")) + "\""
	)
	_customer_state = "LEAVING"
	_state_timer = 2.6


func _on_fetch_self_pressed() -> void:
	var cust := _current_customer
	_dialogue_box.visible = false
	_customer_sprite.visible = false
	_customer_shadow.visible = false
	_customer_state = "LULL"
	_state_timer = 2.0
	ShiftState.start_fetch_mission(cust)


func _on_deliver_item_pressed() -> void:
	ShiftState.complete_fetch_at_podium()
	_btn_deliver_item.visible = false
	_show_customer_line(
		str(_current_customer.get("name", "Shopper")) + "  [DELIVERED!]",
		"\"You're an actual lifesaver! Tell your manager you're the only one in here who knows what they're doing!\""
	)
	_customer_state = "LEAVING"
	_state_timer = 2.6
