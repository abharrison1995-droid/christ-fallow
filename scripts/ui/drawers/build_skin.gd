extends RefCounted
## Job 36: the Build drawer in the Ochre & Bone v2 look (ui pack mockups/04_build_screen.jpg). Only Build wears it.
## The shared drawer frame takes the limestone slab, tally mark, subtitle and soot Close button while Build is open
## and returns to the dark frame for every other drawer. Sizes are logical pixels: the mockup's 1920x1080 measures
## divided by the 1.2 content scale.

const Look = preload("res://scripts/ui/fallow_theme.gd")

const SLAB = preload("res://assets/ui/ochre_build/panel_limestone_9slice.png")
const SOOT_BUTTON = preload("res://assets/ui/ochre_build/btn_secondary_soot_default.png")
const SOOT_BUTTON_ALT = preload("res://assets/ui/ochre_build/btn_secondary_soot_alt.png")
const OCHRE_BUTTON = preload("res://assets/ui/ochre_build/btn_primary_ochre_default.png")
const OCHRE_BUTTON_HOVER = preload("res://assets/ui/ochre_build/btn_primary_ochre_hover.png")
const OCHRE_BUTTON_PRESSED = preload("res://assets/ui/ochre_build/btn_primary_ochre_pressed.png")
const TALLY = preload("res://assets/ui/ochre_build/motif_tally_five.png")
const CHEVRON = preload("res://assets/ui/ochre_build/motif_selector_chevron_ochre.png")
const DIVIDER = preload("res://assets/ui/ochre_build/accent_divider_charcoal.png")
const DISPLAY_BOLD = preload("res://assets/ui/fonts/BarlowSemiCondensed-Bold.ttf")
const DISPLAY_SEMIBOLD = preload("res://assets/ui/fonts/BarlowSemiCondensed-SemiBold.ttf")

const PANEL_SIZE := Vector2(936.0, 600.0)
## Soot ink for headings and body copy, and the warm umber-red of the subtitle and group headings.
const INK := Color("1b1714")
const HEADING_INK := Color("5a3523")
## The pale stone rule between the catalogue and the detail column.
const RULE := Color("b0a895")

## The slice manifest gives 24/18 px button margins for the 104 px art. A StyleBoxTexture draws each margin at its
## texture size, and our buttons are only 40 to 47 px tall, so 14/10 px keeps the hewn ends without pinching the middle.
const BUTTON_MARGINS := [14, 10, 14, 10]
const SLAB_MARGINS := [48, 48, 48, 48]

const SUBTITLE := "Construct tribal structures"
## Each drawer's line under its title on the slab.
const SUBTITLES := {
	"BUILD": SUBTITLE,
	"COLONY": "Your people, their work and their homes",
	"PERKS": "Spend skill points on tribal perks",
	"DIPLOMACY": "The tribes of the valley",
	"MENU": "Orders, warband and campaign",
	"RELIGION": "Patron and tenets",
}

## The preview stage's height on the full slab. A shorter panel, as at the larger UI scale under the two top-right
## strips, takes the difference out of the stage so Place stays in view without scrolling.
const STAGE_HEIGHT := 214.0
const FULL_PANEL_HEIGHT := 565.0
const MIN_STAGE_HEIGHT := 150.0


static func stage_height(panel_height: float) -> float:
	return clampf(STAGE_HEIGHT + panel_height - FULL_PANEL_HEIGHT, MIN_STAGE_HEIGHT, STAGE_HEIGHT)


static func texture_style(texture: Texture2D, margins: Array, content: Array) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = margins[0]
	style.texture_margin_top = margins[1]
	style.texture_margin_right = margins[2]
	style.texture_margin_bottom = margins[3]
	style.content_margin_left = content[0]
	style.content_margin_top = content[1]
	style.content_margin_right = content[2]
	style.content_margin_bottom = content[3]
	return style


static func slab_style() -> StyleBoxTexture:
	return texture_style(SLAB, SLAB_MARGINS, [38, 26, 38, 24])


static func button_style(texture: Texture2D) -> StyleBoxTexture:
	return texture_style(texture, BUTTON_MARGINS, [18, 6, 18, 6])


## The tokens' disabled slab: #DCD4C6 surface with #9A8F82 text.
static func disabled_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Look.DISABLED_SLAB
	style.border_color = Look.DISABLED_INK
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


## Keyboard focus on the slab: a soft soot outline, since the theme's focus ring is drawn for the dark drawers.
static func focus_style(color: Color = INK) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color(color, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


## Catalogue rows are borderless; a sand wash marks hover and the chosen building.
## Close is focused whenever a drawer opens, so its focus is a red ochre underline rather than a box around it.
static func underline_focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Look.OCHRE_RED
	style.border_width_bottom = 3
	style.expand_margin_bottom = 4
	style.set_corner_radius_all(1)
	return style


static func row_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	style.content_margin_left = 24
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


## A thin umber grabber for lists on the slab; the theme's scrollbar is drawn for the dark drawers.
static func style_scrollbar(bar: ScrollBar) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(RULE, 0.35)
	track.set_corner_radius_all(3)
	track.content_margin_left = 3
	track.content_margin_right = 3
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(HEADING_INK, 0.55)
	grabber.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	for slot in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(slot, grabber)
	bar.custom_minimum_size.x = 6


static func display_font(bold: bool = true) -> Font:
	return DISPLAY_BOLD if bold else DISPLAY_SEMIBOLD


static func style_text(control: Control, font: Font, size: int, color: Color) -> void:
	control.add_theme_font_override("font", font)
	control.add_theme_font_size_override("font_size", size)
	if control is Button:
		for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			control.add_theme_color_override(slot, color)
	else:
		control.add_theme_color_override("font_color", color)


## Dress the shared drawer frame for Build (on) or give it back to the other drawers (off).
static func skin_host(hud: Control, on: bool) -> void:
	var panel: PanelContainer = hud._drawer_panel
	var title: Label = hud._drawer_title
	var close: Button = hud._drawer_close
	hud._drawer_mark.visible = on
	hud._drawer_subtitle.visible = on
	hud._drawer_rule.visible = on
	hud._drawer_separator.visible = not on
	if not on:
		panel.add_theme_stylebox_override("panel", hud._drawer_panel_style)
		title.uppercase = false
		title.remove_theme_font_override("font")
		title.remove_theme_color_override("font_color")
		title.add_theme_font_size_override("font_size", 30)
		for slot in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			close.remove_theme_stylebox_override(slot)
		for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			close.remove_theme_color_override(slot)
		close.remove_theme_font_override("font")
		close.remove_theme_font_size_override("font_size")
		close.custom_minimum_size = Vector2.ZERO
		return
	panel.add_theme_stylebox_override("panel", slab_style())
	title.uppercase = true
	style_text(title, display_font(), 38, INK)
	# Job 36 review: the caption ran into the slice's hewn ends, so Close keeps 26 px clear of each end.
	for slot in ["normal", "hover", "pressed", "hover_pressed"]:
		var face := button_style(SOOT_BUTTON if slot == "normal" else SOOT_BUTTON_ALT)
		face.content_margin_left = 26
		face.content_margin_right = 26
		close.add_theme_stylebox_override(slot, face)
	close.add_theme_stylebox_override("focus", underline_focus_style())
	style_text(close, Look.body_font(), 18, Look.BONE_INK)
	close.custom_minimum_size = Vector2(128, 40)
