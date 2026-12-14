extends RefCounted
## Job 36: the Ochre & Bone v2 top-right strips and the urgent raid strip (ui pack mockups/03_ingame_hud.jpg).
## The resource strip carries the painted resource icons and tabular counts. The status strip carries the date,
## season and weather, level and population, Armory and Pause; the time of day belongs to the bone clock, not here.
## The strip art is the refined v3 pack's straight-cut strips at half size, so their 28/22 px margins become
## 14/11 px and the raid strip's 40 px red-ochre bar edge becomes 20 px.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")

const RESOURCE_STRIP = preload("res://assets/ui/ochre_build/hud_strip_resources.png")
const STATUS_STRIP = preload("res://assets/ui/ochre_build/hud_strip_status.png")
const URGENT_STRIP = preload("res://assets/ui/ochre_build/hud_strip_urgent_raid.png")
const URGENT_FLAME = preload("res://assets/ui/ochre_build/motif_urgent_flame.png")
const CALM_STRIP = preload("res://assets/ui/ochre_build/hud_strip_calm_objective.png")
const GUIDE_CARD = preload("res://assets/ui/ochre_build/hud_card_guide.png")
## The v3 bone compass ring at 256 px. Its transparent middle starts at 0.798 of its half-width.
const RADAR_BEZEL = preload("res://assets/ui/ochre_build/hud_radar_bezel.png")
const RADAR_BEZEL_INNER := 0.798
## Meter colours from the tokens: red ochre health, sand stamina, in a pale trough with a soot rim.
const METER_TROUGH := Color("e2d2bb")
const METER_RIM := Color("3a2a20")
const HEALTH_FILL := Color("b53926")
const STAMINA_FILL := Color("c8984a")
const STRIP_MARGINS := [14, 11, 14, 11]
const URGENT_MARGINS := [20, 11, 12, 11]
## The v3 sub-card at half size: its 28 px margins become 14 px.
const CARD_MARGINS := [14, 14, 14, 14]
## Peace Buffer ink: warm umber while time remains, red ochre near the end and once raiders are active.
const UMBER := Color("5b4f43")

## Soot ink for the strips' text and line icons, and the pale grey of the separators between status items.
const INK := BuildSkin.INK
const SEPARATOR := Color("8f8475")

static var _tabular_bold: Font = null


static func resource_icon(key: String) -> Texture2D:
	var path := "res://assets/ui/ochre_build/icon_res_%s.png" % key
	return load(path) as Texture2D if ResourceLoader.exists(path) else Look.icon_texture("res_%s" % key)


static func resource_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(RESOURCE_STRIP, STRIP_MARGINS, [20, 7, 20, 7])


static func status_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(STATUS_STRIP, STRIP_MARGINS, [18, 5, 18, 5])


static func urgent_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(URGENT_STRIP, URGENT_MARGINS, [24, 9, 22, 9])


## The calm objective strip: the v3 straight-cut limestone with its dark umber bar on the left edge.
static func calm_strip_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(CALM_STRIP, URGENT_MARGINS, [22, 6, 12, 6])


static func guide_card_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(GUIDE_CARD, CARD_MARGINS, [16, 10, 14, 10])


## The body bold face with tabular figures, so counts keep their width as they tick.
static func tabular_bold() -> Font:
	if _tabular_bold == null:
		var base: Font = Look.body_bold_font()
		var variation: FontVariation = base.duplicate() if base is FontVariation else FontVariation.new()
		if not base is FontVariation:
			variation.base_font = base
		var features: Dictionary = variation.opentype_features.duplicate()
		features[TextServerManager.get_primary_interface().name_to_tag("tnum")] = 1
		variation.opentype_features = features
		_tabular_bold = variation
	return _tabular_bold


