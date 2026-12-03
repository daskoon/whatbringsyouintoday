class_name WalkieHud
extends Control

## Diegetic Corner Walkie-Talkie Hardware UI (100% transparent hardware sprite, zero box behind device).
## - Full (1.0x): 150x300 at (1280 - 162, 720 - 308), 0 dB
## - Low  (0.66x): 99x198 tucked in bottom-right corner, -10 dB, collapses dialog
## - Muted / Hidden: muted audio, slides walkie off-screen, leaves compact antenna/top-cap tab to restore

const SCREEN_W: float = 1280.0
const SCREEN_H: float = 720.0

const SRC_CANVAS_W: float = 180.0
const SRC_CANVAS_H: float = 360.0
const BASE_W: float = 150.0
const BASE_H: float = 300.0
const SCALE_X: float = BASE_W / SRC_CANVAS_W
const SCALE_Y: float = BASE_H / SRC_CANVAS_H

const LOW_SCALE: float = 0.66

const POS_FULL: Vector2 = Vector2(SCREEN_W - 162.0, SCREEN_H - 308.0)
const POS_LOW: Vector2 = Vector2(SCREEN_W - 111.0, SCREEN_H - 206.0)
const POS_HIDDEN: Vector2 = Vector2(SCREEN_W - 111.0, SCREEN_H + 18.0)

const PTT_SRC_RECT: Rect2 = Rect2(40.0, 116.0, 100.0, 100.0)
const VOL_SRC_RECT: Rect2 = Rect2(18.0, 46.0, 52.0, 60.0)

const DIALOG_W: float = 372.0
const AUTO_POPUP_DURATION: float = 6.5

const VOL_STATE_FULL: int = 0
const VOL_STATE_LOW: int = 1
const VOL_STATE_MUTED: int = 2

var _vol_state: int = VOL_STATE_FULL
var _manual_dialog_open: bool = false
var _auto_popup_timer: float = 0.0
var _vol_badge_timer: float = 0.0
var _pulse_time: float = 0.0
var _using_fallback_tex: bool = false
var _procedural_walkie_tex: Texture2D = null

var _device_tween: Tween = null
var _tab_tween: Tween = null

var _device_holder: Control
var _walkie_tex_rect: TextureRect
var _btn_ptt_circle: Button
var _btn_vol_dial: Button
var _btn_vol_up_mini: Button
var _vol_knob_badge: PanelContainer
var _vol_knob_badge_lbl: Label

var _muted_tab: Button

var _dialog_panel: PanelContainer
var _dialog_vol_btn: Button
var _messages_vbox: VBoxContainer
var _waiting_panel: PanelContainer
var _waiting_lbl: Label
var _btn_ask_item: Button
var _btn_radio_check: Button

var _recent_entries: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build_ui()

	ShiftState.walkie_received.connect(_on_walkie_received)
	ShiftState.walkie_floor_query_updated.connect(_refresh_dialog_state)
	ShiftState.walkie_open_requested.connect(_on_walkie_open_requested)
	ShiftState.state_updated.connect(_refresh_dialog_state)

	for raw_entry in ShiftState.walkie_log:
		if raw_entry is Dictionary:
			_push_recent_entry(raw_entry as Dictionary)
	_rebuild_messages_list()
	_apply_audio_for_state()
	_refresh_dialog_state()
	set_process(true)


