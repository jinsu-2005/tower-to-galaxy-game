class_name UiStyles
extends RefCounted
## Pro Mobile Typography, WCAG Contrast & Zero-Jitter 3D Bevel System for Solaris Spire (Phase 7.5).
## Uses real static OFL Outfit TTF weights (SemiBold, Bold, ExtraBold) with OpenType tabular numerals (tnum)
## — strictly NEVER using variation_embolden. Enforces >= 78px (48dp) touch targets & WCAG contrast pairs.

const FONT_SEMIBOLD: FontFile = preload("res://assets/fonts/Outfit-SemiBold.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Outfit-Bold.ttf")
const FONT_EXTRABOLD: FontFile = preload("res://assets/fonts/Outfit-ExtraBold.ttf")

# WCAG-Verified Palette Pairs:
#   - White (#FFF7EB) on Dark Navy (#161B33), Coral (#D94B38), Deep Teal (#167E7B), Violet (#654BB8)
#   - Deep Twilight Navy (#161B33) ALWAYS on Gold/Amber (#F5C14E) -> 10.18:1 contrast ratio!
const COL_NAVY_GLASS: Color = Color(0.08, 0.10, 0.22, 0.88)
const COL_NAVY_CARD: Color = Color(0.08, 0.10, 0.22, 0.95)
const COL_NAVY_TILE: Color = Color(0.13, 0.16, 0.31, 0.92)
const COL_INDIGO_BTN: Color = Color("#1F264A")
const COL_INDIGO_LIP: Color = Color("#10142B")
const COL_SLATE_OFF: Color = Color("#252B44")
const COL_SLATE_LIP: Color = Color("#14182A")

const COL_CORAL_BTN: Color = Color("#D94B38")
const COL_CORAL_LIP: Color = Color("#942B1D")
const COL_GOLD_BTN: Color = Color("#F5C14E")
const COL_GOLD_LIP: Color = Color("#BA841D")
const COL_TEAL_BTN: Color = Color("#167E7B")
const COL_TEAL_LIP: Color = Color("#0D5250")
const COL_VIOLET_BTN: Color = Color("#654BB8")
const COL_VIOLET_LIP: Color = Color("#422E85")

const COL_GOLD: Color = Color("#F5C14E")
const COL_IVORY: Color = Color("#FFF7EB")
const COL_MUTED: Color = Color(0.84, 0.86, 0.94, 0.86)
const COL_DARK_TEXT: Color = Color("#161B33")

const BEVEL_NORMAL_BOTTOM: int = 6
const BEVEL_PRESSED_BOTTOM: int = 2
const BEVEL_DISABLED_BOTTOM: int = 4
const BEVEL_TOP_BORDER: int = 2
const BEVEL_SIDE_BORDER: int = 2

const MIN_TOUCH_PX: float = 78.0
const MIN_FONT_PX: int = 22

static var _tabular_cache: Dictionary[FontFile, FontVariation] = {}


static func make_tabular_font(base_font: FontFile) -> FontVariation:
	if _tabular_cache.has(base_font):
		return _tabular_cache[base_font]
	var fv: FontVariation = FontVariation.new()
	fv.base_font = base_font
	fv.opentype_features = {"tnum": 1}
	_tabular_cache[base_font] = fv
	return fv


static func apply_label_font(lbl: Label, size_px: int, weight: StringName = &"bold", tabular: bool = false) -> void:
	var clamped_sz: int = maxi(MIN_FONT_PX, size_px)
	var base: FontFile = FONT_BOLD
	if weight == &"extrabold":
		base = FONT_EXTRABOLD
	elif weight == &"semibold":
		base = FONT_SEMIBOLD
	lbl.add_theme_font_override("font", make_tabular_font(base) if tabular else base)
	lbl.add_theme_font_size_override("font_size", clamped_sz)


static func make_panel(
	bg: Color,
	border: Color,
	radius: int = 20,
	pad_x: float = 16.0,
	pad_y: float = 12.0,
	border_w: int = 2,
	add_shadow: bool = true
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if add_shadow:
		sb.shadow_color = Color(0.03, 0.04, 0.12, 0.38)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0.0, 4.0)
	return sb


static func make_bevel_box(
	bg: Color,
	border: Color,
	radius: int = 18,
	bottom_lip: int = BEVEL_NORMAL_BOTTOM,
	pad_x: float = 14.0,
	base_pad_y: float = 8.0,
	shadow_y: float = 3.0
) -> StyleBoxFlat:
	var shift_down: float = float(BEVEL_NORMAL_BOTTOM - bottom_lip)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_top = BEVEL_TOP_BORDER
	sb.border_width_left = BEVEL_SIDE_BORDER
	sb.border_width_right = BEVEL_SIDE_BORDER
	sb.border_width_bottom = bottom_lip
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = base_pad_y + shift_down
	sb.content_margin_bottom = base_pad_y + 2.0
	sb.shadow_color = Color(0.03, 0.04, 0.12, 0.36)
	sb.shadow_size = 4 if shadow_y > 1.5 else 2
	sb.shadow_offset = Vector2(0.0, shadow_y)
	return sb


static func apply_bevel_button(
	btn: Button,
	bg: Color,
	lip_border: Color,
	radius: int = 18,
	pad_x: float = 14.0,
	base_pad_y: float = 8.0,
	text_color: Color = COL_IVORY
) -> void:
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_NONE
	btn.offset_transform_enabled = true
	btn.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	btn.add_theme_font_override("font", FONT_BOLD)
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color(0.72, 0.74, 0.84, 0.55))

	var normal: StyleBoxFlat = make_bevel_box(bg, lip_border, radius, BEVEL_NORMAL_BOTTOM, pad_x, base_pad_y, 3.0)
	var hover: StyleBoxFlat = make_bevel_box(bg.lightened(0.07), lip_border.lightened(0.08), radius, BEVEL_NORMAL_BOTTOM, pad_x, base_pad_y, 3.0)
	var pressed: StyleBoxFlat = make_bevel_box(bg.darkened(0.07), lip_border, radius, BEVEL_PRESSED_BOTTOM, pad_x, base_pad_y, 1.0)
	var disabled_sb: StyleBoxFlat = make_bevel_box(
		Color(0.11, 0.13, 0.24, 0.65),
		Color(0.24, 0.26, 0.38, 0.48),
		radius,
		BEVEL_DISABLED_BOTTOM,
		pad_x,
		base_pad_y,
		1.0
	)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled_sb)


static func apply_circular_bevel_button(
	btn: Button,
	bg: Color,
	lip_border: Color,
	diameter: float = 80.0,
	text_color: Color = COL_IVORY
) -> void:
	var d: float = maxf(MIN_TOUCH_PX, diameter)
	btn.custom_minimum_size = Vector2(d, d)
	apply_bevel_button(btn, bg, lip_border, int(round(d * 0.5)), 8.0, 8.0, text_color)


static func get_style_vertical_chrome(sb: StyleBoxFlat) -> float:
	return float(sb.border_width_top + sb.border_width_bottom) + sb.content_margin_top + sb.content_margin_bottom


static func make_swatch_chip_style(fill: Color, radius: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = Color(1.0, 1.0, 1.0, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	return sb


static func make_progress_bg_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.17, 0.90)
	sb.set_corner_radius_all(6)
	return sb


static func make_progress_fill_style(fill: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(6)
	return sb
