class_name DialogueBox
extends Control

## Reusable JRPG-style Dialogue & Inner-Thought UI Component for WBYIT (Godot 4.5).
## Supports:
## - 512x640 JRPG character busts (190x238 card flush with bottom border, overlapping top edge cleanly)
## - ~52 chars/sec typewriter text reveal wired to Sfx.play_voice_blip(voice_id, ch)
## - Instant-complete via click or Space/Enter without triggering child buttons on the same frame
## - Inner-thought styling (slate-blue border, italic soft blue-white text, silent typewriter)
## - Exposed `actions_container` for embedding department grids or dialogue choices

signal typing_finished()

const PORTRAIT_W: float = 190.0
const PORTRAIT_H: float = 238.0
const PORTRAIT_SPACER_W: float = 198.0
const DEFAULT_CHARS_PER_SEC: float = 52.0

var chars_per_second: float = DEFAULT_CHARS_PER_SEC
var actions_container: VBoxContainer

var _built: bool = false
var _panel: PanelContainer
var _portrait_spacer_left: Control
var _portrait_spacer_right: Control
var _speaker_label: Label
var _skip_badge: PanelContainer
var _skip_label: Label
var _text_label: Label
var _portrait_card: PanelContainer
var _portrait_rect: TextureRect
var _typing_shield: Control
var _italic_font: FontVariation

var _portrait_side: String = "left"
var _full_text: String = ""
var _visible_chars: int = 0
var _char_accum: float = 0.0
var _is_typing: bool = false
var _voice_id: String = "shopper_mid"
var _is_inner_thought: bool = false
var _opened_frame: int = -1

var _pin_active: bool = false
var _pin_x: float = 28.0
var _pin_bottom_y: float = 588.0
var _pin_width: float = 904.0
var _pin_min_height: float = 208.0


func _init() -> void:
	_ensure_built()


func _ready() -> void:
	_ensure_built()
	set_process(true)
	set_process_unhandled_input(true)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	clip_contents = false
	mouse_filter = Control.MOUSE_FILTER_PASS

	_italic_font = FontVariation.new()
	_italic_font.base_font = ThemeDB.fallback_font
	_italic_font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.18, 1.0), Vector2.ZERO)

	# 1. Main dialogue panel filling DialogueBox rect
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.style_panel(_panel, Color(0.09, 0.12, 0.18, 0.96), UiTheme.COL_BLUE, 3, 12)
	add_child(_panel)

	var outer_hbox := HBoxContainer.new()
	outer_hbox.add_theme_constant_override("separation", 10)
	_panel.add_child(outer_hbox)

	_portrait_spacer_left = Control.new()
	_portrait_spacer_left.custom_minimum_size = Vector2(PORTRAIT_SPACER_W, 0.0)
	_portrait_spacer_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_spacer_left.visible = false
	outer_hbox.add_child(_portrait_spacer_left)

	var content_vbox := VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 6)
	outer_hbox.add_child(content_vbox)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	content_vbox.add_child(header_row)

	_speaker_label = Label.new()
	_speaker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speaker_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_speaker_label.add_theme_font_size_override("font_size", 16)
	header_row.add_child(_speaker_label)

	_skip_badge = PanelContainer.new()
	UiTheme.style_panel(_skip_badge, Color(0.14, 0.19, 0.29, 0.95), UiTheme.COL_BORDER, 2, 4)
	_skip_badge.visible = false
	_skip_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_skip_badge)

	_skip_label = Label.new()
	_skip_label.text = "[Skip/Full]"
	_skip_label.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	_skip_label.add_theme_font_size_override("font_size", 11)
	_skip_badge.add_child(_skip_label)

	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.custom_minimum_size = Vector2(420.0, 50.0)
	_text_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_text_label.add_theme_font_size_override("font_size", 15)
	content_vbox.add_child(_text_label)

	actions_container = VBoxContainer.new()
	actions_container.add_theme_constant_override("separation", 6)
	content_vbox.add_child(actions_container)

	_portrait_spacer_right = Control.new()
	_portrait_spacer_right.custom_minimum_size = Vector2(PORTRAIT_SPACER_W, 0.0)
	_portrait_spacer_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_spacer_right.visible = false
	outer_hbox.add_child(_portrait_spacer_right)

	# 2. JRPG Bust Portrait Card (512x640 = 4:5 aspect, flush with bottom border, overlaps top edge)
	_portrait_card = PanelContainer.new()
	_portrait_card.clip_contents = true
	_portrait_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_card.visible = false
	UiTheme.style_panel(_portrait_card, Color(0.06, 0.09, 0.15, 0.96), UiTheme.COL_BLUE, 3, 0)
	add_child(_portrait_card)

	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_card.add_child(_portrait_rect)

	_apply_portrait_anchors()

	# 3. Click-to-finish shield active ONLY while typewriter is revealing text,
	#    preventing accidental same-frame clicks on department/choice buttons underneath.
	_typing_shield = Control.new()
	_typing_shield.anchor_left = 0.0
	_typing_shield.anchor_right = 1.0
	_typing_shield.anchor_top = 0.0
	_typing_shield.anchor_bottom = 1.0
	_typing_shield.offset_left = 0.0
	_typing_shield.offset_right = 0.0
	_typing_shield.offset_top = -32.0
	_typing_shield.offset_bottom = 0.0
	_typing_shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_typing_shield.visible = false
	_typing_shield.gui_input.connect(_on_typing_shield_gui_input)
	add_child(_typing_shield)


