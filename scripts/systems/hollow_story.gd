extends Node3D
## Only the film runs through pause. The personal follower is outside workforce and squad registries.
const Rescue = preload("res://scripts/systems/barrius_rescue.gd")
const Named = preload("res://scripts/core/named_party_companions.gd")
const DenScene = preload("res://scripts/systems/ash_horn_scene.gd")
const Rig = preload("res://scripts/entities/crag_born_trial.gd")
const COMPANION_ID := "kou_ugh"
const FilmLook = preload("res://scripts/ui/fallow_theme.gd")
const FilmTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")
const PROLOGUE_END := 5.4
const WAKE_END := 13.4

var cavern: Node
var chief: Node3D
var survivors: RefCounted
var speaker_rig: Node3D
var contact_camp: RefCounted
var warning_camp: RefCounted
var warning_pose: Transform3D
var beat := ""
var elapsed := 0.0
var companion: Node3D
var trail: Array[Vector3] = []
var recovery := 0.0
var holding := false
var regrouping := false
var lessons: Array[String] = []
var filming := false
var transition_review := "--opening-transition-review" in OS.get_cmdline_user_args()
var film_paused := false
var film_pause_button: Button
var film_next_button: Button
var film_skip_button: Button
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
var stage: Node3D
var tainted: Node3D
var demon: Node3D
var glow: OmniLight3D
var magma: MeshInstance3D
var calm := false
var den_scene: RefCounted
var rescue := Rescue.new()


func begin(host: Node, actor: Node3D, start: String) -> void:
	cavern = host
	chief = actor
	beat = start
	if cavern.active:
		cavern.seal_story_entry()
	if beat == "joined":
		_spawn_guide()
		Named.adopt_guide(self)
		return
	if not _lock_camera():
		_join()
		return
	if beat == "prologue":
		_exterior()
		_run_in(0.0)
	else:
		_spawn_guide()
		_wake(0.0)


func _lock_camera() -> bool:
	original = get_viewport().get_camera_3d()
	old_pause = GameState.is_paused
	if original == null or not GameState.set_manual_pause(true):
		return false
	hidden.clear()
	# A paused tween would otherwise pin the last hit over the survivor's face.
	for popup in get_tree().get_nodes_in_group("combat_popups"):
		if popup is Label3D and popup.visible:
			hidden.append(popup)
			popup.hide()
	filming = true
	film_paused = false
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


func play_survivor(site, actor: Node3D, marker: Label3D) -> void:
	if filming or chief != GameState.get_faction_leader(0) or not _lock_camera():
		return
	survivors = site
	speaker_rig = actor
	for item in [marker, GameState.player_controller.get_tutorial_beacon(), GameState.hud_controller.get_waypoint_beacon()]:
		if is_instance_valid(item) and item.visible:
			hidden.append(item)
			item.hide()
	elapsed = 0.0
	fade.color = Color.TRANSPARENT
	_survivor_shot(0.0)


func _survivor_shot(delta: float) -> void:
	elapsed += delta
	if elapsed >= 12.5:
		_advance()
		return
	speaker_rig.update_action("RELAX_TALK", 0.0, delta, false)
	var focus := speaker_rig.global_position + Vector3.UP * 0.8
	camera.global_position = focus + Vector3(0.55, 0.46, 2.5 if calm else 2.6 - 0.04 * elapsed)
	camera.look_at(focus)
	if elapsed < 5.5:
		caption.speaker = "Survivor"
		caption.text = "FUARK... shady horned man offers you dinolager you say no.. thank you kind sir."
	else:
		caption.text = "We'll rebuild this place in your name, you need any help at all, give me a UGH, ok?"


func play_contact(camp) -> bool:
	if filming or chief != GameState.get_faction_leader(0) or not _lock_camera():
		return false
	contact_camp = camp
	for item in [camp.marker, camp.life.chief.get_node("ChiefTitle"), GameState.player_controller.get_tutorial_beacon(), GameState.hud_controller.get_waypoint_beacon()]:
		if is_instance_valid(item) and item.visible:
			hidden.append(item)
			item.hide()
	elapsed = 0.0
	fade.color = Color.TRANSPARENT
	_contact_shot(0.0)
	return true


