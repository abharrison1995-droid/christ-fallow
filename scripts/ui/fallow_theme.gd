extends RefCounted

const IronTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")

## Iron & Oxblood (Blend A) unified palette tokens.
const INK := Color("#151413")
const SURFACE := Color("#1A1816")
const EDGE := Color("#8A7248")
const MAP_SHROUD := Color("#0E0D0C")
const BONE := Color("#EFE9DC")
const MUTED := Color("#A69E91")
const GOLD := Color("#A88948")
const MOSS := Color("#749464")
const DANGER := Color("#B53E36")
const ICE := Color("#9fd6cf")

## Pre-campaign & drawer aliases mapped onto Iron & Oxblood dark obsidian tokens.
const LEDGER_BG := Color("#121110")
const LEDGER_MAT := Color("#0E0D0C")
const LEDGER_SURFACE := Color("#1A1816")
const LEDGER_HOVER := Color("#201E1B")
const LEDGER_INK := Color("#EFE9DC")
const LEDGER_MUTED := Color("#A69E91")
const LEDGER_EDGE := Color("#8A7248")
const LEDGER_DISABLED_BG := Color("#22201D")
const LEDGER_DISABLED_INK := Color("#6B655C")
const OCHRE_RED := Color("#8C231E")
const OCHRE_RED_HOVER := Color("#A32C26")
const OCHRE_RUST := Color("#B53E36")
const SAND_WASH := Color("#201E1B")
const SAND_HOVER := Color("#272420")
const SLAB := Color("#151413")
const SOOT := Color("#1D1B18")
const BONE_INK := Color("#EFE9DC")
const UMBER_INK := Color("#A69E91")
const DISABLED_SLAB := Color("#22201D")
const DISABLED_INK := Color("#6B655C")
const OCHRE_DISABLED_INK := Color("#6B655C")

const BODY_FONT_PATH := "res://assets/ui/fonts/SourceSans3-Variable.ttf"

static var _body_font: Font
static var _body_bold_font: Font
static var _display_font: Font
static var _icon_cache: Dictionary = {}


static func _make_variable_font(path: String, weight: int, tabular: bool, fallback_names: PackedStringArray) -> Font:
	if ResourceLoader.exists(path):
		var base_font: Font = load(path) as Font
		if base_font != null:
			var variation := FontVariation.new()
			variation.base_font = base_font
			# Godot 4.3 ignores the bare "wght" tag here, which left every face at the file's default (ExtraLight 200).
			variation.variation_opentype = {"weight": weight}
			if tabular:
				variation.opentype_features = {"tnum": 1}
			return variation
	var fallback := SystemFont.new()
	fallback.font_names = fallback_names
	if weight >= 600:
		fallback.font_weight = weight
	return fallback


static func body_font() -> Font:
	if _body_font == null:
		_body_font = _make_variable_font(BODY_FONT_PATH, 450, true, PackedStringArray(["Segoe UI", "DejaVu Sans"]))
	return _body_font


static func body_bold_font() -> Font:
	if _body_bold_font == null:
		_body_bold_font = _make_variable_font(BODY_FONT_PATH, 650, true, PackedStringArray(["Segoe UI Semibold", "Segoe UI", "DejaVu Sans"]))
	return _body_bold_font


static func display_font() -> Font:
	return IronTheme.display_font(true)


static func icon_texture(icon_id: String) -> Texture2D:
	if _icon_cache.has(icon_id):
		return _icon_cache[icon_id] as Texture2D
	var path := "res://assets/ui/icons/%s.svg" % icon_id
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_icon_cache[icon_id] = tex
	return tex


static func panel(color: Color = INK, edge: Color = EDGE, padding: int = 14, radius: int = 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style


static func create() -> Theme:
	return IronTheme.shared()


## The soot button and the borderless choice row, shared by the title ledger and the campaign slab so
## Create Your Chieftain reads the same on either (Job 36).
static func _add_soot_and_choice(result: Theme, bold: Font) -> void:
	result.set_type_variation("SootButton", "Button")
	result.set_stylebox("normal", "SootButton", _row_style(SOOT, SOOT, 16, 1))
	result.set_stylebox("hover", "SootButton", _row_style(Color("40362d"), SOOT, 16, 1))
	result.set_stylebox("pressed", "SootButton", _row_style(Color("1b1714"), SOOT, 16, 1))
	result.set_stylebox("disabled", "SootButton", _row_style(DISABLED_SLAB, DISABLED_SLAB, 16, 1))
	result.set_stylebox("focus", "SootButton", _outline(OCHRE_RED))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "SootButton", BONE_INK)
	result.set_color("font_disabled_color", "SootButton", DISABLED_INK)

	# Borderless choice rows: the chosen one gets the sand wash and an ochre mark down its left edge.
	result.set_type_variation("ChoiceRow", "Button")
	var chosen := _row_style(SAND_WASH, OCHRE_RED, 14, 0)
	chosen.border_width_left = 4
	result.set_stylebox("normal", "ChoiceRow", _row_style(Color.TRANSPARENT, Color.TRANSPARENT, 14, 0))
	result.set_stylebox("hover", "ChoiceRow", _row_style(SAND_HOVER, SAND_HOVER, 14, 0))
	result.set_stylebox("pressed", "ChoiceRow", chosen)
	result.set_stylebox("hover_pressed", "ChoiceRow", chosen)
	result.set_stylebox("disabled", "ChoiceRow", _row_style(Color.TRANSPARENT, Color.TRANSPARENT, 14, 0))
	result.set_stylebox("focus", "ChoiceRow", _outline(OCHRE_RED))
	result.set_font("font", "ChoiceRow", bold)
	result.set_font_size("font_size", "ChoiceRow", 16)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "ChoiceRow", LEDGER_INK)
	result.set_color("font_disabled_color", "ChoiceRow", DISABLED_INK)


