extends "res://scripts/ui/menu_overlay.gd"
## The campaign overlay already owns focus, the cursor and input blocking.
signal closed
signal combat_choice(accepted: bool)

var video: VideoStreamPlayer
var still: TextureRect
var toggle: Button
var resume: Button
var _owns_pause := false
var _guard_review := false
var _guard_hint: Label
var _consent_review := false
var _consent_sent := false
var back_button: Button
var full_help_toggle: Button
var clip_buttons: Dictionary = {}
const EARLY_CLIPS := ["party", "travel", "gather", "gear", "guard", "crouch", "throw"]


## Only the next action is shown. The old movement and settlement panels retain their bindings.
const LESSONS := {
	"tainted": ["Tainted camps", "Liberate tainted camps to rid the legion of Nameless’s influence. These tribespeople are possessed, distinct from willing worshippers and demons. They attack when you continue.", [
		["follow", "Regroup", "Keep your party close. Watch the workers around the fire."],
		["arm_left", "Guard", "Raise your shield against incoming javelins."],
		["roll", "Dodge", "Defeat the chieftain. Fallen workers stay dead. The last worker falls unconscious instead."]]],
	"founding": ["Barrius of Ugh", "We can settle anywhere on suitable ground. Moving will take time. I’ll help you figure out what happened to you before you met the demon if you help me free the realms’ tribes.", [
		["build_drawer", "Build", "Select Campfire and click clear ground away from landmarks and other camps. %d Wood and %d Stone light it at once."],
		["interact", "Help build", "Gather loose supplies. For later buildings, press repeatedly beside the blueprint to finish construction."],
		["command_drawer", "Tribe", "Assign jobs to settlers. Kou-ugh and I stay in your party. Relocation is not available yet."]]],
	"party": ["Your personal party", "Kou-ugh travels with you permanently. He cannot be dismissed or assigned to a settlement job or an army squad.", [
		["hold", "Hold", "Ask him to wait while you move ahead."],
		["follow", "Follow", "Regroup and travel together."],
		["", "Move", "Walk towards the embers."]]],
	"travel": ["Find your footing", "Practise in the open space by the fire. Keep clear of the chasm deeper in the cave.", [
		["", "Move", "Walk towards the embers."],
		["jump", "Jump", "Clear a small obstacle."],
		["roll", "Dodge", "Move and roll clear of an attack."]]],
	"gather": ["Loose supplies", "Look around the fire for flint, deadwood and cave forage.", [
		["interact", "Collect", "Walk close to a loose resource and take it."]]],
	"gear": ["The hunter’s cache", "The rack and shield sit together beside the low passage.", [
		["interact", "Take gear", "Take the spears and the wood shield separately. Each equips as you pick it up."],
		["pack", "Pack", "Check your equipment."]]],
	"guard": ["Shield and spear", "Try a swing in the open space beside the rack.", [
		["arm_left", "Guard", "Hold the left hand or LMB to raise the shield."],
		["arm_right", "Attack", "Hold the right hand or RMB and swing the mouse through the target. Speed and contact matter."],
		["roll", "Dodge", "Step aside or roll clear while the lion coils."]]],
	"crouch": ["Under the low stone", "The ceiling drops ahead. Kou-ugh follows the route you take.", [
		["crouch", "Crouch", "Duck before the lip and walk through."],
		["crouch", "Stand", "Press again once the ceiling rises."]]],
	"throw": ["Meet the cave lion", "You can throw from a distance. Keep a spear in reserve for close combat.", [
		["javelin", "Throw", "Aim at the lion and throw a spear."],
		["arm_left", "Guard", "Raise the shield as the lion coils."],
		["interact", "Recover", "Pick up a fallen spear when it is safe."]]],
}


func _binding(id: String) -> String:
	if id.is_empty():
		return "W A S D"
	if id in ["follow", "hold"]:
		var cavern: Node = GameState.opening_cavern()
		return cavern.order_keys(GameData.SquadOrder.FOLLOW if id == "follow" else GameData.SquadOrder.HOLD)
	return Preferences.keybind_text(id)


