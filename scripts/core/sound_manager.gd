extends Node
## Global audio manager autoload owning buses, pooled 2D/3D SFX, throttling, and dynamic music crossfades.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"

const UI_POOL_SIZE := 6
const SFX_3D_POOL_SIZE := 16
const SFX_3D_MAX_DISTANCE := 38.0
const SFX_3D_UNIT_SIZE := 8.0
const COMMAND_CUE_DISTANCE := 64.0
const COMMAND_CUE_UNIT_SIZE := 14.0
const COMMAND_CUES := ["bow_release", "javelin_throw", "club_smash", "sling_whiz"]
const SFX_DIRECTORY := "res://assets/audio/sfx"
const VARIANT_MANIFEST := SFX_DIRECTORY + "/variant_groups.json"
const VOICE_POOL_SIZE := 4
const ORDER_VOICE_COOLDOWN_MS := 700
const COMMAND_VOICE_ZOOM := 25.0
const COMMAND_GRUNT_RADIUS := 25.0
const VOICE_CUES := ["voice_interact", "voice_interact_a", "voice_interact_b", "voice_interact_c", "voice_hit"]
const DEFAULT_FADE_SECONDS := 1.2
const SILENT_DB := -40.0

const FLIGHT_WIND_PATH := "res://assets/audio/flight_wind.ogg"

const SFX_CUES := {
	"mount_hoof_light": SFX_DIRECTORY + "/mount_hoof_light.ogg",
	"mount_gallop_light": SFX_DIRECTORY + "/mount_gallop_light.ogg",
	"mount_stomp_heavy": SFX_DIRECTORY + "/mount_stomp_heavy.ogg",
	"mount_gallop_heavy": SFX_DIRECTORY + "/mount_gallop_heavy.ogg",
	"mount_wing_flap": SFX_DIRECTORY + "/mount_wing_flap.ogg",
	"mount_takeoff": SFX_DIRECTORY + "/mount_takeoff.ogg",
	"mount_land": SFX_DIRECTORY + "/mount_land.ogg",
	"mount_idle_small": SFX_DIRECTORY + "/mount_idle_small.ogg",
	"mount_idle_large": SFX_DIRECTORY + "/mount_idle_large.ogg",
	"mount_idle_flyer": SFX_DIRECTORY + "/mount_idle_flyer.ogg",
	"festival_gathering": "res://assets/audio/festivals/gathering.ogg",
	"festival_chant": "res://assets/audio/festivals/chant.ogg",
	"festival_bones": "res://assets/audio/festivals/bones.ogg",
	"festival_harvest": "res://assets/audio/festivals/harvest.ogg",
	"festival_winter": "res://assets/audio/festivals/winter.ogg",
	"melee_swing": "res://assets/audio/sfx/melee_swing.wav",
	"melee_hit": "res://assets/audio/sfx/melee_hit.wav",
	"club_smash": "res://assets/audio/sfx/club_smash.wav",
	"bow_release": "res://assets/audio/sfx/bow_release.wav",
	"javelin_throw": "res://assets/audio/sfx/javelin_throw.wav",
	"shield_block": "res://assets/audio/sfx/shield_block.wav",
	"wood_chop": "res://assets/audio/sfx/wood_chop.wav",
	"stone_mine": "res://assets/audio/sfx/stone_mine.wav",
	"build_hammer": "res://assets/audio/sfx/build_hammer.wav",
	"building_complete": "res://assets/audio/sfx/building_complete.wav",
	"warhorn": "res://assets/audio/sfx/warhorn.wav",
	"blessing_cast": "res://assets/audio/sfx/blessing_cast.wav",
	"level_up": "res://assets/audio/sfx/level_up.wav",
	"ui_click": "res://assets/audio/sfx/ui_click.wav",
	"animal_roar": "res://assets/audio/sfx/animal_roar.wav",
	"footstep_grass": "res://assets/audio/sfx/footstep_grass.wav",
	"sling_whiz": "res://assets/audio/sfx/sling_whiz.ogg",
	"sling_impact": "res://assets/audio/sfx/sling_impact.ogg",
	"guard_block": "res://assets/audio/sfx/guard_block.ogg",
	"guard_break": "res://assets/audio/sfx/guard_break.ogg",
	"stun_daze": "res://assets/audio/sfx/stun_daze.ogg",
	"cave_bat_flutter_c": "res://assets/audio/cave/cave_bat_flutter_c.ogg",
	"cave_distant_growl_a": "res://assets/audio/cave/cave_distant_growl_a.ogg",
	"cave_footstep_stone_echo_b": "res://assets/audio/cave/cave_footstep_stone_echo_b.ogg",
	"cave_footstep_stone_echo_c": "res://assets/audio/cave/cave_footstep_stone_echo_c.ogg",
	"cave_rockfall_a": "res://assets/audio/cave/cave_rockfall_a.ogg",
	"cave_rockfall_c": "res://assets/audio/cave/cave_rockfall_c.ogg",
	"cave_skitter_b": "res://assets/audio/cave/cave_skitter_b.ogg",
	"cave_torch_die_b": "res://assets/audio/cave/cave_torch_die_b.ogg",
	"cave_torch_gutter_a": "res://assets/audio/cave/cave_torch_gutter_a.ogg",
	"cave_torch_ignite_a": "res://assets/audio/cave/cave_torch_ignite_a.ogg",
	"waking_hollow_brok_plea": "res://assets/audio/cave/waking_hollow_brok_plea.ogg",
}