static func create_bone_ledger() -> Theme:
	return IronTheme.shared()


static func _button_style(color: Color, edge: Color, radius: int = 4) -> StyleBoxFlat:
	var style := panel(color, edge, 6, radius)
	style.content_margin_left = 11
	style.content_margin_right = 11
	return style


static func label(value: String, variation: StringName = &"", size: int = 0) -> Label:
	var result := Label.new()
	result.text = value
	result.theme_type_variation = variation
	if size > 0:
		result.add_theme_font_size_override("font_size", size)
	return result


static func button(caption: String, action: Callable, variation: StringName = &"") -> Button:
	var result := Button.new()
	result.text = caption
	result.theme_type_variation = variation
	result.pressed.connect(action)
	return result


## A flat row or button face: `border` 0 draws no edge at all.
static func _row_style(color: Color, edge: Color, margin_x: int, border: int) -> StyleBoxFlat:
	var style := panel(color, edge, 6, 4)
	style.set_border_width_all(border)
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	return style


static func _outline(edge: Color) -> StyleBoxFlat:
	var style := panel(Color.TRANSPARENT, edge, 0, 4)
	style.set_border_width_all(2)
	return style


## Iron & Oxblood dark-slab ink helpers (high contrast on #151413 obsidian surfaces).
const SLAB_INK := Color("#EFE9DC")
const HEADING_INK := Color("#EFE9DC")
const GOLD_INK := Color("#C5A45E")
const MOSS_INK := Color("#88AC76")
const ICE_INK := Color("#9fd6cf")
const CARD_SAND := Color("#1A1816")
const CARD_RULE := Color("#574932")
const DISPLAY_BOLD_PATH := "res://assets/ui/fonts/Cinzel-Variable.ttf"
const DISPLAY_SEMIBOLD_PATH := "res://assets/ui/fonts/Cinzel-Variable.ttf"


## Returns a crisp readable colour on the dark obsidian slab.
static func ink(color: Color) -> Color:
	if color.is_equal_approx(BONE) or color.is_equal_approx(Color.WHITE):
		return BONE
	if color.is_equal_approx(MUTED):
		return IronTheme.ASH
	if color.is_equal_approx(GOLD):
		return IronTheme.GOLD_HOVER
	if color.is_equal_approx(MOSS):
		return MOSS_INK
	if color.is_equal_approx(DANGER) or color.is_equal_approx(OCHRE_RED) or color.is_equal_approx(OCHRE_RUST):
		return IronTheme.SHORTAGE
	if color.is_equal_approx(ICE):
		return ICE_INK
	if color.get_luminance() >= 0.32:
		return color
	return BONE


static func display_bold_font() -> Font:
	return IronTheme.display_font(true)


static func display_semibold_font() -> Font:
	return IronTheme.display_font(false)


## An obsidian sub-card on the slab; `marked` adds the antique-gold bar down its left edge.
static func card_style(marked: bool = false, padding: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = IronTheme.ROW_LIFT if marked else IronTheme.SUBCARD
	style.border_color = IronTheme.GOLD if marked else Color(IronTheme.BRASS_DIM, 0.55)
	style.set_border_width_all(0 if marked else 1)
	if marked:
		style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.set_content_margin_all(padding)
	if marked:
		style.content_margin_left = padding + 2
	return style


static func _flat(color: Color, edge: Color, border: int, margin_x: int, margin_y: int = 6, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	return style


static func _pixel_icon(width: int, height: int, painter: Callable) -> ImageTexture:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in height:
		for x in width:
			var c: Color = painter.call(x, y)
			if c.a > 0.0:
				image.set_pixel(x, y, c)
	return ImageTexture.create_from_image(image)


static func _arrow_icon(color: Color) -> ImageTexture:
	return _pixel_icon(12, 8, func(x: int, y: int) -> Color:
		return color if absf(float(x) - 5.5) <= 5.5 - float(y) * 0.8 and y < 7 else Color.TRANSPARENT)


static func _box_icon(checked: bool) -> ImageTexture:
	return _pixel_icon(18, 18, func(x: int, y: int) -> Color:
		var edge := x == 0 or y == 0 or x == 17 or y == 17
		if not checked:
			return UMBER_INK if edge else Color("f4ecdd")
		if edge:
			return OCHRE_RUST
		# A bone tick on red ochre.
		var on_tick := (x >= 4 and x <= 7 and absi(y - (x + 5)) <= 1) or (x >= 7 and x <= 13 and absi(y - (19 - x)) <= 1)
		return BONE_INK if on_tick else OCHRE_RED)


static func _toggle_icon(on: bool) -> ImageTexture:
	return _pixel_icon(38, 20, func(x: int, y: int) -> Color:
		var cx := clampf(float(x), 10.0, 28.0)
		var inside := Vector2(float(x) - cx, float(y) - 9.5).length() <= 9.5
		if not inside:
			return Color.TRANSPARENT
		var knob_x := 28.0 if on else 10.0
		if Vector2(float(x) - knob_x, float(y) - 9.5).length() <= 6.5:
			return Color("f4ecdd")
		return OCHRE_RED if on else SOOT)


static func create_ochre() -> Theme:
	return IronTheme.shared()
