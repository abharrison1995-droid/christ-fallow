extends RefCounted

## War Drum Obsidian (in-campaign & bridging modals) tokens.
const INK := Color("15110e")
const SURFACE := Color("221c17")
const EDGE := Color("6f553c")
const MAP_SHROUD := Color("101513")
const BONE := Color("f3ead7")
const MUTED := Color("c8b79f")
const GOLD := Color("e89b4f")
const MOSS := Color("a9c790")
const DANGER := Color("e88370")
const ICE := Color("9fd6cf")

## Bone Ledger (pre-campaign title, awakening, load, title settings) tokens.
const LEDGER_BG := Color("e3d5ba")
const LEDGER_MAT := Color("c9b594")
const LEDGER_SURFACE := Color("e6d9bf")
const LEDGER_HOVER := Color("d1b890")
const LEDGER_INK := Color("211812")
const LEDGER_MUTED := Color("4a3928")
const LEDGER_EDGE := Color("6e5840")
const LEDGER_DISABLED_BG := Color("eae0ca")
const LEDGER_DISABLED_INK := Color("82735e")
## Ochre & Bone (Job 36) accents on the Bone Ledger: red ochre for the one primary action, a sand wash and
## an ochre mark for the chosen row, soot for secondary actions. Rows carry no box border.
const OCHRE_RED := Color("b83b28")
const OCHRE_RED_HOVER := Color("cf4a34")
const OCHRE_RUST := Color("8e291a")
const SAND_WASH := Color("e5d7c1")
const SAND_HOVER := Color("eae0ce")
const SLAB := Color("efe6d5")
const SOOT := Color("2b241e")
const BONE_INK := Color("faf5eb")
const UMBER_INK := Color("5b4f43")
const DISABLED_SLAB := Color("dcd4c6")
const DISABLED_INK := Color("9a8f82")
## The in-game Ochre & Bone menus need a darker disabled ink to stay legible on sand (Job 36).
const OCHRE_DISABLED_INK := Color("6e6253")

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