func _contact_shot(delta: float) -> void:
	elapsed += delta
	if elapsed >= 5.4:
		_advance()
		return
	var speaker: Node3D = contact_camp.life.chief
	var toward := (chief.global_position - speaker.global_position).slide(Vector3.UP).normalized()
	if toward.is_zero_approx():
		toward = Vector3.BACK
	speaker.rotation.y = atan2(-toward.x, -toward.z)
	var reply := elapsed >= 1.45 and elapsed < 3.05
	var focus := chief.global_position + Vector3.UP * 1.4 if reply else speaker.global_position + Vector3.UP * 1.55
	var distance := 2.1 if calm or elapsed < 3.05 else lerpf(2.1, 1.65, (elapsed - 3.05) / 2.35)
	camera.global_position = focus + toward * (-distance if reply else distance) + toward.cross(Vector3.UP) * 0.65
	camera.look_at(focus)
	caption.speaker = chief.unit_name if reply else "Possessed chieftain"
	caption.text = "UGH!" if elapsed < 1.45 else ("..." if reply else "WE CAN SMELL OUR OWN")


func play_camp_warning(camp) -> bool:
	if filming or beat != "joined" or recovery > 0.0 or not is_instance_valid(companion) or not is_instance_valid(chief):
		return false
	if chief.is_dead or chief.is_out_of_commission() or not _lock_camera():
		return false
	for item in [GameState.player_controller.get_tutorial_beacon(), GameState.hud_controller.get_waypoint_beacon(), camp.marker]:
		if is_instance_valid(item) and item.visible:
			hidden.append(item)
			item.hide()
	warning_camp = camp
	warning_pose = companion.global_transform
	elapsed = 0.0
	fade.color = Color.TRANSPARENT
	var toward: Vector3 = (camp.point - chief.global_position).slide(Vector3.UP).normalized()
	if toward.is_zero_approx():
		toward = Vector3.FORWARD
	var side := toward.cross(Vector3.UP)
	var spot := GameState.ground_for_overhaul(chief.global_position + toward * 1.65 + side * 0.85)
	companion.global_position = spot
	companion.rotation.y = atan2(spot.x - chief.global_position.x, spot.z - chief.global_position.z)
	var focus := spot + Vector3.UP * 1.4
	camera.global_position = focus - toward * 1.8 + side * 1.15 + Vector3.UP * 0.18
	camera.look_at(focus)
	caption.text = "Kou-ugh warns you about a nearby Tainted Camp."
	if not is_instance_valid(camp.life.group):
		camp.life.mount(camp, GameState.valley_nav)
	var title: Label3D = camp.life.chief.get_node("ChiefTitle")
	if title.visible:
		hidden.append(title)
		title.hide()
	return true


func _camp_warning(delta: float) -> void:
	elapsed += delta
	if not calm:
		fade.color = Color(0.045,0.026,0.012,0.74*(1.0-smoothstep(0.0,0.28,absf(elapsed-2.8))))
	if elapsed < 2.8:
		companion.update_action("RELAX_GESTURE", 0.0, delta, false)
	elif elapsed < 6.5:
		var focus: Vector3 = warning_camp.point + Vector3.UP * 0.9
		var sweep := 0.0 if calm else 0.18 * (elapsed - 2.8)
		camera.global_position = focus + Vector3(-4.0, 5.9, 10.2).rotated(Vector3.UP, sweep)
		camera.look_at(focus)
		caption.text = "Six workers. One possessed chieftain."
		warning_camp.life.preview(warning_camp, GameState.valley_nav, delta)
	else:
		_advance()


