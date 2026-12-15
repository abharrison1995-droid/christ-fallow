extends Control

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")

var content: VBoxContainer
var footer: HBoxContainer
var title_label: Label
## Set before setup() to put a title-screen page (Settings, Load) on the campaign's limestone slab too (Job 36).
var slab_page := false


func setup(title: String, bounds: Vector2, shade: Color = Color(0.03, 0.025, 0.02, 0.80)) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var on_title := not GameState.game_active and not is_instance_valid(GameState.hud_controller)
	# The cave-wall backdrop stays on the title; the slab and its header follow the campaign look when asked.
	var pre_campaign := on_title and not slab_page
	if pre_campaign:
		theme = Look.create_bone_ledger()
	else:
		# In a campaign every modal is a limestone slab in the Ochre & Bone look, like the drawers (Job 36).
		theme = Look.create_ochre()
	var scrim := ColorRect.new()
	# Before a campaign the page sits on the warm umber cave wall, as a limestone slab.
	scrim.color = Color(Look.LEDGER_MAT, 0.94) if on_title else shade
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -bounds.x * 0.5
	frame.offset_right = bounds.x * 0.5
	frame.offset_top = -bounds.y * 0.5
	frame.offset_bottom = bounds.y * 0.5
	var frame_style: StyleBoxFlat = Look.panel(Look.SLAB, Look.LEDGER_EDGE, 26, 6) if pre_campaign \
		else Look.panel(Color(0.082, 0.067, 0.055, 0.95), Look.EDGE, 26, 5)
	if pre_campaign:
		frame_style.set_border_width_all(2)
		frame_style.shadow_color = Color(0.17, 0.13, 0.09, 0.35)
		frame_style.shadow_size = 14
		frame_style.shadow_offset = Vector2(0, 6)
	frame.add_theme_stylebox_override("panel", frame_style if pre_campaign else BuildSkin.slab_style())
	add_child(frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16 if pre_campaign else 12)
	frame.add_child(stack)
	title_label = Look.label(title, &"DisplayTitle")
	if pre_campaign:
		stack.add_child(title_label)
		stack.add_child(HSeparator.new())
	else:
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 14)
		stack.add_child(head)
		var mark := TextureRect.new()
		mark.texture = BuildSkin.TALLY
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.custom_minimum_size = Vector2(42, 38)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(mark)
		title_label.uppercase = true
		title_label.add_theme_font_size_override("font_size", 32)
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title_label)
		var rule := TextureRect.new()
		rule.texture = BuildSkin.DIVIDER
		rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rule.stretch_mode = TextureRect.STRETCH_SCALE
		rule.custom_minimum_size.y = 5
		rule.modulate = Color(1, 1, 1, 0.42)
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
	stack.add_child(footer)