const CUE_COOLDOWNS_MS := {
	"melee_swing": 55,
	"melee_hit": 50,
	"club_smash": 65,
	"bow_release": 60,
	"javelin_throw": 60,
	"shield_block": 55,
	"wood_chop": 75,
	"stone_mine": 75,
	"build_hammer": 80,
	"building_complete": 90,
	"warhorn": 90,
	"blessing_cast": 90,
	"level_up": 90,
	"ui_click": 45,
	"animal_roar": 90,
	"footstep_stone": 70,
	"footstep_dirt": 70,
	"footstep_mud": 70,
	"footstep_wood": 70,
	"footstep_shallow_water": 70,
	"footstep_snow": 70,
	"footstep_grass": 70,
	"sling_whiz": 60,
	"sling_impact": 55,
	"guard_block": 55,
	"guard_break": 80,
	"stun_daze": 90,
	"cave_bat_flutter_c": 120,
	"cave_distant_growl_a": 250,
	"cave_footstep_stone_echo_b": 75,
	"cave_footstep_stone_echo_c": 75,
	"cave_rockfall_a": 220,
	"cave_rockfall_c": 220,
	"cave_skitter_b": 150,
	"cave_torch_die_b": 180,
	"cave_torch_gutter_a": 140,
	"cave_torch_ignite_a": 140,
}

const MUSIC_TRACKS := {
	"TITLE": "res://assets/ui/title_ambience.wav",
	"PEACE_DAY": "res://assets/audio/music/valley_day_peace.wav",
	"NIGHT": "res://assets/audio/music/valley_night_hearth.wav",
	"COMBAT": "res://assets/audio/music/tribal_combat_drums.wav",
	"ARENA": "res://assets/audio/music/arena_chant_drums.wav",
}

var _ui_pool: Array[AudioStreamPlayer] = []
var _sfx_3d_pool: Array[AudioStreamPlayer3D] = []
var _voice_pool: Array[AudioStreamPlayer3D] = []
var _next_order_voice_ms := 0
var _ui_cursor: int = 0
var _sfx_3d_cursor: int = 0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _flight_wind_player: AudioStreamPlayer
var _flight_wind_gain := 0.0
var _rain_player: AudioStreamPlayer
var _rain_intensity: float = 0.0
var _active_music_track: int = 0  # 0 -> _music_a, 1 -> _music_b
var _music_tween: Tween = null
var _last_music_state: String = ""
var _active_music_state: String = ""
var _title_volume_db: float = 0.0