func open(spec: Dictionary) -> void:
	var id := str(spec.lesson)
	_guard_review = id == "guard" and "--opening-shield-lesson-review" in OS.get_cmdline_user_args()
	_consent_review = id == "tainted" and "--opening-transition-review" in OS.get_cmdline_user_args()
	var lesson: Array = LESSONS.get(id, [])
	var outside: bool = spec.lesson == "settlement"
	name = "HollowLesson"
	_owns_pause = not GameState.is_paused and GameState.set_manual_pause(true)
	if id == "library" and "--opening-contextual-lessons-review" in OS.get_cmdline_user_args():
		_open_library()
		return
	var title := "A place of your own" if outside else "Your first steps"
	if not lesson.is_empty():
		title = lesson[0]
	var bounds := Vector2(670, 452) if outside else Vector2(1140, 620 if _guard_review or _consent_review else 562)
	setup(title, bounds, Color(0.03, 0.02, 0.01, 0.51))
	set_process(_guard_review)
	var rows := [
		["build_drawer", "Build", "Choose a Campfire and place it on clear ground."],
		["command_drawer", "Tribe", "Manage people, supplies and work."],
		["pack", "Pack", "Check what you carry."],
		["orders", "Orders", "Tell followers to follow or hold."],
		["pause", "Pause", "Save, load or change settings."],
	] if outside else [
		["", "Move", "Walk towards the embers."],
		["jump", "Jump", "Jump over a small obstacle."],
		["crouch", "Crouch", "Duck under low stone. Press again to stand."],
		["interact", "Collect", "Stand close to an item to pick it up."],
	]
	var intro := Look.label("Choose where your tribe will live. Your first fire marks its home." if outside else
		"Try these moves here in the light. Look for the hunter’s gear beside the low passage.", &"QuietLabel", 19)
	if not lesson.is_empty():
		rows = lesson[2]
		intro.text = lesson[1]
	if _guard_review:
		# Build a new list: never mutate the constant lesson rows.
		rows = [
			["arm_left", "Guard", "Hold to raise the shield. Keep it raised until safe."],
			["arm_right", "Swing", "Hold and move the mouse to swing. Speed and contact matter."],
			["roll", "Dodge", "Step aside or roll clear while the lion coils."],
		]
		_guard_hint = intro
		_update_guard_hint()
	if _consent_review:
		intro.text = "Liberate tainted camps to rid the legion of Nameless's influence. These tribespeople are possessed, distinct from willing worshippers and demons. Begin the fight only when ready; otherwise back away before returning."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 21)
	intro.add_theme_color_override("font_color", Color("f4e4c8"))
	content.add_child(intro)
	content.add_child(HSeparator.new())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	content.add_child(body)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	list.add_theme_constant_override("separation", 12)
	body.add_child(list)
	if not outside:
		_demo(body, "crouch" if lesson.is_empty() else id)
	for row in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		list.add_child(line)
		var key := _binding(row[0])
		if _guard_review and row[0] in ["arm_left", "arm_right"]:
			key += " / " + ("LMB" if row[0] == "arm_left" else "RMB")
		var cap := Look.label(key, &"SectionTitle", 17)
		cap.custom_minimum_size.x = 125
		if _guard_review:
			cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap.add_theme_stylebox_override("normal", IronTheme.slice_style("panel_subcard_9slice", [8,5,8,5]))
		cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_color_override("font_color", Color("f3cc84"))
		line.add_child(cap)
		var action := Look.label(row[1], &"SectionTitle", 17)
		action.custom_minimum_size.x = 103
		action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(action)
		var description: String = row[2]
		if id == "founding" and row[0] == "build_drawer":
			var costs: Dictionary = GameData.BUILDINGS.CAMPFIRE.costs
			var rate := GameState.building_cost_multiplier(0)
			description = description % [ceili(costs.wood * rate), ceili(costs.stone * rate)]
		var detail := Look.label(description, &"QuietLabel", 17)
		detail.add_theme_color_override("font_color", Color("e7d9bd"))
		detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(detail)
	if _consent_review:
		back_button = Look.button("Back away", _back_away)
		footer.add_child(back_button)
		resume = Look.button("Begin fight", _confirm_combat, &"PrimaryButton")
		footer.add_child(resume)
		back_button.grab_focus()
	else:
		if "--opening-contextual-lessons-review" in OS.get_cmdline_user_args() and id in EARLY_CLIPS:
			footer.add_child(Look.button("All clips", _return_to_library))
		resume = Look.button("Continue   [Enter]", _resume, &"PrimaryButton")
		footer.add_child(resume)
		resume.grab_focus()


func _open_library() -> void:
	setup("Opening tutorial clips", Vector2(790, 590), Color(0.03, 0.02, 0.01, 0.51))
	set_process(false)
	var intro := Look.label("Watch a short demonstration whenever you need one. Your world stays paused.", &"QuietLabel", 20)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)
	var help_row := HBoxContainer.new()
	help_row.add_theme_constant_override("separation", 14)
	content.add_child(help_row)
	var help_copy := Look.label("Pause for every remaining introductory lesson.", &"QuietLabel", 17)
	help_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_row.add_child(help_copy)
	full_help_toggle = Button.new()
	full_help_toggle.name = "OpeningFullHelp"
	full_help_toggle.toggle_mode = true
	full_help_toggle.custom_minimum_size = Vector2(158, 40)
	full_help_toggle.button_pressed = Preferences.get_value("opening_full_help") == true
	full_help_toggle.text = "Full help: On" if full_help_toggle.button_pressed else "Full help: Off"
	full_help_toggle.toggled.connect(func(enabled: bool):
		full_help_toggle.text = "Full help: On" if enabled else "Full help: Off"
		Preferences.set_value("opening_full_help", enabled)
		if not Preferences.save():
			full_help_toggle.tooltip_text = "Current session only; preference could not be saved."
	)
	help_row.add_child(full_help_toggle)
	content.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)
	for lesson_id: String in EARLY_CLIPS:
		var button := Look.button(str(LESSONS[lesson_id][0]), _open_clip.bind(lesson_id))
		button.name = "Clip_" + lesson_id
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 44
		clip_buttons[lesson_id] = button
		grid.add_child(button)
	resume = Look.button("Return to game   [Enter]", _resume, &"PrimaryButton")
	footer.add_child(resume)
	resume.grab_focus()


