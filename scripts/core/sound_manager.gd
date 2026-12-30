extends Node
## Global audio manager autoload owning buses, pooled 2D/3D SFX, throttling, and dynamic music crossfades.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_AMBIENCE := &"Ambience"
const BUS_WEATHER := &"Weather"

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
	"club_impact_light": 50,
	"club_impact_medium": 50,
	"club_impact_heavy": 50,
	"stone_club_impact_light": 50,
	"stone_club_impact_medium": 50,
	"stone_club_impact_heavy": 50,
	"spear_impact_light": 50,
	"spear_impact_medium": 50,
	"spear_impact_heavy": 50,
	"cleaver_impact_light": 50,
	"cleaver_impact_medium": 50,
	"cleaver_impact_heavy": 50,
	"arrow_impact_light": 50,
	"arrow_impact_medium": 50,
	"arrow_impact_heavy": 50,
	"fist_impact_light": 50,
	"fist_impact_medium": 50,
	"fist_impact_heavy": 50,
	"club_smash": 65,
	"bow_release": 60,
	"javelin_throw": 60,
	"shield_block": 55,
	"shield_impact_light": 55,
	"shield_impact_medium": 55,
	"shield_impact_heavy": 55,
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

const MUSIC_MANIFEST := "res://assets/audio/music/music_tracks.json"
const WEATHER_MANIFEST := "res://assets/audio/weather/weather.json"
const MUSIC_TRACKS := {
	"TITLE": "res://assets/audio/music/title/title_02.ogg",
	"PEACE_DAY": "res://assets/audio/music/peace_day/peace_day_03.ogg",
	"NIGHT": "res://assets/audio/music/night/night_02.ogg",
	"COMBAT": "res://assets/audio/music/combat/combat_01.ogg",
	"BOSS": "res://assets/audio/music/boss/boss_06.ogg",
	"ARENA": "res://assets/audio/music/arena/arena_02.ogg",
}
const THUNDER_MIN_DELAY := 8.0
const THUNDER_MAX_DELAY := 22.0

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
var _storm_player: AudioStreamPlayer
var _weather_wind_player: AudioStreamPlayer
var _weather_snow_player: AudioStreamPlayer
var _thunder_player: AudioStreamPlayer
var _rain_streams: Array[AudioStream] = []
var _storm_streams: Array[AudioStream] = []
var _thunder_streams: Array[AudioStream] = []
var _thunder_timer := 0.0
var _rain_intensity: float = 0.0
var _storm_gain: float = 0.0
var _wind_gain: float = 0.0
var _snow_gain: float = 0.0
var _active_music_track: int = 0  # 0 -> _music_a, 1 -> _music_b
var _music_tween: Tween = null
var _last_music_state: String = ""
var _active_music_state: String = ""
var _music_pools: Dictionary = {}
var _music_last_path: Dictionary = {}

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
		Preferences.call_deferred("_apply")


func _exit_tree() -> void:
	shutdown()


func ensure_audio_buses() -> void:
	for bus_name: StringName in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE, BUS_WEATHER]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)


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
	_rain_player.bus = BUS_WEATHER
	_rain_player.volume_db = -60.0
	add_child(_rain_player)

	_storm_player = AudioStreamPlayer.new()
	_storm_player.name = "StormAmbience"
	_storm_player.bus = BUS_WEATHER
	_storm_player.volume_db = -60.0
	add_child(_storm_player)

	_weather_wind_player = AudioStreamPlayer.new()
	_weather_wind_player.name = "WeatherWind"
	_weather_wind_player.bus = BUS_WEATHER
	_weather_wind_player.volume_db = -60.0
	add_child(_weather_wind_player)

	_weather_snow_player = AudioStreamPlayer.new()
	_weather_snow_player.name = "WeatherSnow"
	_weather_snow_player.bus = BUS_WEATHER
	_weather_snow_player.volume_db = -60.0
	add_child(_weather_snow_player)

	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.name = "WeatherThunder"
	_thunder_player.bus = BUS_WEATHER
	_thunder_player.volume_db = -3.0
	add_child(_thunder_player)
	_init_weather_streams()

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


func _load_looping_ogg(path: String) -> AudioStreamOggVorbis:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var loaded := load(path) as AudioStreamOggVorbis
	if loaded == null:
		return null
	var ogg := loaded.duplicate() as AudioStreamOggVorbis
	ogg.loop = true
	return ogg


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	return parser.data as Dictionary


