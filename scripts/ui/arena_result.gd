extends CanvasLayer
## Results stay above the live ring. The session owns all exit actions.
const Look = preload("res://scripts/ui/fallow_theme.gd")
const Iron = preload("res://scripts/ui/iron_oxblood_theme.gd")


func show_verdict(title: String, actions: Dictionary) -> void:
	layer = 10
	var card := PanelContainer.new()
	card.name = "Verdict"
	card.theme = Look.create_bone_ledger()
	card.add_theme_stylebox_override("panel", Iron.slice_style("panel_obsidian_double_brass_9slice", [24,20,24,20], 0.5))
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = 38
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	card.add_child(stack)
	var label := Look.label(title.to_upper(), &"", 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Look.display_font())
	label.add_theme_color_override("font_color", Color("f6d899"))
	stack.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(row)
	for caption in actions:
		var button := Look.button(caption, actions[caption], &"PrimaryButton" if not row.get_child_count() else &"SootButton")
		button.custom_minimum_size = Vector2(152, 42)
		row.add_child(button)
	if not get_node("/root/Preferences").get_value("reduced_motion"):
		card.modulate.a = 0.0
		card.create_tween().tween_property(card, "modulate:a", 1.0, 0.28)