func set_portrait_side(side: String) -> void:
	_portrait_side = "right" if side.to_lower() == "right" else "left"
	_apply_portrait_anchors()
	_sync_portrait_spacers()


func _apply_portrait_anchors() -> void:
	if _portrait_card == null:
		return
	_portrait_card.anchor_top = 1.0
	_portrait_card.anchor_bottom = 1.0
	_portrait_card.offset_top = -PORTRAIT_H
	_portrait_card.offset_bottom = 0.0
	if _portrait_side == "right":
		_portrait_card.anchor_left = 1.0
		_portrait_card.anchor_right = 1.0
		_portrait_card.offset_left = -(PORTRAIT_W + 10.0)
		_portrait_card.offset_right = -10.0
	else:
		_portrait_card.anchor_left = 0.0
		_portrait_card.anchor_right = 0.0
		_portrait_card.offset_left = 10.0
		_portrait_card.offset_right = 10.0 + PORTRAIT_W


func _sync_portrait_spacers() -> void:
	var has_p := _portrait_card != null and _portrait_card.visible
	_portrait_spacer_left.visible = has_p and (_portrait_side == "left")
	_portrait_spacer_right.visible = has_p and (_portrait_side == "right")


func pin_bottom(x: float, bottom_y: float, width: float, min_height: float = 208.0) -> void:
	_pin_active = true
	_pin_x = x
	_pin_bottom_y = bottom_y
	_pin_width = width
	_pin_min_height = min_height
	refresh_layout()


func refresh_layout() -> void:
	if not _pin_active:
		return
	_sync_pinned_bounds()
	call_deferred("_sync_pinned_bounds")


func _sync_pinned_bounds() -> void:
	if not _pin_active or _panel == null:
		return
	var inner_w: float = maxf(320.0, _pin_width - (228.0 if (_portrait_card != null and _portrait_card.visible) else 32.0))
	if _text_label != null:
		_text_label.custom_minimum_size.x = inner_w
	size = Vector2(_pin_width, _pin_min_height)
	var min_sz := _panel.get_combined_minimum_size()
	var h := maxf(_pin_min_height, min_sz.y)
	h = minf(h, _pin_bottom_y - 36.0)
	size = Vector2(_pin_width, h)
	position = Vector2(_pin_x, _pin_bottom_y - h)


