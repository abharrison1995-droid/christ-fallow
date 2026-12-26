extends "res://scripts/ui/menu_overlay.gd"
## The campaign overlay already owns focus, the cursor and input blocking.
signal closed

var resume: Button
var _owns_pause := false


func open(spec: Dictionary) -> void:
	var outside: bool = spec.lesson == "settlement"
	name = "HollowLesson"
	_owns_pause = not GameState.is_paused and GameState.set_manual_pause(true)
	setup("A place of your own" if outside else "Your first steps", Vector2(670, 452), Color(0.03, 0.02, 0.01, 0.51))
	var rows := [
		["build_drawer", "Build", "Choose a Campfire and place it on clear ground."],
		["command_drawer", "Tribe", "Manage people, supplies and work."],
		["pack", "Pack", "Check what you carry."],
		["orders", "Orders", "Tell followers to follow or hold."],
		["pause", "Pause", "Save, load or change settings."],
	] if outside else [
		["", "Move", "Walk towards the embers."],
		["jump", "Jump", "Press again in the air to double jump."],
		["crouch", "Crouch", "Duck under low stone. Press again to stand."],
		["interact", "Collect", "Stand close to an item to pick it up."],
	]
	var intro := Look.label("Choose where your tribe will live. Your first fire marks its home." if outside else
		"Try these moves here in the light. Look for the hunter’s gear beside the low passage.", &"QuietLabel", 19)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)
	content.add_child(HSeparator.new())
	for row in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		content.add_child(line)
		var key := "W A S D" if row[0] == "" else Preferences.keybind_text(row[0])
		var cap := Look.label(key, &"SectionTitle", 17)
		cap.custom_minimum_size.x = 104
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_color_override("font_color", IronTheme.GOLD_HOVER)
		line.add_child(cap)
		var action := Look.label(row[1], &"SectionTitle", 17)
		action.custom_minimum_size.x = 94
		line.add_child(action)
		var detail := Look.label(row[2], &"QuietLabel", 17)
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(detail)
	resume = Look.button("Continue   [Enter]", _resume, &"PrimaryButton")
	footer.add_child(resume)
	resume.grab_focus()


func handle_key(event: InputEventKey) -> bool:
	if event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
		_resume()
	return true


func _resume() -> void:
	closed.emit()


func _exit_tree() -> void:
	if _owns_pause:
		GameState.set_manual_pause(false)
		_owns_pause = false
