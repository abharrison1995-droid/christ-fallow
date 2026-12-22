extends RefCounted
## Iron & Oxblood HUD chrome kit: obsidian & brass strips, urgent oxblood raid bar,
## calm objective strip, compass bezel, custom resource icons, and dark-iron HUD controls.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const IronTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")

const RESOURCE_STRIP = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/strip_resource_bar_v3_9slice.png")
const STATUS_STRIP = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/strip_world_status_v3_9slice.png")
const URGENT_STRIP = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/strip_urgent_raid_9slice.png")
const URGENT_FLAME = preload("res://assets/ui/iron_oxblood/icons_and_motifs/motif_urgent_flame_oxblood.png")
const CALM_STRIP = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/strip_calm_objective_9slice.png")
const GUIDE_CARD = preload("res://assets/ui/iron_oxblood/panels_and_frames/panel_subcard_9slice.png")
const RADAR_BEZEL = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/compass_bezel_iron_brass.png")
const RADAR_BEZEL_INNER := 0.785

const METER_TROUGH := Color("#0E0D0C")
const METER_RIM := Color("#574932")
const HEALTH_FILL := Color("#8C231E")
const STAMINA_FILL := Color("#A88948")
const STRIP_MARGINS := [10, 8, 10, 8]
const URGENT_MARGINS := [14, 8, 10, 8]
const CARD_MARGINS := [10, 10, 10, 10]

const UMBER := IronTheme.ASH
const INK := IronTheme.BONE
const SEPARATOR := IronTheme.BRASS_DIM
const NIGHT_INK := IronTheme.GOLD_HOVER
const STEALTH_INK := IronTheme.SAGE

static var _tabular_bold: Font = null


static func resource_icon(key: String) -> Texture2D:
	var tex := IronTheme.resource_icon(key)
	if tex != null:
		return tex
	var path := "res://assets/ui/ochre_build/icon_res_%s.png" % key
	return load(path) as Texture2D if ResourceLoader.exists(path) else Look.icon_texture("res_%s" % key)


static func resource_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(RESOURCE_STRIP, STRIP_MARGINS, [18, 6, 18, 6])


static func status_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(STATUS_STRIP, STRIP_MARGINS, [16, 4, 16, 4])


static func urgent_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(URGENT_STRIP, URGENT_MARGINS, [22, 8, 18, 8])


static func calm_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(CALM_STRIP, URGENT_MARGINS, [18, 6, 12, 6])


static func guide_card_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(GUIDE_CARD, CARD_MARGINS, [14, 10, 14, 10])


static func tabular_bold() -> Font:
	if _tabular_bold == null:
		_tabular_bold = IronTheme.body_bold_font()
	return _tabular_bold