func _open_clip(lesson_id: String) -> void:
	if lesson_id not in EARLY_CLIPS:
		return
	GameState.hud_controller.open_dialogue({"lesson": lesson_id, "voluntary": true})


func _return_to_library() -> void:
	GameState.hud_controller.open_dialogue({"lesson": "library"})


func _update_guard_hint() -> void:
	if not is_instance_valid(_guard_hint):
		return
	var controller: Node = GameState.player_controller
	var needs_look: bool = not is_instance_valid(controller) or controller.lesson_requires_mouse_look()
	var hint := "After Continue, practise beside the rack."
	if needs_look:
		hint += " Press [%s] to enable mouse look." % _binding("combat_look")
	else:
		hint += " Mouse look will resume in your current view."
	if _guard_hint.text != hint:
		_guard_hint.text = hint


func _process(_delta: float) -> void:
	# Focus loss may change the native resume requirement while this card is open.
	if _guard_review:
		_update_guard_hint()


func _demo(parent: HBoxContainer, id: String) -> void:
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(column)
	var viewport := Control.new()
	viewport.custom_minimum_size = Vector2(432, 243)
	var border := PanelContainer.new()
	border.add_theme_stylebox_override("panel", IronTheme.slice_style("frame_portrait_brass_9slice", [6,6,6,6]))
	column.add_child(border)
	border.add_child(viewport)
	still = TextureRect.new()
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewport.add_child(still)
	still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _guard_review:
		var pov := Look.label("Demonstration: first person", &"QuietLabel", 16)
		pov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(pov)
	var path := "res://assets/tutorial/" + id
	if ResourceLoader.exists(path + ".webp"):
		still.texture = load(path + ".webp")
	if not ResourceLoader.exists(path + ".ogv"):
		return
	video = VideoStreamPlayer.new()
	video.expand = true
	video.loop = true
	video.audio_track = -1
	video.volume_db = -80
	viewport.add_child(video)
	video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video.stream = load(path + ".ogv")
	if video.stream == null:
		video.hide()
		return
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(controls)
	toggle = Look.button("Play clip" if _guard_review else "Play", _toggle)
	controls.add_child(toggle)
	controls.add_child(Look.button("Replay clip" if _guard_review else "Replay", _replay))
	video.hide()
	if Preferences.get_value("reduced_motion") != true:
		_replay()


func _toggle() -> void:
	if not video.is_playing():
		_replay()
	else:
		video.paused = not video.paused
		toggle.text = ("Play clip" if video.paused else "Pause clip") if _guard_review else ("Play" if video.paused else "Pause")


func _replay() -> void:
	video.stop()
	video.paused = false
	video.play()
	video.visible = video.is_playing()
	toggle.text = ("Pause clip" if video.visible else "Play clip") if _guard_review else ("Pause" if video.visible else "Play")


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		_resume()


func handle_key(event: InputEventKey) -> bool:
	if _consent_review:
		if event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			return false
		if event.keycode == KEY_ESCAPE:
			if event.pressed and not event.echo:
				_back_away()
			return true
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if event.echo:
				return true
			if resume.has_focus() or back_button.has_focus():
				if event.pressed:
					if resume.has_focus():
						_confirm_combat()
					else:
						_back_away()
				return true
			return false
		return true
	if event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return false
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not resume.has_focus():
		return false
	if event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
		_resume()
	return true


func _resume() -> void:
	if _consent_review:
		_back_away()
	else:
		closed.emit()


func _confirm_combat() -> void:
	_send_combat_choice(true)


func _back_away() -> void:
	_send_combat_choice(false)


func _send_combat_choice(accepted: bool) -> void:
	if not _consent_review or _consent_sent:
		return
	_consent_sent = true
	combat_choice.emit(accepted)
	closed.emit()


func _exit_tree() -> void:
	if is_instance_valid(video):
		video.stop()
	if _owns_pause:
		GameState.set_manual_pause(false)
		_owns_pause = false
