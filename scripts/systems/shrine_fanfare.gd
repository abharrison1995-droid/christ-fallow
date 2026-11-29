extends Node3D
## Short shrine fanfare: an activation cue after the player confirms a shrine and a larger victory payoff
## when its trial is won. Failure plays neither.
##
## Audio uses `shrine_activate` and `shrine_victory` through the SFX bus, so Master and SFX volume and mute
## apply. A promoted WAV under res://assets/audio/sfx wins; otherwise a short cue synthesised here is
## registered as the fallback. Reduced Motion keeps the light and colour but drops expansion, rising and
## particles, fading each element in place.

const SAMPLE_RATE := 22050
const ACTIVATE_SECONDS := 1.4
const VICTORY_SECONDS := 2.4
const GOLD := Color(1.0, 0.74, 0.36)
const REGION_SPARK := {
	"home": Color(1.0, 0.86, 0.45), "forest": Color(0.72, 1.0, 0.52), "shore": Color(0.62, 0.9, 1.0),
	"ridge": Color(1.0, 0.82, 0.6), "badlands": Color(1.0, 0.46, 0.2), "canyon": Color(1.0, 0.66, 0.4),
	"peaks": Color(0.82, 0.92, 1.0), "marsh": Color(0.74, 0.95, 0.62),
}

## Records of every fanfare played: {kind, id, audio, reduced_motion, msec}.
var events: Array[Dictionary] = []
var _registered := false


func play(kind: String, id: String, at: Vector3, region_id: String) -> Dictionary:
	_register_audio()
	var reduced: bool = Preferences.get_value("reduced_motion") == true
	var cue := "shrine_activate" if kind == "activate" else "shrine_victory"
	var audio: bool = SoundManager.play_ui_sfx(cue, 0.0)
	var record := {"kind": kind, "id": id, "audio": audio, "reduced_motion": reduced, "msec": Time.get_ticks_msec()}
	events.append(record)
	var effect := Node3D.new()
	effect.name = "Fanfare_%s_%s" % [kind, id]
	add_child(effect)
	effect.global_position = at
	var victory := kind == "victory"
	var duration := VICTORY_SECONDS if victory else ACTIVATE_SECONDS
	var spark: Color = REGION_SPARK.get(region_id, GOLD)
	var tween := effect.create_tween().set_parallel(true)
	var rings := 2 if victory else 1
	for r in rings:
		var ring := _ring(effect, GOLD if r == 0 else spark)
		var end_radius := (11.0 if victory else 7.0) - r * 3.0
		var delay := r * 0.35
		var material := ring.material_override as StandardMaterial3D
		if reduced:
			ring.scale = Vector3.ONE * end_radius
			tween.tween_property(material, "albedo_color:a", 0.0, duration).from(0.75).set_delay(delay)
		else:
			ring.scale = Vector3.ONE * 1.4
			tween.tween_property(ring, "scale", Vector3.ONE * end_radius, duration * 0.7).set_delay(delay) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(material, "albedo_color:a", 0.0, duration * 0.75).from(0.85).set_delay(delay)
	var column := _column(effect, 22.0 if victory else 13.0, spark if victory else GOLD)
	var column_material: StandardMaterial3D = column.get_meta("material")
	if reduced:
		tween.tween_property(column_material, "albedo_color:a", 0.0, duration).from(0.5 if victory else 0.32)
	else:
		column.scale = Vector3(1.0, 0.05, 1.0)
		tween.tween_property(column, "scale", Vector3.ONE, duration * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(column_material, "albedo_color:a", 0.0, duration * 0.9).from(0.6 if victory else 0.38)
		effect.add_child(_sparks(spark, 70 if victory else 24, victory))
	var light := OmniLight3D.new()
	light.light_color = spark if victory else GOLD
	light.light_energy = 3.0 if victory else 1.2
	light.omni_range = 15.0 if victory else 8.0
	light.position.y = 2.0
	light.shadow_enabled = false
	effect.add_child(light)
	tween.tween_property(light, "light_energy", 0.0, duration)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(effect) and effect.get_parent() != null:
			effect.get_parent().remove_child(effect)
			effect.queue_free())
	return record


func count(kind: String) -> int:
	return events.filter(func(event: Dictionary) -> bool: return event["kind"] == kind).size()


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	material.disable_receive_shadows = true
	return material


