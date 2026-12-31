extends Node3D
## Campaign camera owner. A shot stores only presentation data. Completion is
## separate from restore(), which can run during Continue or scene teardown.
signal completed

var chief: Node3D
var elapsed := 0.0
var calm := false
var filming := false
var original: Camera3D
var camera: Camera3D
var original_pose: Transform3D
var first_person := false
var hidden: Array[Node] = []
var old_mouse: Input.MouseMode
var old_pause := false
var old_tree_pause := false
var layer: CanvasLayer
const Caption = preload("res://scripts/ui/story_caption.gd")
var caption: Caption
var fade: ColorRect

var _shots: Array = []
var _index := -1
var _start := 0.0
var _previous_mode: ProcessMode
var _previous_focus: Control
var _old_music := ""
var _cue := ""
var _audio_mode: ProcessMode
var _sfx: AudioStreamPlayer
var _skip: Button


func play(actor: Node3D, shots: Array, hide_items: Array = []) -> bool:
	if not is_inside_tree() or filming or shots.is_empty() or not is_instance_valid(actor) or actor.is_queued_for_deletion() or not actor.is_inside_tree():
		return false
	for spec: Variant in shots:
		if not spec is Dictionary or not _valid_shot(spec):
			return false
	# Legacy arena/festival/parley owners have their own camera lifetimes.
	if is_instance_valid(GameState.arena_intro) or is_instance_valid(GameState.festival_cutscene) or is_instance_valid(GameState.raid_parley_cutscene):
		return false
	chief = actor
	if not _lock_camera():
		return false
	for item in hide_items:
		if (item is CanvasItem or item is Node3D) and is_instance_valid(item) and item.visible:
			hidden.append(item)
			item.hide()
	# Own a private copy: the caller may reuse or amend its authoring array.
	_shots = shots.duplicate(true)
	_index = -1
	_start = 0.0
	elapsed = 0.0
	_old_music = SoundManager.get_active_music_state()
	_audio_mode = SoundManager.process_mode
	SoundManager.process_mode = PROCESS_MODE_ALWAYS
	_skip.theme = Caption.Iron.shared()
	_skip.theme_type_variation = &"SecondaryButton"
	Preferences.changed.connect(_refresh_skip_hint)
	_refresh_skip_hint()
	_skip.grab_focus()
	_tick(0.0)
	return true


## Reject invalid authoring before acquiring pause/camera ownership. The
## framing path must have a horizontal component throughout its interpolation.
func _valid_shot(shot: Dictionary) -> bool:
	var target: Variant = shot.get("target")
	var seconds: Variant = shot.get("seconds", 0.0)
	if not target is Node3D or not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
		return false
	if not (seconds is float or seconds is int) or not is_finite(float(seconds)) or seconds <= 0.0:
		return false
	var offset: Variant = shot.get("offset", Vector3.BACK * 2.0)
	var end: Variant = shot.get("end_offset", offset)
	if not offset is Vector3 or not end is Vector3 or not offset.is_finite() or not end.is_finite():
		return false
	var a := Vector2(offset.x, offset.z)
	var b := Vector2(end.x, end.z)
	var nearest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b) if a != b else a
	if nearest.length_squared() < 0.01:
		return false
	for key in ["fov", "end_fov"]:
		var value: Variant = shot.get(key, 48.0)
		if not (value is float or value is int) or not is_finite(float(value)) or value < 1.0 or value > 179.0:
			return false
	for key in ["height", "shake", "fade_in", "fade_out", "db"]:
		if shot.has(key):
			var value: Variant = shot[key]
			if not (value is float or value is int) or not is_finite(float(value)):
				return false
			if key in ["fade_in", "fade_out"] and value <= 0.0:
				return false
	if shot.has("tint") and not shot.tint is Color:
		return false
	if shot.has("action") and not target.has_method("update_action"):
		return false
	return true