## Job 36 (owner, 15 Dec): Barlow Semi Condensed Bold is the one display face on every screen; Cinzel is gone.
static func display_font() -> Font:
	if _display_font == null:
		_display_font = display_bold_font()
	return _display_font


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
	var result := Theme.new()
	var disp: Font = display_font()
	var body: Font = body_font()
	var bold: Font = body_bold_font()
	result.default_font = body
	result.default_font_size = 15
	result.set_color("font_color", "Label", BONE)
	result.set_color("default_color", "RichTextLabel", BONE)
	result.set_constant("separation", "VBoxContainer", 10)
	result.set_constant("separation", "HBoxContainer", 10)
	result.set_constant("h_separation", "GridContainer", 10)
	result.set_constant("v_separation", "GridContainer", 10)
	result.set_stylebox("panel", "PanelContainer", panel(Color(0.082, 0.067, 0.055, 0.90), EDGE, 12, 5))
	result.set_stylebox("panel", "PopupPanel", panel(Color(0.082, 0.067, 0.055, 0.96), EDGE, 10, 5))
	result.set_stylebox("panel", "PopupMenu", panel(INK, EDGE, 8, 4))
	result.set_stylebox("hover", "PopupMenu", panel(SURFACE, GOLD, 6, 3))
	result.set_color("font_color", "PopupMenu", BONE)
	result.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	result.set_color("font_disabled_color", "PopupMenu", Color("8a7c6b"))

	var focus := panel(Color.TRANSPARENT, GOLD, 0, 4)
	focus.set_border_width_all(2)
	var active_drum := _button_style(Color("4c2416"), GOLD, 4)
	active_drum.border_width_bottom = 2
	var hover_active_drum := _button_style(Color("5d2c1b"), GOLD, 4)
	hover_active_drum.border_width_bottom = 2
	for kind in ["Button", "OptionButton"]:
		result.set_font("font", kind, bold)
		result.set_stylebox("normal", kind, _button_style(Color(0.11, 0.088, 0.072, 0.94), EDGE, 4))
		result.set_stylebox("hover", kind, _button_style(Color("2e231a"), Color("a47e57"), 4))
		result.set_stylebox("pressed", kind, active_drum)
		result.set_stylebox("hover_pressed", kind, hover_active_drum)
		result.set_stylebox("disabled", kind, _button_style(Color("191410"), Color("3e3226"), 4))
		result.set_stylebox("focus", kind, focus)
		result.set_color("font_color", kind, BONE)
		result.set_color("font_hover_color", kind, Color("faf3e3"))
		result.set_color("font_pressed_color", kind, Color("fff4df"))
		result.set_color("font_hover_pressed_color", kind, Color.WHITE)
		result.set_color("font_focus_color", kind, Color("faf3e3"))
		result.set_color("font_disabled_color", kind, Color("8a7c6b"))

	result.set_type_variation("PrimaryButton", "Button")
	result.set_stylebox("normal", "PrimaryButton", _button_style(Color("d48d46"), GOLD, 4))
	result.set_stylebox("hover", "PrimaryButton", _button_style(Color("e8a660"), BONE, 4))
	result.set_stylebox("pressed", "PrimaryButton", _button_style(Color("b67434"), GOLD, 4))
	result.set_stylebox("hover_pressed", "PrimaryButton", _button_style(Color("c27f3c"), BONE, 4))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "PrimaryButton", Color("1a130d"))

	# Ochre & Bone rail links (Job 36): borderless, an ochre underline marks the open drawer.
	result.set_type_variation("RailLink", "Button")
	var rail_open := _button_style(Color(0.13, 0.105, 0.085, 0.9), GOLD, 4)
	rail_open.set_border_width_all(0)
	rail_open.border_width_bottom = 2
	var rail_plain := _button_style(Color.TRANSPARENT, Color.TRANSPARENT, 4)
	rail_plain.set_border_width_all(0)
	var rail_hover := _button_style(SURFACE, SURFACE, 4)
	rail_hover.set_border_width_all(0)
	result.set_stylebox("normal", "RailLink", rail_plain)
	result.set_stylebox("hover", "RailLink", rail_hover)
	result.set_stylebox("pressed", "RailLink", rail_open)
	result.set_stylebox("hover_pressed", "RailLink", rail_open)
	result.set_stylebox("disabled", "RailLink", rail_plain)
	result.set_color("font_color", "RailLink", Color("e2d5bf"))
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "RailLink", BONE)

	result.set_type_variation("MenuButtonRow", "Button")
	var menu := _button_style(Color(0.095, 0.076, 0.062, 0.92), EDGE, 4)
	menu.content_margin_left = 18
	menu.content_margin_right = 18
	var menu_hover := _button_style(Color("2e231a"), GOLD, 4)
	menu_hover.content_margin_left = 18
	menu_hover.content_margin_right = 18
	result.set_stylebox("normal", "MenuButtonRow", menu)
	result.set_stylebox("hover", "MenuButtonRow", menu_hover)
	result.set_font("font", "MenuButtonRow", disp)
	result.set_font_size("font_size", "MenuButtonRow", 18)

	result.set_stylebox("normal", "LineEdit", panel(Color("120e0b"), EDGE, 9, 4))
	result.set_stylebox("focus", "LineEdit", focus)
	result.set_color("font_color", "LineEdit", BONE)
	result.set_color("caret_color", "LineEdit", GOLD)
	result.set_color("selection_color", "LineEdit", Color("6e4b2b"))
	result.set_stylebox("background", "ProgressBar", panel(Color("120e0b"), EDGE, 0, 3))
	result.set_stylebox("fill", "ProgressBar", panel(Color("b85d3b"), GOLD, 0, 3))
	result.set_stylebox("scroll", "VScrollBar", panel(Color("14100d"), EDGE, 4))
	result.set_stylebox("grabber", "VScrollBar", panel(Color("7d6449"), EDGE, 5))
	result.set_stylebox("grabber_highlight", "VScrollBar", panel(GOLD, EDGE, 5))
	result.set_stylebox("grabber_pressed", "VScrollBar", panel(GOLD, EDGE, 5))
	result.set_stylebox("slider", "HSlider", panel(Color("120e0b"), EDGE, 4))
	result.set_stylebox("grabber_area", "HSlider", panel(Color("a57444"), GOLD, 4))
	result.set_stylebox("grabber_area_highlight", "HSlider", panel(GOLD, GOLD, 4))
	result.set_stylebox("panel", "TabContainer", panel(SURFACE, EDGE, 14, 5))
	result.set_stylebox("tab_selected", "TabContainer", _button_style(SURFACE, GOLD, 4))
	result.set_stylebox("tab_unselected", "TabContainer", _button_style(INK, EDGE, 4))
	result.set_stylebox("tab_hovered", "TabContainer", _button_style(Color("2e231a"), GOLD, 4))
	result.set_color("font_selected_color", "TabContainer", BONE)
	result.set_color("font_unselected_color", "TabContainer", MUTED)
	result.set_color("font_hovered_color", "TabContainer", BONE)

	result.set_type_variation("DisplayTitle", "Label")
	result.set_font("font", "DisplayTitle", disp)
	result.set_font_size("font_size", "DisplayTitle", 36)
	result.set_type_variation("SectionTitle", "Label")
	result.set_font("font", "SectionTitle", disp)
	result.set_font_size("font_size", "SectionTitle", 22)
	result.set_color("font_color", "SectionTitle", GOLD)
	result.set_type_variation("QuietLabel", "Label")
	result.set_color("font_color", "QuietLabel", MUTED)
	return result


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
	var result := Theme.new()
	var disp: Font = display_font()
	var body: Font = body_font()
	var bold: Font = body_bold_font()
	result.default_font = body
	result.default_font_size = 15
	result.set_color("font_color", "Label", LEDGER_INK)
	result.set_color("default_color", "RichTextLabel", LEDGER_INK)
	result.set_constant("separation", "VBoxContainer", 10)
	result.set_constant("separation", "HBoxContainer", 10)
	result.set_constant("h_separation", "GridContainer", 10)
	result.set_constant("v_separation", "GridContainer", 10)

	var ledger_panel := panel(LEDGER_BG, LEDGER_EDGE, 14, 4)
	ledger_panel.set_border_width_all(2)
	result.set_stylebox("panel", "PanelContainer", ledger_panel)
	result.set_stylebox("panel", "PopupPanel", ledger_panel)
	result.set_stylebox("panel", "PopupMenu", panel(LEDGER_SURFACE, LEDGER_EDGE, 8, 4))
	result.set_stylebox("hover", "PopupMenu", panel(LEDGER_HOVER, LEDGER_INK, 6, 3))
	result.set_color("font_color", "PopupMenu", LEDGER_INK)
	result.set_color("font_hover_color", "PopupMenu", LEDGER_INK)
	result.set_color("font_disabled_color", "PopupMenu", LEDGER_DISABLED_INK)

	var focus := panel(Color.TRANSPARENT, GOLD, 0, 4)
	focus.set_border_width_all(2)
	for kind in ["Button", "OptionButton"]:
		result.set_font("font", kind, bold)
		result.set_stylebox("normal", kind, _button_style(LEDGER_SURFACE, LEDGER_EDGE, 4))
		result.set_stylebox("hover", kind, _button_style(LEDGER_HOVER, LEDGER_INK, 4))
		var pressed_sb := _button_style(LEDGER_INK, GOLD, 4)
		pressed_sb.set_border_width_all(2)
		result.set_stylebox("pressed", kind, pressed_sb)
		result.set_stylebox("hover_pressed", kind, pressed_sb)
		result.set_stylebox("disabled", kind, _button_style(LEDGER_DISABLED_BG, Color("b8aa93"), 4))
		result.set_stylebox("focus", kind, focus)
		result.set_color("font_color", kind, LEDGER_INK)
		result.set_color("font_hover_color", kind, Color("16100b"))
		result.set_color("font_pressed_color", kind, Color("f4ead5"))
		result.set_color("font_hover_pressed_color", kind, Color("f4ead5"))
		result.set_color("font_focus_color", kind, LEDGER_INK)
		result.set_color("font_disabled_color", kind, LEDGER_DISABLED_INK)

	result.set_type_variation("PrimaryButton", "Button")
	result.set_font("font", "PrimaryButton", disp)
	result.set_font_size("font_size", "PrimaryButton", 18)
	result.set_stylebox("normal", "PrimaryButton", _row_style(OCHRE_RED, OCHRE_RUST, 18, 1))
	result.set_stylebox("hover", "PrimaryButton", _row_style(OCHRE_RED_HOVER, OCHRE_RUST, 18, 1))
	result.set_stylebox("pressed", "PrimaryButton", _row_style(OCHRE_RUST, OCHRE_RUST, 18, 1))
	result.set_stylebox("disabled", "PrimaryButton", _row_style(DISABLED_SLAB, DISABLED_SLAB, 18, 1))
	result.set_stylebox("focus", "PrimaryButton", _outline(SOOT))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "PrimaryButton", BONE_INK)
	result.set_color("font_disabled_color", "PrimaryButton", DISABLED_INK)

	_add_soot_and_choice(result, bold)

	result.set_type_variation("MenuButtonRow", "Button")
	result.set_font("font", "MenuButtonRow", disp)
	result.set_font_size("font_size", "MenuButtonRow", 18)
	result.set_stylebox("normal", "MenuButtonRow", _row_style(Color.TRANSPARENT, Color.TRANSPARENT, 18, 0))
	result.set_stylebox("hover", "MenuButtonRow", _row_style(SAND_HOVER, SAND_HOVER, 18, 0))
	result.set_stylebox("pressed", "MenuButtonRow", _row_style(OCHRE_RUST, OCHRE_RUST, 18, 0))
	result.set_stylebox("disabled", "MenuButtonRow", _row_style(Color.TRANSPARENT, Color.TRANSPARENT, 18, 0))
	result.set_stylebox("focus", "MenuButtonRow", _outline(OCHRE_RED))
	result.set_color("font_color", "MenuButtonRow", LEDGER_INK)
	result.set_color("font_hover_color", "MenuButtonRow", Color("16100b"))
	result.set_color("font_pressed_color", "MenuButtonRow", BONE_INK)
	result.set_color("font_hover_pressed_color", "MenuButtonRow", BONE_INK)
	result.set_color("font_focus_color", "MenuButtonRow", LEDGER_INK)
	result.set_color("font_disabled_color", "MenuButtonRow", DISABLED_INK)

	var trough := panel(Color("e4d8c4"), Color("b9a98f"), 9, 3)
	trough.border_width_top = 2
	result.set_stylebox("normal", "LineEdit", trough)
	result.set_stylebox("focus", "LineEdit", focus)
	result.set_color("font_color", "LineEdit", LEDGER_INK)
	result.set_color("font_placeholder_color", "LineEdit", LEDGER_MUTED)
	result.set_color("caret_color", "LineEdit", LEDGER_INK)
	result.set_color("selection_color", "LineEdit", Color("c9ad82"))
	result.set_stylebox("background", "ProgressBar", panel(LEDGER_MAT, LEDGER_EDGE, 0, 3))
	result.set_stylebox("fill", "ProgressBar", panel(Color("9e3e26"), LEDGER_INK, 0, 3))
	result.set_stylebox("scroll", "VScrollBar", panel(LEDGER_MAT, LEDGER_EDGE, 4))
	result.set_stylebox("grabber", "VScrollBar", panel(LEDGER_EDGE, LEDGER_INK, 5))
	result.set_stylebox("grabber_highlight", "VScrollBar", panel(LEDGER_INK, GOLD, 5))
	result.set_stylebox("grabber_pressed", "VScrollBar", panel(LEDGER_INK, GOLD, 5))
	result.set_stylebox("slider", "HSlider", panel(LEDGER_MAT, LEDGER_EDGE, 4))
	result.set_stylebox("grabber_area", "HSlider", panel(Color("9e3e26"), LEDGER_INK, 4))
	result.set_stylebox("grabber_area_highlight", "HSlider", panel(GOLD, LEDGER_INK, 4))
	result.set_stylebox("panel", "TabContainer", panel(LEDGER_SURFACE, LEDGER_EDGE, 14, 4))
	result.set_stylebox("tab_selected", "TabContainer", _button_style(LEDGER_INK, GOLD, 4))
	result.set_stylebox("tab_unselected", "TabContainer", _button_style(LEDGER_MAT, LEDGER_EDGE, 4))
	result.set_stylebox("tab_hovered", "TabContainer", _button_style(LEDGER_HOVER, LEDGER_INK, 4))
	result.set_color("font_selected_color", "TabContainer", Color("f4ead5"))
	result.set_color("font_unselected_color", "TabContainer", LEDGER_INK)
	result.set_color("font_hovered_color", "TabContainer", LEDGER_INK)

	result.set_type_variation("DisplayTitle", "Label")
	result.set_font("font", "DisplayTitle", disp)
	result.set_font_size("font_size", "DisplayTitle", 36)
	result.set_color("font_color", "DisplayTitle", LEDGER_INK)
	result.set_type_variation("SectionTitle", "Label")
	result.set_font("font", "SectionTitle", disp)
	result.set_font_size("font_size", "SectionTitle", 22)
	result.set_color("font_color", "SectionTitle", OCHRE_RUST)
	result.set_type_variation("QuietLabel", "Label")
	result.set_color("font_color", "QuietLabel", LEDGER_MUTED)
	return result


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


