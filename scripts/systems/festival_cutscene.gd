extends Node3D
## Owns the temporary stage, camera and input capture for an optional festival ceremony.

const Festivals = preload("res://scripts/core/festival_system.gd")
const Dressing = preload("res://scripts/systems/festival_dressing.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")

const FOCUS_AT := 2.5
const CLIMAX_AT := 5.2
const END_AT := 8.4

var _hud: Control
var _host: Node3D
var _original_camera: Camera3D
var _camera: Camera3D
var _caption: Label
var _stage_center: Vector3
var _host_transform: Transform3D
var _host_was_hidden := false
var _hud_was_visible := false
var _mouse_mode: int
var _spec: Dictionary
var _last_beat := -1
var _elapsed := 0.0
var _reduced_motion := false
var _finishing := false
var _crowd: Array[Node3D] = []


func start(hud: Control, host: Node3D) -> bool:
	_hud = hud
	_host = host
	_original_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_original_camera) or not GameState.set_manual_pause(true):
		return false
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.festival_cutscene = self
	_spec = Festivals.FESTIVALS[GameState.festival_state["active_festival_id"]]
	_reduced_motion = Preferences.get_value("reduced_motion") == true
	_mouse_mode = Input.mouse_mode
	_hud_was_visible = hud.visible
	hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_host_transform = _host.global_transform
	_host_was_hidden = _host.is_first_person_hidden()
	_host.set_first_person_view(false)

	_stage_center = GameState.festival_center
	var forward := _stage_direction()
	_host.global_position = GameState.ground_for_overhaul(_stage_center + forward * 4.5)
	_host._face_point(_host.global_position + forward * 4.0)
	for attendee: Node3D in GameState.spatial_index.query_units_in_radius(_stage_center, 15.0):
		if attendee != _host and attendee.faction_id == 0 and not attendee.is_dead and not attendee.is_wounded and not attendee.is_out_of_commission() \
				and not attendee._mounted and not attendee.airborne:
			_crowd.append(attendee)
	if _crowd.size() > 10:
		_crowd.resize(10)

	_camera = Camera3D.new()
	_camera.name = "FestivalCamera"
	_camera.fov = 54.0
	_camera.far = _original_camera.far
	add_child(_camera)
	_camera.make_current()
	_build_caption()
	get_tree().paused = true
	_show_beat(0)
	return true


func _stage_direction() -> Vector3:
	for i in range(8):
		var direction := Vector3.FORWARD.rotated(Vector3.UP, float(i) * TAU / 8.0)
		if Dressing.open_point(GameState, _stage_center + direction * 4.5):
			return direction
	return Vector3.FORWARD


func _build_caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	var fullscreen := Control.new()
	fullscreen.theme = Look.create_bone_ledger()
	fullscreen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fullscreen)
	fullscreen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := ColorRect.new()
	top.color = Look.INK
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fullscreen.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 38.0

	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", Look.panel(Look.LEDGER_SURFACE, Look.LEDGER_EDGE, 12, 2))
	fullscreen.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -143.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	footer.add_child(row)
	var lyrics := VBoxContainer.new()
	lyrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lyrics)
	var title := Look.label(str(_spec["name"]), &"SectionTitle", 27)
	title.add_theme_font_override("font", Look.display_font())
	title.add_theme_color_override("font_color", Look.LEDGER_INK)
	lyrics.add_child(title)
	_caption = Look.label("", &"QuietLabel", 20)
	_caption.add_theme_color_override("font_color", Look.LEDGER_MUTED)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lyrics.add_child(_caption)
	var skip := Look.button("Skip  ·  Esc / Space", func(): finish(), &"MenuButtonRow")
	skip.focus_mode = Control.FOCUS_NONE
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(skip)


