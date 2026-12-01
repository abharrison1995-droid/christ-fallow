extends "res://scripts/ui/menu_overlay.gd"

signal closed

var _feedback: Label
var _rows: VBoxContainer


func _ready() -> void:
	setup("Settings", Vector2(750, 603))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size.y = 408
	content.add_child(tabs)
	_rows = _tab(tabs, "Display")
	_toggle("Fullscreen", "fullscreen")
	_slider("Interface scale", "ui_scale", 0.9, 1.1, 0.05)
	_slider("World brightness", "brightness", 1.0, 1.5, 0.05)
	_toggle("PSX world filter", "psx")
	_toggle("Reduce interface motion", "reduced_motion")
	_gore_option()
	if GameState.game_active:
		_toggle_row("World Map Fog of War", GameState.map_exploration.enabled, GameState.set_map_fog_enabled)
	else:
		_toggle("Fog of War for new campaigns", "new_campaign_map_fog")
	_rows = _tab(tabs, "Audio")
	_slider("Master volume", "master", 0.0, 1.0, 0.05)
	_slider("Music volume", "music", 0.0, 1.0, 0.05)
	_slider("SFX volume", "sfx", 0.0, 1.0, 0.05)
	_slider("Title ambience", "ambience", 0.0, 1.0, 0.05)
	_rows = _tab(tabs, "Controls")
	var layout_a := "--combat-layout-a" in OS.get_cmdline_user_args()
	var combat_inputs := "Hold LMB and flick / RMB or F / Q / E" if layout_a else "Hold LMB and flick / F / Q / E"
	var inspect_input := "Contextual LMB" if layout_a else "I"
	var orders := "F1–F4, F6" if layout_a else "G, then 1–5"
	for binding in [
		["Move / Sprint / Dodge", "WASD or Arrows / Shift / Space"],
		["Orbit / First-Person Look / Zoom", "Right drag / Wheel"],
		["First-Person POV Toggle", "Z or POV button / Scroll Up at close zoom"],
		["Swing / Javelin / Blessing / Interact", combat_inputs],
		["Aim guard / Inspect unit", "Hold X and move mouse / " + inspect_input],
		["Build / Colony / Faith / Diplomacy", "B / C / R (outside build) / V"],
		["Place / Continuous / Rotate / Cancel", "LMB / Shift + LMB / T / RMB or Esc"],
		["Tribal Command / Pause", "Tab / P or Esc"],
		["World Map", "M or click Valley Radar"],
		["Negotiate with a rival leader", "E when nearby"],
		["Squads / Orders / Fire / Warhorn", "1–7 / %s / F5 / H" % orders],
		["Quick Save / Quick Load", "F9 / F10"],
	]:
		_row(binding[0]).add_child(Look.label(binding[1], &"QuietLabel"))
	_feedback = Look.label("", &"QuietLabel")
	_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_feedback)
	var done := Look.button("Done", _close, &"PrimaryButton")
	footer.add_child(done)
	tabs.get_tab_bar().grab_focus()


func _tab(tabs: TabContainer, caption: String) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.name = caption
	rows.add_theme_constant_override("separation", 12)
	tabs.add_child(rows)
	return rows


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if Preferences.save():
		closed.emit()
	else:
		_feedback.text = "Preferences could not be saved."
		_feedback.modulate = Look.DANGER


func _row(caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Look.label(caption)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_rows.add_child(row)
	return row


func _toggle(caption: String, key: String) -> void:
	_toggle_row(caption, bool(Preferences.get_value(key)), func(value: bool): Preferences.set_value(key, value))


func _gore_option() -> void:
	var option := OptionButton.new()
	option.name = "Gore"
	option.custom_minimum_size.x = 138
	option.add_item("Off")
	option.add_item("Reduced")
	option.add_item("Full")
	option.select(int(Preferences.get_value("gore")))
	option.tooltip_text = "Off suppresses blood. Reduced uses smaller effects and less red in wounds."
	option.item_selected.connect(func(index: int): Preferences.set_value("gore", index))
	_row("Gore").add_child(option)


func _toggle_row(caption: String, enabled: bool, apply: Callable) -> void:
	var toggle := Button.new()
	toggle.toggle_mode = true
	toggle.custom_minimum_size.x = 78
	toggle.button_pressed = enabled
	toggle.text = "On" if toggle.button_pressed else "Off"
	toggle.tooltip_text = caption
	toggle.toggled.connect(func(value: bool):
		toggle.text = "On" if value else "Off"
		apply.call(value)
	)
	_row(caption).add_child(toggle)


func _slider(caption: String, key: String, minimum: float, maximum: float, step: float) -> void:
	var row := _row(caption)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = float(Preferences.get_value(key))
	slider.custom_minimum_size.x = 220
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.tooltip_text = caption
	row.add_child(slider)
	var value_label := Look.label("%d%%" % roundi(slider.value * 100.0), &"QuietLabel")
	value_label.custom_minimum_size.x = 48
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		value_label.text = "%d%%" % roundi(value * 100.0)
		Preferences.set_value(key, value)
	)
