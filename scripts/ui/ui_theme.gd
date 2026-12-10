class_name UITheme
extends RefCounted
## Shared pixel-style UI helpers: colors, styleboxes, fonts, bars, buttons.

const ARABIC_FONT := "res://assets/fonts/NotoSansArabic-Regular.ttf"

const BG := Color("#2b2340")
const PANEL := Color("#3a2e4f")
const PANEL_LIGHT := Color("#55436e")
const BORDER := Color("#7b6a9e")
const TEXT := Color("#f7f3e8")
const TEXT_DIM := Color("#b7b3c4")
const GOLD := Color("#f7d154")
const HP_COLOR := Color("#d94a4a")
const HP_BG := Color("#5a2a2a")
const XP_COLOR := Color("#9b59d0")
const XP_BG := Color("#3a2a55")

static var _font_cache: FontFile = null

static func font() -> Font:
	if _font_cache != null:
		return _font_cache
	if ResourceLoader.exists(ARABIC_FONT):
		_font_cache = load(ARABIC_FONT) as FontFile
	return _font_cache

static func is_ar() -> bool:
	return SaveManager.get_setting("language", "ar") == "ar"

static func apply_text(l: Label, size: int, color: Color = TEXT, outline: bool = true) -> void:
	if is_ar() and font() != null:
		l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("#2b2340"))
	l.add_theme_constant_override("outline_size", 3 if outline else 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar() else HORIZONTAL_ALIGNMENT_LEFT

static func panel_style(border: Color = BORDER, bg: Color = PANEL, w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb

static func button(btn: Button, text: String, bg: Color = PANEL_LIGHT, border: Color = TEXT) -> void:
	btn.text = text
	var normal := panel_style(border, bg)
	var hover := panel_style(border, bg.lightened(0.12))
	var pressed := panel_style(border, bg.darkened(0.2))
	var disabled := panel_style(Color("#55506b"), Color("#2b2340"))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD)
	btn.add_theme_color_override("font_pressed_color", TEXT)
	btn.add_theme_color_override("font_disabled_color", Color("#7e7a8e"))
	if is_ar() and font() != null:
		btn.add_theme_font_override("font", font())
	btn.add_theme_font_size_override("font_size", 14)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(func(): EventBus.sfx_requested.emit("ui"))

static func title_label(text: String, size: int, color: Color = GOLD) -> Label:
	var l := Label.new()
	l.text = text
	apply_text(l, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func bar(size: Vector2, fill_color: Color, bg_color: Color, border: Color = BORDER) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = size
	pb.show_percentage = false
	var bg_sb := panel_style(border, bg_color, 2)
	var fill_sb := panel_style(border, fill_color, 0)
	fill_sb.corner_radius_top_left = 2
	fill_sb.corner_radius_bottom_left = 2
	pb.add_theme_stylebox_override("background", bg_sb)
	pb.add_theme_stylebox_override("fill", fill_sb)
	return pb


## --- responsive layout helpers -------------------------------------------
## The game is designed for a 360x640 portrait screen, but phones come in many
## aspect ratios. These helpers anchor a control to a viewport edge instead of
## hard-coding pixel positions, so the UI follows the real screen edges.

static func anchor(c: Control, preset: int, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b

static func anchor_top_left(c: Control, l: float, t: float, r: float, b: float) -> void:
	anchor(c, Control.PRESET_TOP_LEFT, l, t, r, b)

static func anchor_top_right(c: Control, l: float, t: float, r: float, b: float) -> void:
	anchor(c, Control.PRESET_TOP_RIGHT, l, t, r, b)

static func anchor_bottom_left(c: Control, l: float, t: float, r: float, b: float) -> void:
	anchor(c, Control.PRESET_BOTTOM_LEFT, l, t, r, b)

static func anchor_bottom_right(c: Control, l: float, t: float, r: float, b: float) -> void:
	anchor(c, Control.PRESET_BOTTOM_RIGHT, l, t, r, b)

static func anchor_top_wide(c: Control, l: float, t: float, r: float, b: float) -> void:
	anchor(c, Control.PRESET_TOP_WIDE, l, t, r, b)

static func anchor_bottom_wide(c: Control, l: float, t: float, r: float, b: float) -> void:
	anchor(c, Control.PRESET_BOTTOM_WIDE, l, t, r, b)

## Pixels covered by a display cutout (notch) at the top and by the gesture
## bar at the bottom. Returns zero on devices without either.
static func safe_insets(vp_size: Vector2) -> Vector2:
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var s := vp_size / win
	var top := float(safe.position.y) * s.y
	var bottom := (win.y - float(safe.end.y)) * s.y
	return Vector2(top, bottom)

## Centers a panel in the viewport. Call it once the content is laid out so
## the real size is known.
static func center_panel(panel: Control) -> void:
	var vp := panel.get_viewport_rect().size
	var s := panel.get_combined_minimum_size()
	if s.x < 1.0 or s.y < 1.0:
		s = panel.custom_minimum_size
	panel.position = Vector2(roundf((vp.x - s.x) * 0.5), roundf((vp.y - s.y) * 0.5))

static func hspacer(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c