var _sfx_streams: Dictionary = {}
var _sfx_gains: Dictionary = {}
var _music_streams: Dictionary = {}
var _last_cue_msec: Dictionary = {}
var _cue_play_counts: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _shutting_down: bool = false


func _ready() -> void:
	_shutting_down = false
	_rng.randomize()
	ensure_audio_buses()
	_build_pools()
	_preload_audio()
	GameState.game_started.connect(stop_voices)
	GameState.campaign_loaded.connect(stop_voices)
	if has_node("/root/Preferences"):
		Preferences.changed.connect(_apply_ambience_volume)
		_apply_ambience_volume()
		Preferences.call_deferred("_apply")


func _exit_tree() -> void:
	shutdown()


func ensure_audio_buses() -> void:
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		var music_idx := AudioServer.bus_count
		AudioServer.add_bus(music_idx)
		AudioServer.set_bus_name(music_idx, BUS_MUSIC)
		AudioServer.set_bus_send(music_idx, BUS_MASTER)
	if AudioServer.get_bus_index(BUS_SFX) == -1:
		var sfx_idx := AudioServer.bus_count
		AudioServer.add_bus(sfx_idx)
		AudioServer.set_bus_name(sfx_idx, BUS_SFX)
		AudioServer.set_bus_send(sfx_idx, BUS_MASTER)


