class_name UiStyle
extends RefCounted
## The game's look in one place: palette, fonts and the project theme.
## "Notizblock bei Nacht": dark ink-blue panels, Textmarker-yellow for what
## matters, Rotstift-red for danger. All text uses our own pixel font
## "Fristlos Pixel" (assets/fonts/pixel_*.res, CC0, drawn in
## tests/make_pixel_font.py): regular, bold, and both with a dark outline.
## Font sizes 12-19 draw at 2x, 20-27 at 3x ... (always whole pixels), boxes
## have cut pixel corners and hard shadows.
##
## The theme is saved as assets/ui/theme.tres (project setting
## gui/theme/custom), so every Control and Label3D uses it without code.
## After changing make_theme() run:
##   Godot --headless --path game-3-atmosphere -s res://tests/build_theme.gd
## Code-built UI uses the type variations (Button.theme_type_variation):
## "PrimaryButton", "TitleLabel", "HeadingLabel", "DimLabel", "CardPanel", "HudPanel".

const C_BG := Color("12141c")
const C_PANEL := Color("1b1f2d")
const C_PANEL_HI := Color("252a3c")
const C_LINE := Color("343b52")
const C_TEXT := Color("eef0f5")
const C_DIM := Color("9aa1b5")
const C_MARKER := Color("ffd23f")     ## Textmarker: primary actions, highlights
const C_INK := Color("1a1c24")        ## text on the marker colour
const C_RED := Color("ff5a5f")        ## Rotstift: stress, deadlines, failure
const C_BLUE := Color("5b9dff")       ## Prüfungssicherheit
const C_GREEN := Color("6fd08c")      ## Sättigung, success
const C_PAPER := Color("f4eedc")

const FONT_DIR := "res://assets/fonts/pixel_%s.res"
const THEME_PATH := "res://assets/ui/theme.tres"

static var _fonts := {}


static func _pixel(variant: String) -> Font:
	if not _fonts.has(variant):
		_fonts[variant] = load(FONT_DIR % variant)
	return _fonts[variant]


## The pixel font; weights from 750 up are bold (keeps the old weight calls).
static func font(weight := 600) -> Font:
	return _pixel("bold" if weight >= 750 else "regular")


## Titles, grades, stamps: bold pixel font.
static func marker() -> Font:
	return _pixel("bold")


## Pixel font with a dark 1 px outline drawn into the letters (bitmap fonts
## have no outline_size): world labels, text over busy backgrounds.
static func outlined(bold := true) -> Font:
	return _pixel("bold_outline" if bold else "regular_outline")


