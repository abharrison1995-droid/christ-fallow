extends "res://scripts/ui/menu_overlay.gd"
## Create Your Chieftain (docs/design/CHIEFTAIN_CREATOR.md C1 and C2): lineage, body, skin tone, face, starter
## attire, voice and names, with the gameplay rig as the preview.

signal closed
signal campaign_selected(leader_name: String, tribe_name: String, lineage: int, map_fog: bool, opening_cavern: bool, profile: Dictionary)

const MeshPreview = preload("res://scripts/ui/mesh_preview.gd")
const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
const UnitLook = preload("res://scripts/entities/unit_look.gd")
const TITLE := "Create Your Chieftain"
## The leader's rig, mirrored the way HumanUnitVisuals mirrors the player's Chieftain.
const LEADER_HAND_AXIS := Vector3(-1.0, 1.0, 1.0)
## The skinned rig's bounds run wider than the procedural mesh, so it frames tighter to fill the preview.
const RIG_ZOOM := 0.92
## Its bounds sit low on the body, so the framing centre rises to keep the head and headdress in view.
const RIG_LIFT := 0.22
## Goliath stand a third taller: frame a little wider and lower so the crown keeps some headroom (owner, 8 Dec).
const TALL_RIG_ZOOM := 1.08
const TALL_RIG_LIFT := 0.12
const SWATCH_SIZE := 14
const RING = preload("res://assets/ui/iron_oxblood/icons_and_motifs/accent_preview_ring_brass.png")

var _lineage: int = GameData.Lineage.CRAG_BORN
var _body: String = ChieftainProfile.DEFAULT_BODY
var _skin: String = UnitLook.DEFAULT_SKIN_TONE
var _face: String = UnitLook.DEFAULT_FACE
var _attire: String = GameData.DEFAULT_TRIBAL_ATTIRE
var _voice: String = ChieftainProfile.DEFAULT_VOICE
var _choices: Dictionary = {}
var _bodies: Dictionary = {}
var _skins: Dictionary = {}
var _faces: Dictionary = {}
var _attires: Dictionary = {}
var _voices: Dictionary = {}
var _leader: LineEdit
var _tribe: LineEdit
var _fog_toggle: Button
var _name_label: Label
var _look_label: Label
var _description: Label
var _stats: Label
var _preview: SubViewportContainer
## The live CragBornTrial rig in the preview (untyped: its clip methods live on the script).
var _rig = null


func _ready() -> void:
	# Job 36 (owner, 15 Dec): the creator sits on the campaign's limestone slab, like the drawers.
	slab_page = true
	setup(TITLE, Vector2(1240, 740))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	content.add_child(columns)
	var form := _column(columns)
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
	form.add_child(Look.label("Skin Tone", &"SectionTitle"))
	var skins := _grid(form, 3)
	for id: String in UnitLook.SKIN_TONES:
		var tone := id
		var choice := _toggle(skins, UnitLook.skin_tone_label(tone), func(): _select_skin(tone))
		choice.tooltip_text = "Natural is the lineage's own skin; the others run lighter or darker."
		_skins[tone] = choice

	var looks := _column(columns)
	looks.add_child(Look.label("Face", &"SectionTitle"))
	var faces := _grid(looks)
	for id: String in UnitLook.FACE_PRESETS:
		var face := id
		var choice := _toggle(faces, UnitLook.face_label(face), func(): _select_face(face))
		choice.tooltip_text = "Face paint with a touch of ash, ochre or soot in the hair." if face != UnitLook.DEFAULT_FACE \
			else "No paint."
		_faces[face] = choice
	looks.add_child(Look.label("Starter Attire", &"SectionTitle"))
	var attires := _grid(looks)
	for id: String in GameData.TRIBAL_ATTIRES:
		var attire := id
		var spec: Dictionary = GameData.TRIBAL_ATTIRES[attire]
		var choice := _toggle(attires, str(spec["name"]), func(): _select_attire(attire))
		choice.icon = _swatch(spec["tunic"])
		choice.tooltip_text = "The whole tribe wears this dyed tunic."
		_attires[attire] = choice
	looks.add_child(Look.label("Voice", &"SectionTitle"))
	var voices := HBoxContainer.new()
	looks.add_child(voices)
	for id: String in ChieftainProfile.VOICES:
		var voice_id := id
		_voices[voice_id] = _toggle(voices, "Voice " + voice_id, func(): _select_voice(voice_id))
	var preview_voice := Look.button("Preview Voice", preview_voice_take, &"SootButton")
	preview_voice.tooltip_text = "Hear one take of the chosen voice at this Chieftain's pitch."
	looks.add_child(preview_voice)

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(detail)
	var showcase := Control.new()
	showcase.custom_minimum_size = Vector2(0, 236)
	detail.add_child(showcase)
	var ring := TextureRect.new()
	ring.texture = RING
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	showcase.add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.anchor_top = 0.66
	ring.anchor_left = 0.2
	ring.anchor_right = 0.8
	_preview = MeshPreview.new()
	showcase.add_child(_preview)
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name_label = Look.label("", &"ItemHeading")
	detail.add_child(_name_label)
	_look_label = Look.label("", &"QuietLabel")
	_look_label.add_theme_color_override("font_color", Look.GOLD_INK)
	detail.add_child(_look_label)
	_description = Look.label("", &"", 16)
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
	# The map option sits under the voice so the preview column keeps its full height.
	var map_option := HBoxContainer.new()
	looks.add_child(map_option)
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
	var valley := Look.button("Awaken in the Valley", _start, &"SootButton")
	valley.tooltip_text = "Skip the opening cave and begin in the Awakening clearing."
	footer.add_child(valley)
	var hollow := Look.button("Awaken at the Waking Hollow", func(): _start(true), &"PrimaryButton")
	hollow.tooltip_text = "Begin outside the Waking Hollow: enter the cave, defeat Bone-Tooth and take in your first tribesman."
	footer.add_child(hollow)
	_select_voice(_voice)
	_press_only(_bodies, _body)
	_press_only(_skins, _skin)
	_press_only(_faces, _face)
	_press_only(_attires, _attire)
	_select_lineage(_lineage)
	(_choices[_lineage] as Button).grab_focus()