func play_den_scene(rising: bool) -> bool:
	if filming or beat != "joined" or not is_instance_valid(cavern._boss) or not _lock_camera():
		return false
	if not is_instance_valid(companion):
		_spawn_guide()
	caption.speaker = "Ash Horn"
	den_scene = DenScene.new()
	den_scene.begin(self, rising)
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
	if transition_review:
		var controls := HBoxContainer.new()
		controls.name = "FilmControls"
		controls.theme = FilmTheme.shared()
		controls.add_theme_constant_override("separation", 8)
		layer.add_child(controls)
		controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		controls.offset_left = -380
		controls.offset_right = -24
		controls.offset_top = 24
		controls.alignment = BoxContainer.ALIGNMENT_END
		film_pause_button = FilmLook.button("Pause scene", _toggle_film_pause)
		film_next_button = FilmLook.button("Next line", _next_film_line)
		film_skip_button = FilmLook.button("Skip scene", _skip_film)
		for button: Button in [film_pause_button, film_next_button, film_skip_button]:
			controls.add_child(button)
		film_pause_button.grab_focus()
		_refresh_film_controls()
		return
	var skip := Button.new()
	skip.text = "Skip scene"
	layer.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.position += Vector2(-32, 24)
	skip.pressed.connect(_advance)


## Deliberate scene navigation never changes the existing world/encounter pause owner.
func _film_cursor() -> float:
	if den_scene != null:
		return den_scene.elapsed
	if rescue.stage == "listening":
		return rescue.elapsed
	return elapsed


func _next_film_boundary() -> float:
	var lines: Array = []
	if survivors != null:
		lines = [5.5]
	elif contact_camp != null:
		lines = [1.45, 3.05]
	elif warning_camp != null:
		lines = [2.8]
	elif rescue.stage == "listening":
		lines = [1.9]
	elif den_scene != null:
		if not den_scene.rising:
			lines = [2.25, 6.25]
	elif beat == "wake":
		lines = [4.25, 6.5, 8.0, 9.45]
	for at in lines:
		if float(at) > _film_cursor() + 0.00001:
			return float(at)
	return -1.0


func _refresh_film_controls() -> void:
	if not transition_review or not is_instance_valid(film_pause_button):
		return
	var stopped: bool = den_scene.stopped if den_scene != null else film_paused
	film_pause_button.text = ("Resume" if stopped else "Pause") + " scene"
	film_pause_button.tooltip_text = "Pause or resume [%s]" % Preferences.keybind_text("pause")
	film_next_button.disabled = _next_film_boundary() < 0.0 or GameState.is_pipeline_warmup_pending()


func _toggle_film_pause() -> void:
	if not filming:
		return
	if den_scene != null:
		den_scene.toggle_pause()
	else:
		film_paused = not film_paused
	_refresh_film_controls()


func _next_film_line() -> void:
	if not filming or GameState.is_pipeline_warmup_pending():
		return
	var at := _next_film_boundary()
	if at < 0.0:
		return
	if den_scene != null:
		# Update only the authored shot at its next caption, including its existing reveal cue.
		var stopped: bool = den_scene.stopped
		den_scene.stopped = false
		den_scene.elapsed = at
		den_scene.advance(self, 0.0)
		den_scene.stopped = stopped
	elif rescue.stage == "listening":
		rescue.elapsed = at
		rescue.advance(self, 0.0)
	else:
		elapsed = at
		if survivors != null:
			_survivor_shot(0.0)
		elif contact_camp != null:
			_contact_shot(0.0)
		elif warning_camp != null:
			_camp_warning(0.0)
		elif beat == "wake":
			_wake(0.0)
	_refresh_film_controls()


func _skip_film() -> void:
	if filming:
		film_paused = false
		_advance()
		if filming:
			_refresh_film_controls()


func _input(event: InputEvent) -> void:
	if not filming:
		return
	if transition_review:
		# Cancel and the live pause key only pause/resume; skipping is an explicit action.
		if event.is_action_pressed("ui_cancel", true) or (event is InputEventKey and event.keycode == Preferences.get_keybind("pause")):
			get_viewport().set_input_as_handled()
			if event.is_pressed() and not event.is_echo():
				_toggle_film_pause()
		return
	if den_scene != null and event is InputEventKey and event.pressed and not event.echo and event.keycode == Preferences.get_keybind("pause"):
		get_viewport().set_input_as_handled()
		den_scene.toggle_pause()
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == Preferences.get_keybind("pause")):
		get_viewport().set_input_as_handled()
		_advance()