## Pixel box: corners cut at 45° (at most 6 px, no rounding, no smoothing).
static func box(bg: Color, radius := 12, border := 0, border_color := C_LINE, margin := 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(mini(radius, 6))
	sb.corner_detail = 1
	sb.set_border_width_all(mini(border, 1) * 2 if border > 0 else 0)
	sb.border_color = border_color
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = false
	return sb


## Hard pixel shadow (no blur) below and right of a box.
static func hard_shadow(sb: StyleBoxFlat, offset := Vector2(4, 4), alpha := 0.45) -> void:
	sb.shadow_color = Color(0, 0, 0, alpha)
	sb.shadow_size = 1
	sb.shadow_offset = offset


## Tactile key-cap button: a darker 4 px edge at the bottom that shrinks when pressed.
static func _button_box(bg: Color, edge: Color, pressed := false) -> StyleBoxFlat:
	var sb := box(bg, 12, 0)
	sb.border_color = edge
	sb.border_width_bottom = 1 if pressed else 4
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 10 + (3 if pressed else 0)
	sb.content_margin_bottom = 10
	return sb


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(600)
	t.default_font_size = 16

	t.set_color("font_color", "Label", C_TEXT)
	t.set_constant("line_spacing", "Label", 2)

	# Buttons
	t.set_font("font", "Button", font(800))
	t.set_font_size("font_size", "Button", 16)
	t.set_stylebox("normal", "Button", _button_box(C_PANEL_HI, Color("141724")))
	var hover := _button_box(Color("2f3550"), Color("141724"))
	hover.border_width_left = 2
	hover.border_width_right = 2
	hover.border_width_top = 2
	hover.border_color = C_MARKER.darkened(0.25)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", _button_box(Color("1d2133"), Color("141724"), true))
	t.set_stylebox("hover_pressed", "Button", _button_box(Color("1d2133"), Color("141724"), true))
	t.set_stylebox("disabled", "Button", _button_box(Color(C_PANEL_HI, 0.5), Color(0, 0, 0, 0.2)))
	var focus := box(Color.TRANSPARENT, 14, 3, C_MARKER, 0)
	focus.draw_center = false
	focus.set_expand_margin_all(3)
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", C_MARKER)
	t.set_color("font_hover_pressed_color", "Button", C_MARKER)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", C_DIM)

	t.add_type("PrimaryButton")
	t.set_type_variation("PrimaryButton", "Button")
	t.set_stylebox("normal", "PrimaryButton", _button_box(C_MARKER, Color("c49b12")))
	t.set_stylebox("hover", "PrimaryButton", _button_box(Color("ffde6b"), Color("c49b12")))
	t.set_stylebox("pressed", "PrimaryButton", _button_box(Color("f0c228"), Color("c49b12"), true))
	t.set_stylebox("hover_pressed", "PrimaryButton", _button_box(Color("f0c228"), Color("c49b12"), true))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "PrimaryButton", C_INK)
	var pfocus := box(Color.TRANSPARENT, 14, 3, Color.WHITE, 0)
	pfocus.draw_center = false
	pfocus.set_expand_margin_all(3)
	t.set_stylebox("focus", "PrimaryButton", pfocus)

	# Panels
	var panel := box(Color(C_PANEL, 0.96), 16, 1, C_LINE, 16)
	hard_shadow(panel, Vector2(4, 4), 0.35)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.add_type("CardPanel")
	t.set_type_variation("CardPanel", "PanelContainer")
	var card := box(Color(C_PANEL, 0.98), 18, 2, C_LINE, 30)
	hard_shadow(card, Vector2(6, 6), 0.45)
	t.set_stylebox("panel", "CardPanel", card)
	t.add_type("HudPanel")
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", box(Color(C_BG, 0.82), 14, 1, Color(C_LINE, 0.8), 14))

	# Labels
	t.add_type("TitleLabel")
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", marker())
	t.set_font_size("font_size", "TitleLabel", 96)
	t.set_color("font_color", "TitleLabel", C_MARKER)
	t.set_color("font_shadow_color", "TitleLabel", Color("8a5a00"))
	t.set_constant("shadow_offset_x", "TitleLabel", 6)
	t.set_constant("shadow_offset_y", "TitleLabel", 6)
	t.add_type("HeadingLabel")
	t.set_type_variation("HeadingLabel", "Label")
	t.set_font("font", "HeadingLabel", marker())
	t.set_font_size("font_size", "HeadingLabel", 40)
	t.set_color("font_color", "HeadingLabel", C_TEXT)
	t.add_type("DimLabel")
	t.set_type_variation("DimLabel", "Label")
	t.set_color("font_color", "DimLabel", C_DIM)
	t.set_font_size("font_size", "DimLabel", 16)

	# Bars and lines
	t.set_stylebox("background", "ProgressBar", box(Color("2a2f42"), 6, 0, C_LINE, 0))
	t.set_stylebox("fill", "ProgressBar", box(C_BLUE, 6, 0, C_LINE, 0))
	t.set_font("font", "ProgressBar", font(800))
	t.set_font_size("font_size", "ProgressBar", 12)
	var line := StyleBoxLine.new()
	line.color = C_LINE
	line.thickness = 2
	t.set_stylebox("separator", "HSeparator", line)
	t.set_constant("separation", "HSeparator", 10)
	var vline := StyleBoxLine.new()
	vline.color = C_LINE
	vline.thickness = 2
	vline.vertical = true
	t.set_stylebox("separator", "VSeparator", vline)

	# Rich text (dialogue, phone)
	t.set_font("normal_font", "RichTextLabel", font(600))
	t.set_font("bold_font", "RichTextLabel", font(900))
	t.set_color("default_color", "RichTextLabel", C_TEXT)

	# Scrollbars: thin and quiet
	var grab := box(C_LINE, 4, 0, C_LINE, 0)
	grab.content_margin_left = 4
	grab.content_margin_right = 4
	var grab_hi := box(C_DIM, 4, 0, C_LINE, 0)
	var track := box(Color(0, 0, 0, 0.15), 4, 0, C_LINE, 0)
	track.content_margin_left = 4
	track.content_margin_right = 4
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("grabber", sb, grab)
		t.set_stylebox("grabber_highlight", sb, grab_hi)
		t.set_stylebox("grabber_pressed", sb, grab_hi)
		t.set_stylebox("scroll", sb, track)

	t.set_stylebox("panel", "TooltipPanel", box(C_PANEL_HI, 8, 1, C_LINE, 8))
	t.set_color("font_color", "TooltipLabel", C_TEXT)
	return t


## World labels (Label3D): outlined pixel font, crisp pixels. level.gd calls
## this for every Label3D of a level, so scenes need no font settings.
static func pixel_label3d(l: Label3D) -> void:
	l.font = outlined(true)
	l.outline_size = 0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST


## A Label with a type variation ("TitleLabel", "HeadingLabel", "DimLabel" or "").
static func label(parent: Node, text: String, variation := "", size := 0, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, action: Callable, primary := false, min_size := Vector2(300, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "PrimaryButton" if primary else ""
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(Audio.play.bind("click", 0.04))
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


## Dark squared paper with a red margin line, drawn once.
static func paper_background() -> Control:
	var bg := Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func() -> void:
		bg.draw_rect(Rect2(Vector2.ZERO, bg.size), C_BG)
		var step := 28.0
		var grid := Color(1, 1, 1, 0.035)
		var x := 0.0
		while x < bg.size.x:
			bg.draw_line(Vector2(x, 0), Vector2(x, bg.size.y), grid)
			x += step
		var y := 0.0
		while y < bg.size.y:
			bg.draw_line(Vector2(0, y), Vector2(bg.size.x, y), grid)
			y += step
		bg.draw_line(Vector2(96, 0), Vector2(96, bg.size.y), Color(C_RED, 0.28), 2.0))
	bg.resized.connect(bg.queue_redraw)
	return bg
