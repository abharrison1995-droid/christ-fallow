extends RefCounted
## Iron & Oxblood drawer host skin: double-brass obsidian slab, top diamond finial, Cinzel Bold heading,
## ash uppercase subtitle, full-width brass diamond divider, and dark-iron Close [Esc] button.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const IronTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")

const SLAB = preload("res://assets/ui/iron_oxblood/panels_and_frames/panel_obsidian_double_brass_9slice.png")
const SOOT_BUTTON = preload("res://assets/ui/iron_oxblood/buttons_and_controls/btn_secondary_iron_default.png")
const SOOT_BUTTON_ALT = preload("res://assets/ui/iron_oxblood/buttons_and_controls/btn_secondary_iron_hover.png")
const OCHRE_BUTTON = preload("res://assets/ui/iron_oxblood/buttons_and_controls/btn_primary_oxblood_default.png")
const OCHRE_BUTTON_HOVER = preload("res://assets/ui/iron_oxblood/buttons_and_controls/btn_primary_oxblood_hover.png")
const OCHRE_BUTTON_PRESSED = preload("res://assets/ui/iron_oxblood/buttons_and_controls/btn_primary_oxblood_pressed.png")
const TALLY = preload("res://assets/ui/iron_oxblood/icons_and_motifs/motif_tally_five_bone.png")
const CHEVRON = preload("res://assets/ui/iron_oxblood/icons_and_motifs/motif_diamond_brass.png")
const DIVIDER = preload("res://assets/ui/iron_oxblood/icons_and_motifs/accent_divider_brass_diamond.png")

const PANEL_SIZE := Vector2(1060.0, 650.0)
const INK := IronTheme.BONE
const HEADING_INK := IronTheme.BONE
const RULE := IronTheme.BRASS_DIM

const BUTTON_MARGINS := [10, 8, 10, 8]
const SLAB_MARGINS := [16, 16, 16, 16]

const SUBTITLE := "Construct tribal structures"
const SUBTITLES := {
	"PACK": "Personal belongings and tribal stores",
	"BUILD": SUBTITLE,
	"COLONY": "Your people, their work, crafting and homes",
	"PERKS": "Spend skill points on tribal mastery",
	"DIPLOMACY": "The tribes and chronicles of the valley",
	"MENU": "Warband squads, orders and field controls",
	"RELIGION": "Patron and tenets",
}

const STAGE_HEIGHT := 214.0
const FULL_PANEL_HEIGHT := 600.0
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


static func slab_style() -> StyleBox:
	return IronTheme.slice_style("panel_obsidian_double_brass_9slice", [28, 22, 28, 22], 0.5)


static func button_style(texture: Texture2D) -> StyleBoxTexture:
	return texture_style(texture, BUTTON_MARGINS, [16, 8, 16, 8])


static func disabled_style() -> StyleBox:
	return IronTheme.slice_style("btn_primary_oxblood_disabled", [16, 8, 16, 8], 0.5)


static func focus_style(color: Color = IronTheme.GOLD) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	return style


static func underline_focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = IronTheme.GOLD
	style.border_width_bottom = 2
	style.expand_margin_bottom = 3
	return style


static func row_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	style.content_margin_left = 24
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


static func style_scrollbar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", IronTheme.slice_style("scrollbar_track_v_9slice", [3, 4, 3, 4], 0.5))
	bar.add_theme_stylebox_override("scroll_focus", IronTheme.slice_style("scrollbar_track_v_9slice", [3, 4, 3, 4], 0.5))
	bar.add_theme_stylebox_override("grabber", IronTheme.slice_style("scrollbar_thumb_brass_9slice", [2, 6, 2, 6], 0.5))
	bar.add_theme_stylebox_override("grabber_highlight", IronTheme.slice_style("scrollbar_thumb_gold_hover_9slice", [2, 6, 2, 6], 0.5))
	bar.add_theme_stylebox_override("grabber_pressed", IronTheme.slice_style("scrollbar_thumb_gold_hover_9slice", [2, 6, 2, 6], 0.5))
	bar.custom_minimum_size.x = 8


static func display_font(bold: bool = true) -> Font:
	return IronTheme.display_font(bold)


static func style_text(control: Control, font: Font, size: int, color: Color) -> void:
	control.add_theme_font_override("font", font)
	control.add_theme_font_size_override("font_size", size)
	if control is Button:
		for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			control.add_theme_color_override(slot, color)
	else:
		control.add_theme_color_override("font_color", color)


## Dresses the shared drawer frame in the Iron & Oxblood Double-Brass Obsidian Slab.
static func skin_host(hud: Control, on: bool) -> void:
	if not is_instance_valid(hud) or not is_instance_valid(hud._drawer_panel):
		return
	var panel: PanelContainer = hud._drawer_panel
	var title: Label = hud._drawer_title
	var sub: Label = hud._drawer_subtitle
	var close: Button = hud._drawer_close
	var rule: TextureRect = hud._drawer_rule
	var sep: HSeparator = hud._drawer_separator

	if not on:
		panel.set_meta("iron_oxblood_active", false)
		panel.set_meta("iron_oxblood_finial", false)
		var host := panel.get_parent()
		if host != null:
			var f := host.get_node_or_null(panel.name + "_IronOxbloodFinial") as Control
			if f != null:
				f.hide()
		hud._drawer_mark.hide()
		sub.hide()
		rule.hide()
		sep.hide()
		return

	panel.set_meta("iron_oxblood_active", true)
	panel.set_meta("iron_oxblood_finial", true)
	panel.theme = IronTheme.shared()
	panel.add_theme_stylebox_override("panel", slab_style())
	IronTheme.ensure_top_finial(panel)

	hud._drawer_mark.hide()
	title.uppercase = true
	title.theme_type_variation = &"DisplayTitle"
	title.remove_theme_font_override("font")
	title.remove_theme_font_size_override("font_size")
	title.remove_theme_color_override("font_color")

	sub.visible = true
	sub.uppercase = true
	sub.theme_type_variation = &"SectionHeader"
	sub.remove_theme_font_override("font")
	sub.remove_theme_font_size_override("font_size")
	sub.remove_theme_color_override("font_color")

	for slot in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		close.remove_theme_stylebox_override(slot)
	for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		close.remove_theme_color_override(slot)
	close.remove_theme_font_override("font")
	close.remove_theme_font_size_override("font_size")
	close.theme_type_variation = &"SecondaryButton"
	close.text = "Close [Esc]"
	close.custom_minimum_size = Vector2(118, 38)

	sep.hide()
	rule.texture = DIVIDER
	rule.modulate = Color(1, 1, 1, 0.92)
	rule.custom_minimum_size.y = 14
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.show()
