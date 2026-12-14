extends Control

const Look = preload("res://scripts/ui/fallow_theme.gd")

var content: VBoxContainer
var footer: HBoxContainer
var title_label: Label


func setup(title: String, bounds: Vector2, shade: Color = Color(0.03, 0.025, 0.02, 0.80)) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pre_campaign := not GameState.game_active and not is_instance_valid(GameState.hud_controller)
	if pre_campaign:
		theme = Look.create_bone_ledger()
	var scrim := ColorRect.new()
	# Before a campaign the page sits on the warm umber cave wall, as a limestone slab.
	scrim.color = Color(Look.LEDGER_MAT, 0.94) if pre_campaign else shade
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
	frame.add_theme_stylebox_override("panel", frame_style)
	add_child(frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	frame.add_child(stack)
	title_label = Look.label(title, &"DisplayTitle")
	stack.add_child(title_label)
	stack.add_child(HSeparator.new())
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