func _process(delta: float) -> void:
	# The rig's clips advance by hand, as they do on a live unit.
	if is_instance_valid(_rig):
		_rig.update_action("IDLE", 0.0, delta, false)


func _column(parent: HBoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 300
	parent.add_child(column)
	return column


func _grid(parent: VBoxContainer, columns: int = 2) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	parent.add_child(grid)
	return grid


func _toggle(parent: Container, text: String, action: Callable) -> Button:
	var choice := Look.button(text, action, &"ChoiceRow")
	choice.toggle_mode = true
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(choice)
	return choice


## A small square of colour for a choice button.
func _swatch(color: Color) -> ImageTexture:
	var image := Image.create(SWATCH_SIZE, SWATCH_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color("1a1410"))
	image.fill_rect(Rect2i(1, 1, SWATCH_SIZE - 2, SWATCH_SIZE - 2), color)
	return ImageTexture.create_from_image(image)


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
	# Each tone swatch shows this lineage's own skin in that tone.
	var skin: Color = data.get("skin_color", Color(0.68, 0.50, 0.36))
	for tone: String in _skins:
		(_skins[tone] as Button).icon = _swatch(UnitLook.skin_color(skin, tone))
	_refresh_preview()


func _select_body(body_id: String) -> void:
	_body = body_id
	_press_only(_bodies, _body)
	_refresh_preview()


func _select_skin(tone: String) -> void:
	_skin = tone
	_press_only(_skins, _skin)
	_refresh_preview()


func _select_face(face: String) -> void:
	_face = face
	_press_only(_faces, _face)
	_refresh_preview()


func _select_attire(attire: String) -> void:
	_attire = attire
	_press_only(_attires, _attire)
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
	return {"body_variant": _body, "skin_tone": _skin, "face_preset": _face, "tribal_attire": _attire, "voice_id": _voice}


## Plays one take from the chosen voice group at the pitch this Chieftain will speak with in the world.
func preview_voice_take() -> bool:
	var pitch := ChieftainProfile.base_pitch(chieftain_gender(), _lineage)
	return SoundManager.play_voice_preview(ChieftainProfile.voice_cue(_voice), pitch)


func _refresh_preview() -> void:
	if _name_label == null:
		return
	var data: Dictionary = GameData.LINEAGE_DATA[_lineage]
	_name_label.text = "%s  ·  %s" % [data["name"], str(ChieftainProfile.BODY_LABELS[_body])]
	_look_label.text = "%s skin  ·  %s  ·  %s" % [UnitLook.skin_tone_label(_skin), UnitLook.face_label(_face),
		str(GameData.TRIBAL_ATTIRES[_attire]["name"])]
	var rig := CragBornTrial.new()
	if CragBornTrial.supports_lineage(_lineage) and rig.setup_kit(MeshFactory, Look.GOLD, _body, "LEADER", _lineage, "", false,
			_attire, _skin, _face, CragBornTrial.pilot_body(_lineage, _body, true)):
		rig.set_rig_scale(rig._base_scale * LEADER_HAND_AXIS)
		rig.equip_gear(MeshFactory, "UNARMED", "NONE", 1)
		var tall := _lineage == GameData.Lineage.GOLIATH
		_preview.show_model(rig, Vector3(2.0, 0.45, -4.8), TALL_RIG_ZOOM if tall else RIG_ZOOM, true,
			TALL_RIG_LIFT if tall else RIG_LIFT)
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