func _init_weather_streams() -> void:
	var manifest := _load_json_dict(WEATHER_MANIFEST)
	var rain_list: Array = manifest.get("rain", [])
	var storm_list: Array = manifest.get("rain_heavy", [])
	var wind_list: Array = manifest.get("wind", [])
	var snow_list: Array = manifest.get("snow", [])
	var thunder_list: Array = manifest.get("thunder", [])
	_rain_streams.clear()
	for rpath: Variant in rain_list:
		if rpath is String:
			var rs := _load_looping_ogg(rpath)
			if rs != null:
				_rain_streams.append(rs)
	_storm_streams.clear()
	for spath: Variant in storm_list:
		if spath is String:
			var ss := _load_looping_ogg(spath)
			if ss != null:
				_storm_streams.append(ss)
	if not _rain_streams.is_empty():
		_rain_player.stream = _rain_streams[0]
	if not _storm_streams.is_empty():
		_storm_player.stream = _storm_streams[0]
	if not wind_list.is_empty():
		_weather_wind_player.stream = _load_looping_ogg(str(wind_list[0]))
	if not snow_list.is_empty():
		_weather_snow_player.stream = _load_looping_ogg(str(snow_list[0]))
	_thunder_streams.clear()
	for tpath: Variant in thunder_list:
		if tpath is String and ResourceLoader.exists(tpath):
			var s := load(tpath) as AudioStream
			if s != null:
				_thunder_streams.append(s)
	if _rain_player.stream == null:
		_init_rain_fallback()
	_thunder_timer = _rng.randf_range(THUNDER_MIN_DELAY, THUNDER_MAX_DELAY)


func _init_rain_fallback() -> void:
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
	if clamped <= 0.02 or _is_headless_audio():
		if _rain_player.playing:
			_rain_player.stop()
		if is_instance_valid(_storm_player) and _storm_player.playing:
			_storm_player.stop()
		_storm_gain = 0.0
		return
	var storm_blend := clampf((clamped - 0.8) / 0.15, 0.0, 1.0)
	_storm_gain = storm_blend
	var rain_scale := lerpf(1.0, 0.5, storm_blend)
	_rain_player.volume_db = lerpf(-26.0, -9.0, clamped) + linear_to_db(maxf(rain_scale, 0.05))
	if not _rain_player.playing:
		if _rain_streams.size() > 1:
			_rain_player.stream = _rain_streams[_rng.randi_range(0, _rain_streams.size() - 1)]
		_rain_player.play()
	if is_instance_valid(_storm_player) and _storm_player.stream != null:
		if storm_blend > 0.02:
			_storm_player.volume_db = lerpf(-28.0, -8.0, storm_blend)
			if not _storm_player.playing:
				if _storm_streams.size() > 1:
					_storm_player.stream = _storm_streams[_rng.randi_range(0, _storm_streams.size() - 1)]
				_storm_player.play()
		elif _storm_player.playing:
			_storm_player.stop()


func update_weather_ambience(season_idx: int, weather_type: int, day_count: int, region_id: String, cave_active: bool, paused: bool, delta: float) -> void:
	if _shutting_down:
		return
	var active_outdoor := not cave_active and not paused
	var is_storm := weather_type == 3
	var is_clear_or_overcast := weather_type <= 1
	var windy_day := region_id in ["peaks", "ridge"] or posmod(day_count, 4) == 0
	var target_wind := 0.35 if (active_outdoor and is_clear_or_overcast and windy_day) else 0.0
	var target_snow := 0.35 if (active_outdoor and season_idx == 3 and not is_storm) else 0.0
	_wind_gain = move_toward(_wind_gain, target_wind, delta * 0.18)
	_snow_gain = move_toward(_snow_gain, target_snow, delta * 0.18)
	_sync_weather_loop(_weather_wind_player, _wind_gain)
	_sync_weather_loop(_weather_snow_player, _snow_gain)
	if active_outdoor and _storm_gain > 0.15 and not _thunder_streams.is_empty() and not _is_headless_audio():
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = _rng.randf_range(THUNDER_MIN_DELAY, THUNDER_MAX_DELAY)
			if not _is_weather_muted():
				_thunder_player.stream = _thunder_streams[_rng.randi_range(0, _thunder_streams.size() - 1)]
				_thunder_player.volume_db = _rng.randf_range(-6.0, 0.0)
				_thunder_player.pitch_scale = _rng.randf_range(0.90, 1.05)
				_thunder_player.play()
	else:
		_thunder_timer = minf(_thunder_timer, THUNDER_MIN_DELAY)


func _sync_weather_loop(player: AudioStreamPlayer, gain: float) -> void:
	if not is_instance_valid(player) or player.stream == null:
		return
	if gain <= 0.001 or _is_headless_audio():
		if player.playing:
			player.stop()
		return
	player.volume_db = linear_to_db(gain)
	if not player.playing:
		player.play()


func _preload_audio() -> void:
	_load_sfx_variants(VARIANT_MANIFEST)
	for cue in SFX_CUES.keys() + VOICE_CUES:
		_get_sfx_stream(cue)

	var manifest := _load_json_dict(MUSIC_MANIFEST)
	var state_keys: Array[String] = []
	for state: Variant in manifest.keys():
		var k := str(state).strip_edges().to_upper()
		if not k.is_empty() and not state_keys.has(k):
			state_keys.append(k)
	for state: String in MUSIC_TRACKS:
		if not state_keys.has(state):
			state_keys.append(state)
	var loaded_by_path: Dictionary = {}
	for state: String in state_keys:
		var paths: Array = manifest.get(state, [MUSIC_TRACKS[state]] if MUSIC_TRACKS.has(state) else [])
		var streams: Array[AudioStream] = []
		for raw_path: Variant in paths:
			if not raw_path is String:
				continue
			var s: AudioStream = loaded_by_path.get(raw_path)
			if s == null:
				s = _load_music_resource(raw_path)
				if s != null:
					loaded_by_path[raw_path] = s
			if s != null:
				streams.append(s)
		if not streams.is_empty():
			_music_pools[state] = streams
			_music_streams[state] = streams[0]


