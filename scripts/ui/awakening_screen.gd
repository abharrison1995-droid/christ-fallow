extends "res://scripts/ui/menu_overlay.gd"
## Create Your Chieftain (docs/design/CHIEFTAIN_CREATOR.md C1): lineage, body, voice and names, with the
## gameplay rig as the preview. Skin tone, face and starter attire join between body and voice in later jobs.

signal closed
signal campaign_selected(leader_name: String, tribe_name: String, lineage: int, map_fog: bool, opening_cavern: bool, profile: Dictionary)

const MeshPreview = preload("res://scripts/ui/mesh_preview.gd")
const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
const TITLE := "Create Your Chieftain"
## The leader's rig, mirrored the way HumanUnitVisuals mirrors the player's Chieftain.
const LEADER_HAND_AXIS := Vector3(-1.0, 1.0, 1.0)
## The skinned rig's bounds run wider than the procedural mesh, so it frames tighter to fill the preview.
const RIG_ZOOM := 0.92
## Its bounds sit low on the body, so the framing centre rises to keep the head and headdress in view.
const RIG_LIFT := 0.22

var _lineage: int = GameData.Lineage.CRAG_BORN
var _body: String = ChieftainProfile.DEFAULT_BODY
var _voice: String = ChieftainProfile.DEFAULT_VOICE
var _choices: Dictionary = {}
var _bodies: Dictionary = {}
var _voices: Dictionary = {}
var _leader: LineEdit
var _tribe: LineEdit
var _fog_toggle: Button
var _name_label: Label
var _description: Label
var _stats: Label
var _preview: SubViewportContainer
## The live CragBornTrial rig in the preview (untyped: its clip methods live on the script).
var _rig = null


func _ready() -> void:
	setup(TITLE, Vector2(1080, 720))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	content.add_child(columns)
	var form := VBoxContainer.new()
	form.custom_minimum_size.x = 345
	columns.add_child(form)
	form.add_child(Look.label("Lineage", &"SectionTitle"))
	var lineages := _grid(form)
	for id in GameData.PLAYABLE_LINEAGES:
		if id == GameData.Lineage.PEAKSMEN and not GameData.SHOW_PEAKSMEN_IN_CREATOR:
			continue
		var lineage_id: int = id
		var entry: Dictionary = GameData.LINEAGE_DATA[lineage_id]
		_choices[lineage_id] = _toggle(lineages, entry["short_name"], func(): _select_lineage(lineage_id))
	form.add_child(Look.label("Body", &"SectionTitle"))
	var bodies := _grid(form)
	for id: String in ChieftainProfile.BODIES:
		var body_id := id
		var choice := _toggle(bodies, ChieftainProfile.body_label(body_id), func(): _select_body(body_id))
		choice.tooltip_text = "A %s Chieftain." % ("female" if ChieftainProfile.body_gender(body_id) == GameData.Gender.FEMALE else "male")
		_bodies[body_id] = choice
	form.add_child(Look.label("Voice", &"SectionTitle"))
	var voices := HBoxContainer.new()
	form.add_child(voices)
	for id: String in ChieftainProfile.VOICES:
		var voice_id := id
		_voices[voice_id] = _toggle(voices, "Voice " + voice_id, func(): _select_voice(voice_id))
	var preview_voice := Look.button("Preview Voice", preview_voice_take)
	preview_voice.tooltip_text = "Hear one take of the chosen voice at this Chieftain's pitch."
	form.add_child(preview_voice)

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(detail)
	var showcase := PanelContainer.new()
	showcase.add_theme_stylebox_override("panel", Look.panel(Color("241d17"), Look.LEDGER_EDGE, 0, 4))
	detail.add_child(showcase)
	_preview = MeshPreview.new()
	_preview.custom_minimum_size = Vector2(0, 236)
	showcase.add_child(_preview)
	_name_label = Look.label("", &"SectionTitle")
	detail.add_child(_name_label)
	_description = Look.label("", &"QuietLabel")
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_description)
	_stats = Look.label("")
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_stats)
	var names := HBoxContainer.new()
	names.add_theme_constant_override("separation", 16)
	detail.add_child(names)
	_leader = _name_field(names, "Chieftain name", "Enoch")
	_tribe = _name_field(names, "Tribe name", "Fallow Chosen")
	var map_option := HBoxContainer.new()
	detail.add_child(map_option)
	var map_caption := Look.label("World Map Fog of War")
	map_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_option.add_child(map_caption)
	_fog_toggle = Button.new()
	_fog_toggle.toggle_mode = true
	_fog_toggle.custom_minimum_size.x = 78.0
	_fog_toggle.button_pressed = bool(Preferences.get_value("new_campaign_map_fog"))
	_fog_toggle.text = "On" if _fog_toggle.button_pressed else "Off"
	_fog_toggle.tooltip_text = "Reveal the World Map and Valley Radar as your tribe explores."
	_fog_toggle.toggled.connect(func(enabled: bool): _fog_toggle.text = "On" if enabled else "Off")
	map_option.add_child(_fog_toggle)

	footer.add_child(Look.button("Back", func(): closed.emit()))
	var valley := Look.button("Awaken in the Valley", _start)
	valley.tooltip_text = "Skip the opening cave and begin in the Awakening clearing."
	footer.add_child(valley)
	var hollow := Look.button("Awaken at the Waking Hollow", func(): _start(true), &"PrimaryButton")
	hollow.tooltip_text = "Begin outside the Waking Hollow: enter the cave, defeat Bone-Tooth and take in your first tribesman."
	footer.add_child(hollow)
	_select_voice(_voice)
	_press_only(_bodies, _body)
	_select_lineage(_lineage)
	(_choices[_lineage] as Button).grab_focus()


