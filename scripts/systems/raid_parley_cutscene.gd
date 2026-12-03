extends Node3D
## Owns the temporary camera and treaty choices until an arrived raid is resolved.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")
const Rules = preload("res://scripts/core/raid_parley_rules.gd")

const DEMANDS := {
	GameData.AIPersonality.WARLORD: "My warband will cross this valley with its hands full. Choose what you will give.",
	GameData.AIPersonality.ZEALOT: "Our ancestors demand an offering. Give it freely and we will leave in peace.",
	GameData.AIPersonality.OPPORTUNIST: "The road has cost us dearly. Make it worth our while to turn back.",
	GameData.AIPersonality.GUARDIAN: "There has been enough blood near our homes. Offer fair tribute and this ends here.",
}

var _group: Dictionary
var _hud: Control
var _was_visible := false
var _original_camera: Camera3D
var _camera: Camera3D
var _leader: Node3D
var _speaker: Node3D
var _leader_was_hidden := false
var _paused_before := false
var _tree_was_paused := false
var _mouse_mode: int
var _finishing := false
var _camera_offset := Vector3.ZERO
var _focus := Vector3.ZERO
var _elapsed := 0.0
var _headings := {}
var _picker: HBoxContainer
var _choices: OptionButton
var _picker_items: Array = []
var _error: Label
var _option := ""
var _buttons := {}


func start(hud: Control, group: Dictionary) -> bool:
	_original_camera = get_viewport().get_camera_3d()
	var warband := GameState.travelling_groups.live_members(GameState, group)
	_leader = GameState.get_faction_leader(0)
	if _original_camera == null or warband.is_empty() or not is_instance_valid(_leader) or GameState.is_paused:
		return false
	_paused_before = GameState.is_paused
	if not GameState.set_manual_pause(true):
		return false
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.raid_parley_cutscene = self
	_group = group
	_hud = hud
	_was_visible = _hud.visible
	_mouse_mode = Input.mouse_mode
	_tree_was_paused = get_tree().paused
	_leader_was_hidden = _leader.is_first_person_hidden()
	_leader.set_first_person_view(false)
	_hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var camp: Vector3 = group["target_pos"]
	var nearest := INF
	for member: Node3D in warband:
		var distance := member.global_position.distance_squared_to(camp)
		if distance < nearest:
			nearest = distance
			_speaker = member
		member.clear_combat_target()
		member.velocity = Vector3.ZERO
		if not member._mounted:
			_headings[member] = member.rotation.y
			member._face_point(_leader.global_position)

	var front := _leader.global_position - _speaker.global_position
	front.y = 0.0
	if front.length_squared() < 1.0:
		front = -_speaker.global_basis.z
	_focus = _speaker.global_position + Vector3.UP * 1.4
	var near_count := 1.0
	for member: Node3D in warband:
		if member != _speaker and member.global_position.distance_squared_to(_speaker.global_position) <= 12.0 ** 2:
			_focus += (member.global_position - _speaker.global_position) * 0.45
			near_count += 1.0
	_focus = _speaker.global_position + (_focus - _speaker.global_position) / near_count + Vector3.UP * 0.8
	_camera_offset = front.normalized().rotated(Vector3.UP, -0.45) * 9.0 + Vector3.UP * 3.6
	_camera = Camera3D.new()
	_camera.name = "RaidParleyCamera"
	_camera.fov = 56.0
	_camera.far = _original_camera.far
	add_child(_camera)
	_frame(0.0)
	_camera.make_current()
	_build_banner()
	get_tree().paused = true
	return true


func _process(delta: float) -> void:
	if not _finishing and Preferences.get_value("reduced_motion") != true:
		_elapsed += delta
		_frame(smoothstep(0.0, 3.0, _elapsed) * 0.13)


func _frame(drift: float) -> void:
	var eye := _focus + _camera_offset.rotated(Vector3.UP, drift)
	var ground := GameState.ground_for_overhaul(eye)
	eye.y = maxf(eye.y, ground.y + 2.0)
	_camera.global_position = eye
	_camera.look_at(_focus, Vector3.UP)


