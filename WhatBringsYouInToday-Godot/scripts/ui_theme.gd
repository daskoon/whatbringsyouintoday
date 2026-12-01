class_name UiTheme
extends RefCounted

const COL_BG_DARK: Color = Color("#121722")
const COL_PANEL: Color = Color("#1B2333")
const COL_BLUE: Color = Color("#1E4C8A")
const COL_BLUE_HOVER: Color = Color("#2B65B3")
const COL_BLUE_PRESSED: Color = Color("#143563")
const COL_RETAIL_BLUE: Color = Color("#0046BE")
const COL_RETAIL_NAVY: Color = Color("#0A1628")
const COL_YELLOW: Color = Color("#F7D02C")
const COL_RED: Color = Color("#D94141")
const COL_GREEN: Color = Color("#3FB96B")
const COL_TEXT: Color = Color("#F2F4F8")
const COL_MUTED: Color = Color("#A5B0C4")
const COL_BORDER: Color = Color("#0B0E14")

# Inner-thought / internal monologue slate-blue styling
const COL_THOUGHT_BG: Color = Color(0.08, 0.11, 0.17, 0.96)
const COL_THOUGHT_BORDER: Color = Color("#5B7396")
const COL_THOUGHT_SPEAKER: Color = Color("#9DB4D8")
const COL_THOUGHT_TEXT: Color = Color("#D0DDF2")

const FONT_DISPLAY_BLACK_PATH: String = "res://assets/fonts/BetterBuyDisplay-Black.ttf"
const FONT_SANS_BOLD_PATH: String = "res://assets/fonts/BetterBuySans-Bold.ttf"

static var _font_cache: Dictionary = {}


static func load_safe_font(res_path: String) -> Font:
	if res_path.is_empty() or not res_path.begins_with("res://assets/") or (".." in res_path):
		return ThemeDB.fallback_font
	var clean: String = res_path.simplify_path()
	if not clean.begins_with("res://assets/"):
		return ThemeDB.fallback_font
	if _font_cache.has(clean):
		return _font_cache[clean] as Font

	if ResourceLoader.exists(clean):
		var loaded: Resource = load(clean)
		if loaded is Font:
			_font_cache[clean] = loaded
			return loaded as Font

	if FileAccess.file_exists(clean):
		var dynamic_font: FontFile = FontFile.new()
		var err: Error = dynamic_font.load_dynamic_font(ProjectSettings.globalize_path(clean))
		if err == OK:
			_font_cache[clean] = dynamic_font
			return dynamic_font

	return ThemeDB.fallback_font


static func get_display_font() -> Font:
	var f: Font = load_safe_font(FONT_DISPLAY_BLACK_PATH)
	if f != ThemeDB.fallback_font:
		return f
	return load_safe_font(FONT_SANS_BOLD_PATH)


static func get_sans_bold_font() -> Font:
	var f: Font = load_safe_font(FONT_SANS_BOLD_PATH)
	if f != ThemeDB.fallback_font:
		return f
	return load_safe_font(FONT_DISPLAY_BLACK_PATH)


static func apply_display_font(ctrl: Control, font_size: int) -> void:
	var f: Font = get_display_font()
	if f != null:
		ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", font_size)


static func apply_sans_bold_font(ctrl: Control, font_size: int) -> void:
	var f: Font = get_sans_bold_font()
	if f != null:
		ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", font_size)


static func draw_retail_price_tag(
	canvas: Control,
	fill_col: Color = COL_YELLOW,
	border_col: Color = COL_RETAIL_NAVY,
	shadow_offset: Vector2 = Vector2(5.0, 5.0)
) -> void:
	var w: float = canvas.size.x
	var h: float = canvas.size.y
	if w < 24.0 or h < 16.0:
		return
	var notch: float = minf(22.0, h * 0.44)
	var slant: float = 8.0
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(notch, 2.0),
		Vector2(w - 2.0, 2.0),
		Vector2(w - 2.0 - slant, h - 2.0),
		Vector2(notch, h - 2.0),
		Vector2(3.0, h * 0.5)
	])
	if shadow_offset.length_squared() > 0.0:
		var shadow_pts: PackedVector2Array = PackedVector2Array()
		for pt in pts:
			shadow_pts.append(pt + shadow_offset)
		canvas.draw_colored_polygon(shadow_pts, Color(0.02, 0.04, 0.08, 0.58))

	canvas.draw_colored_polygon(pts, fill_col)
	var closed_pts: PackedVector2Array = pts.duplicate()
	closed_pts.append(pts[0])
	canvas.draw_polyline(closed_pts, border_col, 3.0, false)

	var hole_center: Vector2 = Vector2(notch * 0.72 + 4.0, h * 0.5)
	canvas.draw_circle(hole_center, 4.5, border_col)
	canvas.draw_circle(hole_center, 2.5, COL_RETAIL_BLUE)


static func make_box(bg: Color, border: Color = COL_BORDER, border_w: int = 3, pad: int = 10) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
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
