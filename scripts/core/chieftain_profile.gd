extends RefCounted
## Create Your Chieftain's choices (V1 Jobs 6 and 13; docs/design/CHIEFTAIN_CREATOR.md C1 to C3): the leader's
## body, skin tone, face, starter attire and voice. Stateless. A body is one of the lineage's four adult rigs, and
## it decides the Chieftain's gender. Skin tones and faces are UnitLook's. The starter attire is the tribe's
## GameData.TRIBAL_ATTIRES choice. A voice is one of the three voice_interact take groups. An empty profile keeps
## the old look: a male leader whose body comes from the unit ID, in the lineage's own skin, speaking from the
## shared pool.

const UnitLook = preload("res://scripts/entities/unit_look.gd")

const BODIES := ["broad", "cropped", "braided", "twin_knots"]
const FEMALE_BODIES := ["braided", "twin_knots"]
const BODY_LABELS := {"broad": "Broad", "cropped": "Cropped", "braided": "Braided", "twin_knots": "Twin Knots"}
const DEFAULT_BODY := "broad"
const VOICES := ["A", "B", "C"]
const DEFAULT_VOICE := "A"
const SHARED_VOICE_CUE := "voice_interact"
## The other party answers the Chieftain's line after this beat (owner, 8 Dec 2026).
const REPLY_DELAY := 0.5
## Scripted runs can start every new campaign with a chosen Chieftain, for example the female-leader gate.
const QA_BODY_ARG := "--chieftain-body="
const QA_VOICE_ARG := "--chieftain-voice="
const QA_LINEAGE_ARG := "--chieftain-lineage="
const QA_SKIN_ARG := "--chieftain-skin="
const QA_FACE_ARG := "--chieftain-face="
const QA_ATTIRE_ARG := "--chieftain-attire="
const QA_ARGS := [QA_BODY_ARG, QA_VOICE_ARG, QA_LINEAGE_ARG, QA_SKIN_ARG, QA_FACE_ARG, QA_ATTIRE_ARG]


static func is_body(body_id: Variant) -> bool:
	return body_id is String and body_id in BODIES


static func body_gender(body_id: String) -> int:
	return GameData.Gender.FEMALE if body_id in FEMALE_BODIES else GameData.Gender.MALE


## Whether an adult of this gender can wear this body.
static func fits(gender: int, body_id: Variant) -> bool:
	return is_body(body_id) and body_gender(str(body_id)) == gender


static func body_label(body_id: String) -> String:
	return "%s (%s)" % [str(BODY_LABELS.get(body_id, body_id.capitalize())),
		"F" if body_gender(body_id) == GameData.Gender.FEMALE else "M"]


static func is_voice(voice_id: Variant) -> bool:
	return voice_id is String and voice_id in VOICES


## The take group a voice speaks from: voice_interact_a, _b or _c, or the shared pool.
static func voice_cue(voice_id: String) -> String:
	return SHARED_VOICE_CUE + "_" + voice_id.to_lower() if is_voice(voice_id) else SHARED_VOICE_CUE


## A Chieftain with a chosen voice speaks first. Returns how long the other party waits before answering:
## REPLY_DELAY, or 0 for a leader without a chosen voice, who stays quiet as before.
static func chieftain_speaks(chieftain: Node) -> float:
	if not is_instance_valid(chieftain) or not is_voice(chieftain.get("voice_id")):
		return 0.0
	chieftain.play_voice(SHARED_VOICE_CUE)
	return REPLY_DELAY


## The other party's answer, now or after the Chieftain's beat.
static func reply(other: Node, delay: float, cue: String = SHARED_VOICE_CUE) -> void:
	if not is_instance_valid(other):
		return
	if delay <= 0.0 or not other.is_inside_tree():
		other.play_voice(cue)
		return
	# The timer holds the id, not the node: a speaker freed during the beat (an unloaded cave) answers no one.
	var other_id := other.get_instance_id()
	other.get_tree().create_timer(delay).timeout.connect(func() -> void:
		var speaker := instance_from_id(other_id) as Node
		if is_instance_valid(speaker):
			speaker.play_voice(cue))


## The voice pitch HumanUnit uses, before its small per-unit spread.
static func base_pitch(gender: int, lineage: int, is_child: bool = false) -> float:
	var pitch := 1.4 if is_child else (1.15 if gender == GameData.Gender.FEMALE else 0.9)
	match lineage:
		GameData.Lineage.GOLIATH:
			pitch *= 0.90
		GameData.Lineage.SWIFT_KIN:
			pitch *= 1.08
	return pitch


static func is_attire(attire: Variant) -> bool:
	return attire is String and GameData.TRIBAL_ATTIRES.has(attire)


## Keeps only a valid body, skin tone, face, starter attire and voice. Returns {} when none is set, so the leader
## spawns as before.
static func normalize(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	if is_body(raw.get("body_variant")):
		out["body_variant"] = str(raw["body_variant"])
		out["gender"] = body_gender(out["body_variant"])
	if UnitLook.is_skin_tone(raw.get("skin_tone")):
		out["skin_tone"] = str(raw["skin_tone"])
	if UnitLook.is_face_preset(raw.get("face_preset")):
		out["face_preset"] = str(raw["face_preset"])
	if is_attire(raw.get("tribal_attire")):
		out["tribal_attire"] = str(raw["tribal_attire"])
	if is_voice(raw.get("voice_id")):
		out["voice_id"] = str(raw["voice_id"])
	return out


## Scripted runs: --chieftain-body=, --chieftain-skin=, --chieftain-face=, --chieftain-attire= and
## --chieftain-voice= replace that choice, even one made on the screen, so suites that start through Create Your
## Chieftain can run with another Chieftain.
static func with_command_line(profile: Dictionary, args: PackedStringArray) -> Dictionary:
	var merged := profile.duplicate()
	for argument: String in args:
		if argument.begins_with(QA_BODY_ARG):
			merged["body_variant"] = argument.trim_prefix(QA_BODY_ARG)
		elif argument.begins_with(QA_VOICE_ARG):
			merged["voice_id"] = argument.trim_prefix(QA_VOICE_ARG).to_upper()
		elif argument.begins_with(QA_SKIN_ARG):
			merged["skin_tone"] = argument.trim_prefix(QA_SKIN_ARG).to_lower()
		elif argument.begins_with(QA_FACE_ARG):
			merged["face_preset"] = argument.trim_prefix(QA_FACE_ARG).to_lower().replace("-", "_")
		elif argument.begins_with(QA_ATTIRE_ARG):
			merged["tribal_attire"] = argument.trim_prefix(QA_ATTIRE_ARG).to_lower().replace("-", "_")
	return normalize(merged)


static func has_command_line(args: PackedStringArray) -> bool:
	for argument: String in args:
		for prefix: String in QA_ARGS:
			if argument.begins_with(prefix):
				return true
	return false


## A QA run can start as any playable lineage, for example --chieftain-lineage=peaksmen.
static func command_line_lineage(args: PackedStringArray, fallback: int) -> int:
	for argument: String in args:
		if argument.begins_with(QA_LINEAGE_ARG):
			var key := argument.trim_prefix(QA_LINEAGE_ARG).to_upper().replace("-", "_")
			if GameData.Lineage.has(key) and int(GameData.Lineage[key]) in GameData.PLAYABLE_LINEAGES:
				return int(GameData.Lineage[key])
			push_warning("Unknown or unplayable QA lineage: " + key)
	return fallback
