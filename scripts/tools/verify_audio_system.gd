extends SceneTree
## Forward+ verification suite for Phase 8 (SFX & Dynamic Music Audio System).
## Run with isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.

const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const VoiceTestTones = preload("res://scripts/tools/voice_test_tones.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const Appearance = preload("res://scripts/core/overhaul_terrain_appearance.gd")
const MOUNT_CUES := [
	"mount_hoof_light", "mount_gallop_light", "mount_stomp_heavy", "mount_gallop_heavy",
	"mount_wing_flap", "mount_takeoff", "mount_land", "mount_idle_small", "mount_idle_large", "mount_idle_flyer",
]
const APPROVED_VOICE_TAKES := {
	"voice_interact": ["voice_uga_a.wav", "voice_uga_b.wav", "voice_uga_c.wav", "voice_uga_d.wav",
		"voice_booga_a.wav", "voice_booga_b.wav", "voice_booga_c.wav", "voice_booga_d.wav"],
	"voice_hit": ["voice_grunt_a.wav", "voice_grunt_b.wav", "voice_grunt_c.wav", "voice_grunt_d.wav", "voice_grunt_e.wav"],
}

class StepProbeBody extends CharacterBody3D:
	var is_crouching := false


var _state: Node
var _data: Node
var _prefs: Node
var _sound: Node
var _combat_vfx: GDScript
var _shell: Node
var _failed := false
var _pass_count := 0
var _fail_count := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, caption: String) -> void:
	if condition:
		_pass_count += 1
		print("PASS ", caption)
	else:
		_fail_count += 1
		_failed = true
		push_error("FAIL " + caption)


func frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func key_press(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	root.push_input(ev, true)
	ev = InputEventKey.new()
	ev.keycode = code
	ev.pressed = false
	root.push_input(ev, true)


func click_at(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	root.push_input(ev, true)
	ev = InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	root.push_input(ev, true)


func button_in(scope: Node, label: String) -> Button:
	for node in scope.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn != null and btn.text.to_lower() == label.to_lower() and btn.is_visible_in_tree() and not btn.disabled:
			return btn
	return null


func press(scope: Node, label: String) -> void:
	var btn := button_in(scope, label)
	check(btn != null, "action button visible: " + label)
	if btn != null:
		btn.grab_focus()
		key_press(KEY_ENTER)


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to an isolated writable directory.")
		quit(1)
		return

	_state = root.get_node("GameState")
	_data = root.get_node("GameData")
	_prefs = root.get_node("Preferences")
	_sound = root.get_node_or_null("/root/SoundManager")
	check(_sound != null, "SoundManager autoload present")
	if _sound == null:
		quit(1)
		return
	if "--voices" in OS.get_cmdline_user_args():
		await _verify_voices("--voice-test-tones" in OS.get_cmdline_user_args())
		if not _failed:
			print("VOICE VERIFICATION PASSED (%d checks)" % _pass_count)
		quit(1 if _failed else 0)
		return
	if "--combat-cues" in OS.get_cmdline_user_args():
		await _verify_combat_cues()
		if not _failed:
			print("COMBAT CUE VERIFICATION PASSED (%d checks)" % _pass_count)
		quit(1 if _failed else 0)
		return

	# ── (a) Audio buses exist ──
	var master_idx := AudioServer.get_bus_index(&"Master")
	var music_idx := AudioServer.get_bus_index(&"Music")
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	check(master_idx == 0, "Master audio bus exists at index 0")
	check(music_idx > 0 and AudioServer.get_bus_send(music_idx) == &"Master", "Music audio bus exists and routes to Master")
	check(sfx_idx > 0 and AudioServer.get_bus_send(sfx_idx) == &"Master", "SFX audio bus exists and routes to Master")

	# ── (b) Preferences persistence & AudioServer bus volume/mute ──
	_prefs.set_value("master", 0.50)
	_prefs.set_value("music", 0.35)
	_prefs.set_value("sfx", 0.25)
	_prefs.set_value("ambience", 0.45)
	check(is_equal_approx(float(_prefs.get_value("master")), 0.50), "Preferences stores master")
	check(is_equal_approx(float(_prefs.get_value("music")), 0.35), "Preferences stores music")
	check(is_equal_approx(float(_prefs.get_value("sfx")), 0.25), "Preferences stores sfx")
	check(is_equal_approx(float(_prefs.get_value("ambience")), 0.45), "Preferences stores ambience")
	check(is_equal_approx(AudioServer.get_bus_volume_db(master_idx), linear_to_db(0.50)), "Master bus volume_db tracks Preferences")
	check(is_equal_approx(AudioServer.get_bus_volume_db(music_idx), linear_to_db(0.35)), "Music bus volume_db tracks Preferences")
	check(is_equal_approx(AudioServer.get_bus_volume_db(sfx_idx), linear_to_db(0.25)), "SFX bus volume_db tracks Preferences")
	check(not AudioServer.is_bus_mute(master_idx) and not AudioServer.is_bus_mute(music_idx) and not AudioServer.is_bus_mute(sfx_idx), "Non-zero audio buses are unmuted")

	_prefs.set_value("sfx", 0.0)
	_prefs.set_value("music", 0.0)
	check(AudioServer.is_bus_mute(sfx_idx) and AudioServer.is_bus_mute(music_idx), "Setting music/sfx to 0.0 mutes Music and SFX buses")
	check(not _sound.play_ui_sfx("ui_click"), "play_ui_sfx respects muted SFX bus")

	_prefs.set_value("master", 0.85)
	_prefs.set_value("music", 0.70)
	_prefs.set_value("sfx", 0.80)
	_prefs.set_value("ambience", 0.65)
	check(not AudioServer.is_bus_mute(sfx_idx) and not AudioServer.is_bus_mute(music_idx), "Restored audio buses are unmuted")
	check(_prefs.save(), "Preferences.save() succeeds")
	var cfg := ConfigFile.new()
	check(cfg.load(_prefs.PATH) == OK, "Saved preferences ConfigFile loads cleanly")
	check(is_equal_approx(float(cfg.get_value("interface", "master", -1.0)), 0.85), "Persisted master preference matches")
	check(is_equal_approx(float(cfg.get_value("interface", "music", -1.0)), 0.70), "Persisted music preference matches")
	check(is_equal_approx(float(cfg.get_value("interface", "sfx", -1.0)), 0.80), "Persisted sfx preference matches")
	check(is_equal_approx(float(cfg.get_value("interface", "ambience", -1.0)), 0.65), "Persisted ambience preference matches")

	# ── (c) All 16 SFX and 4 music resources exist & load cleanly ──
	var expected_sfx := [
		"melee_swing", "melee_hit", "club_smash", "bow_release",
		"javelin_throw", "shield_block", "wood_chop", "stone_mine",
		"build_hammer", "building_complete", "warhorn", "blessing_cast",
		"level_up", "ui_click", "animal_roar", "footstep_grass",
	]
	for cue in expected_sfx:
		var path: String = str(_sound.SFX_CUES.get(cue, ""))
		var exists := not path.is_empty() and ResourceLoader.exists(path)
		var stream := load(path) as AudioStreamWAV if exists else null
		check(exists and stream != null and stream.get_length() > 0.0, "SFX resource exists & loads: " + cue)

	var expected_music := {
		"TITLE": "res://assets/audio/music/title/title_02.ogg",
		"PEACE_DAY": "res://assets/audio/music/peace_day/peace_day_03.ogg",
		"NIGHT": "res://assets/audio/music/night/night_02.ogg",
		"COMBAT": "res://assets/audio/music/combat/combat_01.ogg",
		"BOSS": "res://assets/audio/music/boss/boss_06.ogg",
		"ARENA": "res://assets/audio/music/arena/arena_02.ogg",
	}
	check(_sound.MUSIC_TRACKS.size() == 6, "SoundManager defines all 6 core fallback music states")
	for state_key in expected_music:
		var mpath: String = str(_sound.MUSIC_TRACKS.get(state_key, ""))
		var mexists: bool = mpath == str(expected_music[state_key]) and ResourceLoader.exists(mpath)
		var mstream := load(mpath) as AudioStreamOggVorbis if mexists else null
		check(mexists and mstream != null and mstream.get_length() > 0.0, "Music OGG resource exists & loads: " + state_key)
	var music_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_sound.MUSIC_MANIFEST))
	var required_music_states := [
		"TITLE", "PEACE_DAY", "NIGHT", "COMBAT", "BOSS", "ARENA", "CAVE", "FESTIVAL", "MOUNT",
		"EXPLORE_FOREST", "EXPLORE_RIDGE", "EXPLORE_MARSH", "EXPLORE_PEAKS", "EXPLORE_BADLANDS",
		"EXPLORE_HOME", "EXPLORE_SHORE", "EXPLORE_CANYON", "EXPLORE_LOWLAND", "EXPLORE_UPLAND",
	]
	for req_state: String in required_music_states:
		var pool: Array = _sound._music_pools.get(req_state, [])
		var manifest_paths: Array = music_manifest.get(req_state, [])
		check(not pool.is_empty() and pool.size() == manifest_paths.size(),
			"Music manifest state preloaded (%d tracks): %s" % [pool.size(), req_state])
	var title_paths: Array = music_manifest.get("TITLE", [])
	var title_pool: Array = _sound._music_pools.get("TITLE", [])
	var title_ref := load("res://assets/audio/music/title/title_02.ogg") as AudioStreamOggVorbis
	check(title_paths == ["res://assets/audio/music/title/title_02.ogg"] and title_pool.size() == 1
		and title_ref != null and (title_pool[0] as AudioStreamOggVorbis).packet_sequence == title_ref.packet_sequence
		and not ResourceLoader.exists("res://assets/audio/music/title/title_01.ogg")
		and not FileAccess.file_exists("res://assets/audio/music/title/title_01.ogg"),
		"TITLE remains singleton title_02.ogg with title_01.ogg excluded from repo and rotation")
	check(AudioServer.get_bus_index(&"Ambience") >= 0 and AudioServer.get_bus_index(&"Weather") >= 0,
		"SoundManager creates Ambience and Weather audio buses")

	# ── (d) play_ui_sfx, play_sfx_3d, telemetry, cooldown throttling, and pool reuse ──
	var initial_children: int = _sound.get_child_count()
	_sound.reset_telemetry()
	check(_sound.play_ui_sfx("ui_click"), "play_ui_sfx plays ui_click")
	check(_sound.get_cue_play_count("ui_click") == 1, "ui_click telemetry incremented to 1")
	check(not _sound.play_ui_sfx("ui_click"), "play_ui_sfx throttles duplicate trigger inside cooldown")
	check(_sound.get_cue_play_count("ui_click") == 1, "throttled ui_click does not increment telemetry")

	check(not _sound.play_sfx_3d("melee_swing", Vector3.ZERO) and not _sound.play_ui_sfx("melee_swing"),
		"Air swings are silent through both pools")
	check(_sound.get_cue_play_count("melee_swing") == 0, "No air swing was scheduled")
	check(_sound.play_sfx_3d("melee_hit", Vector3(2.0, 0.0, 3.0)), "play_sfx_3d plays melee_hit")
	check(_sound.get_cue_play_count("melee_hit") == 1, "melee_hit telemetry incremented to 1")
	check(not _sound.play_sfx_3d("melee_hit", Vector3(2.0, 0.0, 3.0)), "play_sfx_3d throttles duplicate trigger inside cooldown")
	check(_sound.get_cue_play_count("melee_hit") == 1, "throttled melee_hit does not increment telemetry")

	# Fill the 3D pool with long cues before exercising recycling and per-cue throttling.
	check(_sound._ui_pool.size() == 6 and _sound._sfx_3d_pool.size() == 16, "SoundManager builds six 2D and sixteen 3D players")
	OS.delay_msec(105)
	for cue in expected_sfx:
		_sound.play_sfx_3d(cue, Vector3.ZERO, 0.0)
	await frames(1)
	_sound.reset_telemetry()
	_sound.play_sfx_3d("wood_chop", Vector3.ZERO)
	_sound.play_sfx_3d("stone_mine", Vector3.ZERO)
	check(not _sound.play_sfx_3d("wood_chop", Vector3.ZERO) and not _sound.play_sfx_3d("stone_mine", Vector3.ZERO)
		and _sound.get_cue_play_count("wood_chop") == 1 and _sound.get_cue_play_count("stone_mine") == 1,
		"Rapid harvest requests are throttled in the 3D pool")
	check(_sound.get_child_count() == initial_children, "SoundManager pool recycling leaves child count unchanged (%d)" % initial_children)
	_verify_mount_and_wind_streams(initial_children)
	_verify_promoted_action_audio()
	await _verify_chieftain_reply_beat()

	# ── (e) Title -> SettingsScreen layout -> Campaign -> Music States -> SFX Hooks -> Return to Title ──
	var title_scene: PackedScene = load("res://scenes/ui/title_screen.tscn")
	_shell = title_scene.instantiate()
	root.add_child(_shell)
	await frames(3)
	check(not _state.game_active, "Title starts without active campaign")
	var title_track: AudioStreamPlayer = _sound._music_b if _sound._music_a.stream == null else _sound._music_a
	var title_ogg := title_track.stream as AudioStreamOggVorbis
	var title_expected := load("res://assets/audio/music/title/title_02.ogg") as AudioStreamOggVorbis
	check(_sound.get_active_music_state() == "TITLE" and title_track.playing and title_track.bus == &"Music"
		and is_equal_approx(title_track.volume_db, 0.0) and title_ogg != null and title_expected != null
		and title_ogg.packet_sequence == title_expected.packet_sequence,
		"The singleton title_02.ogg TITLE track plays at startup on the Music bus at 0 dB")
	_prefs.set_value("music", 0.30)
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")), linear_to_db(0.30)),
		"Music slider changes the Music bus volume")
	_prefs.set_value("music_on", false)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "Music toggle mutes the Music bus")
	_prefs.set_value("music_on", true)
	_prefs.set_value("music", 0.70)
	_prefs.set_value("weather_on", false)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Weather")), "Weather toggle mutes the Weather bus")
	_prefs.set_value("weather_on", true)

	# Verify SettingsScreen Audio tab & bounds at 1280x720 with large UI scale (1.1)
	_prefs.set_value("reduced_motion", true)
	_prefs.set_value("ui_scale", 1.1)
	press(_shell._title, "Start")
	await frames(4)
	press(_shell._title, "Settings")
	await frames(3)
	var settings_page: Control = _shell._page
	check(settings_page != null, "SettingsScreen opens on Title")
	if settings_page != null:
		var tabs := settings_page.find_children("*", "TabContainer", true, false)
		check(not tabs.is_empty(), "SettingsScreen has TabContainer")
		if not tabs.is_empty():
			var tc := tabs[0] as TabContainer
			var audio_tab := tc.get_node_or_null("Audio")
			check(audio_tab != null, "SettingsScreen has Audio tab")
			if audio_tab != null:
				tc.current_tab = audio_tab.get_index()
				await frames(2)
				var sliders := audio_tab.find_children("*", "HSlider", true, false)
				check(sliders.size() == 5, "Audio tab exposes 5 sliders (Master, Music, SFX, Ambience, Weather)")
			var controls := tc.get_node_or_null("Controls")
			var pace: Button = settings_page._keybind_buttons.get("sprint_gallop")
			check(controls != null and pace != null and pace.text == "Shift",
				"Settings Controls exposes the default Shift sprint and gallop binding")
			if controls != null and pace != null:
				tc.current_tab = controls.get_index()
				pace.pressed.emit()
				key_press(KEY_U)
				check(pace.text == "U" and _prefs.get_keybind("sprint_gallop") == KEY_U,
					"The Controls button captures a new sprint and gallop key")
				pace.pressed.emit()
				key_press(KEY_SHIFT)
		# Verify modal frame fits inside 1280x720 at ui_scale=1.1 (~1163x654 logical) without clipping.
		var frame_panels := settings_page.find_children("*", "PanelContainer", true, false)
		if not frame_panels.is_empty():
			var frame_rect := (frame_panels[0] as PanelContainer).get_global_rect()
			check(frame_rect.size.x <= 1280.0 / 1.1 and frame_rect.size.y <= 720.0 / 1.1,
				"SettingsScreen fits within 1280x720 at --large-ui (size=%s)" % str(frame_rect.size))
	press(_shell._page, "Done")
	await frames(3)
	_prefs.set_value("ui_scale", 1.0)

	# Launch new campaign through TitleScreen Awakening
	press(_shell._title, "New Game")
	await frames(3)
	_shell._page._tribe.text = "Audio QA Tribe"
	press(_shell._page, "Awaken in the Valley")
	if not await Harness.wait_for_launch(self, _shell):
		push_error("FAIL Campaign launch exceeded 120 seconds")
		quit(1)
		return
	await frames(12)
	check(_state.game_active and _state.get_faction_leader(0) != null, "Campaign launches from TitleScreen")
	check(_sound.get_last_music_state() == "PEACE_DAY", "Daytime campaign start selects PEACE_DAY music (got %s)" % _sound.get_last_music_state())
	check(_sound._music_a.playing and _sound._music_b.playing, "Campaign launch crossfades from title ambience")
	_verify_regions()
	await _verify_seasonal_audio()
	_verify_soundtrack_routing_and_fists()
	_verify_squad_acknowledgement()

	# Night music transition
	_state.time_of_day = 23.0
	await frames(3)
	check(_sound.get_last_music_state() == "NIGHT", "Nighttime (23.0) transitions music to NIGHT (got %s)" % _sound.get_last_music_state())
	_state.time_of_day = 10.0
	await frames(3)
	check(_sound.get_last_music_state() == "PEACE_DAY", "Daytime (10.0) transitions music back to PEACE_DAY (got %s)" % _sound.get_last_music_state())

	# Wait out any prior SFX cooldowns, then exercise gameplay SFX hooks
	OS.delay_msec(110)
	_sound.reset_telemetry()
	var pc: Node = _state.player_controller
	var hud: Control = _state.hud_controller
	var fc0: Node = _state.faction_controllers[0]

	# A click fires the hunting bow. Physical melee needs a held stroke.
	pc._attack_cd = 0.0
	_state.get_faction_leader(0).equip_loadout("HUNTING_BOW")
	click_at(Vector2(960.0, 420.0))
	await frames(18)
	check(_sound.get_cue_play_count("bow_release") == 1, "LMB releases the equipped bow with sound")

	# F javelin throw
	OS.delay_msec(80)
	pc._javelin_cd = 0.0
	_state.get_faction_leader(0).equip_loadout("BARBED_JAVELIN")
	key_press(KEY_F)
	await _wait_for_throw(pc)
	check(_sound.get_cue_play_count("javelin_throw") >= 1, "KEY_F triggers javelin_throw SFX")

	# H Warhorn toggle
	OS.delay_msec(100)
	key_press(KEY_H)
	await frames(2)
	check(_sound.get_cue_play_count("warhorn") >= 1 and _state.warhorn_active, "KEY_H triggers warhorn SFX and activates warhorn")
	key_press(KEY_H)
	await frames(2)
	check(_sound.get_cue_play_count("ui_click") >= 1 and not _state.warhorn_active, "Second KEY_H plays ui_click and stands down warhorn")

	# Construction complete SFX
	OS.delay_msec(100)
	var hut: Node = fc0.spawn_building("SLEEPING_HUT", _home(Vector3(6, 0, 4)), 0.0, false)
	check(hut != null and not hut.is_constructed, "Spawned unconstructed Sleeping Hut blueprint")
	if hut != null:
		hut.advance_construction(9999.0)
		await frames(2)
		check(hut.is_constructed and _sound.get_cue_play_count("building_complete") >= 1, "Construction completion triggers building_complete SFX")

	# Level-up SFX
	OS.delay_msec(100)
	_state.award_xp(0, 500.0, "Audio QA Level Up")
	await frames(2)
	check(_sound.get_cue_play_count("level_up") >= 1, "Player tribal level-up triggers level_up SFX")

	# Combat / raid_alert switches music to COMBAT, then settles back once _combat_music_timer expires
	_state.raid_alert.emit(1, 0, "QA Raid Alert")
	await frames(2)
	check(_sound.get_last_music_state() == "COMBAT" and _state._combat_music_timer > 0.0,
		"raid_alert switches music to COMBAT (got %s)" % _sound.get_last_music_state())

	_state._combat_music_timer = 0.0
	await frames(2)
	check(_sound.get_last_music_state() == "PEACE_DAY", "Clearing combat timer restores PEACE_DAY")

	_state.notify_combat_audio(0.25)
	await frames(2)
	check(_sound.get_last_music_state() == "COMBAT", "notify_combat_audio switches music to COMBAT")
	var wait_deadline_ms := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < wait_deadline_ms:
		await frames(1)
		if _state._combat_music_timer <= 0.0 and _sound.get_last_music_state() == "PEACE_DAY":
			break
	check(_state._combat_music_timer <= 0.0 and _sound.get_last_music_state() == "PEACE_DAY",
		"Combat music settles back cleanly to PEACE_DAY after _combat_music_timer expires (got %s)" % _sound.get_last_music_state())

	# restore_mount_from_save() must NOT emit mount roar or blessing_cast
	var pen: Node = fc0.spawn_building("ANIMAL_PEN", _home(Vector3(-8, 0, 4)), 0.0, true)
	var boar: Node3D = _state.world_node._spawn_animal("BOAR", _home(Vector3(-8, 0, 6)))
	check(pen != null and boar != null, "Spawned pen and boar for mount silence check")
	if boar != null:
		boar.domesticate(0, pen.global_position, 0.0)
		boar.training_feeds = Farming.MOUNT_TRAINING
		boar.set_rider(_state.get_faction_leader(0).unit_id)
		OS.delay_msec(100)
		_sound.reset_telemetry()
		pc.restore_mount_from_save()
		for i in 12:
			await physics_frame
			if pc._mount_idle_timer > 0.0:
				break
		check(pc.is_mounted(), "restore_mount_from_save mounted boar")
		check(_sound.get_cue_play_count("animal_roar") == 0 and _sound.get_cue_play_count("blessing_cast") == 0,
			"restore_mount_from_save does not emit mount roar or blessing_cast")
		check(pc._mount_idle_timer > 4.4 and pc._mount_idle_timer <= 9.0,
			"A seated Boar schedules its first idle cue")
		pc._mount_idle_timer = 0.01
		await frames(3)
		check(_sound.get_cue_play_count("mount_idle_small") == 1,
			"The stationary Boar plays the small-mount idle cue")
		check(_sound.get_child_count() == initial_children, "Mounted play keeps the audio child count stable")
		pc.dismount_from(boar)

	var seasonal_mixer: Node = _state.world_node._regional_dressing.ambience
	var seasonal_player: AudioStreamPlayer = seasonal_mixer.seasonal_players[seasonal_mixer.SEASONAL[_state.get_season_index()][0]]
	seasonal_mixer.update_season(_state.get_season_index(), false, 0, 2.0)
	check(seasonal_player.playing, "A live seasonal bed is playing before Return to Title")
	# Return to Title via Pause menu restores TITLE music state cleanly
	key_press(KEY_ESCAPE)
	await frames(3)
	press(hud._overlays._pause_screen, "Return to Title")
	await frames(3)
	press(hud._overlays._confirmation, "Return to Title")
	await frames(8)
	check(not _state.game_active and _shell._title.visible, "Return to Title restores TitleScreen")
	check(not is_instance_valid(seasonal_mixer) and not is_instance_valid(seasonal_player),
		"Return to Title frees the mixer and its seasonal players")
	check(_sound.get_active_music_state() == "TITLE", "Return to Title restores active TITLE music")
	await frames(30)
	var cleared_tracks := 0
	var active_title_track: AudioStreamPlayer = null
	for track in [_sound._music_a, _sound._music_b]:
		if not track.playing and track.stream == null:
			cleared_tracks += 1
		elif track.playing:
			active_title_track = track
	var restored_ogg := active_title_track.stream as AudioStreamOggVorbis if active_title_track != null else null
	check(cleared_tracks == 1 and restored_ogg != null and title_expected != null
		and restored_ogg.packet_sequence == title_expected.packet_sequence
		and is_equal_approx(active_title_track.volume_db, 0.0),
		"Return to Title fade releases the outgoing campaign stream and restores singleton title_02.ogg at 0 dB")

	_sound._update_flight_wind(1.0, 1.0)
	_sound.shutdown()
	check(_sound.get_children().all(func(player): return not player.playing and player.stream == null),
		"Shutdown stops and clears every pooled stream")
	if is_instance_valid(_shell):
		root.remove_child(_shell)
		_shell.queue_free()
	await frames(2)

	if _failed or _fail_count > 0:
		push_error("AUDIO SYSTEM VERIFICATION FAILED (%d failed, %d passed)" % [_fail_count, _pass_count])
		quit(1)
		return
	print("AUDIO SYSTEM VERIFICATION PASSED (%d checks)" % _pass_count)
	quit(0)


