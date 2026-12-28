extends Node
## Regional ambience mixer for the eight Crown Ridges regions.
##
## Regions with an approved OGG loop under res://assets/audio/ambience use it. The other regions use a short
## seamless loop synthesised on worker threads at campaign start, so a promoted OGG replaces it without code
## changes. Gain follows the Ambience preference and crossfades by the region under the focus point.

const SAMPLE_RATE := 16000
const LOOP_SECONDS := 8.0
const LEVEL := 0.36
const FADE_PER_SECOND := 0.21
const APPROVED := {
	"home": "awakening_valley",
	"forest": "sunbough_forest",
	"shore": "reedwater_shore",
	"ridge": "earthroot_highlands",
	"badlands": "embercrest_badlands",
	"canyon": "splitstone_canyon",
	"peaks": "crown_peaks",
	"marsh": "siltfen_marsh",
}
const REGION_BEDS_MANIFEST := "res://assets/audio/ambience/regions/region_beds.json"
const SEASONAL_BEDS_MANIFEST := "res://assets/audio/ambience/seasonal/seasonal_beds.json"

const SEASONAL := [
	["spring_01", "spring_02", "spring_03"],
	["summer_01", "summer_02"],
	["autumn_01"],
	["winter_01", "winter_02", "winter_03"],
]
const BLIZZARD := "blizzard_01"
const SEASON_GAIN := 0.085
## 6R R1: regions where only the winter bed belongs. Spring birds, summer insects and autumn leaves fade out on the
## bare Crown Peaks, where the region's own wind bed carries the ambience.
const WINTER_ONLY_REGIONS := ["peaks"]
const BLIZZARD_GAIN := 0.10
## Smooth combat ducking (-2.5 dB) applied per player so the Ambience bus volume still tracks Preferences.
const COMBAT_DUCK_LINEAR := 0.7499

var seasonal_players: Dictionary = {}


## region -> day AudioStreamPlayer (kept under `players` for callers)
var players: Dictionary = {}
## region -> night AudioStreamPlayer
var night_players: Dictionary = {}
## region -> "approved" or "procedural"
var sources: Dictionary = {}
var current_region := ""
var cave_active := false
var _gain: Dictionary = {}
var _trim_linear: Dictionary = {}
var _bed_pools: Dictionary = {}
var _bed_cursor: Dictionary = {}
var _combat_duck := 1.0
var _last_probe := Vector2.INF


func setup(_layout: RefCounted) -> void:
	for variants: Array in SEASONAL:
		for key: String in variants:
			_mount_seasonal(key)
	_mount_seasonal(BLIZZARD)
	var manifest := {}
	if FileAccess.file_exists(REGION_BEDS_MANIFEST):
		var parsed := JSON.new()
		if parsed.parse(FileAccess.get_file_as_string(REGION_BEDS_MANIFEST)) == OK and parsed.data is Dictionary:
			manifest = parsed.data as Dictionary
	var missing: Array[String] = []
	for region_id: String in APPROVED:
		var entry: Dictionary = manifest.get(region_id, {}) as Dictionary
		var day_list: Array = entry.get("day", [])
		var night_list: Array = entry.get("night", [])
		var gain_map: Dictionary = entry.get("gain_db", {}) as Dictionary
		if day_list.is_empty():
			day_list = ["res://assets/audio/ambience/regions/%s_day_01.ogg" % APPROVED[region_id]]
		if night_list.is_empty():
			night_list = ["res://assets/audio/ambience/regions/%s_night_01.ogg" % APPROVED[region_id]]
		var day_pool := _load_bed_pool(day_list, gain_map)
		if not day_pool.is_empty():
			_bed_pools[region_id] = day_pool
			_bed_cursor[region_id] = 0
			_mount(region_id, day_pool[0]["stream"], "approved", "day", float(day_pool[0]["trim"]))
			var night_pool := _load_bed_pool(night_list, gain_map)
			if not night_pool.is_empty():
				_bed_pools[region_id + ":night"] = night_pool
				_bed_cursor[region_id + ":night"] = 0
				_mount(region_id, night_pool[0]["stream"], "approved", "night", float(night_pool[0]["trim"]))
		else:
			missing.append(region_id)
	if missing.is_empty():
		return
	var data: Array[Array] = []
	for region_id in missing:
		data.append([])
	var task := WorkerThreadPool.add_group_task(func(index: int) -> void: data[index].append(synthesize(missing[index])),
		missing.size(), -1, true, "Regional ambience")
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in missing.size():
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = SAMPLE_RATE
		stream.stereo = false
		stream.data = data[i][0]
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(SAMPLE_RATE * LOOP_SECONDS)
		_mount(missing[i], stream, "procedural", "day", 1.0)


