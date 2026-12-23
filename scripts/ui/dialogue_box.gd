extends "res://scripts/ui/menu_overlay.gd"
## A small reusable dialogue box (docs/design/OPENING_CAVERN_DESIGN.md §5 and §9): the speaker's portrait and
## name, one spoken line shown as text, and up to five replies. Replies work by click and by number keys 1-5;
## Esc picks the last reply, which is always the way out. A reply can be disabled with its reason shown under it.
## CampaignOverlays hosts it, so it blocks world input like every other modal.

const Portraits = preload("res://scripts/ui/villager_portraits.gd")
const MAX_REPLIES := 5

signal closed

var line_label: Label
var reply_buttons: Array[Button] = []
var _actions: Array[Callable] = []
var _done := false


## spec: {"title", "speaker" (a unit for the portrait), "name", "line",
##        "replies": [{"text", "action": Callable, "disabled_reason": String}]}
func open(spec: Dictionary) -> void:
	setup(str(spec.get("title", "")), spec.get("bounds", Vector2(660, 420)))
	name = "DialogueBox"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	content.add_child(row)
	var pframe := PanelContainer.new()
	pframe.theme_type_variation = &"PortraitFrame"
	pframe.custom_minimum_size = Vector2(142, 142)
	pframe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pframe)
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.custom_minimum_size = Vector2(124, 124)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var speaker: Variant = spec.get("speaker")
	if speaker is Node and is_instance_valid(speaker):
		Portraits.set_portrait(portrait, speaker)
	elif spec.get("portrait") is Texture2D:
		portrait.texture = spec.portrait
	pframe.add_child(portrait)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 8)
	row.add_child(words)
	words.add_child(Look.label(str(spec.get("name", "")), &"SectionTitle"))
	line_label = Look.label("\"%s\"" % str(spec.get("line", "")), &"QuietLabel", 19)
	line_label.name = "Line"
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line_label)
	content.add_child(HSeparator.new())
	var replies: Array = spec.get("replies", [])
	for i in mini(replies.size(), MAX_REPLIES):
		var reply: Dictionary = replies[i]
		var index := i
		var button := Look.button("%d  %s" % [i + 1, str(reply.get("text", ""))], func() -> void: choose(index), &"MenuButtonRow")
		button.name = "Reply%d" % (i + 1)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var reason := str(reply.get("disabled_reason", ""))
		button.disabled = not reason.is_empty()
		content.add_child(button)
		if not reason.is_empty():
			var why := Look.label(reason, &"ShortageLabel", 14)
			why.name = "Reason%d" % (i + 1)
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			content.add_child(why)
		reply_buttons.append(button)
		_actions.append(reply.get("action", Callable()) as Callable)
	for button in reply_buttons:
		if not button.disabled:
			button.grab_focus()
			break


## Number keys pick a reply and Esc picks the last one. Returns true when the key was the dialogue's.
func handle_key(event: InputEventKey) -> bool:
	if _done or event.echo or not event.pressed:
		return false
	if event.keycode == KEY_ESCAPE:
		choose(reply_buttons.size() - 1)
		return true
	var number := event.keycode - KEY_1
	if number < 0 or number >= reply_buttons.size():
		number = event.keycode - KEY_KP_1
	if number >= 0 and number < reply_buttons.size():
		choose(number)
		return true
	return false


## A disabled reply does nothing; any other closes the box and runs its action.
func choose(index: int) -> void:
	if _done or index < 0 or index >= reply_buttons.size() or reply_buttons[index].disabled:
		return
	_done = true
	var action := _actions[index]
	closed.emit()
	if action.is_valid():
		action.call()