func _verify_mount_and_wind_streams(initial_children: int) -> void:
	var cues: Array[AudioStreamOggVorbis] = []
	for cue: String in MOUNT_CUES:
		var stream := _sound._get_sfx_stream(cue) as AudioStreamOggVorbis
		check(stream != null and stream.get_length() > 0.0 and not cues.has(stream)
			and _sound.play_sfx_3d(cue, Vector3.ZERO) and _sound.get_cue_play_count(cue) == 1,
			"Distinct OGG mount cue plays from the positional pool: " + cue)
		cues.append(stream)
	var wind: AudioStreamPlayer = _sound._flight_wind_player
	var loop := wind.stream as AudioStreamOggVorbis
	check(loop != null and loop.loop and loop.resource_path.is_empty() and wind.bus == &"SFX",
		"Flight wind uses a dedicated looping OGG player on the SFX bus")
	_sound._update_flight_wind(0.2, 1.0)
	var quiet := wind.volume_db
	var slow := wind.pitch_scale
	_sound._update_flight_wind(1.0, 1.0)
	check(wind.playing and wind.volume_db > quiet and wind.pitch_scale > slow,
		"Stronger airflow raises the looping wind volume and pitch")
	_prefs.set_value("ambience", 0.0)
	_sound._update_flight_wind(1.0, 1.0)
	check(not wind.playing, "The ambience mute silences flight wind")
	_prefs.set_value("ambience", 0.65)
	_prefs.set_value("sfx", 0.0)
	_sound._update_flight_wind(1.0, 1.0)
	check(not wind.playing and not _sound.play_sfx_3d("mount_takeoff", Vector3.ZERO),
		"The SFX mute silences wind and mount cues")
	_prefs.set_value("sfx", 0.80)
	_sound._update_flight_wind(1.0, 1.0)
	_sound._update_flight_wind(0.0, 0.1)
	check(wind.playing and wind.volume_db < -15.0, "Flight wind fades before it stops")
	_sound._update_flight_wind(0.0, 2.0)
	check(not wind.playing and _sound.get_child_count() == initial_children
		and _sound._ui_pool.size() == 6 and _sound._sfx_3d_pool.size() == 16,
		"Flight wind stops with the same child and pool counts")


func _verify_promoted_action_audio() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_sound.VARIANT_MANIFEST))
	var found := {}
	_verify_chieftain_voice_groups(manifest)
	for cue: String in manifest:
		if cue.begins_with("voice_interact_"):
			continue
		var stream := _sound._get_sfx_stream(cue) as AudioStreamRandomizer
		if stream != null and cue.begins_with("footstep_"):
			check(stream.playback_mode == AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
				and stream.streams_count >= 2 and _sound._sfx_gains[cue] < 0.0,
				"%s has quieter, non-repeating variants" % cue)
		var files: Array = manifest[cue]["variants"]
		check(stream != null and stream.streams_count == files.size(), "%s loads every manifest entry" % cue)
		if stream == null:
			continue
		for i in stream.streams_count:
			var take := stream.get_stream(i)
			var filename := take.resource_path.get_file()
			if filename.begins_with("r1_") and (not cue.begins_with("footstep_") or cue == "footstep_grass"):
				var ogg := take as AudioStreamOggVorbis
				check(ogg != null and ogg.get_length() > 0.0 and not ogg.loop and not found.has(filename),
					"Playable, unique Round 1 take: " + filename)
				found[filename] = true
			elif filename.ends_with(".wav"):
				check(take is AudioStreamWAV and files.has(filename), "Shipped cue remains: " + filename)
	check(found.size() == 72, "All 72 approved action takes load")
	var impact_takes := {}
	for bank: String in ["fist", "club", "stone_club", "spear", "cleaver", "arrow", "shield"]:
		for weight: String in ["light", "medium", "heavy"]:
			var fcue := bank + "_impact_" + weight
			var fstream := _sound._get_sfx_stream(fcue) as AudioStreamRandomizer
			check(fstream != null and fstream.streams_count == 4
				and fstream.playback_mode == AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS,
				"%s loads 4 non-repeating OGG impact takes" % fcue)
			if fstream != null:
				for i in fstream.streams_count:
					var ftake := fstream.get_stream(i) as AudioStreamOggVorbis
					if ftake != null and not ftake.loop and ftake.get_length() > 0.0:
						impact_takes[ftake.resource_path] = true
	check(impact_takes.size() == 84, "All 84 approved impact OGGs load uniquely")
	for collision: String in ["voice_booga_d_v3", "voice_uga_b_v2", "voice_uga_d_v2"]:
		check(found.has("r1_minimax_" + collision + ".ogg") and found.has("r1_opencode_" + collision + ".ogg"),
			"Both agent takes survive the duplicate source name " + collision)
	check(_sound._ui_pool.size() == 6 and _sound._sfx_3d_pool.size() == 16 and _sound._voice_pool.size() == 4,
		"Promotions preserve the 6 UI, 16 positional and 4 voice players")


## Create Your Chieftain's Voice A, B and C (CHIEFTAIN_CREATOR.md C3): three take groups cut from the shared
## voice_interact pool with no new audio.
func _verify_chieftain_voice_groups(manifest: Dictionary) -> void:
	var Profile: Script = load("res://scripts/core/chieftain_profile.gd")
	var pool: Array = manifest["voice_interact"]["variants"]
	var seen := {}
	var sizes: Array[int] = []
	for voice_id: String in Profile.VOICES:
		var cue: String = Profile.voice_cue(voice_id)
		var entry: Dictionary = manifest.get(cue, {})
		var files: Array = entry.get("variants", [])
		var stream := _sound._get_sfx_stream(cue) as AudioStreamRandomizer
		var inside := files.all(func(file: String) -> bool: return pool.has(file) and not seen.has(file))
		for file: String in files:
			seen[file] = true
		sizes.append(files.size())
		check(cue == "voice_interact_" + voice_id.to_lower() and inside and stream != null
			and stream.streams_count == files.size() and float(entry.get("gain_db", 1.0)) == 0.0,
			"Voice %s loads %d takes of its own from the shared pool at 0 dB" % [voice_id, files.size()])
	check(sizes == [8, 7, 9] and Profile.voice_cue("") == "voice_interact",
		"Voices A, B and C hold the 8 original, 7 MiniMax and 9 Muse Spark takes; no voice keeps the shared pool")
	var before: int = _sound.get_cue_play_count("voice_interact_c")
	check(_sound.play_voice_preview("voice_interact_c", 1.15) and _sound.get_cue_play_count("voice_interact_c") == before + 1
		and not _sound.play_voice_preview("voice_interact_z", 1.0), "Preview plays a chosen group once and stays silent for an unknown one")