func _process(delta: float) -> void:
	# The rig's clips advance by hand, as they do on a live unit.
	if is_instance_valid(_rig):
		_rig.update_action("IDLE", 0.0, delta, false)


func _grid(parent: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	parent.add_child(grid)
	return grid


func _toggle(parent: Container, text: String, action: Callable) -> Button:
	var choice := Look.button(text, action)
	choice.toggle_mode = true
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(choice)
	return choice


func _name_field(parent: HBoxContainer, caption: String, initial_value: String) -> LineEdit:
	var field := VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(field)
	field.add_child(Look.label(caption, &"QuietLabel"))
	var edit := LineEdit.new()
	edit.text = initial_value
	edit.placeholder_text = initial_value
	edit.max_length = 32
	field.add_child(edit)
	return edit


func _select_lineage(lineage_id: int) -> void:
	_lineage = lineage_id
	_press_only(_choices, _lineage)
	var data: Dictionary = GameData.LINEAGE_DATA[_lineage]
	_description.text = data["description"]
	_stats.text = "Health %d%%   ·   Melee %d%%   ·   Ranged %d%%\nSpeed %d%%   ·   Gathering %d%%" % [
		roundi(data["hp_mult"] * 100.0), roundi(data["melee_mult"] * 100.0),
		roundi(data["ranged_mult"] * 100.0), roundi(data["speed_mult"] * 100.0),
		roundi(data["gather_mult"] * 100.0),
	]
	_refresh_preview()


func _select_body(body_id: String) -> void:
	_body = body_id
	_press_only(_bodies, _body)
	_refresh_preview()


func _select_voice(voice_id: String) -> void:
	_voice = voice_id
	_press_only(_voices, _voice)


func _press_only(buttons: Dictionary, chosen: Variant) -> void:
	for id in buttons:
		(buttons[id] as Button).set_pressed_no_signal(id == chosen)


## The Chieftain's gender, from the chosen body.
func chieftain_gender() -> int:
	return ChieftainProfile.body_gender(_body)


func profile() -> Dictionary:
	return {"body_variant": _body, "voice_id": _voice}


## Plays one take from the chosen voice group at the pitch this Chieftain will speak with in the world.
func preview_voice_take() -> bool:
	var pitch := ChieftainProfile.base_pitch(chieftain_gender(), _lineage)
	return SoundManager.play_voice_preview(ChieftainProfile.voice_cue(_voice), pitch)


func _refresh_preview() -> void:
	if _name_label == null:
		return
	var data: Dictionary = GameData.LINEAGE_DATA[_lineage]
	_name_label.text = "%s  ·  %s" % [data["name"], str(ChieftainProfile.BODY_LABELS[_body])]
	var rig := CragBornTrial.new()
	if CragBornTrial.supports_lineage(_lineage) and rig.setup_kit(MeshFactory, Look.GOLD, _body, "LEADER", _lineage, "", false,
			GameData.DEFAULT_TRIBAL_ATTIRE):
		rig.set_rig_scale(rig._base_scale * LEADER_HAND_AXIS)
		rig.equip_gear(MeshFactory, "UNARMED", "NONE", 1)
		_preview.show_model(rig, Vector3(2.0, 0.45, -4.8), RIG_ZOOM, true, RIG_LIFT)
		rig.update_action("IDLE", 0.0, 0.0, false)
		_rig = rig
		return
	rig.free()
	_rig = null
	var model := MeshFactory.build_human_mesh(_lineage, chieftain_gender(), Look.GOLD, true, false)
	_preview.show_model(model, Vector3(2.0, 0.45, -4.8), 1.05)


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _start(opening_cavern: bool = false) -> void:
	var leader := _leader.text.strip_edges()
	var tribe := _tribe.text.strip_edges()
	campaign_selected.emit(
		leader if not leader.is_empty() else "Enoch",
		tribe if not tribe.is_empty() else "Fallow Chosen",
		_lineage,
		_fog_toggle.button_pressed,
		opening_cavern,
		profile()
	)