static func ink_label(text: String, size: int, font: Font = null, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font if font != null else IronTheme.body_bold_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	return label


static func separator() -> Label:
	return ink_label("|", 15, IronTheme.body_font(), SEPARATOR)


static func strip_button(button: Button, size: int = 15) -> void:
	var clear := StyleBoxEmpty.new()
	clear.content_margin_left = 7
	clear.content_margin_right = 7
	clear.content_margin_top = 2
	clear.content_margin_bottom = 2
	button.add_theme_stylebox_override("normal", clear)
	button.add_theme_stylebox_override("disabled", clear)
	for state in ["hover", "pressed", "hover_pressed"]:
		var wash := StyleBoxFlat.new()
		wash.bg_color = IronTheme.ROW_LIFT if state == "hover" else Color(IronTheme.GOLD, 0.16)
		wash.border_color = IronTheme.GOLD if state != "hover" else Color(IronTheme.BRASS_DIM, 0.5)
		wash.set_border_width_all(0)
		if state != "hover":
			wash.border_width_bottom = 2
		wash.set_corner_radius_all(2)
		wash.content_margin_left = 7
		wash.content_margin_right = 7
		wash.content_margin_top = 2
		wash.content_margin_bottom = 2
		button.add_theme_stylebox_override(state, wash)
	button.add_theme_stylebox_override("focus", BuildSkin.underline_focus_style())
	button.add_theme_font_override("font", IronTheme.body_bold_font())
	button.add_theme_font_size_override("font_size", size)
	for slot in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(slot, IronTheme.BONE if slot == "font_color" else Color.WHITE)
	for slot in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(slot, IronTheme.GOLD_HOVER)
	button.add_theme_color_override("font_disabled_color", IronTheme.DISABLED_ASH)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	button.add_theme_constant_override("outline_size", 0)
	for slot in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		button.add_theme_color_override(slot, IronTheme.BONE)


static func inkify(control: Control, size: int, font: Font = null, color: Color = INK) -> void:
	control.add_theme_font_override("font", font if font != null else IronTheme.body_font())
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", color)
	control.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	control.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	control.add_theme_constant_override("outline_size", 0)


static func card_style(content: Array = [14, 10, 14, 10]) -> StyleBoxTexture:
	return BuildSkin.texture_style(GUIDE_CARD, CARD_MARGINS, content)


static func chip_style() -> StyleBox:
	return IronTheme.slice_style("keycap_iron_9slice", [7, 2, 7, 2], 0.5)


static func style_drawer_link(button: Button, tab: String, highlighted: bool) -> void:
	if tab == "BUILD":
		primary_button(button, 13)
	else:
		secondary_hud_button(button, 13)
	if not highlighted:
		return
	var mark := StyleBoxFlat.new()
	mark.bg_color = IronTheme.OXBLOOD_HOVER if tab == "BUILD" else IronTheme.ROW_LIFT
	mark.border_color = IronTheme.GOLD_HOVER
	mark.set_border_width_all(2)
	mark.set_corner_radius_all(2)
	mark.content_margin_left = 10
	mark.content_margin_right = 10
	mark.content_margin_top = 4
	mark.content_margin_bottom = 4
	button.add_theme_stylebox_override("normal", mark)
	button.add_theme_color_override("font_color", Color.WHITE)


static func secondary_hud_button(button: Button, size: int = 13) -> void:
	button.add_theme_stylebox_override("normal", IronTheme.slice_style("btn_secondary_iron_default", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("hover", IronTheme.slice_style("btn_secondary_iron_hover", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("pressed", IronTheme.slice_style("btn_secondary_iron_pressed", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("hover_pressed", IronTheme.slice_style("btn_secondary_iron_hover", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("focus", BuildSkin.underline_focus_style())
	button.add_theme_font_override("font", IronTheme.body_bold_font())
	button.add_theme_font_size_override("font_size", size)
	for slot in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(slot, IronTheme.BONE if slot == "font_color" else Color.WHITE)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	button.add_theme_constant_override("outline_size", 0)


static func meter_trough() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = METER_TROUGH
	style.border_color = METER_RIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style


static func meter_fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = METER_RIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style


static func style_meter(bar: ProgressBar, fill: Color, height: float) -> void:
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("background", meter_trough())
	bar.add_theme_stylebox_override("fill", meter_fill(fill))


static func log_ink(color: Color) -> Color:
	if color.is_equal_approx(Look.MOSS):
		return IronTheme.SAGE
	if color.is_equal_approx(Look.GOLD):
		return IronTheme.GOLD_HOVER
	if color.is_equal_approx(Look.DANGER):
		return IronTheme.SHORTAGE
	return IronTheme.BONE


static func primary_button(button: Button, size: int = 13) -> void:
	button.add_theme_stylebox_override("normal", IronTheme.slice_style("btn_primary_oxblood_default", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("hover", IronTheme.slice_style("btn_primary_oxblood_hover", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("pressed", IronTheme.slice_style("btn_primary_oxblood_pressed", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("hover_pressed", IronTheme.slice_style("btn_primary_oxblood_hover", [12, 4, 12, 4], 0.5))
	button.add_theme_stylebox_override("focus", BuildSkin.underline_focus_style())
	button.add_theme_font_override("font", IronTheme.body_bold_font())
	button.add_theme_font_size_override("font_size", size)
	for slot in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(slot, IronTheme.BONE if slot == "font_color" else Color.WHITE)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	button.add_theme_constant_override("outline_size", 0)
	for slot in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		button.add_theme_color_override(slot, IronTheme.BONE)


static func pill_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(STATUS_STRIP, STRIP_MARGINS, [14, 4, 14, 4])


static func plate_ink(color: Color) -> Color:
	if color.s < 0.25 or color.get_luminance() >= 0.40:
		return color if color.get_luminance() >= 0.45 else IronTheme.BONE
	return Color.from_hsv(color.h, clampf(color.s, 0.35, 0.85), 0.86, color.a)