## Owner, 8 Dec: when the Chieftain speaks at negotiation or a food offer, the other party answers a beat later.
func _verify_chieftain_reply_beat() -> void:
	var Profile: Script = load("res://scripts/core/chieftain_profile.gd")
	var speaker := GDScript.new()
	speaker.source_code = "extends Node\nvar voice_id := \"\"\nvar spoken: Array[String] = []\n\nfunc play_voice(cue: String) -> bool:\n\tspoken.append(cue)\n\treturn true\n"
	speaker.reload()
	var chieftain: Node = speaker.new()
	var other: Node = speaker.new()
	root.add_child(chieftain)
	root.add_child(other)
	chieftain.voice_id = "B"
	var delay: float = Profile.chieftain_speaks(chieftain)
	Profile.reply(other, delay)
	check(delay == Profile.REPLY_DELAY and chieftain.spoken == ["voice_interact"] and other.spoken.is_empty(),
		"A Chieftain with a chosen voice speaks first and the reply waits %.1fs" % delay)
	await create_timer(delay * 0.5).timeout
	check(other.spoken.is_empty(), "The reply is still waiting halfway through the beat")
	await create_timer(delay * 0.5 + 0.1).timeout
	check(other.spoken == ["voice_interact"], "The other party answers once after the beat")
	chieftain.voice_id = ""
	chieftain.spoken.clear()
	other.spoken.clear()
	Profile.reply(other, Profile.chieftain_speaks(chieftain))
	check(chieftain.spoken.is_empty() and other.spoken == ["voice_interact"],
		"A leader without a chosen voice stays quiet and the reply comes at once, as before")
	chieftain.queue_free()
	other.queue_free()


func _verify_seasonal_audio() -> void:
	var steps: Script = load("res://scripts/core/terrain_footsteps.gd")
	var mixer: Node = _state.world_node._regional_dressing.ambience
	var checks := [
		[true, 16, "marsh", 3, true, true, 1.0, "wood"],
		[false, 16, "peaks", 3, false, false, 1.0, "shallow_water"],
		[false, 0, "ridge", 1, false, false, 1.0, "stone"],
		[false, 0, "forest", 1, false, true, 1.0, "dirt"],
		[false, 0, "marsh", 0, true, false, 0.0, "mud"],
		[false, 0, "peaks", 3, false, false, 1.0, "snow"],
		[false, 0, "peaks", 3, false, true, 1.0, "snow"],
		[false, 0, "peaks", 3, false, false, 0.0, "stone"],
		[false, 0, "canyon", 3, false, false, 0.0, "stone"],
		[false, 0, "badlands", 3, false, false, 0.0, "dirt"],
		[false, 0, "home", 1, false, false, 0.0, "grass"],
	]
	var surface_takes := {}
	for row: Array in checks:
		var cue := "footstep_" + str(row[7])
		var group := _sound._get_sfx_stream(cue) as AudioStreamRandomizer
		check(steps.cue_for(row[0], row[1], row[2], row[3], row[4], row[5], float(row[6])) == cue
			and group != null, "%s resolves to its playable surface group" % cue)
		if group == null or cue == "footstep_grass":
			continue
		for i in group.streams_count:
			var take := group.get_stream(i) as AudioStreamOggVorbis
			if take != null and not take.loop and take.get_length() > 0.0:
				surface_takes[take.resource_path] = true
	check(surface_takes.size() == 20, "All 20 approved surface takes are unique, playable OGG one-shots")
	var source: Resource = _state.valley_layout.source
	var appearance: Variant = _state.world_node.get("_appearance")
	var nav: RefCounted = _state.get_overhaul_navigation()
	var old_day: int = _state.day_count
	_state.day_count = 13
	_state.world_node._refresh_season()
	var peaks: Dictionary = source.item_by_id(source.regions, "peaks")
	var high_point: Vector2 = peaks["at"]
	var high_ground: Vector3 = nav.ground(Vector3(high_point.x, 0.0, high_point.y))
	var high_coverage: float = appearance.snow_coverage_at(high_point, high_ground.y)
	var boundary_point := Vector2.INF
	for offset: Vector2 in [Vector2(400.0, 0.0), Vector2(500.0, 0.0), Vector2(0.0, 400.0), Vector2(0.0, 500.0), Vector2(-400.0, 0.0)]:
		var candidate: Vector2 = high_point + offset
		if source.region_at(candidate) != "peaks":
			continue
		var candidate_ground: Vector3 = nav.ground(Vector3(candidate.x, 0.0, candidate.y))
		if appearance.snow_coverage_at(candidate, candidate_ground.y) < Appearance.SNOW_VISIBLE_THRESHOLD:
			boundary_point = candidate
			break
	var boundary_coverage := 0.0
	if boundary_point != Vector2.INF:
		var boundary_ground: Vector3 = nav.ground(Vector3(boundary_point.x, 0.0, boundary_point.y))
		boundary_coverage = appearance.snow_coverage_at(boundary_point, boundary_ground.y)
	var snow_mat: ShaderMaterial = _state.world_node.get("_terrain_material")
	check(high_coverage >= Appearance.SNOW_VISIBLE_THRESHOLD and boundary_point != Vector2.INF
		and boundary_coverage < Appearance.SNOW_VISIBLE_THRESHOLD
		and snow_mat.get_shader_parameter("winter_snow_enabled") == true
		and steps.cue_for(false, 0, "peaks", 3, false, false, high_coverage) == "footstep_snow"
		and steps.cue_for(false, 0, "peaks", 3, false, false, boundary_coverage) == "footstep_stone",
		"Winter snow shader and footsteps share the visible highland snowline")
	for region_id: String in ["canyon", "badlands"]:
		var region: Dictionary = source.item_by_id(source.regions, region_id)
		var point: Vector2 = region["at"]
		var ground: Vector3 = nav.ground(Vector3(point.x, 0.0, point.y))
		var coverage: float = appearance.snow_coverage_at(point, ground.y)
		var base_cue := "footstep_stone" if region_id == "canyon" else "footstep_dirt"
		check(coverage < Appearance.SNOW_VISIBLE_THRESHOLD
			and steps.cue_for(false, 0, region_id, 3, false, false, coverage) == base_cue,
			"Winter leaves %s ground visibly bare with its underlying footstep" % region["name"])
	_state.day_count = old_day
	_state.world_node._refresh_season()
	var player: Node = _state.player_controller
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var old_position := leader.global_position
	var deck := StaticBody3D.new()
	deck.collision_layer = 1
	deck.add_to_group("wooden_walk_surface")
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 0.2, 3.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	deck.add_child(collision)
	_state.world_node.add_child(deck)
	deck.global_position = old_position + Vector3.UP * 0.3
	leader.global_position = old_position + Vector3.UP * 0.45
	await frames(12)
	check(leader.is_on_floor() and steps.cue_at(_state, leader) == "footstep_wood",
		"Standing on a real tagged deck prioritizes the deck collider")
	var old_cues: int = _sound.get_cue_play_count("footstep_wood")
	player._footstep_sfx_timer = 0.0
	player._update_footsteps(Vector3.RIGHT * 2.0, false, 0.02)
	check(_sound.get_cue_play_count("footstep_wood") == old_cues + 1,
		"Walking on the deck routes through the live positional footstep pool")
	# A moving body can lose floor contact for a tick on uneven terrain.
	# Simulate the gap without moving the actual leader or the spatial index.
	var probe: Node = player.get_script().new()
	var walker := StepProbeBody.new()
	_state.world_node.add_child(walker)
	walker.global_position = nav.ground(old_position) + Vector3.UP
	probe.leader_unit = walker
	probe._footstep_sfx_timer = 0.20
	probe._update_footsteps(Vector3.RIGHT * 2.0, false, 0.02)
	check(is_equal_approx(probe._footstep_sfx_timer, 0.18), "Airborne tick preserves step cooldown")
	walker.global_position = nav.ground(old_position)
	probe._update_footsteps(Vector3.RIGHT * 2.0, false, 0.02)
	check(is_equal_approx(probe._footstep_sfx_timer, 0.16), "Ground contact does not restart a step")
	probe._footstep_sfx_timer = 0.0
	probe._foot_jumps = 1
	probe._update_footsteps(Vector3.RIGHT * 2.0, false, 0.02)
	check(probe._footstep_sfx_timer == 0.0, "An active jump cannot sound a step near terrain")
	probe._foot_jumps = 0
	walker.is_crouching = true
	probe._update_footsteps(Vector3.RIGHT * 2.0, false, 0.02)
	check(not walker.is_on_floor() and probe._footstep_sfx_timer > 0.5,
		"Sampled ground accepts a crouched stride without a floor collision")
	probe.free()
	_state.world_node.remove_child(walker)
	walker.queue_free()
	_state.world_node.remove_child(deck)
	deck.queue_free()
	leader.global_position = old_position
	player._footstep_sfx_timer = 0.2
	player._update_footsteps(Vector3.ZERO, false, 0.02)
	check(player._footstep_sfx_timer == 0.0, "Idle clears the footstep pulse immediately")
	for i in range(4):
		mixer.update_season(i, false, 0, 2.0)
		var key: String = mixer.SEASONAL[i][0]
		var active: AudioStreamPlayer = mixer.seasonal_players[key]
		check(active.playing and active.stream.loop and mixer.gain(key) < mixer.LEVEL, "Season %d adds a quiet looping bed" % i)
	var home_region: String = mixer.current_region
	mixer.current_region = "peaks"
	mixer.update_season(0, false, 0, 2.0)
	var spring_birds: AudioStreamPlayer = mixer.seasonal_players[mixer.SEASONAL[0][0]]
	var peaks_spring_silent: bool = not spring_birds.playing
	mixer.update_season(3, false, 0, 2.0)
	check(peaks_spring_silent and mixer.seasonal_players[mixer.SEASONAL[3][0]].playing,
		"Crown Peaks keeps only the winter seasonal bed (no spring birds in the snow)")
	mixer.current_region = home_region
	mixer.update_season(3, true, 0, 2.0)
	var blizzard: AudioStreamPlayer = mixer.seasonal_players[mixer.BLIZZARD]
	check(blizzard.playing and blizzard.stream.loop, "Winter Storm starts the separate blizzard bed")
	mixer.update_season(0, true, 0, 2.0)
	check(not blizzard.playing, "Non-winter storms fade out the blizzard bed")
	_prefs.set_value("weather", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Weather")),
		"Zero Weather volume mutes the Weather bus (seasonal and blizzard beds)")
	_prefs.set_value("weather", 0.65)
	_prefs.set_value("ambience", 0.65)