func _build_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	var root := Control.new()
	root.theme = Look.create_bone_ledger()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.panel(Look.LEDGER_SURFACE, Look.LEDGER_EDGE, 16, 4))
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -240.0
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 9)
	panel.add_child(stack)

	var speech := HBoxContainer.new()
	speech.add_theme_constant_override("separation", 18)
	stack.add_child(speech)
	var portrait := TextureRect.new()
	portrait.texture = Portraits.get_portrait(_speaker)
	portrait.custom_minimum_size = Vector2(80.0, 80.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	speech.add_child(portrait)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speech.add_child(words)
	var rival: Dictionary = GameState.factions[int(_group["home_fid"])]
	words.add_child(Look.label("%s  ·  Envoy of %s" % [_speaker.unit_name, rival["name"]], &"SectionTitle", 25))
	var demand := Rules.offer(GameState, _group)
	var line: String = DEMANDS.get(demand["personality"], DEMANDS[GameData.AIPersonality.WARLORD])
	var caption := Look.label(line, &"QuietLabel", 17)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(caption)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	var resource: String = demand["resource"]
	var amount: int = demand["amount"]
	var label := GameData.resource_label(resource)
	var fee := _button(row, "resource", "Pay %d %s" % [amount, label], func(): choose("resource"))
	var lacking := Rules.shortfall(GameState, demand)
	fee.disabled = lacking > 0
	_button(row, "villager", "Hand Over a Tribesman", func(): _pick("villager")).disabled = Rules.villagers(GameState).is_empty()
	_button(row, "mount", "Hand Over a Mount", func(): _pick("mount")).disabled = Rules.mounts(GameState).is_empty()
	var refuse := _button(row, "refuse", "Refuse & Fight  [Esc]", func(): choose("refuse"))
	_error = Look.label("%d more %s needed" % [lacking, label] if lacking > 0 else "", &"QuietLabel", 15)
	stack.add_child(_error)

	_picker = HBoxContainer.new()
	_picker.add_theme_constant_override("separation", 10)
	stack.add_child(_picker)
	_choices = OptionButton.new()
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker.add_child(_choices)
	_button(_picker, "confirm", "Hand Over", func():
		if _choices.selected >= 0:
			choose(_option, _picker_items[_choices.selected])
	)
	_button(_picker, "back", "Cancel", func(): _picker.hide())
	_picker.hide()
	refuse.grab_focus()


func _button(row: Control, id: String, title: String, action: Callable) -> Button:
	var button := Look.button(title, action)
	row.add_child(button)
	_buttons[id] = button
	return button


func _pick(option: String) -> void:
	_option = option
	_picker_items = Rules.villagers(GameState) if option == "villager" else Rules.mounts(GameState)
	_choices.clear()
	for item: Node in _picker_items:
		var title: String = item.unit_name if option == "villager" else item.animal_name
		_choices.add_item(title)
	_picker.show()
	_choices.grab_focus()


func choose(choice: String, subject: Node = null) -> void:
	if _finishing:
		return
	if Rules.resolve(GameState, _group, choice, subject):
		finish()
	else:
		_error.text = "That tribute is unavailable. Choose another offer."


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		choose("refuse")


func finish() -> void:
	if _finishing or GameState.raid_parley_cutscene != self:
		return
	_finishing = true
	_restore()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


func _restore() -> void:
	GameState.raid_parley_cutscene = null
	get_tree().paused = _tree_was_paused
	GameState.set_manual_pause(_paused_before)
	for member: Node3D in _headings:
		if is_instance_valid(member):
			member.rotation.y = float(_headings[member])
	if is_instance_valid(_leader):
		_leader.set_first_person_view(_leader_was_hidden)
	if is_instance_valid(_original_camera):
		_original_camera.make_current()
	if is_instance_valid(_hud):
		_hud.visible = _was_visible
		_hud.sync_pov_state()
	Input.mouse_mode = _mouse_mode


func _exit_tree() -> void:
	if GameState.raid_parley_cutscene == self:
		_restore()
