extends Control
## Iron & Oxblood shared modal overlay shell:
## Deep obsidian double-brass slab + top diamond finial + Cinzel Bold header + brass diamond divider.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const IronTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")

var content: VBoxContainer
var footer: HBoxContainer
var title_label: Label
var frame: PanelContainer
var slab_page := false


func setup(title: String, bounds: Vector2, shade: Color = Color(0.03, 0.028, 0.025, 0.82)) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = IronTheme.shared()
	var on_title := not GameState.game_active and not is_instance_valid(GameState.hud_controller)

	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.038, 0.035, 0.90) if on_title else shade
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	frame = PanelContainer.new()
	frame.name = "IronModalSlab"
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var vp := get_viewport_rect().size
	var w := minf(bounds.x, maxf(460.0, vp.x - 48.0)) if vp.x > 0.0 else bounds.x
	var h := minf(bounds.y, maxf(320.0, vp.y - 48.0)) if vp.y > 0.0 else bounds.y
	frame.offset_left = -w * 0.5
	frame.offset_right = w * 0.5
	frame.offset_top = -h * 0.5
	frame.offset_bottom = h * 0.5
	frame.add_theme_stylebox_override("panel", IronTheme.slice_style("panel_obsidian_double_brass_9slice", [28, 22, 28, 22], 0.5))
	frame.set_meta("iron_oxblood_finial", true)
	add_child(frame)
	IronTheme.ensure_top_finial(frame)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	frame.add_child(stack)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	stack.add_child(head)

	var mark := TextureRect.new()
	mark.texture = IronTheme.texture("motif_tally_five_bone")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(36, 30)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.modulate = Color(1, 1, 1, 0.88)
	head.add_child(mark)

	title_label = Look.label(title, &"DisplayTitle")
	title_label.uppercase = true
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)

	var rule := TextureRect.new()
	rule.texture = IronTheme.texture("accent_divider_brass_diamond")
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.custom_minimum_size.y = 14
	rule.modulate = Color(1, 1, 1, 0.9)
	stack.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 10)
	stack.add_child(footer)