func _verify_regions() -> void:
	var layout: RefCounted = _state.valley_layout
	var mixer: Node = _state.world_node._regional_dressing.ambience
	var points := {}
	for region: Dictionary in layout.source.regions:
		var outline: PackedVector2Array = region["outline"]
		var mid := Vector2.ZERO
		for point: Vector2 in outline:
			mid += point
		mid /= float(outline.size())
		if layout.source.region_at(mid) != region["id"]:
			for i in range(1, outline.size() - 1):
				mid = (outline[0] + outline[i] + outline[i + 1]) / 3.0
				if layout.source.region_at(mid) == region["id"]:
					break
		points[region["id"]] = Vector3(mid.x, 0.0, mid.y)
	var old_time: float = _state.time_of_day
	_state.time_of_day = 10.0
	var bed_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mixer.REGION_BEDS_MANIFEST))
	var total_region_beds := 0
	for region: String in mixer.APPROVED:
		var player: AudioStreamPlayer = mixer.players[region]
		var night_player: AudioStreamPlayer = mixer.night_players.get(region)
		var ogg := player.stream as AudioStreamOggVorbis
		var night_ogg := night_player.stream as AudioStreamOggVorbis if night_player != null else null
		var rentry: Dictionary = bed_manifest.get(region, {}) as Dictionary
		var day_paths: Array = rentry.get("day", [])
		var night_paths: Array = rentry.get("night", [])
		total_region_beds += day_paths.size() + night_paths.size()
		var day_pool: Array = mixer._bed_pools.get(region, [])
		var night_pool: Array = mixer._bed_pools.get(region + ":night", [])
		var day_match := false
		for p: String in day_paths:
			var orig := load(p) as AudioStreamOggVorbis
			if orig != null and ogg != null and ogg.packet_sequence == orig.packet_sequence:
				day_match = true
				break
		var night_match := false
		for p: String in night_paths:
			var norig := load(p) as AudioStreamOggVorbis
			if norig != null and night_ogg != null and night_ogg.packet_sequence == norig.packet_sequence:
				night_match = true
				break
		check(mixer.sources[region] == "approved" and day_match and night_match and ogg.loop
			and player.bus == &"Ambience" and ogg.get_length() > 0.0
			and night_ogg.loop and night_player.bus == &"Ambience"
			and day_pool.size() == day_paths.size() and night_pool.size() == night_paths.size(),
			"%s resolves to %d/%d approved looping day/night OGGs on the Ambience bus" % [region, day_pool.size(), night_pool.size()])
		mixer.update(layout, points[region], 2.0)
		check(mixer.current_region == region and player.playing, "Authored %s region starts its day bed" % region)
	check(total_region_beds == 28, "All 28 approved day+night regional ambience beds are wired in region_beds.json")
	_state.time_of_day = 23.0
	mixer.update(layout, points["home"], 3.0)
	check(mixer.night_players["home"].playing and not mixer.players["home"].playing,
		"Nighttime crossfades home region bed from day to night")
	_state.time_of_day = 10.0
	_prefs.set_value("ambience", 1.0)
	mixer.update(layout, points["home"], 3.0)
	# Locate an actual shared home border along a line toward the forest.
	var inside: Vector3 = points["home"]
	var outside: Vector3 = points["forest"]
	for i in range(16):
		var mid := inside.lerp(outside, 0.5)
		if layout.source.region_at(Vector2(mid.x, mid.z)) == "home":
			inside = mid
		else:
			outside = mid
	var after := outside.move_toward(points["forest"], 4.0)
	var neighbor: String = layout.source.region_at(Vector2(after.x, after.z))
	mixer.update(layout, after, 0.2)
	check(neighbor != "" and neighbor != "home" and mixer.current_region == neighbor
		and mixer.gain("home") > 0.0 and mixer.gain("home") < mixer.LEVEL and mixer.gain(neighbor) > 0.0,
		"Crossing a real border fades the outgoing bed while the neighboring bed rises")
	if neighbor != "" and neighbor != "home":
		_prefs.set_value("ambience", 0.3)
		mixer.update(layout, after, 3.0)
		check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambience")), linear_to_db(0.3))
			and not mixer.players["home"].playing,
			"Ambience slider reduces the Ambience bus volume and the outgoing player stops")
		_prefs.set_value("ambience", 0.0)
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")), "Zero Ambience mutes the Ambience bus")
	_prefs.set_value("ambience", 0.65)
	_state.time_of_day = old_time


