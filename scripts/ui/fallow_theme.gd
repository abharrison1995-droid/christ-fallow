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

const BODY_FONT_PATH := "res://assets/ui/fonts/SourceSans3-Variable.ttf"
const DISPLAY_FONT_PATH := "res://assets/ui/fonts/Cinzel-Variable.ttf"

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
			variation.variation_opentype = {"wght": weight}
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
	if _display_font == null:
		_display_font = _make_variable_font(DISPLAY_FONT_PATH, 650, false, PackedStringArray(["Georgia", "Liberation Serif"]))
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
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		result.set_color(state, "PrimaryButton", Color("1a130d"))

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
	var prim := _button_style(LEDGER_INK, GOLD, 4)
	prim.content_margin_left = 18
	prim.content_margin_right = 18
	var prim_hover := _button_style(Color("34261c"), GOLD, 4)
	prim_hover.content_margin_left = 18
	prim_hover.content_margin_right = 18
	result.set_font("font", "PrimaryButton", disp)
	result.set_font_size("font_size", "PrimaryButton", 18)
	result.set_stylebox("normal", "PrimaryButton", prim)
	result.set_stylebox("hover", "PrimaryButton", prim_hover)
	result.set_stylebox("pressed", "PrimaryButton", prim)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		result.set_color(state, "PrimaryButton", Color("f4ead5"))

	result.set_type_variation("MenuButtonRow", "Button")
	var m_norm := _button_style(LEDGER_SURFACE, LEDGER_EDGE, 4)
	m_norm.content_margin_left = 18
	m_norm.content_margin_right = 18
	var m_hover := _button_style(LEDGER_HOVER, LEDGER_INK, 4)
	m_hover.content_margin_left = 18
	m_hover.content_margin_right = 18
	var m_focus := _button_style(LEDGER_INK, GOLD, 4)
	m_focus.set_border_width_all(2)
	m_focus.content_margin_left = 18
	m_focus.content_margin_right = 18
	var m_disabled := _button_style(LEDGER_DISABLED_BG, Color("b8aa93"), 4)
	m_disabled.content_margin_left = 18
	m_disabled.content_margin_right = 18
	result.set_font("font", "MenuButtonRow", disp)
	result.set_font_size("font_size", "MenuButtonRow", 18)
	result.set_stylebox("normal", "MenuButtonRow", m_norm)
	result.set_stylebox("hover", "MenuButtonRow", m_hover)
	result.set_stylebox("pressed", "MenuButtonRow", m_focus)
	result.set_stylebox("disabled", "MenuButtonRow", m_disabled)
	result.set_stylebox("focus", "MenuButtonRow", focus)
	result.set_color("font_color", "MenuButtonRow", LEDGER_INK)
	result.set_color("font_hover_color", "MenuButtonRow", Color("16100b"))
	result.set_color("font_pressed_color", "MenuButtonRow", Color("f4ead5"))
	result.set_color("font_focus_color", "MenuButtonRow", LEDGER_INK)
	result.set_color("font_disabled_color", "MenuButtonRow", LEDGER_DISABLED_INK)

	result.set_stylebox("normal", "LineEdit", panel(Color("efe4ce"), LEDGER_EDGE, 9, 4))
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
	result.set_color("font_color", "SectionTitle", Color("7d341c"))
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