func _build_pools() -> void:
	for i in range(UI_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "UI_SFX_%d" % i
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.bus = BUS_SFX
		add_child(p)
		_ui_pool.append(p)

	for i in range(SFX_3D_POOL_SIZE):
		var p3d := AudioStreamPlayer3D.new()
		p3d.name = "SFX_3D_%d" % i
		p3d.bus = BUS_SFX
		p3d.max_distance = SFX_3D_MAX_DISTANCE
		p3d.unit_size = SFX_3D_UNIT_SIZE
		add_child(p3d)
		_sfx_3d_pool.append(p3d)

	for i in range(VOICE_POOL_SIZE):
		var voice := AudioStreamPlayer3D.new()
		voice.name = "Voice_%d" % i
		voice.bus = BUS_SFX
		voice.unit_size = SFX_3D_UNIT_SIZE
		add_child(voice)
		_voice_pool.append(voice)

	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicTrackA"
	_music_a.bus = BUS_MUSIC
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicTrackB"
	_music_b.bus = BUS_MUSIC
	add_child(_music_b)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "RainAmbience"
	_rain_player.bus = BUS_SFX
	_rain_player.volume_db = -60.0
	add_child(_rain_player)
	_init_rain_stream()

	_flight_wind_player = AudioStreamPlayer.new()
	_flight_wind_player.name = "FlightWind"
	_flight_wind_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_flight_wind_player.bus = BUS_SFX
	_flight_wind_player.volume_db = -60.0
	_flight_wind_player.stream = _flight_wind_stream()
	add_child(_flight_wind_player)


func _flight_wind_stream() -> AudioStream:
	if ResourceLoader.exists(FLIGHT_WIND_PATH):
		var imported := load(FLIGHT_WIND_PATH) as AudioStreamOggVorbis
		if imported != null:
			var loop := imported.duplicate() as AudioStreamOggVorbis
			loop.loop = true
			return loop

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 11025
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = wav.mix_rate * 3
	var samples := PackedByteArray()
	samples.resize(wav.loop_end * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 4816
	var filtered := 0.0
	for i in range(wav.loop_end):
		filtered = lerpf(filtered, noise.randf_range(-1.0, 1.0), 0.12)
		var seam := minf(1.0, minf(i, wav.loop_end - 1 - i) / 360.0)
		samples.encode_s16(i * 2, roundi(filtered * seam * 24500.0))
	wav.data = samples
	return wav


func _process(delta: float) -> void:
	if _shutting_down:
		return
	var player: Node = GameState.player_controller
	var airflow: Vector3 = player.flight_airflow() if is_instance_valid(player) else Vector3.ZERO
	_update_flight_wind(airflow.length(), delta)


func _update_flight_wind(strength: float, delta: float) -> void:
	var ambience: float = Preferences.get_value("ambience")
	var target := 0.0
	if strength > 0.0 and not _is_sfx_muted() and ambience > 0.0:
		target = lerpf(0.045, 0.36, strength) * ambience
	var blend := 1.0 - exp(-delta * 8.0)
	_flight_wind_gain = lerpf(_flight_wind_gain, target, blend)
	if ambience <= 0.0 or _is_sfx_muted():
		_flight_wind_gain = 0.0
	if _flight_wind_gain < 0.001:
		if _flight_wind_player.playing:
			_flight_wind_player.stop()
		return
	_flight_wind_player.volume_db = linear_to_db(_flight_wind_gain)
	_flight_wind_player.pitch_scale = lerpf(_flight_wind_player.pitch_scale, lerpf(0.82, 1.22, strength), blend)
	if not _flight_wind_player.playing and not _is_headless_audio():
		_flight_wind_player.play()


func _init_rain_stream() -> void:
	const RAIN_OGG := "res://assets/audio/rain_ambience.ogg"
	if ResourceLoader.exists(RAIN_OGG):
		var loaded := load(RAIN_OGG) as AudioStream
		if loaded != null:
			if loaded is AudioStreamOggVorbis:
				var ogg := (loaded as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
				ogg.loop = true
				_rain_player.stream = ogg
			else:
				_rain_player.stream = loaded
			return
	# Lightweight synthesized soft rain loop fallback (2.0s 11025 Hz mono 8-bit)
	var rate := 11025
	var samples := rate * 2
	var buf := PackedByteArray()
	buf.resize(samples)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9016
	var lp := 0.0
	for i in range(samples):
		var white := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + white * 0.28
		var v := clampi(int(roundf(lp * 54.0)), -127, 127)
		buf[i] = v & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = buf
	_rain_player.stream = wav


func set_rain_intensity(intensity: float) -> void:
	if _shutting_down or _rain_player == null or _rain_player.stream == null:
		return
	var clamped := clampf(intensity, 0.0, 1.0)
	_rain_intensity = clamped
	if clamped <= 0.02 or _is_sfx_muted() or _is_headless_audio():
		if _rain_player.playing:
			_rain_player.stop()
		return
	_rain_player.volume_db = lerpf(-26.0, -9.0, clamped)
	if not _rain_player.playing:
		_rain_player.play()


func _preload_audio() -> void:
	_load_sfx_variants(VARIANT_MANIFEST)
	for cue in SFX_CUES.keys() + VOICE_CUES:
		_get_sfx_stream(cue)

	for state in MUSIC_TRACKS:
		var path: String = MUSIC_TRACKS[state]
		if ResourceLoader.exists(path):
			var raw := load(path)
			if raw is AudioStreamWAV:
				var wav := raw.duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.get_length() * wav.mix_rate)
				_music_streams[state] = wav
			elif raw is AudioStream:
				_music_streams[state] = raw


func _load_sfx_variants(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var manifest := JSON.new()
	if manifest.parse(FileAccess.get_file_as_string(path)) != OK or not manifest.data is Dictionary:
		return
	var directory := path.get_base_dir()
	for cue in manifest.data:
		var entry: Variant = manifest.data[cue]
		if not entry is Dictionary or not entry.get("variants") is Array:
			continue
		var variants := AudioStreamRandomizer.new()
		variants.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM
		variants.random_pitch = 1.0
		for filename in entry["variants"]:
			if not filename is String or filename.is_absolute_path():
				continue
			var variant_path: String = directory.path_join(filename).simplify_path()
			if not variant_path.begins_with(directory + "/") or not ResourceLoader.exists(variant_path):
				continue
			var stream := load(variant_path) as AudioStream
			if stream != null:
				variants.add_stream(variants.streams_count, stream)
		_sfx_streams[cue] = variants if variants.streams_count > 0 else null
		var gain: Variant = entry.get("gain_db", 0.0)
		_sfx_gains[cue] = clampf(float(gain), -12.0, 6.0) if gain is float or gain is int else 0.0


func _music_volume_offset(track: AudioStreamPlayer) -> float:
	return _title_volume_db if track.stream != null and track.stream == _music_streams.get("TITLE") else 0.0


func _apply_ambience_volume() -> void:
	var next_db := linear_to_db(maxf(0.00001, float(Preferences.get_value("ambience"))))
	for track in [_music_a, _music_b]:
		if track.stream != null and track.stream == _music_streams.get("TITLE"):
			track.volume_db += next_db - _title_volume_db
	_title_volume_db = next_db


func _set_track_fade(db: float, track: AudioStreamPlayer) -> void:
	track.volume_db = db + _music_volume_offset(track)


func play_ui_sfx(cue: String, pitch_jitter: float = 0.05) -> bool:
	if _shutting_down or _is_sfx_muted():
		return false
	var stream: AudioStream = _get_sfx_stream(cue)
	if stream == null or _ui_pool.is_empty():
		return false
	var now_ms := Time.get_ticks_msec()
	if _is_cue_throttled(cue, now_ms):
		return false

	var player := _acquire_ui_player()
	player.stream = stream
	player.volume_db = float(_sfx_gains.get(cue, 0.0))
	player.pitch_scale = _compute_pitch(pitch_jitter)
	if not _is_headless_audio():
		player.play()
	_record_cue_play(cue, now_ms)
	return true


func play_sfx_3d(cue: String, world_pos: Vector3, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> bool:
	if _shutting_down or _is_sfx_muted():
		return false
	var stream: AudioStream = _get_sfx_stream(cue)
	if stream == null or _sfx_3d_pool.is_empty():
		return false
	var now_ms := Time.get_ticks_msec()
	if _is_cue_throttled(cue, now_ms):
		return false

	var command_cue := cue in COMMAND_CUES
	if command_cue:
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_squared_to(world_pos) >= COMMAND_CUE_DISTANCE * COMMAND_CUE_DISTANCE:
			return false
	var player := _acquire_3d_player()
	var max_distance := COMMAND_CUE_DISTANCE if command_cue else SFX_3D_MAX_DISTANCE
	if not is_equal_approx(player.max_distance, max_distance):
		player.max_distance = max_distance
		player.unit_size = COMMAND_CUE_UNIT_SIZE if command_cue else SFX_3D_UNIT_SIZE
	player.stream = stream
	player.global_position = world_pos
	player.volume_db = volume_db + float(_sfx_gains.get(cue, 0.0))
	player.pitch_scale = _compute_pitch(pitch_jitter)
	if not _is_headless_audio():
		player.play()
	_record_cue_play(cue, now_ms)
	return true


## One nearby speaker represents a squad order. Impacts share the normal four-player voice pool.
func play_order_acknowledgement(squad: Array[Node]) -> bool:
	var now := Time.get_ticks_msec()
	var camera := get_viewport().get_camera_3d()
	if now < _next_order_voice_ms or camera == null:
		return false
	var nearest: Node
	var distance := INF
	for unit: Node in squad:
		if not is_instance_valid(unit) or unit.is_out_of_commission():
			continue
		var candidate := camera.global_position.distance_squared_to(unit.get_voice_position())
		if candidate < distance:
			nearest = unit
			distance = candidate
	if nearest == null or not nearest.play_voice("voice_interact"):
		return false
	_next_order_voice_ms = now + ORDER_VOICE_COOLDOWN_MS
	return true


func play_unit_voice(cue: String, unit: Node3D) -> bool:
	var stream := _get_sfx_stream(cue)
	if stream == null or _shutting_down or _is_sfx_muted():
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null or _is_headless_audio():
		return false
	var controller := GameState.player_controller
	var command_zoom: bool = is_instance_valid(controller) and camera == controller.camera \
		and not controller.is_first_person and controller.cam_distance >= COMMAND_VOICE_ZOOM
	if command_zoom and cue == "voice_hit":
		var offset: Vector3 = unit.global_position - controller.camera_pivot.global_position
		if Vector2(offset.x, offset.z).length_squared() > COMMAND_GRUNT_RADIUS * COMMAND_GRUNT_RADIUS:
			return false

	var position: Vector3 = unit.get_voice_position()
	var listener := camera.global_position
	var max_distance := COMMAND_CUE_DISTANCE if command_zoom else SFX_3D_MAX_DISTANCE
	var distance := listener.distance_squared_to(position)
	if distance >= max_distance * max_distance:
		return false
	var player := _acquire_voice_player(listener, distance)
	if player == null:
		return false
	player.stream = stream
	player.global_position = position
	player.max_distance = max_distance
	player.volume_db = float(_sfx_gains.get(cue, 0.0))
	player.pitch_scale = unit.get_voice_pitch()
	player.play()
	_record_cue_play(cue, Time.get_ticks_msec())
	return true


## Create Your Chieftain's Preview: one take from a voice group, flat on the UI bus at the Chieftain's pitch.
func play_voice_preview(cue: String, pitch: float) -> bool:
	if _shutting_down or _is_sfx_muted() or _ui_pool.is_empty():
		return false
	var stream := _get_sfx_stream(cue)
	if stream == null:
		return false
	var player := _acquire_ui_player()
	player.stop()
	player.stream = stream
	player.volume_db = float(_sfx_gains.get(cue, 0.0))
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	if not _is_headless_audio():
		player.play()
	_record_cue_play(cue, Time.get_ticks_msec())
	return true


func _acquire_voice_player(listener: Vector3, distance: float) -> AudioStreamPlayer3D:
	var farthest: AudioStreamPlayer3D
	for voice in _voice_pool:
		if not voice.playing:
			return voice
		var voice_distance := listener.distance_squared_to(voice.global_position)
		if voice_distance > distance:
			distance = voice_distance
			farthest = voice
	if farthest != null:
		farthest.stop()
	return farthest


func stop_voices() -> void:
	for voice in _voice_pool:
		voice.stop()
		voice.stream = null


func set_music_state(state: String, fade_seconds: float = DEFAULT_FADE_SECONDS) -> bool:
	if _shutting_down:
		return false
	var key := state.strip_edges().to_upper()
	if not MUSIC_TRACKS.has(key):
		return false
	if _active_music_state == key:
		_last_music_state = key
		return true

	var stream: AudioStream = _get_music_stream(key)
	if stream == null:
		return false
	_last_music_state = key

	var incoming := _music_b if _active_music_track == 0 else _music_a
	var outgoing := _music_a if _active_music_track == 0 else _music_b
	_active_music_track = 1 if _active_music_track == 0 else 0
	_active_music_state = key

	if _music_tween != null and is_instance_valid(_music_tween):
		_music_tween.kill()
		_music_tween = null

	incoming.stop()
	incoming.stream = stream

	var use_instant := _is_headless_audio() or fade_seconds <= 0.0 or not is_inside_tree() or not outgoing.playing
	if use_instant:
		outgoing.stop()
		outgoing.stream = null
		_set_track_fade(0.0, incoming)
		if not _is_headless_audio():
			incoming.play()
		return true

	_set_track_fade(SILENT_DB, incoming)
	incoming.play()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_method(_set_track_fade.bind(incoming), SILENT_DB, 0.0, fade_seconds)
	_music_tween.tween_method(_set_track_fade.bind(outgoing), outgoing.volume_db - _music_volume_offset(outgoing), SILENT_DB, fade_seconds)
	_music_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(outgoing):
			outgoing.stop()
			outgoing.stream = null
	)
	return true


func stop_music(fade_seconds: float = 0.4) -> void:
	if _music_tween != null and is_instance_valid(_music_tween):
		_music_tween.kill()
		_music_tween = null
	_active_music_state = ""
	if _is_headless_audio() or fade_seconds <= 0.0 or not is_inside_tree():
		for track in [_music_a, _music_b]:
			if is_instance_valid(track):
				track.stop()
				track.stream = null
		return
	var any_playing := false
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	for track in [_music_a, _music_b]:
		if is_instance_valid(track) and track.playing:
			any_playing = true
			_music_tween.tween_method(_set_track_fade.bind(track), track.volume_db - _music_volume_offset(track), SILENT_DB, fade_seconds)
	if not any_playing:
		_music_tween.kill()
		_music_tween = null
		return
	_music_tween.chain().tween_callback(func() -> void:
		for track in [_music_a, _music_b]:
			if is_instance_valid(track):
				track.stop()
				track.stream = null
	)


func shutdown() -> void:
	_shutting_down = true
	for ambience: AudioStreamPlayer in [_rain_player, _flight_wind_player]:
		if is_instance_valid(ambience):
			ambience.stop()
			ambience.stream = null
	stop_voices()
	if _music_tween != null and is_instance_valid(_music_tween):
		_music_tween.kill()
		_music_tween = null
	_active_music_state = ""
	for track in [_music_a, _music_b]:
		if is_instance_valid(track):
			track.stop()
			track.stream = null
	for p in _ui_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p3d in _sfx_3d_pool:
		if is_instance_valid(p3d):
			p3d.stop()
			p3d.stream = null


func get_last_music_state() -> String:
	return _last_music_state


func get_active_music_state() -> String:
	return _active_music_state


func get_cue_play_count(cue: String) -> int:
	return int(_cue_play_counts.get(cue, 0))


func reset_telemetry() -> void:
	_last_cue_msec.clear()
	_cue_play_counts.clear()
	_last_music_state = ""


## Supplies a generated stream for a cue that has no imported WAV. An imported file always wins.
func register_fallback_sfx(cue: String, stream: AudioStream) -> void:
	if _get_sfx_stream(cue) == null:
		_sfx_streams[cue] = stream


func _get_sfx_stream(cue: String) -> AudioStream:
	if _sfx_streams.has(cue):
		return _sfx_streams[cue] as AudioStream
	var path: String = SFX_CUES.get(cue, SFX_DIRECTORY.path_join(cue + ".wav"))
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	_sfx_streams[cue] = stream
	return stream


func _get_music_stream(state: String) -> AudioStream:
	if _music_streams.has(state):
		return _music_streams[state] as AudioStream
	var path: String = MUSIC_TRACKS.get(state, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var raw := load(path)
	if raw is AudioStreamWAV:
		var wav := raw.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		_music_streams[state] = wav
		return wav
	if raw is AudioStream:
		_music_streams[state] = raw
		return raw
	return null


func _is_cue_throttled(cue: String, now_ms: int) -> bool:
	var cooldown_ms: int = int(CUE_COOLDOWNS_MS.get(cue, 60))
	var last_ms: int = int(_last_cue_msec.get(cue, -100000))
	return (now_ms - last_ms) < cooldown_ms


func _record_cue_play(cue: String, now_ms: int) -> void:
	_last_cue_msec[cue] = now_ms
	_cue_play_counts[cue] = int(_cue_play_counts.get(cue, 0)) + 1


func _is_sfx_muted() -> bool:
	if AudioServer.is_bus_mute(0):
		return true
	var sfx_idx := AudioServer.get_bus_index(BUS_SFX)
	if sfx_idx >= 0 and AudioServer.is_bus_mute(sfx_idx):
		return true
	return false


func _is_headless_audio() -> bool:
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("Dummy")


func _compute_pitch(pitch_jitter: float) -> float:
	if pitch_jitter <= 0.0:
		return 1.0
	return _rng.randf_range(maxf(0.5, 1.0 - pitch_jitter), 1.0 + pitch_jitter)


func _acquire_ui_player() -> AudioStreamPlayer:
	for p in _ui_pool:
		if not p.playing:
			return p
	_ui_cursor = (_ui_cursor + 1) % _ui_pool.size()
	var stolen := _ui_pool[_ui_cursor]
	stolen.stop()
	return stolen


func _acquire_3d_player() -> AudioStreamPlayer3D:
	for p3d in _sfx_3d_pool:
		if not p3d.playing:
			return p3d
	_sfx_3d_cursor = (_sfx_3d_cursor + 1) % _sfx_3d_pool.size()
	var stolen := _sfx_3d_pool[_sfx_3d_cursor]
	stolen.stop()
	return stolen