func _build_ui() -> void:
	# 1. Walkie Dialog Box (anchored to the left of the walkie hardware, never covering the walkie)
	_dialog_panel = PanelContainer.new()
	_dialog_panel.custom_minimum_size = Vector2(DIALOG_W, 0.0)
	_dialog_panel.size = Vector2(DIALOG_W, 210.0)
	_dialog_panel.visible = false
	_dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiTheme.style_panel(_dialog_panel, Color(0.06, 0.10, 0.17, 0.96), UiTheme.COL_YELLOW, 3, 12)
	add_child(_dialog_panel)

	var dlg_vb: VBoxContainer = VBoxContainer.new()
	dlg_vb.add_theme_constant_override("separation", 8)
	_dialog_panel.add_child(dlg_vb)

	var header_hb: HBoxContainer = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 8)
	dlg_vb.add_child(header_hb)

	var hdr_lbl: Label = Label.new()
	hdr_lbl.text = "WALKIE  |  CH 01"
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(hdr_lbl, 14)
	header_hb.add_child(hdr_lbl)

	_dialog_vol_btn = Button.new()
	_dialog_vol_btn.text = "VOL: HIGH"
	_dialog_vol_btn.custom_minimum_size = Vector2(96.0, 28.0)
	_dialog_vol_btn.tooltip_text = "Click to toggle Walkie volume"
	UiTheme.style_button(_dialog_vol_btn, Color("#17335C"), UiTheme.COL_GREEN, 11)
	_dialog_vol_btn.pressed.connect(_on_dialog_vol_pill_pressed)
	header_hb.add_child(_dialog_vol_btn)

	var btn_close: Button = Button.new()
	btn_close.text = "[X]"
	btn_close.custom_minimum_size = Vector2(40.0, 28.0)
	btn_close.tooltip_text = "Close Walkie Dialog"
	UiTheme.style_button(btn_close, UiTheme.COL_RED, UiTheme.COL_TEXT, 11)
	btn_close.pressed.connect(_close_dialog_manual)
	header_hb.add_child(btn_close)

	var div_top: ColorRect = ColorRect.new()
	div_top.color = UiTheme.COL_BLUE
	div_top.custom_minimum_size = Vector2(0.0, 2.0)
	dlg_vb.add_child(div_top)

	_messages_vbox = VBoxContainer.new()
	_messages_vbox.add_theme_constant_override("separation", 6)
	dlg_vb.add_child(_messages_vbox)

	_waiting_panel = PanelContainer.new()
	_waiting_panel.visible = false
	UiTheme.style_panel(_waiting_panel, Color(0.10, 0.21, 0.34, 0.96), UiTheme.COL_YELLOW, 2, 7)
	dlg_vb.add_child(_waiting_panel)

	_waiting_lbl = Label.new()
	_waiting_lbl.text = "Waiting for floor response..."
	_waiting_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_waiting_lbl, 12)
	_waiting_panel.add_child(_waiting_lbl)

	_btn_ask_item = Button.new()
	_btn_ask_item.text = "[Push-to-Talk: Ask Floor]"
	_btn_ask_item.custom_minimum_size = Vector2(0.0, 42.0)
	_btn_ask_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_ask_item.visible = false
	UiTheme.style_button(_btn_ask_item, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 13)
	UiTheme.apply_sans_bold_font(_btn_ask_item, 13)
	_btn_ask_item.pressed.connect(_on_ask_item_pressed)
	dlg_vb.add_child(_btn_ask_item)

	_btn_radio_check = Button.new()
	_btn_radio_check.text = "[Radio Check / Status]"
	_btn_radio_check.custom_minimum_size = Vector2(0.0, 36.0)
	UiTheme.style_button(_btn_radio_check, Color("#1C2A42"), UiTheme.COL_TEXT, 12)
	_btn_radio_check.pressed.connect(_on_radio_check_pressed)
	dlg_vb.add_child(_btn_radio_check)

	# 2. Transparent Diegetic Walkie Hardware Holder (ZERO panel box behind sprite!)
	_device_holder = Control.new()
	_device_holder.position = POS_FULL
	_device_holder.size = Vector2(BASE_W, BASE_H)
	_device_holder.pivot_offset = Vector2.ZERO
	_device_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_device_holder)

	_walkie_tex_rect = TextureRect.new()
	_walkie_tex_rect.position = Vector2.ZERO
	_walkie_tex_rect.size = Vector2(BASE_W, BASE_H)
	_walkie_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_walkie_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_walkie_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_walkie_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_walkie_tex_rect.texture = _load_walkie_texture()
	_device_holder.add_child(_walkie_tex_rect)

	# Hotspot 1: Center Circular PTT Button (Rect2(40, 116, 100, 100) on 180x360 -> scaled to 150x300)
	_btn_ptt_circle = Button.new()
	_btn_ptt_circle.flat = true
	_btn_ptt_circle.position = Vector2(PTT_SRC_RECT.position.x * SCALE_X, PTT_SRC_RECT.position.y * SCALE_Y)
	_btn_ptt_circle.size = Vector2(PTT_SRC_RECT.size.x * SCALE_X, PTT_SRC_RECT.size.y * SCALE_Y)
	_btn_ptt_circle.focus_mode = Control.FOCUS_NONE
	_btn_ptt_circle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn_ptt_circle.tooltip_text = "Push-to-Talk: Open / Close Walkie [CH 01]"
	_add_empty_button_styles(_btn_ptt_circle)
	_btn_ptt_circle.pressed.connect(_on_ptt_circle_pressed)
	_btn_ptt_circle.mouse_entered.connect(func() -> void: _btn_ptt_circle.queue_redraw())
	_btn_ptt_circle.mouse_exited.connect(func() -> void: _btn_ptt_circle.queue_redraw())
	_btn_ptt_circle.draw.connect(_on_ptt_circle_draw)
	_device_holder.add_child(_btn_ptt_circle)

	# Hotspot 2: Top-Left Rotary Volume / Power Dial (Rect2(18, 46, 52, 60) on 180x360 -> scaled to 150x300)
	_btn_vol_dial = Button.new()
	_btn_vol_dial.flat = true
	_btn_vol_dial.position = Vector2(VOL_SRC_RECT.position.x * SCALE_X, VOL_SRC_RECT.position.y * SCALE_Y)
	_btn_vol_dial.size = Vector2(VOL_SRC_RECT.size.x * SCALE_X, VOL_SRC_RECT.size.y * SCALE_Y)
	_btn_vol_dial.focus_mode = Control.FOCUS_NONE
	_btn_vol_dial.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	_btn_vol_dial.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn_vol_dial.tooltip_text = "Volume Dial: Click to lower / mute (Right-click to turn up)"
	_add_empty_button_styles(_btn_vol_dial)
	_btn_vol_dial.gui_input.connect(_on_vol_dial_gui_input)
	_btn_vol_dial.mouse_entered.connect(_on_vol_dial_hover_entered)
	_btn_vol_dial.mouse_exited.connect(_on_vol_dial_hover_exited)
	_btn_vol_dial.draw.connect(_on_vol_dial_draw)
	_device_holder.add_child(_btn_vol_dial)

	# Quick [Vol +] restore pill shown only when walkie is in LOW (0.66x) mode
	_btn_vol_up_mini = Button.new()
	_btn_vol_up_mini.text = "VOL +"
	_btn_vol_up_mini.position = Vector2(6.0, 2.0)
	_btn_vol_up_mini.custom_minimum_size = Vector2(66.0, 26.0)
	_btn_vol_up_mini.visible = false
	_btn_vol_up_mini.tooltip_text = "Turn Walkie back up to Full size & volume"
	UiTheme.style_button(_btn_vol_up_mini, Color("#17335C"), UiTheme.COL_YELLOW, 12)
	_btn_vol_up_mini.pressed.connect(_restore_full_volume)
	_device_holder.add_child(_btn_vol_up_mini)

	# Crisp mini-badge near rotary knob on hover/change
	_vol_knob_badge = PanelContainer.new()
	_vol_knob_badge.position = Vector2(-64.0, 42.0)
	_vol_knob_badge.custom_minimum_size = Vector2(92.0, 26.0)
	_vol_knob_badge.visible = false
	_vol_knob_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_vol_knob_badge, Color(0.05, 0.09, 0.16, 0.95), UiTheme.COL_YELLOW, 2, 5)
	_device_holder.add_child(_vol_knob_badge)

	_vol_knob_badge_lbl = Label.new()
	_vol_knob_badge_lbl.text = "VOL: HIGH"
	_vol_knob_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vol_knob_badge_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_vol_knob_badge_lbl, 11)
	_vol_knob_badge.add_child(_vol_knob_badge_lbl)

	# 3. Muted Antenna / Top-Cap Peek Tab at bottom-right when walkie is MUTED / HIDDEN
	_muted_tab = Button.new()
	_muted_tab.text = "Walkie [Muted - Click to Bring Up]"
	_muted_tab.position = Vector2(SCREEN_W - 278.0, SCREEN_H + 6.0)
	_muted_tab.custom_minimum_size = Vector2(266.0, 38.0)
	_muted_tab.size = Vector2(266.0, 38.0)
	_muted_tab.visible = false
	_muted_tab.tooltip_text = "Click to unmute and bring up your Walkie"
	UiTheme.style_button(_muted_tab, Color("#162236"), UiTheme.COL_YELLOW, 12)
	UiTheme.apply_sans_bold_font(_muted_tab, 12)
	_muted_tab.pressed.connect(_on_muted_tab_pressed)
	add_child(_muted_tab)


