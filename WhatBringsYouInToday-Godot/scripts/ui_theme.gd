class_name UiTheme
extends RefCounted

const COL_BG_DARK := Color("#121722")
const COL_PANEL := Color("#1B2333")
const COL_BLUE := Color("#1E4C8A")
const COL_BLUE_HOVER := Color("#2B65B3")
const COL_BLUE_PRESSED := Color("#143563")
const COL_YELLOW := Color("#F7D02C")
const COL_RED := Color("#D94141")
const COL_GREEN := Color("#3FB96B")
const COL_TEXT := Color("#F2F4F8")
const COL_MUTED := Color("#A5B0C4")
const COL_BORDER := Color("#0B0E14")

# Inner-thought / internal monologue slate-blue styling
const COL_THOUGHT_BG := Color(0.08, 0.11, 0.17, 0.96)
const COL_THOUGHT_BORDER := Color("#5B7396")
const COL_THOUGHT_SPEAKER := Color("#9DB4D8")
const COL_THOUGHT_TEXT := Color("#D0DDF2")

static func make_box(bg: Color, border: Color = COL_BORDER, border_w: int = 3, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = false
	return sb

static func style_button(btn: Button, bg: Color = COL_BLUE, text_col: Color = COL_TEXT, font_size: int = 15) -> void:
	btn.add_theme_stylebox_override("normal", make_box(bg, COL_BORDER, 3, 8))
	btn.add_theme_stylebox_override("hover", make_box(bg.lightened(0.16), COL_YELLOW, 3, 8))
	btn.add_theme_stylebox_override("pressed", make_box(bg.darkened(0.22), COL_YELLOW, 3, 8))
	btn.add_theme_stylebox_override("disabled", make_box(Color("#2B3240"), COL_BORDER, 2, 8))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", COL_YELLOW)
	btn.add_theme_color_override("font_pressed_color", COL_YELLOW)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func style_panel(panel: PanelContainer, bg: Color = COL_PANEL, border: Color = COL_BLUE, border_w: int = 3, pad: int = 10) -> void:
	panel.add_theme_stylebox_override("panel", make_box(bg, border, border_w, pad))
