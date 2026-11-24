extends RefCounted
## Generated fixtures for the voice verifier and the matched battle benchmark.

const GROUPS := {
	"voice_interact": {
		"variants": ["voice_uga_a.wav", "voice_uga_b.wav", "voice_uga_c.wav",
			"voice_booga_a.wav", "voice_booga_b.wav", "voice_booga_c.wav"],
		"gain_db": 9.0,
	},
	"voice_hit": {
		"variants": ["voice_grunt_a.wav", "voice_grunt_b.wav", "voice_grunt_c.wav", "voice_grunt_d.wav"],
		"gain_db": -15.0,
	},
}


static func install(sound: Node) -> bool:
	var directory := "user://voice-test-tones"
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return false
	var path := directory.path_join("variant_groups.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(GROUPS))
	file.close()

	# Register the tones in the resource cache so the ordinary WAV loader can resolve the manifest.
	var tones: Array[AudioStreamWAV] = []
	for cue in GROUPS:
		for filename in GROUPS[cue]["variants"]:
			var stream := _tone(175.0 + 20.0 * tones.size())
			stream.take_over_path(directory.path_join(filename))
			tones.append(stream)
	sound._load_sfx_variants(path)
	return sound._get_sfx_stream("voice_interact") is AudioStreamRandomizer \
		and sound._get_sfx_stream("voice_hit") is AudioStreamRandomizer


static func _tone(frequency: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 11025
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var sample_count := roundi(0.8 * stream.mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var envelope := minf(1.0, float(mini(i, sample_count - 1 - i)) / 220.0)
		var sample := roundi(sin(TAU * frequency * i / stream.mix_rate) * 900.0 * envelope)
		bytes.encode_s16(i * 2, sample)
	stream.data = bytes
	return stream