func _add_empty_button_styles(btn: Button) -> void:
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("disabled", empty)
	btn.add_theme_stylebox_override("focus", empty)


func refresh_hardware_texture_if_needed() -> void:
	if _using_fallback_tex and _walkie_tex_rect != null:
		_walkie_tex_rect.texture = _load_walkie_texture()


func _load_walkie_texture() -> Texture2D:
	var primary: Texture2D = ShiftState.safe_load_texture("res://assets/ui/walkie_device.png")
	if primary != null:
		_using_fallback_tex = false
		return primary
	_using_fallback_tex = true
	if _procedural_walkie_tex != null:
		return _procedural_walkie_tex

	# Transparent 180x360 diegetic walkie fallback matching exact PTT & rotary dial coordinates
	var img: Image = Image.create(180, 360, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	# Antenna (right top)
	img.fill_rect(Rect2i(118, 6, 18, 78), Color("#18202C"))
	img.fill_rect(Rect2i(121, 10, 12, 70), Color("#2B3648"))
	# Top-left rotary volume/power knob (Rect2(18, 46, 52, 60))
	img.fill_rect(Rect2i(24, 50, 40, 44), Color("#18202C"))
	img.fill_rect(Rect2i(28, 54, 32, 36), Color("#364358"))
	img.fill_rect(Rect2i(42, 54, 4, 14), Color("#F7D02C"))
	# Rugged handheld body (y = 84..348, zero outer box!)
	img.fill_rect(Rect2i(18, 84, 144, 260), Color("#1A2230"))
	img.fill_rect(Rect2i(24, 90, 132, 248), Color("#253042"))
	# Yellow retail stripe accent
	img.fill_rect(Rect2i(24, 94, 132, 8), Color("#F7D02C"))
	# Center circular PTT button (Rect2(40, 116, 100, 100))
	for py in range(116, 216):
		for px in range(40, 140):
			var dx: float = float(px) - 90.0
			var dy: float = float(py) - 166.0
			var d2: float = dx * dx + dy * dy
			if d2 <= 48.0 * 48.0:
				img.set_pixel(px, py, Color("#0F1724"))
			if d2 <= 42.0 * 42.0:
				img.set_pixel(px, py, Color("#1E4C8A"))
			if d2 <= 34.0 * 34.0:
				img.set_pixel(px, py, Color("#2962B0"))
	# Speaker grille slots below PTT
	for row_idx in range(5):
		img.fill_rect(Rect2i(42, 236 + row_idx * 14, 96, 6), Color("#111722"))

	var icon_fallback: Texture2D = ShiftState.safe_load_texture("res://assets/sprites/walkie_icon.png")
	_procedural_walkie_tex = ImageTexture.create_from_image(img)
	if _procedural_walkie_tex != null:
		return _procedural_walkie_tex
	return icon_fallback


# ==============================================================================
# HOTSPOT HIGHLIGHTS & VOLUME DIAL STEPPING
# ==============================================================================

func _on_ptt_circle_draw() -> void:
	var c: Vector2 = _btn_ptt_circle.size * 0.5
	var rad: float = minf(_btn_ptt_circle.size.x, _btn_ptt_circle.size.y) * 0.47
	var has_ready_query: bool = (
		not ShiftState.pending_podium_query.is_empty()
		and str(ShiftState.pending_podium_query.get("status", "")) == "READY"
	)
	if _btn_ptt_circle.is_hovered():
		_btn_ptt_circle.draw_circle(c, rad, Color(0.97, 0.82, 0.17, 0.18))
		_btn_ptt_circle.draw_arc(c, rad, 0.0, TAU, 40, UiTheme.COL_YELLOW, 3.0)
	elif _manual_dialog_open:
		_btn_ptt_circle.draw_arc(c, rad, 0.0, TAU, 40, Color(0.25, 0.73, 0.42, 0.75), 2.5)
	elif has_ready_query:
		var alpha: float = 0.45 + 0.45 * (0.5 + 0.5 * sin(_pulse_time * 5.0))
		_btn_ptt_circle.draw_arc(c, rad, 0.0, TAU, 40, Color(0.97, 0.82, 0.17, alpha), 3.0)


func _on_vol_dial_draw() -> void:
	if _btn_vol_dial.is_hovered():
		var r: Rect2 = Rect2(Vector2(2.0, 2.0), _btn_vol_dial.size - Vector2(4.0, 4.0))
		_btn_vol_dial.draw_rect(r, Color(0.97, 0.82, 0.17, 0.16), true)
		_btn_vol_dial.draw_rect(r, UiTheme.COL_YELLOW, false, 2.0)


func _on_vol_dial_hover_entered() -> void:
	_update_vol_badge_text()
	_vol_knob_badge.visible = true
	_btn_vol_dial.queue_redraw()


func _on_vol_dial_hover_exited() -> void:
	if _vol_badge_timer <= 0.0:
		_vol_knob_badge.visible = false
	_btn_vol_dial.queue_redraw()


func _on_vol_dial_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_step_volume_down()
				_btn_vol_dial.accept_event()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_restore_full_volume()
				_btn_vol_dial.accept_event()


func _step_volume_down() -> void:
	if _vol_state == VOL_STATE_FULL:
		_set_volume_state(VOL_STATE_LOW)
	elif _vol_state == VOL_STATE_LOW:
		_set_volume_state(VOL_STATE_MUTED)
	else:
		_set_volume_state(VOL_STATE_FULL)


func _restore_full_volume() -> void:
	if _vol_state != VOL_STATE_FULL:
		_set_volume_state(VOL_STATE_FULL)


func _on_dialog_vol_pill_pressed() -> void:
	if _vol_state == VOL_STATE_LOW:
		_set_volume_state(VOL_STATE_FULL)
	else:
		_set_volume_state(VOL_STATE_LOW)


func _on_muted_tab_pressed() -> void:
	_set_volume_state(VOL_STATE_FULL)
	Sfx.play_walkie()


func _set_volume_state(new_state: int) -> void:
	var prev_state: int = _vol_state
	_vol_state = clampi(new_state, VOL_STATE_FULL, VOL_STATE_MUTED)
	_apply_audio_for_state()
	if _vol_state != VOL_STATE_MUTED:
		Sfx.play_click()

	_update_vol_badge_text()
	_vol_badge_timer = 2.0
	_vol_knob_badge.visible = (_vol_state != VOL_STATE_MUTED)
	_btn_vol_up_mini.visible = (_vol_state == VOL_STATE_LOW)

	if _device_tween != null and _device_tween.is_valid():
		_device_tween.kill()
	if _tab_tween != null and _tab_tween.is_valid():
		_tab_tween.kill()

	_device_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	match _vol_state:
		VOL_STATE_FULL:
			_device_holder.visible = true
			_device_tween.tween_property(_device_holder, "position", POS_FULL, 0.24)
			_device_tween.tween_property(_device_holder, "scale", Vector2.ONE, 0.24)
			if prev_state == VOL_STATE_MUTED:
				_tab_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				_tab_tween.tween_property(_muted_tab, "position:y", SCREEN_H + 6.0, 0.18)
				_tab_tween.tween_callback(func() -> void: _muted_tab.visible = false)
			else:
				_muted_tab.visible = false

		VOL_STATE_LOW:
			# Collapse open dialog box & shrink walkie to 0.66x in bottom-right corner
			_manual_dialog_open = false
			_auto_popup_timer = 0.0
			_dialog_panel.visible = false
			_device_holder.visible = true
			_device_tween.tween_property(_device_holder, "position", POS_LOW, 0.24)
			_device_tween.tween_property(_device_holder, "scale", Vector2(LOW_SCALE, LOW_SCALE), 0.24)
			_muted_tab.visible = false

		VOL_STATE_MUTED:
			# Mute audio & slide walkie off-screen, leaving ONLY the clickable top-cap tab
			_manual_dialog_open = false
			_auto_popup_timer = 0.0
			_dialog_panel.visible = false
			_vol_knob_badge.visible = false
			_device_tween.tween_property(_device_holder, "position", POS_HIDDEN, 0.26)
			_device_tween.tween_property(_device_holder, "scale", Vector2(LOW_SCALE, LOW_SCALE), 0.26)
			_device_tween.chain().tween_callback(func() -> void:
				if _vol_state == VOL_STATE_MUTED:
					_device_holder.visible = false
			)
			_muted_tab.visible = true
			_muted_tab.position = Vector2(SCREEN_W - 278.0, SCREEN_H + 6.0)
			_tab_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_tab_tween.tween_property(_muted_tab, "position:y", SCREEN_H - 38.0, 0.24)

	_refresh_dialog_state()
	_sync_dialog_position()


func _apply_audio_for_state() -> void:
	match _vol_state:
		VOL_STATE_FULL:
			Sfx.set_walkie_muted(false)
			Sfx.set_walkie_volume_offset_db(0.0)
		VOL_STATE_LOW:
			Sfx.set_walkie_muted(false)
			Sfx.set_walkie_volume_offset_db(-10.0)
		VOL_STATE_MUTED:
			Sfx.set_walkie_muted(true)
			Sfx.set_walkie_volume_offset_db(-10.0)


func _update_vol_badge_text() -> void:
	match _vol_state:
		VOL_STATE_FULL:
			_vol_knob_badge_lbl.text = "VOL: HIGH"
			_vol_knob_badge_lbl.add_theme_color_override("font_color", UiTheme.COL_GREEN)
			_dialog_vol_btn.text = "VOL: HIGH"
			UiTheme.style_button(_dialog_vol_btn, Color("#17335C"), UiTheme.COL_GREEN, 11)
		VOL_STATE_LOW:
			_vol_knob_badge_lbl.text = "VOL: LOW"
			_vol_knob_badge_lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
			_dialog_vol_btn.text = "VOL: LOW [+]"
			UiTheme.style_button(_dialog_vol_btn, Color("#332A14"), UiTheme.COL_YELLOW, 11)
		_:
			_vol_knob_badge_lbl.text = "MUTED"
			_vol_knob_badge_lbl.add_theme_color_override("font_color", UiTheme.COL_RED)


# ==============================================================================
# WALKIE DIALOG BOX, PTT ACTIONS & INCOMING SPEECH BUBBLES
# ==============================================================================

func _on_ptt_circle_pressed() -> void:
	if _vol_state == VOL_STATE_MUTED:
		_set_volume_state(VOL_STATE_FULL)
	Sfx.play_click()

	if _manual_dialog_open and _dialog_panel.visible:
		_close_dialog_manual()
	else:
		_open_dialog_manual()


func _on_walkie_open_requested() -> void:
	if _vol_state == VOL_STATE_MUTED:
		_set_volume_state(VOL_STATE_FULL)
	_open_dialog_manual()


func _open_dialog_manual() -> void:
	_manual_dialog_open = true
	_auto_popup_timer = 0.0
	_dialog_panel.modulate = Color.WHITE
	_dialog_panel.visible = true
	_refresh_dialog_state()
	_sync_dialog_position()
	_btn_ptt_circle.queue_redraw()


func _close_dialog_manual() -> void:
	Sfx.play_click()
	_manual_dialog_open = false
	_auto_popup_timer = 0.0
	_dialog_panel.visible = false
	_btn_ptt_circle.queue_redraw()


func _on_ask_item_pressed() -> void:
	_manual_dialog_open = true
	_auto_popup_timer = 0.0
	_dialog_panel.modulate = Color.WHITE
	ShiftState.start_podium_walkie_transmission(false)
	_refresh_dialog_state()
	_sync_dialog_position()


func _on_radio_check_pressed() -> void:
	_manual_dialog_open = true
	_auto_popup_timer = 0.0
	_dialog_panel.modulate = Color.WHITE
	ShiftState.start_general_radio_check()
	_refresh_dialog_state()
	_sync_dialog_position()


func _on_walkie_received(entry: Dictionary) -> void:
	_push_recent_entry(entry)
	_rebuild_messages_list()

	if _vol_state == VOL_STATE_MUTED or not is_visible_in_tree():
		return

	var sender: String = str(entry.get("sender", ""))
	if _manual_dialog_open:
		_dialog_panel.modulate = Color.WHITE
		_dialog_panel.visible = true
		_refresh_dialog_state()
		_sync_dialog_position()
	elif sender != "HOST":
		# Pop up incoming unsolicited call or floor answer beside the walkie, auto-fading after ~6.5s
		_auto_popup_timer = AUTO_POPUP_DURATION
		_dialog_panel.modulate = Color.WHITE
		_dialog_panel.visible = true
		_refresh_dialog_state()
		_sync_dialog_position()


func _push_recent_entry(entry: Dictionary) -> void:
	_recent_entries.append(entry.duplicate(true))
	while _recent_entries.size() > 2:
		_recent_entries.pop_front()


func _rebuild_messages_list() -> void:
	if _messages_vbox == null:
		return
	for c in _messages_vbox.get_children():
		_messages_vbox.remove_child(c)
		c.queue_free()

	if _recent_entries.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Channel 1 standing by. Push circle button to radio the floor."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
		empty_lbl.add_theme_font_size_override("font_size", 12)
		_messages_vbox.add_child(empty_lbl)
		return

	for entry in _recent_entries:
		var card: PanelContainer = PanelContainer.new()
		var level: String = str(entry.get("level", "normal"))
		var sender: String = str(entry.get("sender", "RADIO"))
		var border_col: Color = UiTheme.COL_BLUE
		var bg_col: Color = Color("#142033")
		if sender == "HOST":
			border_col = Color("#3B82F6")
			bg_col = Color("#10243E")
		elif level == "warn":
			border_col = UiTheme.COL_YELLOW
			bg_col = Color("#2A2416")
		elif level == "urgent":
			border_col = UiTheme.COL_RED
			bg_col = Color("#34191E")
		UiTheme.style_panel(card, bg_col, border_col, 2, 7)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var meta: Label = Label.new()
		meta.text = "%s  |  %s" % [sender, str(entry.get("time", ""))]
		var meta_col: Color = UiTheme.COL_YELLOW
		if level == "urgent":
			meta_col = UiTheme.COL_RED
		elif sender == "HOST":
			meta_col = Color("#93C5FD")
		meta.add_theme_color_override("font_color", meta_col)
		UiTheme.apply_sans_bold_font(meta, 11)
		vb.add_child(meta)

		var body: Label = Label.new()
		body.text = str(entry.get("text", ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		body.add_theme_font_size_override("font_size", 12)
		vb.add_child(body)

		_messages_vbox.add_child(card)


func _refresh_dialog_state() -> void:
	if _dialog_panel == null:
		return

	var waiting: bool = ShiftState.walkie_waiting_response
	_waiting_panel.visible = waiting

	var q: Dictionary = ShiftState.pending_podium_query
	if ShiftState.mode == "PODIUM" and not q.is_empty():
		var status: String = str(q.get("status", "READY"))
		var item_lbl: String = str(q.get("item_label", ""))
		var target_dept: String = str(q.get("target_dept", "Floor"))
		_btn_ask_item.visible = true
		if status == "READY":
			if not item_lbl.is_empty():
				_btn_ask_item.text = "[Push-to-Talk: Ask Floor Where %s Is]" % item_lbl
			else:
				_btn_ask_item.text = "[Push-to-Talk: Ask Floor Which Department]"
			_btn_ask_item.disabled = waiting
			UiTheme.style_button(_btn_ask_item, UiTheme.COL_RETAIL_BLUE, UiTheme.COL_YELLOW, 13)
		elif status == "WAITING":
			_btn_ask_item.text = "Transmitting to Floor..."
			_btn_ask_item.disabled = true
			UiTheme.style_button(_btn_ask_item, Color("#24354F"), UiTheme.COL_MUTED, 12)
		else:
			_btn_ask_item.text = "Floor Confirmed: %s" % target_dept
			_btn_ask_item.disabled = true
			UiTheme.style_button(_btn_ask_item, Color("#174731"), UiTheme.COL_YELLOW, 12)
	else:
		_btn_ask_item.visible = false

	_btn_radio_check.disabled = waiting
	_btn_radio_check.visible = _manual_dialog_open or _btn_ask_item.visible

	_btn_ptt_circle.queue_redraw()
	call_deferred("_sync_dialog_position")


func _sync_dialog_position() -> void:
	if _dialog_panel == null or not _dialog_panel.visible:
		return
	_dialog_panel.size = Vector2(DIALOG_W, 0.0)
	var min_sz: Vector2 = _dialog_panel.get_combined_minimum_size()
	var h: float = clampf(min_sz.y, 120.0, 330.0)
	_dialog_panel.size = Vector2(DIALOG_W, h)

	var x_pos: float = SCREEN_W - DIALOG_W - 18.0
	var max_bottom: float = (POS_LOW.y - 8.0) if _vol_state == VOL_STATE_LOW else (POS_FULL.y - 6.0)
	var y_pos: float = clampf(max_bottom - h, 74.0, maxf(74.0, max_bottom - h))
	_dialog_panel.position = Vector2(x_pos, y_pos)


func _process(delta: float) -> void:
	if not visible:
		return

	_pulse_time += delta
	if not ShiftState.pending_podium_query.is_empty() and str(ShiftState.pending_podium_query.get("status", "")) == "READY":
		_btn_ptt_circle.queue_redraw()

	if _vol_badge_timer > 0.0:
		_vol_badge_timer = maxf(0.0, _vol_badge_timer - delta)
		if _vol_badge_timer <= 0.0 and not _btn_vol_dial.is_hovered():
			_vol_knob_badge.visible = false

	if ShiftState.walkie_waiting_response and _waiting_panel.visible:
		var dots_count: int = (int(_pulse_time * 3.2) % 3) + 1
		var dots: String = ".".repeat(dots_count)
		_waiting_lbl.text = "Waiting for floor response" + dots
		var pulse_a: float = 0.68 + 0.32 * (0.5 + 0.5 * sin(_pulse_time * 6.5))
		_waiting_lbl.modulate = Color(1.0, 1.0, 1.0, pulse_a)

	if not _manual_dialog_open and _auto_popup_timer > 0.0 and _dialog_panel.visible:
		if ShiftState.walkie_waiting_response:
			return
		_auto_popup_timer = maxf(0.0, _auto_popup_timer - delta)
		if _auto_popup_timer <= 0.45:
			_dialog_panel.modulate = Color(1.0, 1.0, 1.0, clampf(_auto_popup_timer / 0.45, 0.0, 1.0))
		if _auto_popup_timer <= 0.0:
			_dialog_panel.visible = false
			_dialog_panel.modulate = Color.WHITE