func show_dialogue(
	speaker: String,
	text: String,
	portrait_path: String = "",
	voice_id: String = "shopper_mid",
	is_inner_thought: bool = false,
	portrait_fallback: String = ""
) -> void:
	_ensure_built()
	visible = true
	_speaker_label.text = speaker
	_full_text = text
	_voice_id = voice_id
	_is_inner_thought = is_inner_thought
	_opened_frame = Engine.get_process_frames()

	# Apply visual theme (spoken dialogue vs. inner monologue)
	if _is_inner_thought:
		UiTheme.style_panel(_panel, UiTheme.COL_THOUGHT_BG, UiTheme.COL_THOUGHT_BORDER, 3, 12)
		UiTheme.style_panel(_portrait_card, Color(0.06, 0.09, 0.14, 0.96), UiTheme.COL_THOUGHT_BORDER, 3, 0)
		_speaker_label.add_theme_color_override("font_color", UiTheme.COL_THOUGHT_SPEAKER)
		_text_label.add_theme_color_override("font_color", UiTheme.COL_THOUGHT_TEXT)
		_text_label.add_theme_font_override("font", _italic_font)
	else:
		UiTheme.style_panel(_panel, Color(0.09, 0.12, 0.18, 0.96), UiTheme.COL_BLUE, 3, 12)
		UiTheme.style_panel(_portrait_card, Color(0.06, 0.09, 0.15, 0.96), UiTheme.COL_BLUE, 3, 0)
		_speaker_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		_text_label.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		_text_label.remove_theme_font_override("font")

	# Load & display portrait cleanly (gracefully hide if missing or empty)
	var tex: Texture2D = null
	if not portrait_path.is_empty() or not portrait_fallback.is_empty():
		tex = ShiftState.safe_load_texture(portrait_path, portrait_fallback)
	if tex != null:
		_portrait_rect.texture = tex
		_portrait_rect.texture_filter = (
			CanvasItem.TEXTURE_FILTER_LINEAR
			if tex.get_height() >= 256
			else CanvasItem.TEXTURE_FILTER_NEAREST
		)
		_portrait_card.visible = true
	else:
		_portrait_rect.texture = null
		_portrait_card.visible = false
	_sync_portrait_spacers()

	# Start typewriter reveal
	_text_label.text = _full_text
	if _full_text.is_empty():
		finish_typing()
	else:
		_visible_chars = 0
		_char_accum = 0.0
		_is_typing = true
		_text_label.visible_characters = 0
		_skip_badge.visible = true
		_typing_shield.visible = true
		_typing_shield.mouse_filter = Control.MOUSE_FILTER_STOP

	refresh_layout()


func set_portrait_texture(tex: Texture2D, use_nearest: bool = true) -> void:
	_ensure_built()
	if tex != null:
		_portrait_rect.texture = tex
		_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if use_nearest else CanvasItem.TEXTURE_FILTER_LINEAR
		_portrait_card.visible = true
	else:
		_portrait_rect.texture = null
		_portrait_card.visible = false
	_sync_portrait_spacers()
	refresh_layout()


func update_speaker(speaker: String) -> void:
	if _speaker_label:
		_speaker_label.text = speaker


func replace_text_live(new_text: String) -> void:
	_full_text = new_text
	if _text_label != null:
		_text_label.text = new_text
	finish_typing()
	refresh_layout()


func get_debug_snapshot() -> Dictionary:
	var spk: String = _speaker_label.text if _speaker_label != null else ""
	var p_path: String = ""
	if _portrait_rect != null and _portrait_rect.texture != null and _portrait_card != null and _portrait_card.visible:
		p_path = _portrait_rect.texture.resource_path
	return {
		"visible": is_visible_in_tree(),
		"speaker": spk,
		"text": _full_text,
		"is_inner_thought": _is_inner_thought,
		"portrait_path": p_path
	}


func clear_actions() -> void:
	if actions_container == null:
		return
	for c in actions_container.get_children():
		actions_container.remove_child(c)
		c.queue_free()


func is_typing() -> bool:
	return _is_typing


func finish_typing() -> void:
	_is_typing = false
	_visible_chars = _full_text.length()
	if _text_label:
		_text_label.visible_characters = -1
	if _skip_badge:
		_skip_badge.visible = false
	if _typing_shield:
		_typing_shield.visible = false
		_typing_shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	typing_finished.emit()


func _process(delta: float) -> void:
	if not _is_typing or not is_visible_in_tree():
		return
	_char_accum += delta * chars_per_second
	var steps := int(_char_accum)
	if steps <= 0:
		return
	_char_accum -= float(steps)
	var total_len := _full_text.length()
	for _i in range(steps):
		if _visible_chars < total_len:
			var ch := _full_text.substr(_visible_chars, 1)
			_visible_chars += 1
			if not _is_inner_thought and not _voice_id.is_empty():
				Sfx.play_voice_blip(_voice_id, ch)
	_text_label.visible_characters = _visible_chars
	if _visible_chars >= total_len:
		finish_typing()


func _on_typing_shield_gui_input(event: InputEvent) -> void:
	if not _is_typing:
		return
	if Engine.get_process_frames() <= _opened_frame:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		finish_typing()
		_typing_shield.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_typing or not is_visible_in_tree():
		return
	if Engine.get_process_frames() <= _opened_frame:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			finish_typing()
			get_viewport().set_input_as_handled()