static func ink_label(text: String, size: int, font: Font = null, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font if font != null else Look.body_bold_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	return label


static func separator() -> Label:
	return ink_label("|", 15, Look.body_font(), SEPARATOR)


## A borderless ink button for the status strip: a sand wash on hover and press, red ochre text when toggled on,
## and the red ochre underline for keyboard focus.
static func strip_button(button: Button, size: int = 15) -> void:
	var clear := StyleBoxEmpty.new()
	clear.content_margin_left = 6
	clear.content_margin_right = 6
	clear.content_margin_top = 1
	clear.content_margin_bottom = 1
	button.add_theme_stylebox_override("normal", clear)
	button.add_theme_stylebox_override("disabled", clear)
	for state in ["hover", "pressed", "hover_pressed"]:
		var wash := StyleBoxFlat.new()
		wash.bg_color = Look.SAND_HOVER if state == "hover" else Look.SAND_WASH
		wash.set_corner_radius_all(4)
		wash.content_margin_left = 6
		wash.content_margin_right = 6
		wash.content_margin_top = 1
		wash.content_margin_bottom = 1
		button.add_theme_stylebox_override(state, wash)
	button.add_theme_stylebox_override("focus", BuildSkin.underline_focus_style())
	button.add_theme_font_override("font", Look.body_bold_font())
	button.add_theme_font_size_override("font_size", size)
	for slot in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(slot, INK)
	for slot in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(slot, Look.OCHRE_RED)
	button.add_theme_color_override("font_disabled_color", Look.DISABLED_INK)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	button.add_theme_constant_override("outline_size", 0)
	var icon_ink := Color("3a2a20")
	for slot in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		button.add_theme_color_override(slot, icon_ink)


## Text on a limestone surface: the given face and ink, with no shadow or outline from the dark theme.
static func inkify(control: Control, size: int, font: Font = null, color: Color = INK) -> void:
	control.add_theme_font_override("font", font if font != null else Look.body_font())
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", color)
	control.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	control.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	control.add_theme_constant_override("outline_size", 0)


## The limestone sub-card used for the guide, the open Event Log and the command panel.
static func card_style(content: Array = [16, 10, 14, 10]) -> StyleBoxTexture:
	return BuildSkin.texture_style(GUIDE_CARD, CARD_MARGINS, content)


## A small limestone keycap for [M], the radar range toggle and the Event Log toggle.
static func chip_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("ece3d0")
	style.border_color = METER_RIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style


## The command panel's drawer links: Build is the ochre primary, the rest are ink links. The guide's highlight
## outlines its link in red ochre on a sand wash.
static func style_drawer_link(button: Button, tab: String, highlighted: bool) -> void:
	if tab == "BUILD":
		primary_button(button, 13)
	else:
		strip_button(button, 13)
	if not highlighted:
		return
	var mark := StyleBoxFlat.new()
	# Build keeps its red block, brightened and rimmed in soot; the other links take a red ochre outline.
	mark.bg_color = Color("c4472f") if tab == "BUILD" else Look.SAND_WASH
	mark.border_color = INK if tab == "BUILD" else Look.OCHRE_RED
	mark.set_border_width_all(2)
	mark.set_corner_radius_all(4)
	mark.content_margin_left = 10
	mark.content_margin_right = 10
	mark.content_margin_top = 3
	mark.content_margin_bottom = 3
	button.add_theme_stylebox_override("normal", mark)
	if tab != "BUILD":
		button.add_theme_color_override("font_color", Look.OCHRE_RED)


static func meter_trough() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = METER_TROUGH
	style.border_color = METER_RIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style


static func meter_fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = METER_RIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style


static func style_meter(bar: ProgressBar, fill: Color, height: float) -> void:
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("background", meter_trough())
	bar.add_theme_stylebox_override("fill", meter_fill(fill))


## Event colours are drawn for the dark world; on the open log's limestone card each takes its ink counterpart.
static func log_ink(color: Color) -> Color:
	if color.is_equal_approx(Look.MOSS):
		return Color("3f5a2a")
	if color.is_equal_approx(Look.GOLD):
		return Color("8a5a1a")
	if color.is_equal_approx(Look.DANGER):
		return Look.OCHRE_RED
	return INK


## The command panel's primary action, as the mockup's solid red ochre "BUILD [B]": the Build menu's ochre slice
## smears at this 26 px height, so it is a flat block in the token colours with a soot rim and bone text.
static func primary_button(button: Button, size: int = 13) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var block := StyleBoxFlat.new()
		block.bg_color = HEALTH_FILL if state == "normal" else (Color("c4472f") if state == "hover" else Color("8f2c1d"))
		block.border_color = METER_RIM
		block.set_border_width_all(1)
		block.set_corner_radius_all(3)
		block.content_margin_left = 12
		block.content_margin_right = 12
		block.content_margin_top = 3
		block.content_margin_bottom = 3
		button.add_theme_stylebox_override(state, block)
	button.add_theme_stylebox_override("focus", BuildSkin.underline_focus_style())
	button.add_theme_font_override("font", Look.body_bold_font())
	button.add_theme_font_size_override("font_size", size)
	for slot in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(slot, Color("f4ecdd"))
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	button.add_theme_constant_override("outline_size", 0)
	for slot in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		button.add_theme_color_override(slot, Color("f4ecdd"))


## A world-status pill under the top-right strips: the straight-cut status strip with one ink line.
static func pill_style() -> StyleBoxTexture:
	return BuildSkin.texture_style(STATUS_STRIP, STRIP_MARGINS, [14, 4, 14, 4])


## Night and exhaustion ink: umber-red for night, red ochre once the Chieftain is exhausted.
const NIGHT_INK := Color("5a3523")
const STEALTH_INK := Color("3f5a2a")


## World colours are drawn for dark pills; on limestone each keeps its hue as a deep ink so it still codes the entry.
## Near-neutral colours (bone, white) take soot ink.
static func plate_ink(color: Color) -> Color:
	if color.s < 0.25:
		return INK
	return Color.from_hsv(color.h, clampf(color.s, 0.6, 0.9), 0.42, color.a)