func _actor(tint: Color, face: String) -> Node3D:
	var body := Rig.new()
	add_child(body)
	body.setup_kit(MeshFactory, tint, "broad", "FORAGER", GameData.Lineage.CRAG_BORN, "", false, "", "", face)
	for slot in ["Weapon", "Back"]:
		var prop := body._skeleton.get_node_or_null(slot) as Node3D
		if prop != null:
			prop.hide()
	return body


func _exterior() -> void:
	stage = Node3D.new()
	add_child(stage)
	stage.global_transform = chief.global_transform.translated_local(Vector3(0, 0, -2.2))
	tainted = _actor(Color("73241d"), "ochre_mask")
	tainted.global_transform = stage.global_transform.rotated_local(Vector3.UP, PI)
	# Temporary anonymous stand-in. No boss instance, encounter state, music or rewards.
	demon = load("res://assets/models/cave/ash_horn/AshHorn_Ascendant.glb").instantiate()
	stage.add_child(demon)
	glow = OmniLight3D.new()
	glow.light_color = Color(1, 0.19, 0.035)
	glow.omni_range = 4.0
	glow.position.y = 1.1
	stage.add_child(glow)
	magma = lava_pool(stage)


static func lava_pool(parent: Node3D) -> MeshInstance3D:
	var pool_mesh := MeshInstance3D.new()
	pool_mesh.position.y = 0.09
	var pool := CylinderMesh.new()
	pool.height = 0.06
	pool.top_radius = 1.15
	pool.bottom_radius = 1.2
	pool_mesh.mesh = pool
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded;
varying vec2 plane;
void vertex() { plane = VERTEX.xz; }
void fragment() {
	vec2 p = plane * 8.0;
	float vein = sin(p.x + cos(p.y)) + cos(p.y + sin(p.x * 1.3));
	float heat = 1.0 - smoothstep(0.05, 0.6, abs(vein));
	float edge = length(plane) + 0.12 * vein;
	if (edge > 1.0) { discard; }
	ALBEDO = mix(vec3(0.42, 0.012, 0.0), vec3(3.5, 0.65, 0.025), heat);
}"""
	pool_mesh.material_override = mat
	parent.add_child(pool_mesh)
	return pool_mesh


func _spawn_guide() -> void:
	if cavern.guide_released:
		companion = Named.native_member(GameState,cavern.guide_unit_id,"kou_ugh")
		return
	companion = _actor(Color("66784a"), "ash_brow")
	companion.name = "Kou-ugh"
	companion.set_meta("party_id", COMPANION_ID)
	# Temporary elder kit until the bespoke Druid head, beard and fabrics arrive.
	companion.sync_village_adornments(MeshFactory, "", true, false, true)
	companion.global_position = chief.global_position + Vector3(0.75, 0, -1.35)
	companion.look_at(chief.global_position)
	companion.update_action("ELDER_IDLE", 0.0, 0.05, false)
	if beat == "joined":
		Named.adopt_guide(self)
	if filming:
		var fill := OmniLight3D.new()
		fill.light_color = Color(1.0, 0.82, 0.63)
		fill.light_energy = 1.3
		fill.omni_range = 4.0
		camera.add_child(fill)


func _process(delta: float) -> void:
	# Succession can change the leader while the previous body is still in the world.
	if beat == "joined" and not filming and cavern.left_cave and (not is_instance_valid(chief) or chief.is_dead):
		var successor: Node3D = GameState.get_faction_leader(0)
		if not is_instance_valid(successor) or successor.is_dead:
			return
		chief = successor
		trail.clear()
		holding = false
	if not is_instance_valid(chief):
		restore()
		return
	if not filming:
		if beat == "joined" and not GameState.is_paused:
			rescue.check_gate(self)
			if filming:
				return
			if not cavern.guide_released:
				_follow(delta)
			rescue.follow(self, delta)
			_route()
			Named.tick(self)
		return
	if transition_review:
		_refresh_film_controls()
		if film_paused:
			# Keep bounded terrain streaming alive behind a paused prologue loading screen.
			if beat == "prologue" and is_instance_valid(GameState.world_node._terrain):
				GameState.world_node._terrain.stream(chief.global_position, chief.global_position)
			return
	if survivors != null:
		_survivor_shot(delta)
		return
	if contact_camp != null:
		_contact_shot(delta)
		return
	if warning_camp != null:
		_camp_warning(delta)
		return
	if rescue.stage == "listening":
		if not GameState.is_pipeline_warmup_pending():
			rescue.advance(self, delta)
		return
	if den_scene != null:
		if not GameState.is_pipeline_warmup_pending() and den_scene.advance(self, delta):
			_advance()
		return
	# A cold Continue mounts an empty terrain renderer. Keep its bounded stream ticking
	# behind the loading screen without advancing the world or its actors.
	if beat == "prologue" and is_instance_valid(GameState.world_node._terrain):
		GameState.world_node._terrain.stream(chief.global_position, chief.global_position)
	if GameState.is_pipeline_warmup_pending():
		return
	elapsed += delta
	if elapsed >= (PROLOGUE_END if beat == "prologue" else WAKE_END):
		_advance()
	elif beat == "prologue":
		_run_in(delta)
	else:
		_wake(delta)


func _run_in(delta: float) -> void:
	var rig: Node3D = chief._skinned_trial
	var run := clampf(1.0 - elapsed / 1.55, 0, 1)
	var fall := smoothstep(3.85, 4.65, elapsed)
	rig.transform = original_pose.translated(Vector3(0, 0.32 * fall, 4.8 * run)).rotated_local(Vector3.RIGHT, fall * 1.43)
	rig.update_action("RUN" if run > 0 else "IDLE", 5.0 if run > 0 else 0.0, delta, false)
	tainted.update_action("WOUNDED", 0.0, delta, false)
	tainted.visible = elapsed < 2.85
	demon.visible = not tainted.visible
	magma.scale = Vector3.ONE * maxf(0.001, smoothstep(2.25, 3.25, elapsed))
	glow.light_energy = 3.0 + magma.scale.x * 8.0
	var flash := maxf(0, 1.0 - absf(elapsed - 2.85) * 3.0)
	fade.color = Color(1, 0.77, 0.42, flash * (0.18 if calm else 1.0)) if elapsed < 3.3 else Color(0, 0, 0, smoothstep(4.3, 5.0, elapsed))
	if elapsed < 0.5:
		fade.color = Color(0, 0, 0, 1.0 - smoothstep(0.1, 0.5, elapsed))
	var z := run * 4.8 + fall * 0.85 if not calm else 1.5
	camera.global_position = chief.global_transform * Vector3(-4.25 if calm else -4.1, 1.48, z + 0.65)
	camera.look_at(chief.global_transform * Vector3(0, 1.13, z - 0.95))


func _wake(delta: float) -> void:
	var t := elapsed
	var toward := smoothstep(4.0, 4.62, t) - smoothstep(6.25, 6.8, t) + smoothstep(7.7, 8.28, t) - smoothstep(9.1, 9.7, t)
	if calm:
		toward = roundf(toward)
	var focus := companion.global_position.lerp(chief.global_position, toward)
	camera.global_position = chief.global_position + Vector3(-1.72, 1.51, lerpf(-0.08, -1.56, toward))
	camera.look_at(focus + Vector3.UP * 1.25)
	companion.update_action("ELDER_IDLE", 0.0, delta, false)
	chief._skinned_trial.update_action("IDLE", 0.0, delta, false)
	fade.color = Color(0, 0, 0, 1.0 - smoothstep(0, 0.65, t))
	var player := str(chief.unit_name) + "\n"
	if t < 4.25:
		caption.speaker = "Kou-ugh"
		caption.text = "He tells us he followed a weird groan into here in the hopes of finding an injured buck."
	elif t < 6.5:
		caption.text = player + "well that’s just my buck."
	elif t < 8.0:
		caption.text = "Kou-ugh\n…"
	elif t < 9.45:
		caption.text = player + "…"
	else:
		caption.text = "Kou-ugh\nanywho… the entrance caved in behind me so we better get a wriggle on."


func _advance() -> void:
	if not filming:
		return
	if survivors != null:
		survivors.pending = false
		restore()
		return
	if contact_camp != null:
		var site := contact_camp
		restore()
		site.show_lesson(GameState)
		return
	if warning_camp != null:
		warning_camp.warning_pending = false
		restore()
		if Named.enabled():
			cavern.guide_warning_complete = true
		GameState.push_log("Kou-ugh has marked a tainted camp. Open the map and choose Track camp.", "warning")
		return
	if rescue.stage == "listening":
		rescue.stage = "heard"
		restore()
		cavern._refresh_hud()
		return
	if den_scene != null:
		var rising: bool = den_scene.rising
		restore()
		cavern.finish_den_scene(rising)
		return
	if beat == "prologue":
		chief._skinned_trial.transform = original_pose
		for item in [stage, tainted]:
			remove_child(item)
			item.queue_free()
		cavern._enter(chief, GameState.player_controller)
		cavern.seal_story_entry()
		chief.set_first_person_view(false)
		camera.make_current()
		beat = "wake"
		film_paused = false
		elapsed = 0
		_spawn_guide()
		_wake(0)
	else:
		_join()


func _join() -> void:
	if not cavern.active:
		cavern._enter(chief, GameState.player_controller)
	if not is_instance_valid(companion):
		_spawn_guide()
	beat = "joined"
	Named.adopt_guide(self)
	restore()
	teach("party")


func restore() -> void:
	if not filming:
		return
	filming = false
	film_paused = false
	survivors = null
	speaker_rig = null
	contact_camp = null
	if warning_camp != null:
		if is_instance_valid(companion):
			companion.global_transform = warning_pose
		warning_camp = null
	if den_scene != null:
		den_scene.release(self)
		den_scene = null
	if is_instance_valid(chief) and is_instance_valid(chief._skinned_trial):
		chief._skinned_trial.transform = original_pose
		if first_person:
			chief.set_first_person_view(true)
	for item in hidden:
		if is_instance_valid(item):
			item.show()
	if is_instance_valid(original) and original.is_inside_tree():
		original.make_current()
	for item in [camera, layer]:
		if item.is_inside_tree():
			remove_child(item)
			item.queue_free()
	get_tree().paused = old_tree_pause
	GameState.set_manual_pause(old_pause)
	Input.mouse_mode = old_mouse
	process_mode = PROCESS_MODE_INHERIT


func _exit_tree() -> void:
	restore()


func teach(id: String) -> void:
	if id in lessons or GameState.is_paused or not cavern.active:
		return
	var hud: Control = GameState.hud_controller
	if is_instance_valid(hud) and not hud.blocks_world_input():
		lessons.append(id)
		# In the contextual pilot this record means the cue was reached, not that a video was watched.
		# All seven clips remain freely replayable. Only the combat card interrupts by default.
		if cavern.contextual_lessons_enabled() and Preferences.get_value("opening_full_help") != true and id != "guard":
			cavern._refresh_hud()
			return
		cavern._show_lesson(id)


func _route() -> void:
	if not cavern.active or cavern.checkpoint >= 2 or not GameState.game_active:
		return
	var local: Vector3 = chief.global_position - cavern.INTERIOR_ORIGIN
	if local.z < 27.0 or GameState.player_controller.is_foot_airborne():
		return
	if local.z < 58.0 and local.z > 52.0:
		teach("travel")
	elif local.z <= 52.0 and local.z > 43.0 and cavern.gathered.is_empty():
		teach("gather")
	elif local.distance_to(cavern.CACHE_POINT) < 5.0 and not cavern.cache_taken:
		teach("gear")
	elif local.distance_to(cavern.CACHE_POINT) < 4.5 and cavern.cache_taken:
		teach("guard")
	elif local.distance_to(cavern.Layout.LIP) < 5.0:
		if not chief.is_crouching:
			teach("crouch")
		elif cavern.spears_taken and local.z < 31.0 and GameState.ammo.spears > 0:
			teach("throw")


# Kou-ugh spots nearby threats. The player still has to make every damaging contact.
func scout(actor: Node3D) -> void:
	if beat != "joined" or holding or recovery > 0.0 or not is_instance_valid(companion):
		return
	if actor.has_meta("guide_spotted") or actor.global_position.distance_to(companion.global_position) > 8.0:
		return
	if not cavern.has_line_of_sight(actor, chief):
		return
	actor.set_meta("guide_spotted", true)
	GameState.push_log("Kou-ugh spots a %s. Watch for the wind-up." % str(actor.animal_name).to_lower(), "warning")


func restore_party(saved: Dictionary) -> void:
	for id: String in saved.get("story_lessons", []):
		if id in ["party", "travel", "gather", "gear", "guard", "crouch", "throw"]:
			lessons.append(id)
	var post: Vector3 = saved.get("guide_post", Vector3.INF)
	if beat == "joined" and cavern.active and cavern.is_valid_saved_actor_position(post):
		companion.global_position = cavern._safe_interior_position(post)
		holding = true


func regroup_at_exit() -> void:
	if cavern.guide_released:
		rescue.regroup(self)
		return
	if not is_instance_valid(companion):
		_spawn_guide()
	holding = false
	regrouping = false
	recovery = 0.0
	trail.clear()
	companion.global_position = cavern._find_safe_world_position(chief.global_position + Vector3.LEFT * 1.6)
	rescue.regroup(self)


func give_order(order: int) -> bool:
	if beat != "joined" or (cavern.guide_released and cavern.healer_released) or order not in [GameData.SquadOrder.FOLLOW, GameData.SquadOrder.HOLD]:
		return false
	holding = order == GameData.SquadOrder.HOLD
	regrouping = not holding
	rescue.trail.clear()
	trail.clear()
	if rescue.stage == "party":
		# Personal orders do not emit the army selection signal.
		if is_instance_valid(GameState.hud_controller):
			GameState.hud_controller._update_squad_bar()
		GameState.push_log("Party holding position." if holding else "Party following.", "info")
		return true
	GameState.push_log("Kou-ugh · Hold position" if holding else "Kou-ugh · Regroup and follow", "info")
	return true


func down_guide() -> void:
	if beat == "joined":
		holding = false
		recovery = 3.0
		rescue.regroup(self)
		trail.clear()


# Follow traversed points. A downed guide or a disconnected route rejoins at the leader.
func _follow(delta: float) -> void:
	if not is_instance_valid(companion):
		_spawn_guide()
		holding = false
	var at := chief.global_position
	if recovery > 0:
		recovery = maxf(0, recovery - delta)
		companion.update_action("WOUNDED", 0.0, delta, false)
		if recovery > 0:
			return
		companion.global_position = at
	var distance := companion.global_position.distance_to(at)
	# The cave and valley are separate spaces. A transition always regroups the party.
	if distance > 500.0:
		holding = false
	if holding:
		companion.update_action("STALK_CROUCH" if _under_lip() else "ELDER_IDLE", 0.0, delta, false)
		return
	if distance > 9.0 or trail.size() > 48:
		trail.clear()
		companion.global_position = at
	if trail.is_empty() or trail.back().distance_to(at) >= 0.28:
		trail.append(at)
	var speed := 0.0
	if regrouping and distance < 1.65:
		regrouping = false
		trail.clear()
	if trail.size() > 5 or (regrouping and not trail.is_empty()):
		var point: Vector3 = trail.front()
		# look_at compares absolute positions approximately. At the remote cave origin
		# it can reject distinct centimetre steps. Calculate yaw from the displacement.
		var step := point - companion.global_position
		if step.x * step.x + step.z * step.z > 0.0001:
			companion.rotation.y = atan2(-step.x, -step.z)
		speed = clampf(distance * 1.9, 2.1, 7.0)
		companion.global_position = companion.global_position.move_toward(point, speed * delta)
		if companion.global_position.distance_squared_to(point) < 0.0001:
			trail.pop_front()
	var pose := "ELDER_WALK" if speed > 0 else "ELDER_IDLE"
	if _under_lip():
		pose = "STALK_CROUCH_WALK" if speed > 0 else "STALK_CROUCH"
	companion.update_action(pose, speed, delta, false)


func _under_lip() -> bool:
	return cavern.active and companion.global_position.distance_to(cavern.INTERIOR_ORIGIN + cavern.Layout.LIP) < 3.1