func _verify_soundtrack_routing_and_fists() -> void:
	var layout: RefCounted = _state.valley_layout
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var mixer: Node = _state.world_node._regional_dressing.ambience
	var old_pos := leader.global_position
	var old_time: float = _state.time_of_day
	_state.time_of_day = 10.0

	# Verify stable regional IDs and region border hysteresis (no flicker < 3.0s; clean switch >= 3.0s).
	var region_points := {}
	for region: Dictionary in layout.source.regions:
		var outline: PackedVector2Array = region["outline"]
		var mid := Vector2.ZERO
		for pt: Vector2 in outline:
			mid += pt
		mid /= float(outline.size())
		if layout.source.region_at(mid) != region["id"]:
			for i in range(1, outline.size() - 1):
				mid = (outline[0] + outline[i] + outline[i + 1]) / 3.0
				if layout.source.region_at(mid) == region["id"]:
					break
		region_points[region["id"]] = Vector3(mid.x, 0.0, mid.y)

	_state._sync_campaign_music(0.0, 0.0)
	check(_sound.get_active_music_state() == "PEACE_DAY", "At camp during day stays on PEACE_DAY before leaving radius")

	# Step into forest outside 90m camp radius: brief dip (<3s) must NOT switch; sustained (>=3s) switches to EXPLORE_FOREST.
	leader.global_position = region_points["forest"]
	_state._sync_campaign_music(-1.0, 1.0)
	_state._sync_campaign_music(-1.0, 1.5)
	check(_sound.get_active_music_state() == "PEACE_DAY", "Brief crossing into forest (<3s) holds PEACE_DAY without flicker")
	var t0 := Time.get_ticks_usec()
	_state._sync_campaign_music(-1.0, 1.6)
	var switch_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	check(_sound.get_active_music_state() == "EXPLORE_FOREST" and switch_ms < 15.0,
		"Sustained crossing switches to EXPLORE_FOREST with no first-use hitch (%.2f ms)" % switch_ms)

	# Verify all 8 stable regional music IDs resolve to preloaded states (no pending Eden/Galeolee/Wadis files wired).
	for rid: String in ["forest", "ridge", "marsh", "peaks", "badlands", "home", "shore", "canyon"]:
		var expected_state: String = _state.music_state_for_region(rid)
		check(_sound.has_music_state(expected_state), "Stable regional music state registered: %s -> %s" % [rid, expected_state])
		var pool: Array = _sound._music_pools.get(expected_state, [])
		for s: AudioStream in pool:
			var spath := str(s.resource_path)
			check("opening_region" not in spath and "galeolee" not in spath and "wadis" not in spath,
				"Pending soundtrack track is NOT wired in %s (%s)" % [expected_state, spath.get_file()])

	# Verify Cave priority and zero double-ambience during cave state.
	var t_cave := Time.get_ticks_usec()
	var cave_ok: bool = _sound.set_music_state("CAVE", 0.2)
	var cave_ms := float(Time.get_ticks_usec() - t_cave) / 1000.0
	check(cave_ok and _sound.get_active_music_state() == "CAVE" and cave_ms < 15.0,
		"CAVE state switches cleanly without first-use hitch (%.2f ms)" % cave_ms)
	mixer.set_cave_active(true)
	mixer.update(layout, region_points["forest"], 3.0)
	check(mixer.gain("forest") <= 0.001 and not mixer.players["forest"].playing,
		"Entering cave silences exterior region ambience (no double ambience)")
	mixer.set_cave_active(false)

	# Verify Combat priority + ambience ducking without mutating Ambience bus slider.
	var amb_idx := AudioServer.get_bus_index(&"Ambience")
	var bus_db_before := AudioServer.get_bus_volume_db(amb_idx)
	_state.notify_combat_audio(6.0)
	check(_sound.get_active_music_state() == "COMBAT", "Combat overrides exterior/cave state immediately")
	mixer.update(layout, region_points["forest"], 2.0)
	check(mixer._combat_duck < 0.85 and is_equal_approx(AudioServer.get_bus_volume_db(amb_idx), bus_db_before),
		"Combat ducks outdoor ambience smoothly without mutating Ambience bus slider")
	_state._combat_music_timer = 0.0
	mixer.update(layout, region_points["forest"], 2.0)
	check(is_equal_approx(mixer._combat_duck, 1.0), "Exiting combat restores full ambience gain")

	# Verify Festival & Mount states exist and load.
	var old_fest: String = str(_state.festival_state.get("active_festival_id", ""))
	_state.festival_state["active_festival_id"] = "SPRING_PLANTING"
	check(_state._desired_campaign_music_state() == "FESTIVAL", "Active festival prioritizes FESTIVAL music state")
	_state.festival_state["active_festival_id"] = old_fest

	# Verify weather pool alternates loaded.
	check(_sound._rain_streams.size() == 2 and _sound._storm_streams.size() == 2,
		"Weather pools load both approved rain and heavy rain takes")

	# Restore leader at home camp and settle back to PEACE_DAY.
	leader.global_position = old_pos
	_state.time_of_day = old_time
	_state._sync_campaign_music(0.0, 0.0)
	check(_sound.get_active_music_state() == "PEACE_DAY", "Returning to camp restores PEACE_DAY")

	# Verify weighted unarmed fist impacts (light/medium/heavy) fire ONLY on actual contact, never duplicated with club_smash/melee_hit.
	var dummy: Node = _state.faction_controllers[1].spawn_colonist(_home(Vector3(14, 0, 12)),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	dummy.set_physics_process(false)
	dummy.equip_loadout("UNARMED", "NONE")
	dummy.max_hp = 500.0
	dummy.hp = 500.0
	var UnitCombatAI: Script = load("res://scripts/entities/unit_combat_ai.gd")
	var base_unarmed: Dictionary = GameData.WEAPON_DEFS["UNARMED"]
	var bands := [
		[WeaponGeometry.StrengthBand.LIGHT, "fist_impact_light", false, 8.0],
		[WeaponGeometry.StrengthBand.BRISK, "fist_impact_medium", false, 16.0],
		[WeaponGeometry.StrengthBand.HEAVY, "fist_impact_heavy", true, 30.0],
	]
	for row: Array in bands:
		OS.delay_msec(80)
		_sound.reset_telemetry()
		var w := base_unarmed.duplicate()
		w["strength_band"] = int(row[0])
		var expected_cue := str(row[1])
		var t_hit := Time.get_ticks_usec()
		UnitCombatAI.apply_melee_damage(leader, dummy, float(row[3]), 0, w, bool(row[2]), 0.0, {"point": dummy.global_position + Vector3.UP})
		var hit_ms := float(Time.get_ticks_usec() - t_hit) / 1000.0
		check(_sound.get_cue_play_count(expected_cue) == 1
			and _sound.get_cue_play_count("melee_hit") == 0
			and _sound.get_cue_play_count("club_smash") == 0
			and hit_ms < 15.0,
			"Unarmed %s contact plays %s once without melee_hit/club_smash duplicate (%.2f ms)" % [expected_cue, expected_cue, hit_ms])
	var weapons := {"CRUDE_CLUB": "club", "WOODEN_CLUB": "club", "STONE_CLUB": "stone_club",
		"WAR_CLUB": "stone_club", "STONE_SPEAR": "spear", "FLINT_CLEAVER": "cleaver", "HUNTING_BOW": "arrow"}
	for id: String in weapons:
		for sample: Array in bands:
			OS.delay_msec(80)
			_sound.reset_telemetry()
			dummy.hp = dummy.max_hp
			var weapon: Dictionary = GameData.WEAPON_DEFS[id].duplicate()
			weapon["strength_band"] = int(sample[0])
			var expected := str(sample[1]).replace("fist", weapons[id])
			if id == "HUNTING_BOW":
				dummy.take_damage(float(sample[3]), leader, 0, weapon)
			else:
				UnitCombatAI.apply_melee_damage(leader, dummy, float(sample[3]), 0, weapon, bool(sample[2]), 0.0)
			check(_sound.get_cue_play_count(expected) == 1 and _sound.get_cue_play_count("melee_hit") == 0
				and _sound.get_cue_play_count("club_smash") == 0, "%s plays only %s" % [id, expected])
	# Verify no fist impact plays on a dodged/missed strike.
	OS.delay_msec(80)
	_sound.reset_telemetry()
	dummy._npc_roll_remaining = UnitCombatAI.Mobility.ROLL_DURATION
	var w_miss := base_unarmed.duplicate()
	w_miss["strength_band"] = WeaponGeometry.StrengthBand.HEAVY
	UnitCombatAI.apply_melee_damage(leader, dummy, 30.0, 0, w_miss, true, 0.0, {"point": dummy.global_position + Vector3.UP})
	dummy._npc_roll_remaining = 0.0
	check(_sound.get_cue_play_count("fist_impact_light") == 0
		and _sound.get_cue_play_count("fist_impact_medium") == 0
		and _sound.get_cue_play_count("fist_impact_heavy") == 0
		and _sound.get_cue_play_count("club_smash") == 0,
		"Dodged/missed unarmed strike plays zero impact SFX")
	dummy.get_parent().remove_child(dummy)
	dummy.queue_free()
	_state._combat_music_timer = 0.0
	_state._sync_campaign_music(0.0, 0.0)


func _verify_squad_acknowledgement() -> void:
	var ctrl: Node = _state.faction_controllers[0]
	var leader: Node3D = _state.get_faction_leader(0)
	var squad: Array[Node] = []
	for i in range(8):
		var unit: Node = ctrl.spawn_colonist(leader.global_position + Vector3(2.0 + i * 0.35, 0, 0),
			GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
		squad.append(unit)
	_sound.stop_voices()
	_sound.reset_telemetry()
	_state.combat_command_system.issue_order(GameData.SquadOrder.FOLLOW, leader.global_position)
	_state.combat_command_system.issue_order(GameData.SquadOrder.FOLLOW, leader.global_position)
	check(_sound.get_cue_play_count("voice_interact") == 1
		and _sound._voice_pool.filter(func(player): return player.playing).size() == 1,
		"Eight warriors respond with one voice across rapid squad order presses")
	for unit: Node in squad:
		unit.get_parent().remove_child(unit)
		unit.queue_free()


func _verify_voices(use_test_tones: bool) -> void:
	var legacy: AudioStream = _sound._get_sfx_stream("sling_whiz")
	if use_test_tones:
		check(VoiceTestTones.install(_sound), "Load both voice cue groups from the test-tone manifest")
	var interaction := _sound._get_sfx_stream("voice_interact") as AudioStreamRandomizer
	var grunt := _sound._get_sfx_stream("voice_hit") as AudioStreamRandomizer
	check(interaction != null and grunt != null and interaction.playback_mode == AudioStreamRandomizer.PLAYBACK_RANDOM
		and grunt.playback_mode == AudioStreamRandomizer.PLAYBACK_RANDOM
		and interaction.random_pitch == 1.0 and grunt.random_pitch == 1.0,
		"The manifest registers local voice takes in random mode with fixed group pitch")
	if _failed:
		return
	if use_test_tones:
		check(interaction.streams_count == 6 and grunt.streams_count == 4, "Both voice groups contain every generated tone")
	else:
		check(_has_approved_voice_takes(interaction, APPROVED_VOICE_TAKES["voice_interact"]),
			"The production manifest loads all eight approved uga and booga WAVs")
		check(_has_approved_voice_takes(grunt, APPROVED_VOICE_TAKES["voice_hit"]),
			"The production manifest loads all five approved grunt WAVs")
	var interaction_gain := 6.0 if use_test_tones else 0.0
	var grunt_gain := -12.0 if use_test_tones else 0.0
	check(_sound._get_sfx_stream("sling_whiz") == legacy and legacy is AudioStreamOggVorbis
		and not _sound.play_ui_sfx("o13_missing_test_cue"), "Single-file fallback and silent missing cues still work")

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(17394)
	check(_state.start_new_campaign("Enoch", "Voice Review", GameData.Lineage.CRAG_BORN), "Start the voice review campaign")
	var pc: Node = _state.player_controller
	var hud: Node = _state.hud_controller
	var leader: Node = _state.get_faction_leader(0)
	pc.set_physics_process(false)
	var origin := _home(Vector3(18, 0, 8))
	_place_voice_unit(leader, origin)
	pc.camera_pivot.global_position = origin + Vector3.UP * 1.4
	pc._update_camera(0.0)
	for unit in _state.units_container.get_children():
		unit.set_physics_process(false)

	var wanderers: Array = _state.get_faction_units(-1)
	check(wanderers.size() >= 3, "Three roaming ferals are available for interaction voice test")
	if wanderers.size() < 3:
		return
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["level"] = 2
	_state.factions[0]["resources"]["food"] = 50.0
	_place_voice_unit(wanderers[0], origin + Vector3(0, 0, -2))
	_place_voice_unit(wanderers[1], origin + Vector3(-3, 0, -3))
	_place_voice_unit(wanderers[2], origin + Vector3(3, 0, -4))
	await physics_frame
	var began := Time.get_ticks_msec()
	key_press(KEY_E)
	var nearest: Node = wanderers[0]
	var voice := _playing_voice(interaction, nearest.get_voice_position())
	check(_sound.get_cue_play_count("voice_interact") == 1
		and voice != null and voice.bus == &"SFX" and voice.volume_db == interaction_gain,
		"E offers food to the nearest feral, and its head plays one SFX voice at %+.0f dB" % interaction_gain)
	if nearest.faction_id != 0:
		_state.recruit_wanderer(nearest)
	_state.recruit_wanderer(wanderers[1])
	_state.recruit_wanderer(wanderers[2])
	check(nearest._next_interaction_voice_ms - 1500 >= began
		and nearest._next_interaction_voice_ms - 1500 <= Time.get_ticks_msec(),
		"A played interaction sets a 1.5-second cooldown on that unit")
	await frames(2)
	await _inspect_at(pc, pc.camera.unproject_position(nearest.global_position))
	check(hud._inspector_panel._inspected_unit == nearest and _sound.get_cue_play_count("voice_interact") == 1,
		"Third-person inspection opens the Inspector while the same unit's voice is throttled")
	hud._inspector_panel.close()

	var other: Node = wanderers[1]
	await _inspect_at(pc, pc.camera.unproject_position(other.global_position))
	check(hud._inspector_panel._inspected_unit == other and _playing_voice(interaction, other.get_voice_position()) != null
		and _sound.get_cue_play_count("voice_interact") == 2,
		"Third-person inspection plays an independent voice from the inspected unit")
	hud._inspector_panel.close()
	key_press(KEY_Z)
	await physics_frame
	pc.camera.look_at(wanderers[2].global_position + Vector3.UP)
	await _inspect_at(pc, root.get_visible_rect().size * 0.5)
	check(pc.is_first_person and hud._inspector_panel._inspected_unit == wanderers[2]
		and _playing_voice(interaction, wanderers[2].get_voice_position()) != null,
		"First-person inspection opens the aimed ally's Inspector and plays their voice")
	hud._inspector_panel.close()
	key_press(KEY_Z)

	_sound.stop_voices()
	nearest.enter_wounded_state()
	nearest._next_interaction_voice_ms = Time.get_ticks_msec()
	key_press(KEY_E)
	check(nearest._field_aid_applied and _playing_voice(interaction, nearest.get_voice_position()) != null,
		"E applies field aid and plays the wounded unit's voice after cooldown")
	var before_rescue: Vector3 = nearest.get_voice_position()
	nearest._next_interaction_voice_ms = Time.get_ticks_msec()
	_sound.stop_voices()
	_state.faction_controllers[0].spawn_building("SHAMAN_SHACK", origin + Vector3(16, 0, 0))
	key_press(KEY_E)
	check(nearest.is_healing_in_shack and _playing_voice(interaction, before_rescue) != null,
		"E sends the wounded unit to a shack with a voice at the rescue site")
	var wounded: Node = _state.faction_controllers[0].spawn_colonist(origin + Vector3(-2, 0, -1),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	wounded.set_physics_process(false)
	wounded.enter_wounded_state()
	await _inspect_at(pc, pc.camera.unproject_position(wounded.global_position))
	_sound.stop_voices()
	wounded._next_interaction_voice_ms = Time.get_ticks_msec()
	before_rescue = wounded.get_voice_position()
	press(hud._inspector_panel, "Send to Shaman Shack")
	check(wounded.is_healing_in_shack and _playing_voice(interaction, before_rescue) != null,
		"The Inspector rescue button plays the wounded voice at the same point in the rescue")
	hud._inspector_panel.close()

	var rival: Node = _state.get_faction_leader(1)
	var rival_home: Vector3 = rival.global_position
	_place_voice_unit(rival, origin + Vector3(3, 0, 0))
	key_press(KEY_E)
	check(hud._active_tab == "DIPLOMACY" and _playing_voice(interaction, rival.get_voice_position()) != null,
		"E opens negotiation and plays the rival leader's voice")
	hud.close_drawer()
	_place_voice_unit(rival, rival_home)

	_sound.stop_voices()
	other.play_voice("voice_interact")
	began = Time.get_ticks_msec()
	other.take_damage(4.0, null, 5)
	voice = _playing_voice(grunt, other.get_voice_position())
	check(other.hp < other.max_hp and voice != null and voice.volume_db == grunt_gain
		and is_equal_approx(voice.pitch_scale, other.get_voice_pitch()),
		"A surviving unit can grunt during its interaction cooldown at %+.0f dB and its own pitch" % grunt_gain)
	check(other._next_hit_voice_ms - 600 >= began and other._next_hit_voice_ms - 600 <= Time.get_ticks_msec(),
		"A played grunt sets a 0.6-second cooldown")
	other.take_damage(4.0, null, 5)
	check(_sound.get_cue_play_count("voice_hit") == 1, "Rapid damage to one unit does not stack grunts")
	other._next_hit_voice_ms = Time.get_ticks_msec()
	other.take_damage(4.0, null, 5)
	check(_sound.get_cue_play_count("voice_hit") == 2, "Grunts resume when the hit cooldown expires")
	_prefs.set_value("sfx", 0.0)
	leader.take_damage(4.0, null, 5)
	check(_sound.get_cue_play_count("voice_hit") == 2, "The SFX slider at zero mutes voices")
	_prefs.set_value("sfx", 1.0)
	leader.take_damage(4.0, null, 5)
	check(_playing_voice(grunt, leader.get_voice_position()) != null, "The Chieftain grunts on a surviving hit")

	_sound.stop_voices()
	var hit_count: int = _sound.get_cue_play_count("voice_hit")
	wanderers[2].take_damage(9999.0, null, 5)
	var boar: Node = _state.world_node._spawn_animal("BOAR", origin + Vector3(6, 0, 0))
	boar.take_damage(4.0, leader, 0)
	check(wanderers[2].is_dead and boar.hp < boar.max_hp and _sound.get_cue_play_count("voice_hit") == hit_count,
		"A lethal human hit and a surviving wildlife hit play no grunt")

	_verify_voice_pitch_profiles(origin)
	var pitch: float = other.get_voice_pitch()
	var unit_id: int = other.unit_id
	other._next_hit_voice_ms = Time.get_ticks_msec()
	other.take_damage(4.0, null, 5)
	check(_playing_voice(grunt, other.get_voice_position()) != null, "A voice is playing before saving")
	var path := "user://voice-review.json"
	check(_state.save_game(path) and _state.load_game(path), "Save and reload the voice review campaign")
	check(_sound._voice_pool.all(func(player): return not player.playing), "Reload stops voices from the replaced units")
	var restored: Node
	for unit in _state.get_faction_units(0):
		if unit.unit_id == unit_id:
			restored = unit
			break
	DirAccess.remove_absolute(path)
	check(restored != null and is_equal_approx(restored.get_voice_pitch(), pitch), "The same unit keeps its pitch on reload")
	if restored != null:
		restored.take_damage(4.0, null, 5)
		voice = _playing_voice(grunt, restored.get_voice_position())
		check(voice != null and is_equal_approx(voice.pitch_scale, pitch), "Reloaded playback uses the same pitch with a fresh cooldown")
	await _verify_knockout_voice(origin, grunt)
	await _verify_battle_voices(origin, grunt)
	_state.end_campaign()
	check(_sound._voice_pool.all(func(player): return not player.playing), "Ending the campaign stops all active voices")
	root.remove_child(main)
	main.queue_free()
	await frames(2)


func _inspect_at(player: Node, position: Vector2) -> void:
	if player._layout_a:
		click_at(position)
		return
	if not player.is_first_person:
		root.warp_mouse(position)
		await process_frame
	key_press(_prefs.get_keybind("inspect"))


func _has_approved_voice_takes(group: AudioStreamRandomizer, filenames: Array) -> bool:
	var remaining := filenames.duplicate()
	for i in range(group.streams_count):
		var take: AudioStream = group.get_stream(i)
		if take is AudioStreamOggVorbis:
			continue
		var wav := take as AudioStreamWAV
		if wav == null or wav.resource_path.get_base_dir() != _sound.SFX_DIRECTORY:
			return false
		var filename := wav.resource_path.get_file()
		if not remaining.has(filename) or wav.get_length() <= 0.0 or wav.get_length() >= 1.0:
			return false
		remaining.erase(filename)
	return remaining.is_empty()


func _home(offset: Vector3) -> Vector3:
	return _state.ground_for_overhaul(_state.valley_layout.camp_position(0) + offset)


func _place_voice_unit(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	_state.spatial_index.update_unit(unit)


func _playing_voice(stream: AudioStream, point: Vector3) -> AudioStreamPlayer3D:
	for voice in _sound._voice_pool:
		if voice.playing and voice.stream == stream and voice.global_position.is_equal_approx(point):
			return voice
	return null


func _verify_voice_pitch_profiles(origin: Vector3) -> void:
	var faction: Node = _state.faction_controllers[0]
	var point := origin + Vector3(10, 0, -10)
	var man: Node = faction.spawn_colonist(point, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	var woman: Node = faction.spawn_colonist(point, GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FORAGER)
	var child: Node = faction.spawn_colonist(point, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER, false, true)
	var goliath: Node = faction.spawn_colonist(point, GameData.Lineage.GOLIATH, GameData.Gender.MALE, GameData.Role.FORAGER)
	var swift_kin: Node = faction.spawn_colonist(point, GameData.Lineage.SWIFT_KIN, GameData.Gender.MALE, GameData.Role.FORAGER)
	check(absf(man.get_voice_pitch() - 0.9) < 0.04 and absf(woman.get_voice_pitch() - 1.15) < 0.047
		and absf(child.get_voice_pitch() - 1.4) < 0.057 and goliath.get_voice_pitch() < man.get_voice_pitch()
		and swift_kin.get_voice_pitch() > man.get_voice_pitch(), "Voice pitch follows age, gender and lineage")
	for unit in [man, woman, child, goliath, swift_kin]:
		unit.queue_free()


func _verify_knockout_voice(origin: Vector3, grunt: AudioStream) -> void:
	_sound.stop_voices()
	var leader: Node = _state.get_faction_leader(0)
	var pc: Node = _state.player_controller
	_state.faction_controllers[0].spawn_building("GRAND_ARENA", origin)
	check(_state.start_arena_bout(ArenaRules.MODE_CHIEFTAIN, 1, []), "Start an Arena Trial for the voice check")
	if not _state.is_arena_bout_active():
		return
	pc.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4
	pc._update_camera(0.0)
	var opponent: Node = _state.arena_bout["opponent_nodes"][0]
	var impact_point: Vector3 = leader.get_voice_position()
	leader.take_damage(9999.0, opponent, -1)
	check(not leader.is_dead and leader.is_out_of_commission() and _playing_voice(grunt, impact_point) != null,
		"Arena knockout plays a living Chieftain's grunt at the impact site")
	await frames(3)


func _verify_battle_voices(origin: Vector3, grunt: AudioStream) -> void:
	var pc: Node = _state.player_controller
	var center := origin + Vector3(30, 0, 0)
	pc.camera_pivot.global_position = center + Vector3.UP * 1.4
	pc.target_cam_distance = 42.0
	pc.cam_distance = 42.0
	pc._update_camera(0.0)
	var fighters: Array[Node3D] = []
	for i in range(60):
		var point := center + Vector3(2.0 * (i % 2) - 1.0, 0.0, -3.0 + float(i / 2) * 0.6)
		var fighter: Node3D = _state.faction_controllers[i % 2].spawn_colonist(point,
			GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
		fighter.set_physics_process(false)
		fighters.append(fighter)
	var player_warrior: Node = fighters[0]
	var rival_warrior: Node = fighters[1]
	_sound.stop_voices()
	_sound.reset_telemetry()
	var distant: Node = _state.faction_controllers[1].spawn_colonist(center + Vector3(0, 0, 26),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	distant.take_damage(4.0, fighters[0], 0)
	check(distant.hp < distant.max_hp and _sound.get_cue_play_count("voice_hit") == 0
		and pc.camera.global_position.distance_to(distant.global_position) < _sound.COMMAND_CUE_DISTANCE,
		"Command zoom suppresses grunts beyond 25 m from its focus, inside the camera's audio range")
	var listener: Vector3 = pc.camera.global_position
	fighters.sort_custom(func(a, b): return listener.distance_squared_to(a.get_voice_position()) < listener.distance_squared_to(b.get_voice_position()))
	# Fill the pool, offer a crowd of farther lines, then offer the nearest line.
	for i in range(1, fighters.size()):
		var attacker := rival_warrior if fighters[i].faction_id == 0 else player_warrior
		fighters[i].take_damage(4.0, attacker, attacker.faction_id)
	check(_sound.get_cue_play_count("voice_hit") == 4, "A 30-versus-30 hit burst fills four slots and drops farther grunts")
	var attacker := rival_warrior if fighters[0].faction_id == 0 else player_warrior
	fighters[0].take_damage(4.0, attacker, attacker.faction_id)
	check(_sound._voice_pool.filter(func(player): return player.playing).size() == 4
		and _sound.get_cue_play_count("voice_hit") == 5
		and fighters.slice(0, 4).all(func(unit): return _playing_voice(grunt, unit.get_voice_position()) != null),
		"The nearest line replaces the farthest one and four voices remain")
	await frames(2)


func _verify_combat_cues() -> void:
	var output_dir := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			output_dir = argument.trim_prefix("--out-dir=")
	if not output_dir.is_empty():
		check(output_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(output_dir) == OK,
			"Use a writable absolute capture directory")
		if _failed:
			return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_combat_vfx = load("res://scripts/core/combat_vfx.gd") as GDScript
	seed(17394)
	check(_state.start_new_campaign("Enoch", "Combat Review", GameData.Lineage.CRAG_BORN), "Start the combat review campaign")
	_state.colony_simulation.auto_hysteresis = false
	var center := _home(Vector3(20, 0, -6))
	for faction in range(4):
		for other in range(faction):
			_state.set_diplomatic_state(faction, other, GameData.DiplomaticState.AT_WAR)
	var archer := _combat_warrior(0, center + Vector3(-5.0, 0.0, 2.0), GameData.WarriorClass.ARCHER)
	var brute := _combat_warrior(1, center + Vector3(3.6, 0.0, 1.7), GameData.WarriorClass.BRUTE)
	var javelineer := _combat_warrior(2, center + Vector3(-1.0, 0.0, 2.6), GameData.WarriorClass.JAVELINEER)
	var defender := _combat_warrior(3, center + Vector3(3.6, 0.0, 0.88), GameData.WarriorClass.SPEARMAN)
	var ranged_target := _combat_warrior(3, center + Vector3(-3.9, 0.0, -4.8), GameData.WarriorClass.SPEARMAN)
	brute.equip_loadout("WAR_CLUB", "NONE")
	defender.equip_loadout("UNARMED", "NONE")
	Harness.steady_reaction_target(defender, 3000.0)
	var target_hp: float = defender.max_hp
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.make_current()
	_prefs.set_value("reduced_motion", false)
	var pool: MultiMeshInstance3D
	for distance: float in [13.0, 42.0]:
		var view := "near" if distance < 20.0 else "command"
		camera.global_position = center + Vector3(0, 0.80, 0.60) * distance
		camera.look_at(center + Vector3.UP)
		await frames(2)
		_combat_vfx.clear_combat_cues(_state.world_node)
		_sound.reset_telemetry()
		defender.hp = target_hp
		archer._face_point(ranged_target.global_position)
		javelineer._face_point(ranged_target.global_position)
		brute._face_point(defender.global_position)
		await _wait_for_melee_cue(brute, defender)
		# Release together at contact so neither short-lived cue expires during windup.
		archer._execute_attack_on(ranged_target)
		javelineer._execute_attack_on(ranged_target)
		pool = _state.world_node.get_node_or_null("CombatCues") as MultiMeshInstance3D
		check(_cue_count(pool, _combat_vfx.Cue.BOW) == 1 and _cue_count(pool, _combat_vfx.Cue.JAVELIN) == 1,
			"Bow and javelin each produce their own visible release at %s zoom" % view)
		check(_cue_count(pool, _combat_vfx.Cue.HEAVY_IMPACT) == 1 and defender.hp < target_hp,
			"A landed Club Brute hit marks the target at %s zoom" % view)
		check(_sound.get_cue_play_count("bow_release") == 1 and _sound.get_cue_play_count("javelin_throw") == 1
			and _sound.get_cue_play_count("stone_club_impact_heavy") == 1
			and _sound.get_cue_play_count("club_smash") == 0, "All three positional cues play at %s zoom" % view)
		await RenderingServer.frame_post_draw
		if not output_dir.is_empty():
			var png := output_dir.path_join("combat-%s.png" % view)
			check(root.get_texture().get_image().save_png(png) == OK, "Capture the %s battle cues" % view)

	if pool != null:
		_verify_command_audio_range(camera)
		_prefs.set_value("reduced_motion", true)
		_combat_vfx.clear_combat_cues(_state.world_node)
		defender.hp = target_hp
		await _wait_for_melee_cue(brute, defender)
		check(_cue_count(pool, _combat_vfx.Cue.HEAVY_IMPACT) == 1, "Reduced Motion keeps the heavy-hit cue")
		check(_cue_uses_reduced_motion(pool), "The cue shader receives the static Reduced Motion setting")
		for i in range(20):
			_combat_vfx.spawn_ranged_release(archer.global_position + Vector3.UP, Vector3.FORWARD, "ARROW")
		check(pool.multimesh.instance_count == 12 and _cue_count(pool, _combat_vfx.Cue.BOW) == 4
			and _cue_count(pool, _combat_vfx.Cue.HEAVY_IMPACT) == 1, "Ranged bursts stay bounded and retain the heavy hit")
		await frames(22)
		check(not pool.visible, "Combat cues expire and hide the pool")

		_state.begin_truce(1, 3)
		defender.hp = target_hp
		await _wait_for_melee_cue(brute, defender)
		check(_cue_count(pool, _combat_vfx.Cue.HEAVY_IMPACT) == 0 and is_equal_approx(defender.hp, target_hp),
			"A truce prevents both damage and the heavy-hit cue")
		camera.look_at(camera.global_position + Vector3.BACK)
		var projectiles_before: int = _state.projectiles_container.get_child_count()
		archer._execute_attack_on(ranged_target)
		check(_cue_count(pool, _combat_vfx.Cue.BOW) == 0 and _state.projectiles_container.get_child_count() == projectiles_before + 1,
			"Off-camera bow fire creates its normal projectile")
		await _verify_player_combat_cues(pool, center, defender)

	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await frames(3)


func _wait_for_throw(player: Node) -> void:
	for i in 60:
		await physics_frame
		if not player.is_javelin_held():
			break


func _wait_for_melee_cue(attacker: Node, defender: Node) -> void:
	attacker.clear_combat_target()
	defender.knocked_down = false
	var combat_ai := load("res://scripts/entities/unit_combat_ai.gd") as GDScript
	combat_ai.execute_attack_on(attacker, defender, "OVERHEAD")
	var swing: RefCounted = attacker._npc_melee_swing
	if swing == null:
		return
	attacker.set_physics_process(true)
	for i in 45:
		if attacker._npc_melee_swing == null or swing._connected:
			break
		await physics_frame
	attacker.set_physics_process(false)


func _verify_player_combat_cues(pool: MultiMeshInstance3D, center: Vector3, defender: Node) -> void:
	var player: Node = _state.player_controller
	var leader: Node = _state.get_faction_leader(0)
	player.set_physics_process(false)
	leader.global_position = center + Vector3(3.6, 0.0, 2.1)
	_state.spatial_index.update_unit(leader)
	player.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4
	player.camera.make_current()
	player._update_camera(1.0 / 60.0)
	await frames(2)
	var aim: Vector2 = player.camera.unproject_position(defender.global_position)
	leader.equip_loadout("HUNTING_BOW")
	_sound.reset_telemetry()
	click_at(aim)
	player._update_hunting_bow(0.25)
	check(_cue_count(pool, _combat_vfx.Cue.BOW) == 1 and _sound.get_cue_play_count("bow_release") == 1,
		"Leader LMB fires an equipped bow with its release cue")
	leader.equip_loadout("BARBED_JAVELIN")
	player.set_physics_process(true)
	key_press(KEY_F)
	await _wait_for_throw(player)
	check(_cue_count(pool, _combat_vfx.Cue.JAVELIN) == 1 and _sound.get_cue_play_count("javelin_throw") == 1,
		"Leader F throws with its own release cue")
	for i in 60:
		if player._javelin_time <= 0.0:
			break
		await physics_frame
	player._javelin_cd = 0.0
	_combat_vfx.clear_combat_cues(_state.world_node)
	_sound.reset_telemetry()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.position = aim
		event.global_position = aim
		event.pressed = pressed
		root.push_input(event, true)
	await _wait_for_throw(player)
	var legacy_javelin: int = int(player._layout_a)
	check(_cue_count(pool, _combat_vfx.Cue.JAVELIN) == legacy_javelin and _sound.get_cue_play_count("javelin_throw") == legacy_javelin,
		"Right-click throws only with the layout A comparison binding")
	for projectile in _state.projectiles_container.get_children():
		projectile.queue_free()
	await frames(1)
	_combat_vfx.clear_combat_cues(_state.world_node)

	_state.begin_truce(0, 1)
	leader._stagger_remaining = 0.0
	leader.combat_wounds.clear()
	player.reset_cooldowns()
	leader.equip_loadout("OBSIDIAN_CLEAVER", "NONE")
	# The heavy cue depends on impact momentum. Use a trained two-handed fighter.
	leader.unit_level = 10
	player.k1j_enabled = true
	defender.equip_loadout("UNARMED", "NONE")
	# Stage the standalone hit away from the NPC fighters used for the previous cues.
	_place_voice_unit(leader, _home(Vector3(46.0, 0.0, 31.0)))
	Harness.steady_reaction_target(defender, 3000.0)
	var gap := float(WeaponGeometry.spec_for("OBSIDIAN_CLEAVER").tip_ahead_m) + 0.25
	_place_voice_unit(defender, leader.global_position + Vector3.FORWARD * gap)
	player.set_first_person(true)
	player.cam_yaw = 0.0
	player.fp_pitch = 0.0
	player.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4
	player._update_camera(0.0)
	await frames(20)
	var previous_hp: float = defender.hp
	Harness.arm(self, true)
	Harness.arm(self, true, MOUSE_BUTTON_LEFT)
	await frames(6)
	Harness.drag_arm(self, Vector2(55, 0))
	await frames(30)
	for i in 36:
		if i < 2:
			Harness.drag_arm(self, Vector2(-103, 12))
		await physics_frame
		if defender.hp < previous_hp:
			break
	Harness.arm(self, false, MOUSE_BUTTON_LEFT)
	Harness.arm(self, false)
	player.set_physics_process(false)
	var impacts := _cue_count(pool, _combat_vfx.Cue.HEAVY_IMPACT)
	if not (defender.hp < previous_hp and impacts == 1):
		print("Cleaver band ", player._chieftain_combat.solid.last_band_name)
		print("Leader strike hp %s -> %s, cues %d, cooldown %s, lead %s, target %s, ground %s" % [
			previous_hp, defender.hp, impacts, player._attack_cd, leader.global_position,
			defender.global_position, player._get_ground_mouse_pos()])
	check(player._chieftain_combat.solid.last_band == WeaponGeometry.StrengthBand.HEAVY
		and defender.hp < previous_hp and impacts == 1,
		"An equipped Obsidian Cleaver produces the heavy cue on contact")
	var path := "user://combat-cues-%s.json" % Time.get_ticks_usec()
	var reloaded: bool = _state.save_game(path) and _state.load_game(path)
	check(reloaded, "Reload a campaign with active cues")
	if reloaded:
		check(not pool.visible and _cue_count(pool, _combat_vfx.Cue.HEAVY_IMPACT) == 0, "Campaign reload clears the temporary cues")
	DirAccess.remove_absolute(path)
	await frames(2)


func _verify_command_audio_range(camera: Camera3D) -> void:
	for voice in _sound._sfx_3d_pool:
		voice.stop()
	_sound.reset_telemetry()
	var source := camera.global_position - camera.global_basis.z * 52.0
	var played: bool = _sound.play_sfx_3d("bow_release", source)
	var duplicate: bool = _sound.play_sfx_3d("bow_release", source)
	var distant: bool = _sound.play_sfx_3d("javelin_throw", source - camera.global_basis.z * 30.0)
	var first: AudioStreamPlayer3D = _sound._sfx_3d_pool[0]
	check(played and not duplicate and not distant and first.max_distance == _sound.COMMAND_CUE_DISTANCE,
		"Command-range cues respect both the cooldown and the audible distance")
	first.stop()
	check(_sound.play_sfx_3d("wood_chop", camera.global_position) and first.max_distance == _sound.SFX_3D_MAX_DISTANCE
		and first.unit_size == _sound.SFX_3D_UNIT_SIZE, "A recycled voice restores regular attenuation")


func _combat_warrior(faction: int, point: Vector3, warrior_class: int) -> Node:
	var unit: Node = _state.faction_controllers[faction].spawn_colonist(point, GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.WARRIOR)
	unit.set_role_and_class(GameData.Role.WARRIOR, warrior_class)
	unit.set_physics_process(false)
	return unit


func _cue_count(pool: MultiMeshInstance3D, kind: int) -> int:
	if pool == null:
		return 0
	var total := 0
	for i in range(pool.multimesh.instance_count):
		var data := pool.multimesh.get_instance_custom_data(i)
		if is_equal_approx(data.r, float(kind) * 0.5) and data.g < 1.0:
			total += 1
	return total


func _cue_uses_reduced_motion(pool: MultiMeshInstance3D) -> bool:
	for i in range(pool.multimesh.instance_count):
		var data := pool.multimesh.get_instance_custom_data(i)
		if data.r > 0.75 and data.g < 1.0 and data.b > 0.5:
			return true
	return false
