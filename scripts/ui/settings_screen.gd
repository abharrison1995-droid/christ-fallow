extends "res://scripts/ui/menu_overlay.gd"

signal closed

var _feedback: Label
var _rows: VBoxContainer
var _capturing_action: String = ""
var _keybind_buttons: Dictionary = {}


func _ready() -> void:
	slab_page = true
	setup("Settings", Vector2(750, 620))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size.y = 420
	content.add_child(tabs)
	_rows = _tab(tabs, "Display")
	_toggle("Fullscreen", "fullscreen")
	_slider("First-person field of view", "fp_fov", 70.0, 100.0, 1.0)
	_slider("Interface scale", "ui_scale", 0.9, 1.1, 0.05)
	_slider("World brightness", "brightness", 1.0, 1.5, 0.05)
	_toggle("PSX world filter", "psx")
	_toggle("Reduce interface motion", "reduced_motion")
	_toggle("Show Morning Tribal Report", "auto_daily_report")
	_toggle("Show melee aim reticle", "combat_aim_reticle")
	_gore_option()
	if GameState.game_active:
		_toggle_row("World Map Fog of War", GameState.map_exploration.enabled, GameState.set_map_fog_enabled)
	else:
		_toggle("Fog of War for new campaigns", "new_campaign_map_fog")
	_rows = _tab(tabs, "Audio")
	_slider("Master volume", "master", 0.0, 1.0, 0.05)
	_toggle("Music", "music_on")
	_slider("Music volume", "music", 0.0, 1.0, 0.05)
	_slider("SFX volume", "sfx", 0.0, 1.0, 0.05)
	_slider("Ambience volume", "ambience", 0.0, 1.0, 0.05)
	_toggle("Weather sounds", "weather_on")
	_slider("Weather volume", "weather", 0.0, 1.0, 0.05)
	_build_controls_tab(tabs)
	_feedback = Look.label("", &"QuietLabel")
	_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_feedback)
	var done := Look.button("Done", _close, &"PrimaryButton")
	footer.add_child(done)
	tabs.get_tab_bar().grab_focus()


func _build_controls_tab(tabs: TabContainer) -> void:
	var host := VBoxContainer.new()
	host.name = "Controls"
	host.add_theme_constant_override("separation", 8)
	tabs.add_child(host)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	host.add_child(top)
	var hint := Look.label("Move with WASD or the arrow keys. First person uses direct mouse look. The Mouse Look / Cursor binding switches between aiming and the cursor. Click a binding to rebind it.", &"QuietLabel", 12)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(hint)
	var reset_btn := Look.button("Reset Defaults", func():
		_capturing_action = ""
		Preferences.reset_keybinds()
		_refresh_keybind_buttons()
		_feedback.text = "Keybindings restored to defaults."
		_tone_feedback(Look.BONE)
	)
	reset_btn.add_theme_font_size_override("font_size", 12)
	top.add_child(reset_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	_rows = list
	_keybind_buttons.clear()

	for item: Array in Preferences.keybind_order():
		var action_key: String = str(item[0])
		var caption: String = str(item[1])
		var row := _row(caption)
		var btn := Look.button(Preferences.keybind_text(action_key), func():
			_capturing_action = action_key
			_refresh_keybind_buttons()
			_feedback.text = "Press a new key for '%s' (Esc to cancel)..." % caption
			_tone_feedback(Look.GOLD)
		, &"KeycapBadge")
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(126, 32)
		btn.add_theme_font_size_override("font_size", 13)
		row.add_child(btn)
		_keybind_buttons[action_key] = btn


func _refresh_keybind_buttons() -> void:
	for action_key in _keybind_buttons:
		var btn: Button = _keybind_buttons[action_key] as Button
		if is_instance_valid(btn):
			var capturing: bool = action_key == _capturing_action
			btn.set_pressed_no_signal(capturing)
			btn.text = "Press key..." if capturing else Preferences.keybind_text(str(action_key))


func _tab(tabs: TabContainer, caption: String) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.name = caption
	rows.add_theme_constant_override("separation", 9)
	tabs.add_child(rows)
	return rows


func _input(event: InputEvent) -> void:
	if _capturing_action.is_empty() or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		get_viewport().set_input_as_handled()
		if kc == KEY_ESCAPE:
			_capturing_action = ""
			_refresh_keybind_buttons()
			_feedback.text = "Keybind change cancelled."
			_tone_feedback(Look.MUTED)
			return
		var target_action := _capturing_action
		_capturing_action = ""
		var swapped := Preferences.set_keybind(target_action, kc)
		_refresh_keybind_buttons()
		if swapped.is_empty():
			_feedback.text = "Bound to %s." % Preferences.keybind_text(target_action)
		else:
			_feedback.text = "Bound to %s (swapped with %s)." % [Preferences.keybind_text(target_action), swapped]
		_tone_feedback(Look.GOLD)


func _unhandled_key_input(event: InputEvent) -> void:
	if not _capturing_action.is_empty():
		return
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if Preferences.save():
		closed.emit()
	else:
		_feedback.text = "Preferences could not be saved."
		_tone_feedback(Look.DANGER)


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
	var value_label := Look.label("%d°" % roundi(slider.value) if key == "fp_fov" else "%d%%" % roundi(slider.value * 100.0), &"QuietLabel")
	value_label.custom_minimum_size.x = 48
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		value_label.text = "%d°" % roundi(value) if key == "fp_fov" else "%d%%" % roundi(value * 100.0)
		Preferences.set_value(key, value)
	)


## The page is a limestone slab on the title and in a campaign, so feedback takes dark ink.
func _tone_feedback(color: Color) -> void:
	_feedback.modulate = Color.WHITE
	_feedback.add_theme_color_override("font_color", Look.ink(color))