func _load_music_resource(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var raw := load(path)
	if raw is AudioStreamOggVorbis:
		var ogg := (raw as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		return ogg
	if raw is AudioStreamWAV:
		var wav := raw.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		return wav
	return raw as AudioStream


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
		if String(cue).begins_with("footstep_") or "_impact_" in String(cue):
			variants.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		else:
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


func _set_track_fade(db: float, track: AudioStreamPlayer) -> void:
	track.volume_db = db


func _apply_equal_power_crossfade(t: float, incoming: AudioStreamPlayer, outgoing: AudioStreamPlayer, out_start_gain: float) -> void:
	var u := clampf(t, 0.0, 1.0)
	var angle := u * PI * 0.5
	if is_instance_valid(incoming):
		var in_gain := sin(angle)
		incoming.volume_db = SILENT_DB if in_gain <= 0.01 else maxf(SILENT_DB, linear_to_db(in_gain))
	if is_instance_valid(outgoing):
		var out_gain := out_start_gain * cos(angle)
		outgoing.volume_db = SILENT_DB if out_gain <= 0.01 else maxf(SILENT_DB, linear_to_db(out_gain))


func play_ui_sfx(cue: String, pitch_jitter: float = 0.05) -> bool:
	if cue == "melee_swing":
		return false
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
	if cue == "melee_swing":
		return false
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
	if cue == "melee_swing":
		return false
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
	if cue == "melee_swing":
		return false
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


func has_music_state(state: String) -> bool:
	var key := state.strip_edges().to_upper()
	return _music_pools.has(key) or MUSIC_TRACKS.has(key)


func set_music_state(state: String, fade_seconds: float = DEFAULT_FADE_SECONDS) -> bool:
	if _shutting_down:
		return false
	var key := state.strip_edges().to_upper()
	if not has_music_state(key):
		return false
	if _active_music_state == key:
		_last_music_state = key
		return true

	var stream: AudioStream = _get_music_stream(key)
	if stream == null:
		return false
	_last_music_state = key

	var prev_state := _active_music_state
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
	if key == "TITLE" or prev_state == "TITLE":
		# Preserve exact pre-existing Title enter/leave fade behavior.
		_music_tween.set_parallel(true)
		_music_tween.tween_method(_set_track_fade.bind(incoming), SILENT_DB, 0.0, fade_seconds)
		_music_tween.tween_method(_set_track_fade.bind(outgoing), outgoing.volume_db, SILENT_DB, fade_seconds)
		_music_tween.chain().tween_callback(func() -> void:
			if is_instance_valid(outgoing):
				outgoing.stop()
				outgoing.stream = null
		)
	else:
		var out_start_gain := clampf(db_to_linear(outgoing.volume_db), 0.0, 1.0)
		_music_tween.tween_method(
			func(t: float) -> void: _apply_equal_power_crossfade(t, incoming, outgoing, out_start_gain),
			0.0, 1.0, fade_seconds
		)
		_music_tween.tween_callback(func() -> void:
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
			_music_tween.tween_method(_set_track_fade.bind(track), track.volume_db, SILENT_DB, fade_seconds)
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
	for ambience: AudioStreamPlayer in [_rain_player, _storm_player, _weather_wind_player, _weather_snow_player, _thunder_player, _flight_wind_player]:
		if is_instance_valid(ambience):
			ambience.stop()
			ambience.stream = null
	_rain_streams.clear()
	_storm_streams.clear()
	_thunder_streams.clear()
	_storm_gain = 0.0
	_wind_gain = 0.0
	_snow_gain = 0.0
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
	if _music_pools.has(state):
		var pool: Array = _music_pools[state]
		if not pool.is_empty():
			var idx := _rng.randi_range(0, pool.size() - 1)
			if pool.size() > 1 and str(pool[idx].resource_path) == str(_music_last_path.get(state, "")):
				idx = (idx + 1) % pool.size()
			var picked: AudioStream = pool[idx]
			_music_last_path[state] = picked.resource_path
			return picked
	if _music_streams.has(state):
		return _music_streams[state] as AudioStream
	var path: String = MUSIC_TRACKS.get(state, "")
	var loaded := _load_music_resource(path)
	if loaded != null:
		_music_streams[state] = loaded
		_music_pools[state] = [loaded]
		return loaded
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


func _is_weather_muted() -> bool:
	if AudioServer.is_bus_mute(0):
		return true
	var idx := AudioServer.get_bus_index(BUS_WEATHER)
	return idx >= 0 and AudioServer.is_bus_mute(idx)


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