## Ochre & Bone in-game menus (Job 36): ink colours for text on the limestone slab. The dark War Drum colours above
## still name meanings (gold = notable, moss = good, danger = bad); `ink()` gives each its readable deep ink.
const SLAB_INK := Color("1b1714")
const HEADING_INK := Color("5a3523")
const GOLD_INK := Color("8a5a1a")
const MOSS_INK := Color("3f5a2a")
const ICE_INK := Color("2f5a60")
const CARD_SAND := Color("e9dfcc")
const CARD_RULE := Color("b0a895")
const DISPLAY_BOLD_PATH := "res://assets/ui/fonts/BarlowSemiCondensed-Bold.ttf"
const DISPLAY_SEMIBOLD_PATH := "res://assets/ui/fonts/BarlowSemiCondensed-SemiBold.ttf"


## The deep ink for a War Drum text colour, so drawers that colour-code text stay readable on limestone.
static func ink(color: Color) -> Color:
	if color.is_equal_approx(BONE) or color.is_equal_approx(Color.WHITE):
		return SLAB_INK
	if color.is_equal_approx(MUTED):
		return UMBER_INK
	if color.is_equal_approx(GOLD):
		return GOLD_INK
	if color.is_equal_approx(MOSS):
		return MOSS_INK
	if color.is_equal_approx(DANGER):
		return OCHRE_RED
	if color.is_equal_approx(ICE):
		return ICE_INK
	if color.get_luminance() < 0.45:
		return color
	if color.s < 0.22:
		return Color(SLAB_INK, color.a)
	return Color.from_hsv(color.h, clampf(color.s, 0.55, 0.85), 0.42, color.a)