func _shot_targets_alive() -> bool:
	if not is_instance_valid(chief) or chief.is_queued_for_deletion() or not chief.is_inside_tree() \
			or not is_instance_valid(camera) or camera.is_queued_for_deletion() or not camera.current:
		return false
	for shot: Dictionary in _shots:
		var target: Variant = shot.get("target")
		if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.is_inside_tree():
			return false
	return true


func _refresh_skip_hint() -> void:
	if not filming or _shots.is_empty() or not is_instance_valid(_skip):
		return
	calm = Preferences.get_value("reduced_motion") == true
	var pause_text := Preferences.keybind_text("pause")
	_skip.text = "Skip scene   [Esc / B]" if pause_text in ["Esc", "Escape", ""] else "Skip scene   [Esc / %s / B]" % pause_text
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.position += Vector2(-32, 24)


## Both pointer and shortcut Skip must recheck ownership immediately.
## In a legacy scene (_shots is empty) preserve the owner-specific action.
func _request_skip() -> void:
	if not filming:
		return
	if not _shots.is_empty() and not _shot_targets_alive():
		restore()
		return
	_advance()


func _process(delta: float) -> void:
	if not _shots.is_empty():
		_tick(delta)


func _tick(delta: float) -> void:
	if not _shot_targets_alive():
		restore()
		return
	elapsed += delta
	var next := maxi(_index, 0)
	while next < _shots.size() and elapsed >= _start + float(_shots[next].seconds):
		_start += float(_shots[next].seconds)
		next += 1
	if next == _shots.size():
		_advance()
		return
	var shot: Dictionary = _shots[next]
	if not is_instance_valid(shot.target) or not shot.target.is_inside_tree():
		restore()
		return
	var target: Node3D = shot.target
	if next != _index:
		_index = next
		caption.explicit_speaker = true
		caption.speaker = shot.get("speaker", "")
		caption.text = shot.get("line", "")
		_audio(shot)
	var t := elapsed - _start
	var duration: float = shot.seconds
	var progress := 0.0 if calm else smoothstep(0.0, duration, t)
	var focus := target.global_position + Vector3.UP * float(shot.get("height", 1.4))
	var offset: Vector3 = shot.get("offset", Vector3.BACK * 2.0)
	camera.global_position = focus + offset.lerp(shot.get("end_offset", offset), progress)
	camera.look_at(focus)
	var fov: float = shot.get("fov", 48.0)
	camera.fov = lerpf(fov, shot.get("end_fov", fov), progress)
	var pulse := 0.0 if calm else 1.0 - smoothstep(0.0, 0.42, t)
	var shake := pulse * float(shot.get("shake", 0.0))
	camera.h_offset = shake * sin(t * 71.0)
	camera.v_offset = shake * sin(t * 51.0)
	var tint: Color = shot.get("tint", Color.TRANSPARENT)
	tint.a *= pulse
	var dark := 0.0
	if not calm and shot.has("fade_in"):
		dark = 1.0 - smoothstep(0.0, shot.fade_in, t)
	if not calm and shot.has("fade_out"):
		dark = maxf(dark, smoothstep(duration - shot.fade_out, duration, t))
	fade.color = tint.lerp(Color.BLACK, dark)
	if shot.has("action"):
		target.update_action(shot.action, 0.0, delta, false)


func _audio(shot: Dictionary) -> void:
	var music: String = shot.get("music", "")
	if not music.is_empty() and music != "TITLE" and SoundManager.set_music_state(music, 0.45):
		_cue = music
	var sound: String = shot.get("sfx", "")
	if sound.is_empty() or sound.contains("swing") or not SoundManager.SFX_CUES.has(sound):
		return
	if _sfx == null:
		_sfx = AudioStreamPlayer.new()
		_sfx.bus = SoundManager.BUS_SFX
		add_child(_sfx)
	_sfx.stream = load(SoundManager.SFX_CUES[sound])
	_sfx.volume_db = shot.get("db", -9.0)
	_sfx.play()


