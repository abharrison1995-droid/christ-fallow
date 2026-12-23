extends RefCounted
## Iron & Oxblood (Blend A) reusable Godot Theme & manifest-driven 9-slice asset provider.
## Visual source of truth: docs/design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip
## (tokens.json + slice_manifest.json, 68 2x PNG slices).

const ASSET_ROOT := "res://assets/ui/iron_oxblood/"
const MANIFEST_PATH := "res://assets/ui/iron_oxblood/slice_manifest.json"
const DISPLAY_FONT_PATH := "res://assets/ui/fonts/Cinzel-Variable.ttf"
const DISPLAY_FALLBACK_PATH := "res://assets/ui/fonts/BarlowSemiCondensed-Bold.ttf"
const BODY_FONT_PATH := "res://assets/ui/fonts/SourceSans3-Variable.ttf"

## Palette tokens (tokens.json).
const SLAB := Color("#151413")
const RECESS := Color("#0E0D0C")
const SUBCARD := Color("#1A1816")
const IRON_BTN := Color("#1D1B18")
const IRON_HOVER := Color("#272420")
const IRON_PRESSED := Color("#12110F")
const ROW_LIFT := Color("#201E1B")
const DISABLED_BG := Color("#22201D")
const BRASS := Color("#8A7248")
const BRASS_DIM := Color("#574932")
const GOLD := Color("#A88948")
const GOLD_HOVER := Color("#C5A45E")
const OXBLOOD := Color("#8C231E")
const OXBLOOD_HOVER := Color("#A32C26")
const OXBLOOD_PRESSED := Color("#6B1A16")
const SHORTAGE := Color("#B53E36")
const SAGE := Color("#749464")
const BONE := Color("#EFE9DC")
const ASH := Color("#A69E91")
const DISABLED_ASH := Color("#6B655C")

static var _manifest_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _display_bold: Font
static var _display_semibold: Font
static var _body_regular: Font
static var _body_bold: Font
static var _cached_theme: Theme
static var _empty_arrow: Texture2D


static func _empty_icon() -> Texture2D:
	if _empty_arrow == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		_empty_arrow = ImageTexture.create_from_image(img)
	return _empty_arrow