static func display_bold_font() -> Font:
	return load(DISPLAY_BOLD_PATH) as Font


static func display_semibold_font() -> Font:
	return load(DISPLAY_SEMIBOLD_PATH) as Font


## A sand card on the slab: no box edge; `marked` adds the red ochre mark down its left side.
static func card_style(marked: bool = false, padding: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(CARD_SAND, 0.72)
	style.border_color = OCHRE_RED if marked else Color(CARD_RULE, 0.55)
	style.set_border_width_all(0)
	if marked:
		style.border_width_left = 4
	else:
		style.border_width_bottom = 1
	style.set_corner_radius_all(4)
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


## The in-game menus' theme: limestone panels carry soot ink, red ochre for the one primary action, charred soot
## for secondary actions, an ochre underline for tabs and a sand wash for chosen rows. Set on the drawer frame,
## the unit inspector and the campaign modals; the HUD strips style themselves.
static func create_ochre() -> Theme:
	var result := Theme.new()
	var body: Font = body_font()
	var bold: Font = body_bold_font()
	var disp: Font = display_bold_font()
	var semi: Font = display_semibold_font()
	result.default_font = body
	result.default_font_size = 15
	result.set_color("font_color", "Label", SLAB_INK)
	result.set_color("default_color", "RichTextLabel", SLAB_INK)
	result.set_constant("separation", "VBoxContainer", 10)
	result.set_constant("separation", "HBoxContainer", 10)
	result.set_constant("h_separation", "GridContainer", 10)
	result.set_constant("v_separation", "GridContainer", 10)
	result.set_stylebox("panel", "PanelContainer", card_style(false, 14))
	result.set_stylebox("panel", "PopupPanel", _flat(SLAB, SOOT, 1, 10, 10))
	result.set_stylebox("panel", "PopupMenu", _flat(SLAB, SOOT, 1, 8, 8))
	result.set_stylebox("hover", "PopupMenu", _flat(SAND_WASH, SAND_WASH, 0, 6, 3))
	result.set_color("font_color", "PopupMenu", SLAB_INK)
	result.set_color("font_hover_color", "PopupMenu", SLAB_INK)
	result.set_color("font_disabled_color", "PopupMenu", OCHRE_DISABLED_INK)
	result.set_color("font_separator_color", "PopupMenu", UMBER_INK)
	result.set_font("font", "PopupMenu", body)
	result.set_stylebox("panel", "TooltipPanel", _flat(SLAB, SOOT, 1, 10, 7))
	result.set_color("font_color", "TooltipLabel", SLAB_INK)
	var rule := StyleBoxLine.new()
	rule.color = Color(CARD_RULE, 0.9)
	rule.thickness = 1
	result.set_stylebox("separator", "HSeparator", rule)
	result.set_constant("separation", "HSeparator", 6)
	var vrule := StyleBoxLine.new()
	vrule.color = Color(CARD_RULE, 0.9)
	vrule.vertical = true
	result.set_stylebox("separator", "VSeparator", vrule)

	var ring := _outline(OCHRE_RED)
	ring.expand_margin_left = 2
	ring.expand_margin_right = 2
	ring.expand_margin_top = 2
	ring.expand_margin_bottom = 2
	# Secondary actions: charred soot with bone text; a red ochre rim on hover, as in the component kit.
	result.set_font("font", "Button", bold)
	result.set_font_size("font_size", "Button", 15)
	result.set_stylebox("normal", "Button", _flat(SOOT, Color("1b1714"), 1, 14))
	result.set_stylebox("hover", "Button", _flat(Color("40362d"), OCHRE_RED, 2, 14))
	result.set_stylebox("pressed", "Button", _flat(OCHRE_RUST, Color("1b1714"), 1, 14))
	result.set_stylebox("hover_pressed", "Button", _flat(OCHRE_RUST, OCHRE_RED, 2, 14))
	result.set_stylebox("disabled", "Button", _flat(DISABLED_SLAB, Color(DISABLED_INK, 0.5), 1, 14))
	result.set_stylebox("focus", "Button", ring)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "Button", BONE_INK)
	result.set_color("font_disabled_color", "Button", OCHRE_DISABLED_INK)

	result.set_type_variation("PrimaryButton", "Button")
	result.set_font("font", "PrimaryButton", disp)
	result.set_font_size("font_size", "PrimaryButton", 17)
	result.set_stylebox("normal", "PrimaryButton", _flat(OCHRE_RED, OCHRE_RUST, 1, 18))
	result.set_stylebox("hover", "PrimaryButton", _flat(OCHRE_RED_HOVER, OCHRE_RUST, 1, 18))
	result.set_stylebox("pressed", "PrimaryButton", _flat(OCHRE_RUST, OCHRE_RUST, 1, 18))
	result.set_stylebox("hover_pressed", "PrimaryButton", _flat(OCHRE_RUST, OCHRE_RUST, 1, 18))
	result.set_stylebox("disabled", "PrimaryButton", _flat(DISABLED_SLAB, Color(DISABLED_INK, 0.5), 1, 18))
	result.set_stylebox("focus", "PrimaryButton", _outline(SOOT))

	_add_soot_and_choice(result, bold)

	# Dropdowns: a sand trough with an ink arrow.
	result.set_font("font", "OptionButton", bold)
	result.set_stylebox("normal", "OptionButton", _flat(Color("f4ecdd"), Color(UMBER_INK, 0.7), 1, 12))
	result.set_stylebox("hover", "OptionButton", _flat(SAND_WASH, SOOT, 1, 12))
	result.set_stylebox("pressed", "OptionButton", _flat(SAND_WASH, OCHRE_RED, 2, 12))
	result.set_stylebox("hover_pressed", "OptionButton", _flat(SAND_WASH, OCHRE_RED, 2, 12))
	result.set_stylebox("disabled", "OptionButton", _flat(DISABLED_SLAB, Color(DISABLED_INK, 0.5), 1, 12))
	result.set_stylebox("focus", "OptionButton", ring)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "OptionButton", SLAB_INK)
	result.set_color("font_disabled_color", "OptionButton", OCHRE_DISABLED_INK)
	result.set_icon("arrow", "OptionButton", _arrow_icon(SLAB_INK))

	# Tabs inside a panel (Colony sections, Settings): plain ink, a sand wash on hover, an ochre underline when open.
	result.set_type_variation("TabLink", "Button")
	var tab_open := _flat(Color.TRANSPARENT, OCHRE_RED, 0, 10, 5, 1)
	tab_open.border_width_bottom = 3
	var tab_plain := _flat(Color.TRANSPARENT, Color.TRANSPARENT, 0, 10, 5, 3)
	result.set_font("font", "TabLink", semi)
	result.set_font_size("font_size", "TabLink", 18)
	result.set_stylebox("normal", "TabLink", tab_plain)
	result.set_stylebox("hover", "TabLink", _flat(SAND_HOVER, SAND_HOVER, 0, 10, 5, 3))
	result.set_stylebox("pressed", "TabLink", tab_open)
	result.set_stylebox("hover_pressed", "TabLink", tab_open)
	result.set_stylebox("disabled", "TabLink", tab_plain)
	result.set_stylebox("focus", "TabLink", _outline(Color(OCHRE_RED, 0.6)))
	result.set_color("font_color", "TabLink", UMBER_INK)
	result.set_color("font_hover_color", "TabLink", SLAB_INK)
	result.set_color("font_focus_color", "TabLink", SLAB_INK)
	result.set_color("font_pressed_color", "TabLink", SLAB_INK)
	result.set_color("font_hover_pressed_color", "TabLink", SLAB_INK)
	result.set_color("font_disabled_color", "TabLink", OCHRE_DISABLED_INK)

	# Filter chips (Chronicle, warband classes): sand, ink when chosen.
	result.set_type_variation("ChipButton", "Button")
	result.set_font_size("font_size", "ChipButton", 14)
	result.set_stylebox("normal", "ChipButton", _flat(Color("f4ecdd"), Color(UMBER_INK, 0.55), 1, 10, 3))
	result.set_stylebox("hover", "ChipButton", _flat(SAND_WASH, SOOT, 1, 10, 3))
	result.set_stylebox("pressed", "ChipButton", _flat(SAND_WASH, OCHRE_RED, 2, 10, 3))
	result.set_stylebox("hover_pressed", "ChipButton", _flat(SAND_WASH, OCHRE_RED, 2, 10, 3))
	result.set_stylebox("disabled", "ChipButton", _flat(DISABLED_SLAB, DISABLED_SLAB, 1, 10, 3))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "ChipButton", SLAB_INK)

	# Borderless menu rows (Tribal Command links, Pause): the sand wash on hover with an ochre mark.
	result.set_type_variation("MenuButtonRow", "Button")
	var row_hover := _flat(SAND_WASH, OCHRE_RED, 0, 18, 6)
	row_hover.border_width_left = 4
	result.set_font("font", "MenuButtonRow", disp)
	result.set_font_size("font_size", "MenuButtonRow", 19)
	result.set_stylebox("normal", "MenuButtonRow", _flat(Color(CARD_SAND, 0.45), Color.TRANSPARENT, 0, 18, 6))
	result.set_stylebox("hover", "MenuButtonRow", row_hover)
	result.set_stylebox("pressed", "MenuButtonRow", row_hover)
	result.set_stylebox("hover_pressed", "MenuButtonRow", row_hover)
	result.set_stylebox("disabled", "MenuButtonRow", _flat(Color.TRANSPARENT, Color.TRANSPARENT, 0, 18, 6))
	result.set_stylebox("focus", "MenuButtonRow", _outline(Color(OCHRE_RED, 0.7)))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "MenuButtonRow", SLAB_INK)
	result.set_color("font_disabled_color", "MenuButtonRow", OCHRE_DISABLED_INK)

	# Borderless lists (Diplomacy factions): the sand wash with the ochre mark marks the chosen row.
	result.set_type_variation("ListRow", "Button")
	var list_chosen := _flat(SAND_WASH, OCHRE_RED, 0, 16, 7)
	list_chosen.border_width_left = 4
	result.set_font_size("font_size", "ListRow", 16)
	result.set_stylebox("normal", "ListRow", _flat(Color.TRANSPARENT, Color.TRANSPARENT, 0, 16, 7))
	result.set_stylebox("hover", "ListRow", _flat(SAND_HOVER, SAND_HOVER, 0, 16, 7))
	result.set_stylebox("pressed", "ListRow", list_chosen)
	result.set_stylebox("hover_pressed", "ListRow", list_chosen)
	result.set_stylebox("disabled", "ListRow", _flat(Color.TRANSPARENT, Color.TRANSPARENT, 0, 16, 7))
	result.set_stylebox("focus", "ListRow", _outline(Color(OCHRE_RED, 0.6)))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "ListRow", SLAB_INK)

	for kind in ["CheckBox", "CheckButton"]:
		result.set_font("font", kind, bold)
		for slot in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			result.set_stylebox(slot, kind, _flat(Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, 4))
		result.set_stylebox("hover", kind, _flat(SAND_HOVER, SAND_HOVER, 0, 4, 4))
		result.set_stylebox("focus", kind, _outline(Color(OCHRE_RED, 0.6)))
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			result.set_color(state, kind, SLAB_INK)
		result.set_color("font_disabled_color", kind, OCHRE_DISABLED_INK)
	result.set_icon("checked", "CheckBox", _box_icon(true))
	result.set_icon("unchecked", "CheckBox", _box_icon(false))
	result.set_icon("checked", "CheckButton", _toggle_icon(true))
	result.set_icon("unchecked", "CheckButton", _toggle_icon(false))

	var trough := _flat(Color("f4ecdd"), Color(UMBER_INK, 0.6), 1, 9, 6, 3)
	trough.border_width_top = 2
	result.set_stylebox("normal", "LineEdit", trough)
	result.set_stylebox("focus", "LineEdit", _outline(OCHRE_RED))
	result.set_color("font_color", "LineEdit", SLAB_INK)
	result.set_color("font_placeholder_color", "LineEdit", UMBER_INK)
	result.set_color("caret_color", "LineEdit", SLAB_INK)
	result.set_color("selection_color", "LineEdit", Color("c9ad82"))
	result.set_stylebox("background", "ProgressBar", _flat(Color("e2d2bb"), Color("3a2a20"), 1, 0, 0, 3))
	result.set_stylebox("fill", "ProgressBar", _flat(Color("c8984a"), Color("3a2a20"), 1, 0, 0, 3))
	result.set_color("font_color", "ProgressBar", SLAB_INK)
	result.set_color("font_outline_color", "ProgressBar", Color(1, 1, 1, 0))
	var track := _flat(Color(CARD_RULE, 0.35), Color.TRANSPARENT, 0, 3, 0, 3)
	var grab := _flat(Color(HEADING_INK, 0.55), Color.TRANSPARENT, 0, 3, 0, 3)
	var grab_hot := _flat(OCHRE_RED, Color.TRANSPARENT, 0, 3, 0, 3)
	for bar in ["VScrollBar", "HScrollBar"]:
		result.set_stylebox("scroll", bar, track)
		result.set_stylebox("scroll_focus", bar, track)
		result.set_stylebox("grabber", bar, grab)
		result.set_stylebox("grabber_highlight", bar, grab_hot)
		result.set_stylebox("grabber_pressed", bar, grab_hot)
	result.set_stylebox("slider", "HSlider", _flat(Color("e2d2bb"), Color(UMBER_INK, 0.6), 1, 0, 3, 3))
	result.set_stylebox("grabber_area", "HSlider", _flat(OCHRE_RED, OCHRE_RUST, 1, 0, 3, 3))
	result.set_stylebox("grabber_area_highlight", "HSlider", _flat(OCHRE_RED_HOVER, OCHRE_RUST, 1, 0, 3, 3))
	result.set_stylebox("panel", "TabContainer", card_style(false, 14))
	result.set_stylebox("tab_selected", "TabContainer", tab_open)
	result.set_stylebox("tab_unselected", "TabContainer", tab_plain)
	result.set_stylebox("tab_hovered", "TabContainer", _flat(SAND_HOVER, SAND_HOVER, 0, 10, 5, 3))
	result.set_font("font", "TabContainer", semi)
	result.set_font_size("font_size", "TabContainer", 18)
	result.set_color("font_selected_color", "TabContainer", SLAB_INK)
	result.set_color("font_unselected_color", "TabContainer", UMBER_INK)
	result.set_color("font_hovered_color", "TabContainer", SLAB_INK)

	result.set_type_variation("DisplayTitle", "Label")
	result.set_font("font", "DisplayTitle", disp)
	result.set_font_size("font_size", "DisplayTitle", 36)
	result.set_color("font_color", "DisplayTitle", SLAB_INK)
	result.set_type_variation("SectionTitle", "Label")
	result.set_font("font", "SectionTitle", disp)
	result.set_font_size("font_size", "SectionTitle", 20)
	result.set_color("font_color", "SectionTitle", HEADING_INK)
	result.set_type_variation("QuietLabel", "Label")
	result.set_color("font_color", "QuietLabel", UMBER_INK)
	return result