func _release_audio() -> void:
	if is_instance_valid(_sfx):
		_sfx.stop()
		remove_child(_sfx)
		_sfx.queue_free()
		_sfx = null
	if not _cue.is_empty() and SoundManager.get_active_music_state() == _cue:
		if _old_music.is_empty():
			SoundManager.stop_music(0.45)
		else:
			SoundManager.set_music_state(_old_music, 0.45)
	_cue = ""
	SoundManager.process_mode = _audio_mode


func _lock_camera() -> bool:
	if not is_instance_valid(chief) or not is_instance_valid(chief.get("_skinned_trial")) or not is_instance_valid(GameState.hud_controller) or not is_instance_valid(GameState.player_controller):
		return false
	if filming or get_tree().get_first_node_in_group("campaign_camera_owner") != null:
		return false
	original = get_viewport().get_camera_3d()
	old_pause = GameState.is_paused
	if original == null or not GameState.set_manual_pause(true):
		return false
	add_to_group("campaign_camera_owner")
	_previous_focus = get_viewport().gui_get_focus_owner()
	_previous_mode = process_mode
	hidden.clear()
	# A paused tween would otherwise pin the last hit over the survivor's face.
	for popup in get_tree().get_nodes_in_group("combat_popups"):
		if popup is Label3D and popup.visible:
			hidden.append(popup)
			popup.hide()
	filming = true
	process_mode = PROCESS_MODE_ALWAYS
	old_tree_pause = get_tree().paused
	get_tree().paused = true
	old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	calm = Preferences.get_value("reduced_motion") == true
	original_pose = chief._skinned_trial.transform
	first_person = chief.is_first_person_hidden()
	if first_person:
		chief.set_first_person_view(false)
	var hud: Control = GameState.hud_controller
	for item in [hud, hud.get_world_prompts_overlay(), GameState.player_controller._fp_viewmodel,
			chief._hp_bg, chief._hp_fill, chief._selection_ring, chief._leader_nameplate]:
		if is_instance_valid(item) and item.visible:
			hidden.append(item)
			item.hide()
	camera = Camera3D.new()
	camera.fov = 48
	add_child(camera)
	camera.make_current()
	_overlay()
	return true


func _overlay() -> void:
	layer = CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	fade = ColorRect.new()
	layer.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption = Caption.new()
	layer.add_child(caption)
	_skip = Button.new()
	_skip.text = "Skip scene"
	layer.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.position += Vector2(-32, 24)
	_skip.pressed.connect(_request_skip)


func _input(event: InputEvent) -> void:
	if not filming:
		return
	var pause_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == Preferences.get_keybind("pause")
	if event.is_action_pressed("ui_cancel") or pause_key or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_request_skip()


func _advance() -> void:
	if filming:
		restore()
		completed.emit()


func restore() -> void:
	if not filming:
		return
	filming = false
	remove_from_group("campaign_camera_owner")
	if not _shots.is_empty():
		_shots = []
		if Preferences.changed.is_connected(_refresh_skip_hint):
			Preferences.changed.disconnect(_refresh_skip_hint)
		_release_audio()
	if is_instance_valid(chief) and is_instance_valid(chief._skinned_trial):
		chief._skinned_trial.transform = original_pose
		if first_person:
			chief.set_first_person_view(true)
	for item in hidden:
		if is_instance_valid(item):
			item.show()
	if is_instance_valid(original) and original.is_inside_tree() and get_viewport().get_camera_3d() in [camera, null]:
		original.make_current()
	for item in [camera, layer]:
		if is_instance_valid(item) and item.is_inside_tree():
			remove_child(item)
			item.queue_free()
	get_tree().paused = old_tree_pause
	GameState.set_manual_pause(old_pause)
	Input.mouse_mode = old_mouse
	process_mode = _previous_mode
	if is_instance_valid(_previous_focus) and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()


func _exit_tree() -> void:
	restore()