func _ring(parent: Node3D, color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = _material(color)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.25
	parent.add_child(ring)
	return ring


## Returns a base pivot so the column grows from the ground; its material is stored as the "material" meta.
func _column(parent: Node3D, height: float, color: Color) -> Node3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.12
	cylinder.bottom_radius = 0.55
	cylinder.height = height
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	cylinder.radial_segments = 12
	var column := MeshInstance3D.new()
	column.mesh = cylinder
	column.material_override = _material(color)
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pivot := Node3D.new()
	pivot.name = "ColumnPivot"
	pivot.set_meta("material", column.material_override)
	parent.add_child(pivot)
	pivot.add_child(column)
	column.position.y = height * 0.5
	return pivot


func _sparks(color: Color, amount: int, burst: bool) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = 1.6 if burst else 1.1
	particles.one_shot = true
	particles.explosiveness = 0.85 if burst else 0.4
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position.y = 0.6
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_radius = 1.6
	process.emission_ring_inner_radius = 0.8
	process.emission_ring_height = 0.2
	process.direction = Vector3.UP
	process.spread = 28.0 if burst else 14.0
	process.initial_velocity_min = 4.0 if burst else 2.5
	process.initial_velocity_max = 9.0 if burst else 4.5
	process.gravity = Vector3(0.0, -3.0, 0.0)
	process.color = color
	process.scale_min = 0.7
	process.scale_max = 1.2
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var material := _material(color)
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	particles.draw_pass_1 = quad
	particles.emitting = true
	return particles


# --- audio ---------------------------------------------------------------------------------------------------

func _register_audio() -> void:
	if _registered:
		return
	_registered = true
	SoundManager.register_fallback_sfx("shrine_activate", _wav(synthesize("activate")))
	SoundManager.register_fallback_sfx("shrine_victory", _wav(synthesize("victory")))


static func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream


static func _drum(out: PackedFloat32Array, at: float, pitch: float, level: float, rng: RandomNumberGenerator) -> void:
	var start := int(at * SAMPLE_RATE)
	var length := int(0.55 * SAMPLE_RATE)
	var phase := 0.0
	for i in mini(length, out.size() - start):
		var t := float(i) / SAMPLE_RATE
		phase += TAU * pitch * (1.0 + 0.9 * exp(-t * 30.0)) / SAMPLE_RATE
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 160.0) * 0.4
		out[start + i] += (sin(phase) * exp(-t * 7.0) + click) * level


static func _tone(out: PackedFloat32Array, at: float, seconds: float, from_hz: float, to_hz: float, level: float,
		harmonics: int, attack: float) -> void:
	var start := int(at * SAMPLE_RATE)
	var length := int(seconds * SAMPLE_RATE)
	var phase := 0.0
	for i in mini(length, out.size() - start):
		var u := float(i) / length
		var t := float(i) / SAMPLE_RATE
		var freq := lerpf(from_hz, to_hz, smoothstep(0.0, 0.8, u)) * (1.0 + 0.006 * sin(TAU * 5.2 * t))
		phase += TAU * freq / SAMPLE_RATE
		var value := 0.0
		for h in range(1, harmonics + 1):
			value += sin(phase * h) / float(h * h if harmonics > 3 else h)
		var envelope := minf(1.0, t / attack) * pow(1.0 - u, 1.6)
		out[start + i] += value * envelope * level


static func _chime(out: PackedFloat32Array, at: float, hz: float, level: float) -> void:
	var start := int(at * SAMPLE_RATE)
	var length := int(1.3 * SAMPLE_RATE)
	for i in mini(length, out.size() - start):
		var t := float(i) / SAMPLE_RATE
		out[start + i] += (sin(TAU * hz * t) + 0.3 * sin(TAU * hz * 2.76 * t)) * exp(-t * 3.2) * level


## Deterministic PCM for the two cues (16-bit little-endian, mono).
static func synthesize(kind: String) -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var out := PackedFloat32Array()
	if kind == "activate":
		out.resize(int(1.7 * SAMPLE_RATE))
		_drum(out, 0.0, 62.0, 0.9, rng)
		# Bone rattle.
		for i in range(int(0.05 * SAMPLE_RATE), int(0.7 * SAMPLE_RATE)):
			var t := float(i) / SAMPLE_RATE
			out[i] += rng.randf_range(-1.0, 1.0) * 0.09 * maxf(0.0, sin(TAU * 17.0 * t)) * (1.0 - t / 0.7)
		_tone(out, 0.22, 1.4, 392.0, 523.25, 0.22, 2, 0.12)
	else:
		out.resize(int(3.1 * SAMPLE_RATE))
		_drum(out, 0.0, 58.0, 0.7, rng)
		_drum(out, 0.26, 66.0, 0.75, rng)
		_drum(out, 0.52, 78.0, 0.8, rng)
		_drum(out, 0.9, 52.0, 1.0, rng)
		for hz: float in [196.0, 293.66, 392.0]:
			_tone(out, 0.9, 2.15, hz * 0.94, hz, 0.11, 5, 0.14)
		_chime(out, 1.02, 1567.98, 0.09)
		_chime(out, 1.18, 2093.0, 0.08)
		_chime(out, 1.34, 2637.02, 0.07)
	var peak := 0.0001
	for value in out:
		peak = maxf(peak, absf(value))
	var bytes := PackedByteArray()
	bytes.resize(out.size() * 2)
	var gain := 0.82 / peak * 32767.0
	for i in out.size():
		# Short fade-out guards against an end click.
		var tail := minf(1.0, float(out.size() - i) / 400.0)
		bytes.encode_s16(i * 2, clampi(int(out[i] * gain * tail), -32768, 32767))
	return bytes