static func _manifest() -> Dictionary:
	if not _manifest_cache.is_empty():
		return _manifest_cache
	if not FileAccess.file_exists(MANIFEST_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if parsed is Dictionary and parsed.has("assets"):
		_manifest_cache = parsed["assets"]
	return _manifest_cache


static func _make_var_font(path: String, weight: int, tabular: bool, fallback_path: String = "") -> Font:
	var chosen := path if ResourceLoader.exists(path) else fallback_path
	if not chosen.is_empty() and ResourceLoader.exists(chosen):
		var base: Font = load(chosen) as Font
		if base != null:
			var variation := FontVariation.new()
			variation.base_font = base
			if chosen.contains("Variable"):
				variation.variation_opentype = {"weight": weight}
			if tabular:
				variation.opentype_features = {"tnum": 1}
			return variation
	var sys := SystemFont.new()
	sys.font_weight = weight
	return sys


static func display_font(bold: bool = true) -> Font:
	if bold:
		if _display_bold == null:
			_display_bold = _make_var_font(DISPLAY_FONT_PATH, 700, false, DISPLAY_FALLBACK_PATH)
		return _display_bold
	if _display_semibold == null:
		_display_semibold = _make_var_font(DISPLAY_FONT_PATH, 600, false, DISPLAY_FALLBACK_PATH)
	return _display_semibold


static func body_font() -> Font:
	if _body_regular == null:
		_body_regular = _make_var_font(BODY_FONT_PATH, 450, true)
	return _body_regular


static func body_bold_font() -> Font:
	if _body_bold == null:
		_body_bold = _make_var_font(BODY_FONT_PATH, 650, true)
	return _body_bold


static func slice_path(key: String) -> String:
	var entry: Dictionary = _manifest().get(key, {})
	if entry.is_empty():
		return ""
	var rel: String = str(entry.get("file", "")).trim_prefix("sliced_assets/")
	return ASSET_ROOT + rel


static func texture(key: String) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var path := slice_path(key)
	var tex: Texture2D = load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
	_tex_cache[key] = tex
	return tex


const MATERIAL_ICONS := {
	"fiber": '<svg width="64" height="64" xmlns="http://www.w3.org/2000/svg"><path fill="#89954b" stroke="#f1d189" stroke-width="3" d="M21 58L26 39 7 11 25 21 30 3 40 22 55 10 39 39 44 58Z"/><path fill="none" stroke="#e2bd6d" stroke-width="4" d="M19 17L31 38 32 13M46 21L34 40 33 57"/><path fill="#8d3422" stroke="#ffc976" stroke-width="3" d="M20 35L44 32 44 43 21 46Z"/></svg>',
	"obsidian": '<svg width="64" height="64" xmlns="http://www.w3.org/2000/svg"><path fill="#242036" stroke="#dfb77a" stroke-width="3" d="M6 42L19 17 44 4 57 33 48 54 25 60Z"/><path fill="#77659a" d="M10 41L21 19 42 7 28 38 24 55Z"/><path fill="#bcb4da" d="M43 9L51 24 33 36Z"/><path fill="#574b79" d="M31 40L54 31 46 52 27 57Z"/><path fill="#fff2d4" d="M10 42L21 19 39 10 24 23Z"/></svg>',
}


static func resource_icon(resource_key: String) -> Texture2D:
	if MATERIAL_ICONS.has(resource_key):
		if not _tex_cache.has(resource_key):
			var icon := Image.new()
			icon.load_svg_from_string(MATERIAL_ICONS[resource_key])
			icon.generate_mipmaps()
			_tex_cache[resource_key] = ImageTexture.create_from_image(icon)
		return _tex_cache[resource_key]
	match resource_key:
		"wood": return texture("icon_res_wood")
		"stone": return texture("icon_res_stone")
		"flint": return texture("icon_res_flint")
		"bone": return texture("icon_res_bone")
		"food", "meat": return texture("icon_res_meat")
		"hide": return texture("icon_res_hide")
		"berries": return texture("icon_res_berries")
	return null


## Builds a StyleBoxTexture from slice_manifest.json margins.
## Because slices are 2x PNGs, margin_scale defaults to 0.5 for crisp logical sizing.
static func slice_style(key: String, content: Array = [14, 10, 14, 10], margin_scale: float = 0.5) -> StyleBox:
	var tex := texture(key)
	if tex == null:
		return flat_box(SLAB, BRASS_DIM, 1, content)
	var entry: Dictionary = _manifest().get(key, {})
	var margins: Array = entry.get("9slice_margins_px", [12, 12, 12, 12])
	var style := StyleBoxTexture.new()
	style.texture = tex
	style.texture_margin_left = maxf(2.0, roundf(float(margins[0]) * margin_scale))
	style.texture_margin_top = maxf(2.0, roundf(float(margins[1]) * margin_scale))
	style.texture_margin_right = maxf(2.0, roundf(float(margins[2]) * margin_scale))
	style.texture_margin_bottom = maxf(2.0, roundf(float(margins[3]) * margin_scale))
	style.content_margin_left = float(content[0])
	style.content_margin_top = float(content[1])
	style.content_margin_right = float(content[2])
	style.content_margin_bottom = float(content[3])
	if entry.has("godot_expand_margin_px"):
		var exp: Array = entry["godot_expand_margin_px"]
		style.expand_margin_left = float(exp[0])
		style.expand_margin_top = float(exp[1])
		style.expand_margin_right = float(exp[2])
		style.expand_margin_bottom = float(exp[3])
	return style


static func flat_box(bg: Color, border: Color = Color.TRANSPARENT, border_w: int = 0, content: Array = [12, 8, 12, 8], radius: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_w)
	style.set_corner_radius_all(radius)
	style.content_margin_left = float(content[0])
	style.content_margin_top = float(content[1])
	style.content_margin_right = float(content[2])
	style.content_margin_bottom = float(content[3])
	return style


static func focus_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	style.expand_margin_left = 2.0
	style.expand_margin_right = 2.0
	style.expand_margin_top = 2.0
	style.expand_margin_bottom = 2.0
	return style


static func _list_row_style(bg: Color, left_bar: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = GOLD if left_bar else Color.TRANSPARENT
	style.border_width_left = 3 if left_bar else 0
	style.border_width_top = 0
	style.border_width_right = 0
	style.border_width_bottom = 0
	style.content_margin_left = 14.0
	style.content_margin_top = 8.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 8.0
	return style


static func _tab_style(active: bool, hovered: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(ROW_LIFT, 0.55) if hovered else Color.TRANSPARENT
	style.border_color = GOLD if active else Color.TRANSPARENT
	style.border_width_left = 0
	style.border_width_top = 0
	style.border_width_right = 0
	style.border_width_bottom = 2 if active else 0
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 8.0
	return style


static func _hairline_style(vertical: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(BRASS_DIM, 0.65)
	if vertical:
		style.content_margin_left = 1.0
		style.content_margin_right = 0.0
	else:
		style.content_margin_top = 1.0
		style.content_margin_bottom = 0.0
	return style


static func shared() -> Theme:
	if _cached_theme == null:
		_cached_theme = create()
	return _cached_theme


static func reset_cache() -> void:
	_cached_theme = null
	_tex_cache.clear()
	_manifest_cache.clear()


## Builds the reusable Iron & Oxblood Godot Theme covering fonts, panels, buttons,
## borders, dropdowns, sliders, toggles, scrollbars, spacing and interaction states.
static func create() -> Theme:
	var t := Theme.new()
	var disp := display_font(true)
	var body := body_font()
	var bold := body_bold_font()
	t.default_font = body
	t.default_font_size = 15

	# Containers & separators
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 10)
	t.set_constant("h_separation", "GridContainer", 12)
	t.set_constant("v_separation", "GridContainer", 8)
	t.set_stylebox("separator", "HSeparator", _hairline_style(false))
	t.set_stylebox("separator", "VSeparator", _hairline_style(true))

	# Labels & semantic text variations
	t.set_color("font_color", "Label", BONE)
	t.set_color("default_color", "RichTextLabel", BONE)

	t.set_type_variation("DisplayTitle", "Label")
	t.set_font("font", "DisplayTitle", disp)
	t.set_font_size("font_size", "DisplayTitle", 28)
	t.set_color("font_color", "DisplayTitle", BONE)

	t.set_type_variation("ItemHeading", "Label")
	t.set_font("font", "ItemHeading", disp)
	t.set_font_size("font_size", "ItemHeading", 20)
	t.set_color("font_color", "ItemHeading", BONE)

	t.set_type_variation("SectionHeader", "Label")
	t.set_font("font", "SectionHeader", bold)
	t.set_font_size("font_size", "SectionHeader", 13)
	t.set_color("font_color", "SectionHeader", ASH)

	t.set_type_variation("SectionTitle", "Label")
	t.set_font("font", "SectionTitle", bold)
	t.set_font_size("font_size", "SectionTitle", 16)
	t.set_color("font_color", "SectionTitle", BONE)

	t.set_type_variation("QuietLabel", "Label")
	t.set_font("font", "QuietLabel", body)
	t.set_font_size("font_size", "QuietLabel", 14)
	t.set_color("font_color", "QuietLabel", ASH)

	t.set_type_variation("ShortageLabel", "Label")
	t.set_font("font", "ShortageLabel", bold)
	t.set_font_size("font_size", "ShortageLabel", 14)
	t.set_color("font_color", "ShortageLabel", SHORTAGE)

	t.set_type_variation("ReadyLabel", "Label")
	t.set_font("font", "ReadyLabel", bold)
	t.set_font_size("font_size", "ReadyLabel", 14)
	t.set_color("font_color", "ReadyLabel", SAGE)

	t.set_type_variation("MetricValue", "Label")
	t.set_font("font", "MetricValue", bold)
	t.set_font_size("font_size", "MetricValue", 19)
	t.set_color("font_color", "MetricValue", BONE)

	t.set_type_variation("MetricCaption", "Label")
	t.set_font("font", "MetricCaption", body)
	t.set_font_size("font_size", "MetricCaption", 12)
	t.set_color("font_color", "MetricCaption", ASH)

	# Panels & frames
	var slab_sb := slice_style("panel_obsidian_double_brass_9slice", [24, 20, 24, 20], 0.5)
	var subcard_sb := slice_style("panel_subcard_9slice", [14, 12, 14, 12], 0.5)
	var tooltip_sb := slice_style("tooltip_obsidian_9slice", [12, 8, 12, 8], 0.5)
	var portrait_sb := slice_style("frame_portrait_brass_9slice", [10, 10, 10, 10], 0.5)
	t.set_stylebox("panel", "PanelContainer", subcard_sb)
	t.set_stylebox("panel", "PopupPanel", tooltip_sb)
	t.set_stylebox("panel", "TooltipPanel", tooltip_sb)
	t.set_color("font_color", "TooltipLabel", BONE)

	t.set_type_variation("SlabModal", "PanelContainer")
	t.set_stylebox("panel", "SlabModal", slab_sb)
	t.set_type_variation("SubCard", "PanelContainer")
	t.set_stylebox("panel", "SubCard", subcard_sb)
	t.set_type_variation("InsetWell", "PanelContainer")
	t.set_stylebox("panel", "InsetWell", flat_box(RECESS, Color(BRASS_DIM, 0.55), 1, [10, 8, 10, 8], 2))
	t.set_type_variation("PortraitFrame", "PanelContainer")
	t.set_stylebox("panel", "PortraitFrame", portrait_sb)

	# Buttons (Secondary Iron default)
	var foc := focus_style()
	var sec_norm := slice_style("btn_secondary_iron_default", [16, 8, 16, 8], 0.5)
	var sec_hov := slice_style("btn_secondary_iron_hover", [16, 8, 16, 8], 0.5)
	var sec_prs := slice_style("btn_secondary_iron_pressed", [16, 8, 16, 8], 0.5)
	var sec_dis := slice_style("btn_secondary_iron_disabled", [16, 8, 16, 8], 0.5)
	for kind in ["Button", "SecondaryButton"]:
		if kind != "Button":
			t.set_type_variation(kind, "Button")
		t.set_font("font", kind, bold)
		t.set_font_size("font_size", kind, 15)
		t.set_stylebox("normal", kind, sec_norm)
		t.set_stylebox("hover", kind, sec_hov)
		t.set_stylebox("pressed", kind, sec_prs)
		t.set_stylebox("hover_pressed", kind, sec_hov)
		t.set_stylebox("disabled", kind, sec_dis)
		t.set_stylebox("focus", kind, foc)
		t.set_color("font_color", kind, BONE)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, BONE)
		t.set_color("font_hover_pressed_color", kind, Color.WHITE)
		t.set_color("font_focus_color", kind, Color.WHITE)
		t.set_color("font_disabled_color", kind, DISABLED_ASH)

	# Primary Oxblood button
	t.set_type_variation("PrimaryButton", "Button")
	t.set_font("font", "PrimaryButton", disp)
	t.set_font_size("font_size", "PrimaryButton", 16)
	t.set_stylebox("normal", "PrimaryButton", slice_style("btn_primary_oxblood_default", [18, 9, 18, 9], 0.5))
	t.set_stylebox("hover", "PrimaryButton", slice_style("btn_primary_oxblood_hover", [18, 9, 18, 9], 0.5))
	t.set_stylebox("pressed", "PrimaryButton", slice_style("btn_primary_oxblood_pressed", [18, 9, 18, 9], 0.5))
	t.set_stylebox("hover_pressed", "PrimaryButton", slice_style("btn_primary_oxblood_hover", [18, 9, 18, 9], 0.5))
	t.set_stylebox("disabled", "PrimaryButton", slice_style("btn_primary_oxblood_disabled", [18, 9, 18, 9], 0.5))
	t.set_stylebox("focus", "PrimaryButton", foc)
	for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(st, "PrimaryButton", BONE if st == "font_color" else Color.WHITE)
	t.set_color("font_disabled_color", "PrimaryButton", DISABLED_ASH)

	# Borderless ListRow & Selected ListRow (non-negotiable Iron & Oxblood rule — never boxed even when focused)
	var row_focus := _list_row_style(Color(ROW_LIFT, 0.92), true)
	row_focus.border_width_left = 4
	row_focus.border_color = GOLD_HOVER
	t.set_type_variation("ListRow", "Button")
	t.set_font("font", "ListRow", body)
	t.set_stylebox("normal", "ListRow", _list_row_style(Color.TRANSPARENT, false))
	t.set_stylebox("hover", "ListRow", _list_row_style(ROW_LIFT, false))
	t.set_stylebox("pressed", "ListRow", _list_row_style(ROW_LIFT, true))
	t.set_stylebox("hover_pressed", "ListRow", _list_row_style(ROW_LIFT, true))
	t.set_stylebox("disabled", "ListRow", _list_row_style(Color.TRANSPARENT, false))
	t.set_stylebox("focus", "ListRow", row_focus)
	t.set_color("font_color", "ListRow", BONE)
	t.set_color("font_hover_color", "ListRow", Color.WHITE)
	t.set_color("font_pressed_color", "ListRow", BONE)
	t.set_color("font_focus_color", "ListRow", Color.WHITE)
	t.set_color("font_disabled_color", "ListRow", DISABLED_ASH)

	t.set_type_variation("ListRowSelected", "Button")
	var sel_row := _list_row_style(ROW_LIFT, true)
	t.set_font("font", "ListRowSelected", bold)
	t.set_stylebox("normal", "ListRowSelected", sel_row)
	t.set_stylebox("hover", "ListRowSelected", sel_row)
	t.set_stylebox("pressed", "ListRowSelected", sel_row)
	t.set_stylebox("hover_pressed", "ListRowSelected", sel_row)
	t.set_stylebox("disabled", "ListRowSelected", sel_row)
	t.set_stylebox("focus", "ListRowSelected", row_focus)
	t.set_color("font_color", "ListRowSelected", BONE)
	t.set_color("font_hover_color", "ListRowSelected", Color.WHITE)
	t.set_color("font_pressed_color", "ListRowSelected", BONE)
	t.set_color("font_focus_color", "ListRowSelected", Color.WHITE)

	# Borderless TabLink with gold underline
	t.set_type_variation("TabLink", "Button")
	t.set_font("font", "TabLink", bold)
	t.set_font_size("font_size", "TabLink", 15)
	t.set_stylebox("normal", "TabLink", _tab_style(false, false))
	t.set_stylebox("hover", "TabLink", _tab_style(false, true))
	t.set_stylebox("pressed", "TabLink", _tab_style(true, false))
	t.set_stylebox("hover_pressed", "TabLink", _tab_style(true, true))
	t.set_stylebox("disabled", "TabLink", _tab_style(false, false))
	t.set_stylebox("focus", "TabLink", foc)
	t.set_color("font_color", "TabLink", ASH)
	t.set_color("font_hover_color", "TabLink", BONE)
	t.set_color("font_pressed_color", "TabLink", BONE)
	t.set_color("font_hover_pressed_color", "TabLink", Color.WHITE)
	t.set_color("font_focus_color", "TabLink", BONE)
	t.set_color("font_disabled_color", "TabLink", DISABLED_ASH)

	# FilterChip & ChipButton (shared alias)
	var chip_norm := slice_style("chip_filter_default_9slice", [10, 5, 10, 5], 0.5)
	var chip_act := slice_style("chip_filter_active_9slice", [10, 5, 10, 5], 0.5)
	for chip_kind in ["FilterChip", "ChipButton"]:
		t.set_type_variation(chip_kind, "Button")
		t.set_font("font", chip_kind, bold)
		t.set_font_size("font_size", chip_kind, 13)
		t.set_stylebox("normal", chip_kind, chip_norm)
		t.set_stylebox("hover", chip_kind, chip_act)
		t.set_stylebox("pressed", chip_kind, chip_act)
		t.set_stylebox("hover_pressed", chip_kind, chip_act)
		t.set_stylebox("disabled", chip_kind, chip_norm)
		t.set_stylebox("focus", chip_kind, foc)
		t.set_color("font_color", chip_kind, ASH)
		t.set_color("font_hover_color", chip_kind, BONE)
		t.set_color("font_pressed_color", chip_kind, BONE)
		t.set_color("font_hover_pressed_color", chip_kind, Color.WHITE)
		t.set_color("font_focus_color", chip_kind, BONE)
		t.set_color("font_disabled_color", chip_kind, DISABLED_ASH)

	# SootButton (dark iron alias for legacy callers)
	t.set_type_variation("SootButton", "Button")
	t.set_font("font", "SootButton", bold)
	t.set_font_size("font_size", "SootButton", 15)
	t.set_stylebox("normal", "SootButton", sec_norm)
	t.set_stylebox("hover", "SootButton", sec_hov)
	t.set_stylebox("pressed", "SootButton", sec_prs)
	t.set_stylebox("hover_pressed", "SootButton", sec_hov)
	t.set_stylebox("disabled", "SootButton", sec_dis)
	t.set_stylebox("focus", "SootButton", foc)
	for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(st, "SootButton", BONE if st == "font_color" else Color.WHITE)
	t.set_color("font_disabled_color", "SootButton", DISABLED_ASH)

	# MenuButtonRow & ChoiceRow (borderless dark rows: lift + antique-gold left bar on hover/active)
	var menu_norm := _list_row_style(Color(SUBCARD, 0.45), false)
	var menu_hov := _list_row_style(ROW_LIFT, true)
	for row_kind in ["MenuButtonRow", "ChoiceRow"]:
		t.set_type_variation(row_kind, "Button")
		t.set_font("font", row_kind, disp if row_kind == "MenuButtonRow" else bold)
		t.set_font_size("font_size", row_kind, 17 if row_kind == "MenuButtonRow" else 15)
		t.set_stylebox("normal", row_kind, menu_norm if row_kind == "MenuButtonRow" else _list_row_style(Color.TRANSPARENT, false))
		t.set_stylebox("hover", row_kind, menu_hov)
		t.set_stylebox("pressed", row_kind, menu_hov)
		t.set_stylebox("hover_pressed", row_kind, menu_hov)
		t.set_stylebox("disabled", row_kind, _list_row_style(Color.TRANSPARENT, false))
		t.set_stylebox("focus", row_kind, row_focus)
		t.set_color("font_color", row_kind, BONE)
		t.set_color("font_hover_color", row_kind, Color.WHITE)
		t.set_color("font_pressed_color", row_kind, BONE)
		t.set_color("font_hover_pressed_color", row_kind, Color.WHITE)
		t.set_color("font_focus_color", row_kind, Color.WHITE)
		t.set_color("font_disabled_color", row_kind, DISABLED_ASH)

	# RailLink (HUD bottom-right borderless link)
	t.set_type_variation("RailLink", "Button")
	t.set_font("font", "RailLink", bold)
	t.set_font_size("font_size", "RailLink", 14)
	t.set_stylebox("normal", "RailLink", _tab_style(false, false))
	t.set_stylebox("hover", "RailLink", _tab_style(false, true))
	t.set_stylebox("pressed", "RailLink", _tab_style(true, false))
	t.set_stylebox("hover_pressed", "RailLink", _tab_style(true, true))
	t.set_stylebox("disabled", "RailLink", _tab_style(false, false))
	t.set_stylebox("focus", "RailLink", foc)
	t.set_color("font_color", "RailLink", ASH)
	for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(st, "RailLink", BONE)
	t.set_color("font_disabled_color", "RailLink", DISABLED_ASH)

	# KeycapBadge (dark iron keycap, antique brass when active/capturing)
	t.set_type_variation("KeycapBadge", "Button")
	t.set_font("font", "KeycapBadge", bold)
	t.set_font_size("font_size", "KeycapBadge", 13)
	t.set_stylebox("normal", "KeycapBadge", slice_style("keycap_iron_9slice", [10, 4, 10, 4], 0.5))
	t.set_stylebox("hover", "KeycapBadge", slice_style("keycap_brass_active_9slice", [10, 4, 10, 4], 0.5))
	t.set_stylebox("pressed", "KeycapBadge", slice_style("keycap_brass_active_9slice", [10, 4, 10, 4], 0.5))
	t.set_stylebox("hover_pressed", "KeycapBadge", slice_style("keycap_brass_active_9slice", [10, 4, 10, 4], 0.5))
	t.set_stylebox("disabled", "KeycapBadge", slice_style("keycap_iron_9slice", [10, 4, 10, 4], 0.5))
	t.set_stylebox("focus", "KeycapBadge", foc)
	t.set_color("font_color", "KeycapBadge", BONE)
	t.set_color("font_hover_color", "KeycapBadge", Color.WHITE)
	t.set_color("font_pressed_color", "KeycapBadge", Color.WHITE)
	t.set_color("font_focus_color", "KeycapBadge", Color.WHITE)
	t.set_color("font_disabled_color", "KeycapBadge", DISABLED_ASH)

	# OptionButton & PopupMenu: dropdown_closed_9slice bakes its own brass caret, so suppress Godot's duplicate arrow icon.
	var dd_norm := slice_style("dropdown_closed_9slice", [12, 8, 28, 8], 0.5)
	var dd_hov := slice_style("dropdown_closed_9slice", [12, 8, 28, 8], 0.5)
	if dd_hov is StyleBoxTexture:
		(dd_hov as StyleBoxTexture).modulate_color = Color(1.22, 1.18, 1.12, 1.0)
	var dd_dis := slice_style("dropdown_closed_9slice", [12, 8, 28, 8], 0.5)
	if dd_dis is StyleBoxTexture:
		(dd_dis as StyleBoxTexture).modulate_color = Color(0.76, 0.74, 0.72, 0.85)
	t.set_icon("arrow", "OptionButton", _empty_icon())
	t.set_font("font", "OptionButton", body)
	t.set_font_size("font_size", "OptionButton", 14)
	t.set_stylebox("normal", "OptionButton", dd_norm)
	t.set_stylebox("hover", "OptionButton", dd_hov)
	t.set_stylebox("pressed", "OptionButton", dd_hov)
	t.set_stylebox("hover_pressed", "OptionButton", dd_hov)
	t.set_stylebox("disabled", "OptionButton", dd_dis)
	t.set_stylebox("focus", "OptionButton", foc)
	t.set_color("font_color", "OptionButton", BONE)
	t.set_color("font_hover_color", "OptionButton", Color.WHITE)
	t.set_color("font_pressed_color", "OptionButton", Color.WHITE)
	t.set_color("font_focus_color", "OptionButton", Color.WHITE)
	t.set_color("font_disabled_color", "OptionButton", DISABLED_ASH)

	t.set_stylebox("panel", "PopupMenu", slice_style("dropdown_popup_9slice", [8, 8, 8, 8], 0.5))
	t.set_stylebox("hover", "PopupMenu", flat_box(ROW_LIFT, GOLD, 1, [8, 5, 8, 5], 2))
	t.set_color("font_color", "PopupMenu", BONE)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", DISABLED_ASH)

	# LineEdit
	t.set_stylebox("normal", "LineEdit", slice_style("input_recessed_9slice", [12, 8, 12, 8], 0.5))
	t.set_stylebox("focus", "LineEdit", foc)
	t.set_color("font_color", "LineEdit", BONE)
	t.set_color("font_placeholder_color", "LineEdit", DISABLED_ASH)
	t.set_color("caret_color", "LineEdit", GOLD)

	# Scrollbars (vertical & horizontal)
	var sb_track := slice_style("scrollbar_track_v_9slice", [4, 4, 4, 4], 0.5)
	var sb_grab := slice_style("scrollbar_thumb_brass_9slice", [3, 6, 3, 6], 0.5)
	var sb_hot := slice_style("scrollbar_thumb_gold_hover_9slice", [3, 6, 3, 6], 0.5)
	for bar in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, sb_track)
		t.set_stylebox("scroll_focus", bar, sb_track)
		t.set_stylebox("grabber", bar, sb_grab)
		t.set_stylebox("grabber_highlight", bar, sb_hot)
		t.set_stylebox("grabber_pressed", bar, sb_hot)

	# ProgressBar
	t.set_stylebox("background", "ProgressBar", slice_style("vitals_bar_trough_9slice", [2, 2, 2, 2], 0.5))
	t.set_stylebox("fill", "ProgressBar", slice_style("vitals_fill_stamina_gold", [2, 2, 2, 2], 0.5))
	t.set_color("font_color", "ProgressBar", BONE)

	# TabContainer (Settings & tabbed overlays)
	t.set_stylebox("panel", "TabContainer", flat_box(SUBCARD, Color(BRASS_DIM, 0.55), 1, [14, 12, 14, 12], 2))
	t.set_stylebox("tab_selected", "TabContainer", _tab_style(true, false))
	t.set_stylebox("tab_unselected", "TabContainer", _tab_style(false, false))
	t.set_stylebox("tab_hovered", "TabContainer", _tab_style(false, true))
	t.set_stylebox("tab_focus", "TabContainer", foc)
	t.set_font("font", "TabContainer", disp)
	t.set_font_size("font_size", "TabContainer", 15)
	t.set_color("font_selected_color", "TabContainer", BONE)
	t.set_color("font_unselected_color", "TabContainer", ASH)
	t.set_color("font_hovered_color", "TabContainer", Color.WHITE)

	# CheckBox & CheckButton
	for chk in ["CheckBox", "CheckButton"]:
		t.set_font("font", chk, bold)
		for slot in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			t.set_stylebox(slot, chk, flat_box(ROW_LIFT if slot == "hover" else Color.TRANSPARENT, Color.TRANSPARENT, 0, [6, 4, 6, 4], 2))
		t.set_stylebox("focus", chk, foc)
		t.set_color("font_color", chk, BONE)
		t.set_color("font_hover_color", chk, Color.WHITE)
		t.set_color("font_pressed_color", chk, BONE)
		t.set_color("font_hover_pressed_color", chk, Color.WHITE)
		t.set_color("font_focus_color", chk, Color.WHITE)
		t.set_color("font_disabled_color", chk, DISABLED_ASH)

	# Sliders & toggles
	t.set_stylebox("slider", "HSlider", slice_style("slider_track_9slice", [4, 4, 4, 4], 0.5))
	t.set_stylebox("grabber_area", "HSlider", slice_style("slider_fill_gold_9slice", [4, 3, 4, 3], 0.5))
	t.set_stylebox("grabber_area_highlight", "HSlider", slice_style("slider_fill_gold_9slice", [4, 3, 4, 3], 0.5))
	var thumb := texture("slider_thumb_brass_disc")
	if thumb != null:
		t.set_icon("grabber", "HSlider", thumb)
		t.set_icon("grabber_highlight", "HSlider", thumb)
	var tog_on := texture("toggle_on_oxblood")
	var tog_off := texture("toggle_off_iron")
	if tog_on != null and tog_off != null:
		t.set_icon("checked", "CheckButton", tog_on)
		t.set_icon("unchecked", "CheckButton", tog_off)

	return t


## Places the sovereign top-centre brass diamond finial centred on a SlabModal's top border.
## Mounted as a sibling Control so PanelContainer layout never stretches it.
static func ensure_top_finial(panel: Control) -> TextureRect:
	var host: Node = panel.get_parent()
	if host == null:
		return null
	var finial_name := panel.name + "_IronOxbloodFinial"
	var existing := host.get_node_or_null(finial_name) as TextureRect
	if existing != null:
		_sync_finial(panel, existing)
		return existing
	var finial := TextureRect.new()
	finial.name = finial_name
	finial.texture = texture("finial_top_diamond")
	finial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finial.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	finial.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	finial.size = Vector2(32.0, 24.0)
	finial.z_index = 2
	host.add_child(finial)
	var sync := func(): _sync_finial(panel, finial)
	panel.resized.connect(sync)
	panel.visibility_changed.connect(sync)
	panel.item_rect_changed.connect(sync)
	_sync_finial(panel, finial)
	return finial


static func _sync_finial(panel: Control, finial: TextureRect) -> void:
	if not is_instance_valid(panel) or not is_instance_valid(finial):
		return
	finial.visible = panel.visible and panel.get_meta("iron_oxblood_finial", false) == true
	finial.position = Vector2(panel.position.x + panel.size.x * 0.5 - 16.0, panel.position.y - 12.0)


## Applies or removes the Iron & Oxblood Obsidian Double-Brass Slab host skin on HUDController's drawer panel.
static func skin_drawer_host(hud: Control, on: bool, heading: String = "", subtitle_text: String = "") -> void:
	if not is_instance_valid(hud) or not is_instance_valid(hud._drawer_panel):
		return
	var panel: PanelContainer = hud._drawer_panel
	var title_lbl: Label = hud._drawer_title
	var sub_lbl: Label = hud._drawer_subtitle
	var close_btn: Button = hud._drawer_close
	var rule: TextureRect = hud._drawer_rule
	var sep: HSeparator = hud._drawer_separator
	if not on:
		if panel.get_meta("iron_oxblood_active", false) != true:
			return
		preload("res://scripts/ui/drawers/build_skin.gd").skin_host(hud, true)
		return

	panel.set_meta("iron_oxblood_active", true)
	panel.set_meta("iron_oxblood_finial", true)
	if is_instance_valid(hud.get("_tribe_nav_bar")):
		(hud.get("_tribe_nav_bar") as Control).hide()
	panel.theme = shared()
	panel.add_theme_stylebox_override("panel", slice_style("panel_obsidian_double_brass_9slice", [28, 22, 28, 22], 0.5))
	ensure_top_finial(panel)

	hud._drawer_mark.hide()
	title_lbl.uppercase = true
	title_lbl.text = heading if not heading.is_empty() else title_lbl.text
	title_lbl.theme_type_variation = &"DisplayTitle"
	title_lbl.remove_theme_font_override("font")
	title_lbl.remove_theme_font_size_override("font_size")
	title_lbl.remove_theme_color_override("font_color")

	sub_lbl.visible = not subtitle_text.is_empty()
	sub_lbl.uppercase = true
	sub_lbl.text = subtitle_text
	sub_lbl.theme_type_variation = &"SectionHeader"
	sub_lbl.remove_theme_font_override("font")
	sub_lbl.remove_theme_font_size_override("font_size")
	sub_lbl.remove_theme_color_override("font_color")

	for slot in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		close_btn.remove_theme_stylebox_override(slot)
	for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		close_btn.remove_theme_color_override(slot)
	close_btn.remove_theme_font_override("font")
	close_btn.remove_theme_font_size_override("font_size")
	close_btn.theme_type_variation = &"SecondaryButton"
	close_btn.text = "Close [Esc]"
	close_btn.custom_minimum_size = Vector2(118, 38)

	sep.hide()
	var div_tex := texture("accent_divider_brass_diamond")
	if div_tex != null:
		rule.texture = div_tex
		rule.modulate = Color(1, 1, 1, 0.92)
		rule.custom_minimum_size.y = 14
		rule.stretch_mode = TextureRect.STRETCH_SCALE
		rule.show()
	else:
		rule.hide()
		sep.show()

	# Harmonious floating modal proportion (matching 06_chieftain_armory.jpg) that clamps cleanly at 1280x720@1.1x.
	_fit_iron_slab(hud)
	_fit_iron_slab.call_deferred(hud)


static func _fit_iron_slab(hud: Control) -> void:
	if not is_instance_valid(hud) or not is_instance_valid(hud._drawer_panel):
		return
	var panel: PanelContainer = hud._drawer_panel
	if panel.get_meta("iron_oxblood_active", false) != true:
		return
	var vp_size: Vector2 = hud.size if (hud.size.x > 0.0 and hud.size.y > 0.0) else hud.get_viewport_rect().size
	var avail_top: float = 92.0
	if is_instance_valid(hud._raid_panel) and hud._raid_panel.visible:
		avail_top = maxf(avail_top, hud._raid_panel.offset_top + hud._raid_panel.get_combined_minimum_size().y + 8.0)
	var avail_bottom: float = vp_size.y - 20.0
	var avail_h: float = maxf(460.0, avail_bottom - avail_top)
	var target_h: float = minf(668.0, avail_h)
	var top_y: float = clampf(avail_top + (avail_h - target_h) * 0.42, avail_top, avail_bottom - target_h)
	var target_w: float = minf(1140.0, vp_size.x - 40.0)
	var left_x: float = (vp_size.x - target_w) * 0.5
	panel.offset_left = left_x
	panel.offset_right = left_x + target_w
	panel.offset_top = top_y
	panel.offset_bottom = top_y + target_h
	ensure_top_finial(panel)