func _load_bed_pool(paths: Array, gain_map: Dictionary) -> Array:
	var pool: Array = []
	for raw_path: Variant in paths:
		if not raw_path is String or not ResourceLoader.exists(raw_path, "AudioStream"):
			continue
		var loaded := load(raw_path) as AudioStreamOggVorbis
		if loaded == null:
			continue
		var loop := loaded.duplicate() as AudioStreamOggVorbis
		loop.loop = true
		pool.append({
			"path": raw_path,
			"stream": loop,
			"trim": db_to_linear(float(gain_map.get(raw_path, 0.0))),
		})
	return pool


func _mount(region_id: String, stream: AudioStream, source: String, period: String = "day", trim: float = 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.name = "Ambience_%s_%s" % [region_id, period]
	player.bus = SoundManager.BUS_AMBIENCE
	player.stream = stream
	player.volume_db = -80.0
	add_child(player)
	var key := region_id if period == "day" else region_id + ":night"
	if period == "day":
		players[region_id] = player
		sources[region_id] = source
	else:
		night_players[region_id] = player
	_gain[key] = 0.0
	_trim_linear[key] = trim


func update(layout: RefCounted, focus: Vector3, delta: float) -> void:
	var point := Vector2(focus.x, focus.z)
	if point.distance_squared_to(_last_probe) >= 4.0:
		_last_probe = point
		current_region = layout.source.region_at(point)
	var duck_target := COMBAT_DUCK_LINEAR if GameState.is_combat_music_active() else 1.0
	_combat_duck = move_toward(_combat_duck, duck_target, delta * 0.6)
	var daytime := GameState.is_daytime()
	for region_id: String in players:
		var has_night := night_players.has(region_id)
		var is_current := region_id == current_region and not cave_active
		var day_target := LEVEL if (is_current and (daytime or not has_night)) else 0.0
		_step_region_player(players[region_id], region_id, day_target, delta)
		if has_night:
			var night_target := LEVEL if (is_current and not daytime) else 0.0
			_step_region_player(night_players[region_id], region_id + ":night", night_target, delta)


func _step_region_player(player: AudioStreamPlayer, key: String, target: float, delta: float) -> void:
	var prev_gain := float(_gain[key])
	var gain := move_toward(prev_gain, target, delta * FADE_PER_SECOND)
	_gain[key] = gain
	if prev_gain <= 0.0 and gain > 0.0 and _bed_pools.has(key):
		var pool: Array = _bed_pools[key]
		if pool.size() > 1:
			var idx: int = int(_bed_cursor.get(key, 0)) % pool.size()
			var picked: Dictionary = pool[idx]
			player.stream = picked["stream"]
			_trim_linear[key] = float(picked["trim"])
			_bed_cursor[key] = (idx + 1) % pool.size()
	var scaled := gain * float(_trim_linear.get(key, 1.0)) * _combat_duck
	player.volume_db = linear_to_db(maxf(scaled, 0.0001))
	if gain > 0.0 and not player.playing:
		player.play()
	elif gain <= 0.0 and player.playing:
		player.stop()


func _mount_seasonal(key: String) -> void:
	var path := "res://assets/audio/ambience/seasonal/%s.ogg" % key
	if not ResourceLoader.exists(path):
		return
	var stream := (load(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.name = key
	player.bus = SoundManager.BUS_WEATHER
	player.stream = stream
	player.volume_db = -80.0
	add_child(player)
	seasonal_players[key] = player
	_gain[key] = 0.0


func update_season(season: int, winter_storm: bool, year: int, delta: float) -> void:
	var variants: Array = SEASONAL[season]
	var current: String = variants[posmod(year, variants.size())]
	for key: String in seasonal_players:
		var target := 0.0
		if key == current and not cave_active and (season == 3 or not current_region in WINTER_ONLY_REGIONS):
			target = SEASON_GAIN * (0.4 if winter_storm else 1.0)
		elif key == BLIZZARD and winter_storm and season == 3 and not cave_active:
			target = BLIZZARD_GAIN
		var player: AudioStreamPlayer = seasonal_players[key]
		var active_gain := move_toward(float(_gain[key]), target, delta * 0.12)
		_gain[key] = active_gain
		player.volume_db = linear_to_db(maxf(active_gain, 0.0001))
		if active_gain > 0.0 and not player.playing:
			player.play()
		elif active_gain <= 0.0 and player.playing:
			player.stop()


func gain(region_id: String) -> float:
	return float(_gain.get(region_id, 0.0))


func set_cave_active(value: bool) -> void:
	cave_active = value


# --- synthesis (pure, thread-safe) -------------------------------------------------------------------------

## Returns 16-bit little-endian PCM for one seamless loop. Every modulation completes whole cycles over the loop,
## and filters run over two loop lengths with only the second kept, so the seam carries no click.
static func synthesize(region_id: String) -> PackedByteArray:
	var count := int(SAMPLE_RATE * LOOP_SECONDS)
	var rng := RandomNumberGenerator.new()
	rng.seed = region_id.hash()
	var noise := PackedFloat32Array()
	noise.resize(count)
	for i in count:
		noise[i] = rng.randf_range(-1.0, 1.0)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	var low2 := 0.0
	var band := 0.0
	var band_v := 0.0
	var events := _events(region_id, rng)
	for pass_index in 2:
		for i in count:
			var t := float(i) / SAMPLE_RATE
			var phase := t / LOOP_SECONDS * TAU
			var n := noise[i]
			low += (n - low) * 0.035
			low2 += (low - low2) * 0.06
			# Resonant band-pass (state-variable) on raw noise for whistles and hiss.
			var high := n - band_v - 0.25 * band
			band += 0.11 * high
			band_v += 0.11 * band
			var sample := 0.0
			match region_id:
				"shore":
					var swell := 0.55 + 0.45 * sin(phase * 3.0) * sin(phase * 2.0 + 0.7)
					sample = low * 1.9 * swell + band * 0.035 * (0.4 + swell)
				"ridge":
					var gust := 0.45 + 0.4 * sin(phase * 2.0 + 0.3) + 0.15 * sin(phase * 5.0)
					sample = low2 * 3.2 * gust + band * 0.05 * gust * gust
				"badlands":
					var rumble := sin(TAU * 38.0 * t) * 0.10 * (0.7 + 0.3 * sin(phase * 4.0)) + low2 * 2.4
					sample = rumble + band * 0.02
				"canyon":
					var draft := 0.35 + 0.3 * sin(phase * 3.0 + 1.1)
					sample = low2 * 2.6 * draft + band * 0.03 * draft
				"peaks":
					var blast := 0.4 + 0.45 * maxf(0.0, sin(phase * 2.0 + 2.0)) + 0.15 * sin(phase * 7.0)
					sample = low * 1.5 * blast + band * 0.09 * blast
				"marsh":
					var hum := sin(TAU * 4100.0 * t) * 0.012 * (0.5 + 0.5 * sin(phase * 6.0))
					sample = low2 * 1.4 + hum + band * 0.015
				_:
					sample = low2 * 2.0
			if pass_index == 1:
				out[i] = sample
	for event: Array in events:
		_add_event(out, region_id, event, count)
	var peak := 0.0001
	for i in count:
		peak = maxf(peak, absf(out[i]))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var scale := 0.72 / peak * 32767.0
	for i in count:
		bytes.encode_s16(i * 2, clampi(int(out[i] * scale), -32768, 32767))
	return bytes


static func _events(region_id: String, rng: RandomNumberGenerator) -> Array:
	var events: Array = []
	# A match rather than a literal table: synthesis runs on worker threads, where a constant-folded (read-only)
	# Dictionary is unsafe to index concurrently in Godot 4.3.
	var kind := ""
	var count := 0
	match region_id:
		"shore":
			kind = "bird"
			count = 5
		"ridge":
			kind = "whistle"
			count = 2
		"badlands":
			kind = "crackle"
			count = 26
		"canyon":
			kind = "hawk"
			count = 1
		"peaks":
			kind = "crack"
			count = 2
		"marsh":
			kind = "frog"
			count = 14
		_:
			return events
	for i in count:
		events.append([kind, rng.randf_range(0.2, LOOP_SECONDS - 1.4), rng.randf_range(0.8, 1.25), rng.randf()])
	return events


static func _add_event(out: PackedFloat32Array, _region_id: String, event: Array, count: int) -> void:
	var kind: String = event[0]
	var start := int(float(event[1]) * SAMPLE_RATE)
	var pitch: float = event[2]
	var variant: float = event[3]
	match kind:
		"bird":
			# Two falling chirps.
			for c in 2:
				var at := start + c * int(0.16 * SAMPLE_RATE)
				var length := int(0.09 * SAMPLE_RATE)
				for i in length:
					var u := float(i) / length
					var freq := (3600.0 - 1500.0 * u) * pitch
					out[(at + i) % count] += sin(TAU * freq * i / SAMPLE_RATE) * sin(PI * u) * 0.05
		"whistle":
			var length := int(1.2 * SAMPLE_RATE)
			for i in length:
				var u := float(i) / length
				var freq := (820.0 + 160.0 * sin(u * PI * 2.0)) * pitch
				out[(start + i) % count] += sin(TAU * freq * i / SAMPLE_RATE) * sin(PI * u) ** 2 * 0.018
		"crackle":
			var length := int(0.012 * SAMPLE_RATE)
			for i in length:
				var u := float(i) / length
				out[(start + i) % count] += (variant * 2.0 - 1.0) * (1.0 - u) * 0.16 * sin(TAU * 1700.0 * pitch * i / SAMPLE_RATE)
		"hawk":
			# Falling cry with two canyon echoes.
			for echo in 3:
				var at := start + echo * int(0.42 * SAMPLE_RATE)
				var level := 0.06 * pow(0.45, echo)
				var length := int(0.6 * SAMPLE_RATE)
				for i in length:
					var u := float(i) / length
					var freq := (2500.0 - 900.0 * u) * pitch
					out[(at + i) % count] += sin(TAU * freq * i / SAMPLE_RATE + 2.0 * sin(TAU * 30.0 * i / SAMPLE_RATE)) * sin(PI * u) * level
		"crack":
			# Distant ice or rock settling: a dull thump.
			var length := int(0.25 * SAMPLE_RATE)
			for i in length:
				var u := float(i) / length
				out[(start + i) % count] += sin(TAU * 70.0 * pitch * i / SAMPLE_RATE) * exp(-u * 9.0) * 0.08
		"frog":
			# Pulsed croak.
			var pulses := 4 + int(variant * 4.0)
			for p in pulses:
				var at := start + p * int(0.055 * SAMPLE_RATE)
				var length := int(0.035 * SAMPLE_RATE)
				for i in length:
					var u := float(i) / length
					var tone := sin(TAU * 140.0 * pitch * i / SAMPLE_RATE) + 0.5 * sin(TAU * 420.0 * pitch * i / SAMPLE_RATE)
					out[(at + i) % count] += tone * sin(PI * u) * 0.035