func _process(delta: float) -> void:
	if _finishing or not is_instance_valid(_camera):
		return
	_elapsed += delta
	var beat := 0 if _elapsed < FOCUS_AT else (1 if _elapsed < CLIMAX_AT else 2)
	if beat != _last_beat:
		_show_beat(beat)
	if not _reduced_motion:
		var from := 0.0 if beat == 0 else (FOCUS_AT if beat == 1 else CLIMAX_AT)
		var until := FOCUS_AT if beat == 0 else (CLIMAX_AT if beat == 1 else END_AT)
		_frame_camera(beat, smoothstep(from, until, _elapsed) * 0.25)
	if beat >= 1 and is_instance_valid(_host):
		_host.play_festival_pose("RITUAL_CHANT", _elapsed)
	if beat == 2:
		for attendee in _crowd:
			if is_instance_valid(attendee):
				attendee.play_festival_pose("RELAX_CHEER", _elapsed)
	if _elapsed >= END_AT:
		finish()


func _show_beat(beat: int) -> void:
	_last_beat = beat
	_frame_camera(beat, 0.0)
	match beat:
		0:
			_caption.text = "The tribe gathers at the hearth."
			SoundManager.play_ui_sfx("festival_gathering", 0.0)
		1:
			var title := "Shaman " if _host.is_shaman else ("Chieftain " if _host.is_leader else "")
			_caption.text = "%s%s  ·  %s" % [title, _host.unit_name, _spec["rite"]]
			if _host.is_shaman:
				SoundManager.play_ui_sfx("festival_chant", 0.0)
		2:
			_caption.text = "%s%s" % ["Shaman-Blessed " if _host.is_shaman else "", _spec["reward"]]
			var strength := 1.8 if _host.is_shaman else 1.0
			if _reduced_motion:
				strength *= 0.65
			Dressing.embers(self, _host.global_position + Vector3.UP * 1.6, _spec["color"], true, strength)
			var id: String = GameState.festival_state["active_festival_id"]
			SoundManager.play_ui_sfx("festival_" + id, 0.0)


func _frame_camera(beat: int, drift: float) -> void:
	var front := Vector3.FORWARD.rotated(Vector3.UP, _host.rotation.y)
	var offset := front.rotated(Vector3.UP, (0.45 if beat == 0 else -0.50) + drift)
	var focus := _stage_center + Vector3.UP * 0.8 if beat == 0 else _host.global_position + Vector3.UP * 1.15
	var distance := [16.0, 5.6, 8.0]
	var height := [8.0, 1.75, 3.6]
	var eye := GameState.ground_for_overhaul(focus + offset * float(distance[beat]))
	eye.y = maxf(eye.y + 1.25, focus.y + float(height[beat]))
	var target := Transform3D(Basis.looking_at(focus - eye), eye)
	if _reduced_motion or _elapsed == 0.0:
		_camera.global_transform = target
	else:
		_camera.global_transform = _camera.global_transform.interpolate_with(target, 1.0 - exp(-9.0 * get_process_delta_time()))


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		if event.keycode in [KEY_ESCAPE, KEY_SPACE]:
			finish()


func finish(award: bool = true) -> void:
	if _finishing or GameState.festival_cutscene != self:
		return
	_finishing = true
	_restore()
	if award and is_instance_valid(_host):
		Festivals.complete_ceremony(GameState, _host)
	queue_free()


func _restore() -> void:
	GameState.festival_cutscene = null
	get_tree().paused = false
	GameState.set_manual_pause(false)
	if is_instance_valid(_host):
		_host.global_transform = _host_transform
		_host.set_first_person_view(_host_was_hidden)
		_host.play_festival_pose("IDLE", 0.0)
	for attendee in _crowd:
		if is_instance_valid(attendee):
			attendee.play_festival_pose("IDLE", 0.0)
	if is_instance_valid(_original_camera):
		_original_camera.make_current()
	if is_instance_valid(_hud) and _hud_was_visible:
		_hud.show()
	Input.mouse_mode = _mouse_mode


func _exit_tree() -> void:
	if GameState.festival_cutscene == self:
		_restore()
