extends "res://scripts/ui/menu_overlay.gd"
## The campaign overlay already owns focus, the cursor and input blocking.
signal closed

var video: VideoStreamPlayer
var still: TextureRect
var toggle: Button
var resume: Button
var replay: Button
var _bindings: Dictionary = {}
var _dismissed := false
var _owns_pause := false
var _demo_reduced_motion := false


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
	# An author can supply a title, introduction and binding rows without
	# adding another dialogue implementation or a new campaign save field.
	var lesson: Array = spec.get("card", LESSONS.get(id, []))
	var outside: bool = spec.lesson == "settlement"
	name = "HollowLesson"
	_owns_pause = not GameState.is_paused and GameState.set_manual_pause(true)
	var title := "A place of your own" if outside else "Your first steps"
	if not lesson.is_empty():
		title = lesson[0]
	setup(title, Vector2(670, 452) if outside else Vector2(1140, 562), Color(0.03, 0.02, 0.01, 0.51))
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
		_demo(body, spec.get("clip", "crouch" if lesson.is_empty() else id))
	for row in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		list.add_child(line)
		var key := _binding(row[0])
		var cap := Look.label(key, &"SectionTitle", 17)
		_bindings[cap] = row[0]
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap.custom_minimum_size.x = 125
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
	resume = Look.button("Continue   [Enter]", _resume, &"PrimaryButton")
	footer.add_child(resume)
	resume.grab_focus()
	_demo_reduced_motion = Preferences.get_value("reduced_motion") == true
	Preferences.changed.connect(_refresh_bindings)
	if replay != null:
		var buttons := [resume, toggle, replay]
		for i in buttons.size():
			var button: Button = buttons[i]
			button.focus_next = button.get_path_to(buttons[(i + 1) % buttons.size()])
			button.focus_previous = button.get_path_to(buttons[i - 1])
			button.focus_neighbor_right = button.focus_next
			button.focus_neighbor_left = button.focus_previous


func _refresh_bindings() -> void:
	for cap: Label in _bindings:
		cap.text = _binding(_bindings[cap])
	var reduced: bool = Preferences.get_value("reduced_motion") == true
	if reduced and not _demo_reduced_motion and is_instance_valid(video):
		# A live preference change stops automatic motion. The user can
		# explicitly start it again using Play or Replay.
		video.stop()
		video.hide()
		if is_instance_valid(toggle):
			toggle.text = "Play"
	_demo_reduced_motion = reduced


func _demo(parent: HBoxContainer, id: String) -> void:
	var path := "res://assets/tutorial/" + id
	if not ResourceLoader.exists(path + ".webp") and not ResourceLoader.exists(path + ".ogv"):
		return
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
	toggle = Look.button("Play", _toggle)
	controls.add_child(toggle)
	replay = Look.button("Replay", _replay)
	controls.add_child(replay)
	video.hide()
	if Preferences.get_value("reduced_motion") != true:
		_replay()


func _toggle() -> void:
	if not video.is_playing():
		_replay()
	else:
		video.paused = not video.paused
		toggle.text = "Play" if video.paused else "Pause"


func _replay() -> void:
	video.stop()
	video.paused = false
	video.play()
	video.visible = video.is_playing()
	toggle.text = "Pause" if video.visible else "Play"


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		_resume()


func handle_key(event: InputEventKey) -> bool:
	if event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return false
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not resume.has_focus():
		return false
	if event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
		_resume()
	return true


func _resume() -> void:
	if not _dismissed:
		_dismissed = true
		closed.emit()


func _exit_tree() -> void:
	if is_instance_valid(video):
		video.stop()
	if _owns_pause:
		GameState.set_manual_pause(false)
		_owns_pause = false
