extends Node3D
## The Waking Hollow opening cavern and its additive v5 state (docs/design/OPENING_CAVERN_DESIGN.md).
## New Game can start the chieftain just outside its mouth. The valley clock holds at 07:30 on Day 1
## until the chieftain leaves through the Exit Slope; a rockfall then seals the cavern.
## The ember camp teaches gathering and shield use before a cave lion. The old waking_whelp ID
## stays in saves. A sound and a trail of coals lead to the shrine that releases the den guardian.
## Phase 3 puts Ash Horn in Room 5 (OpeningCavernBoss) with a pre-boss checkpoint at the den threshold,
## his transformation, the bone gate and his loot bundle. Phase 4 binds his captive in the Captive Pen
## (OpeningCavernCaptive). Legacy saves retain the food hire. The joined story
## uses BarriusRescue to free him and accept his help without spending food.

const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const CaveCommon = preload("res://scripts/systems/cave_interior_common.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const Foes = preload("res://scripts/systems/opening_cavern_foes.gd")
const Boss = preload("res://scripts/systems/opening_cavern_boss.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const HUDDrawers = preload("res://scripts/ui/hud_drawers.gd")
const Captive = preload("res://scripts/systems/opening_cavern_captive.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
const Dressing = preload("res://scripts/systems/opening_cavern_dressing.gd")
const SHIELD_MODEL := "res://assets/models/gear/wood_shield.glb"
const FENCE_MODEL := Dressing.HOLLOW + "hollow_bone_fence.glb"
const AMBIENCE := preload("res://assets/audio/cave/cave_deep_rumble_loop.ogg")
const AMBIENCE_GAIN := 0.15
## The bone fence section's length and post height, in metres.
const FENCE_SECTION := 2.0
const FENCE_HEIGHT := 1.5

const INTERIOR_ORIGIN := Layout.ORIGIN
const STATES := ["", "pending", "completed", "skipped"]
const MOUTH_REACH := 5.5
const PROMPT_REACH := 16.0
## Unique landmarks the mouth never clears or overlaps; the world generator keeps references to them.
const PROTECTED_NODE_TYPES := ["CAVEMAN_CAVE", "SIGNATURE_DEPOSIT", "SEASONAL_DEPOSIT", "SEASONAL_SCENERY"]
const LANDMARK_CLEARANCE := 16.0
const ENTRY_PROMPT_ARM := 9.0
const ENTRY_PROMPT_REACH := 5.0
const INTERACT_REACH := 2.8
const SPAWN_DISTANCE := 6.5
const LEVEL_MILESTONE := "opening_cavern_alpha"
const XP_SOURCE := "Waking Hollow"
const HUNTER_REMAINS := Vector3(21.5, 0.0, 4.5)
const CACHE_POINT := Vector3(3.5, 0.0, 38.0)
const SHRINE := Vector3(43.8, 0.0, -27.65)
const CALL := "Something stirs beneath the stone. You try to turn away, but your feet carry you closer."
const CAPTIVE_POINT := Vector3(25.0, 0.0, -43.5)
const GATHER_REACH := 2.4
## Room 1's hand gathers (the Job 1 hand-collect rule): Interact takes each once and credits the guide's
## harvest step and the early solo-gathering XP.
const GATHERABLES := {
	"cave_forage": {"label": "Cave forage", "at": Vector3(-7.0, 0.0, 44.0), "resource": "food", "amount": 2.0,
		"verb": "Gathered", "color": Color(0.62, 0.86, 0.48)},
	"flint_nodule": {"label": "Flint nodule", "at": Vector3(3.5, 0.0, 48.5), "resource": "flint", "amount": 1.0,
		"verb": "Picked up", "color": Color(0.86, 0.78, 0.57)},
	"deadwood": {"label": "Deadwood", "at": Vector3(-2.5, 0.0, 40.0), "resource": "wood", "amount": 2.0,
		"verb": "Gathered", "color": Color(0.80, 0.62, 0.40)},
}
const GATHER_ORDER := ["cave_forage", "flint_nodule", "deadwood"]
## The hide target in the Fallen Hunter's chamber, faced toward his remains, for the javelin lesson.
const TARGET_POINT := Vector3(13.0, 0.0, 1.5)
const TARGET_META := "waking_hide_target"
## Ash Horn loot is independent of the story rescue.
const LOOT := {"food": 5.0, "hide": 1.0}
const LOOT_REACH := 2.6
const GATE_REACH := 2.8
const BOSS_CHALLENGE_REACH := 3.5
## Layout.ROOMS index of Ash Horn's Den, whose checkpoint is the den threshold.
const BOSS_ROOM := 4
## "Join me" costs the existing food offering, paid once Ash Horn's bundle is in hand (§5).
const JOIN_COST := 3.0
## The command tutorial (§6): nothing before the hire, then Follow, then Hold, then done.
const COMMAND_NONE := 0
const COMMAND_FOLLOW := 1
const COMMAND_HOLD := 2
const COMMAND_DONE := 3
const DESPERATE_NOTE := "Not every tribesman is this desperate. Roaming ferals in the valley are wary. Most take several Food offerings before they trust you, or you can subdue them and win them over at a Shaman Shack."
const OBJECTIVE_TEXT := [
	"Enter the cave",
	"Defeat Ash Horn Ascendant",
	"Free Barrius of Ugh",
	"Leave the cave",
	"Found your own place, wherever you wish",
]

const Story = preload("res://scripts/systems/hollow_story.gd")
var story: Node3D


func start_story(beat := "prologue") -> void:
	if is_instance_valid(story) or not is_instance_valid(GameState.get_faction_leader(0)):
		return
	if beat == "joined" or (holds_world() and active == (beat == "wake")):
		story = Story.new()
		add_child(story)
		story.begin(self, GameState.get_faction_leader(0), beat)


func clear_story() -> void:
	if is_instance_valid(story):
		story.restore()
		remove_child(story)
		story.queue_free()
		story = null


var state := ""
var active := false
## Contract with PlayerController and the camera rig: embers, fungus and daylight light this cave.
var torch_lit := false
var entered := false
var cache_taken := false
var spears_taken := false
var shield_taken := false
var shrine_awake := false
var _coal_trail: Node3D
var _seal_paint: MeshInstance3D
var ascended := false
var boss_defeated := false
var tribesman_taken := false
var left_cave := false
var founding_pending := false
var checkpoint := 0
## Room 1 gathers taken and Phase 2 foes defeated, by stable id; both persist in the optional v5 block.
var gathered: Dictionary = {}
var defeated: Dictionary = {}
var target_struck := false
## Phase 3: Ash Horn's bundle, taken once; optional in the v5 block.
var loot_taken := false
## Phase 4, optional in the v5 block: the hired follower's unit id (0 before the hire), a refused dialogue
## (the captive can still be asked again before the exit) and the command tutorial's progress.
var captive_unit_id := 0
var guide_unit_id := 0
var guide_released := false
var healer_released := false
var guide_warning_complete := false
var refused := false
var command_tutorial := COMMAND_NONE
## Who spoke when the dialogue opened, for the verifier: "chieftain:<voice>" or "chieftain:silent", then the captive's beat.
var voice_log: Array[String] = []
var mouth_position := Vector3.INF
var mouth_yaw := 0.0
var _interior: Node3D
var _exterior: Node3D
var _exit_yew: MeshInstance3D
var _rubble: Node3D
var _prompt: Label3D
var _gate: Node3D
var _stones: Node3D
var _slide := 0.0
var _cache_standin: Node3D
## Ash Horn while he lives in the den; null after the final collapse or the interior is retired.
var _boss: CharacterBody3D
var _loot: Node3D
## The bound captive while he waits in the pen; null once hired or with the interior retired.
var _captive: CharacterBody3D
## The chieftain's recent footholds inside the cave, which the follower walks on Follow.
var _leader_trail: Array = []
var _hunter_gear: Node3D
var _target: Node3D
var _gather_props: Dictionary = {}
var _labels: Dictionary = {}
## Fire and torch lights the art pass flickers while the interior is live.
var _flames: Array[OmniLight3D] = []
var _ambience: AudioStreamPlayer
var _ambience_gain := 0.0
var _pebble_hint_given := false
var _card_signature := ""
## The entry prompt appears only on the way back, once the leader has walked into the Hollow.
var _entry_prompt_armed := false
var _step_index := 0


func _ready() -> void:
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "WakingHollowAmbience"
	_ambience.bus = SoundManager.BUS_AMBIENCE
	var bed := AMBIENCE.duplicate() as AudioStreamOggVorbis
	bed.loop = true
	_ambience.stream = bed
	_ambience.volume_db = -80.0
	add_child(_ambience)
	set_process(true)


func _exit_tree() -> void:
	if active:
		_set_cave_mode(false)


func _process(delta: float) -> void:
	_update_ambience(delta)
	if state.is_empty() or GameState.is_paused:
		return
	if founding_pending and GameState.game_active:
		_offer_founding()
		if GameState.is_paused:
			return
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if active and boss_defeated and is_instance_valid(_stones):
		var step := minf(delta, 1.0 - _slide)
		_slide += step
		for stone in _stones.get_children():
			var sign_x := -1.0 if stone.get_index() < 3 else 1.0
			stone.position += Vector3(sign_x * 4.0, -6.0 * _slide, -sign_x) * step
			stone.rotation.z -= sign_x * step
		if _slide >= 1.0:
			_interior.remove_child(_stones)
			_stones.queue_free()
			_stones = null
	if active and not _flames.is_empty():
		Dressing.flicker(_flames, float(Time.get_ticks_msec()) * 0.001)
	if active and is_instance_valid(leader):
		var local := leader.global_position - INTERIOR_ORIGIN
		if local.y < Layout.CHASM_DEPTH - 1.5 or local.y > 20.0 or not is_cave_position(leader.global_position):
			_teleport(leader, _checkpoint_position(), GameState.player_controller)
		else:
			_note_trail(leader.global_position)
			var room := Layout.room_index_at(local)
			if room > checkpoint:
				var passed_lion := checkpoint < 2 and room >= 2 and not defeated.has(Foes.WHELP[0])
				checkpoint = room
				if passed_lion and not shrine_awake:
					_signal_shrine(leader.global_position)
				if room == BOSS_ROOM and not boss_defeated:
					GameState.push_log("Checkpoint: the threshold of Ash Horn's den. If he bests you, you will come to here.", "info")
			var from_entry := Vector2(local.x - Layout.ENTRY.x, local.z - Layout.ENTRY.z).length()
			if story == null and from_entry > ENTRY_PROMPT_ARM:
				_entry_prompt_armed = true
			var entry_label: Label3D = _labels.get("EntryPrompt")
			if is_instance_valid(entry_label):
				entry_label.visible = _entry_prompt_armed and from_entry <= ENTRY_PROMPT_REACH
		_update_interior_labels()
	if is_pending():
		# The card follows the contextual action on both sides of the mouth.
		var card := context_action() + "|" + current_hint()
		if card != _card_signature:
			_card_signature = card
			_refresh_hud()
	_update_exterior_prompt(leader)
	if left_cave:
		_update_exit_sightline(leader)
	if state == "pending" and left_cave and GameState.factions.has(0) and GameState.factions[0].get("is_founded") == true:
		state = "completed"
		if not GameState.tutorial_skipped:
			GameState.push_log("Your tribe has a home of its own. The Awakening Guide continues.", "success")
		_refresh_hud()


# ---- Campaign API ------------------------------------------------------------------------------

func is_pending() -> bool:
	return state == "pending"


## True while the opening holds the valley clock, Peace Buffer and rival timers.
func holds_world() -> bool:
	return state == "pending" and not left_cave


func is_active() -> bool:
	return active


func objective_rows() -> Array[Dictionary]:
	var founded: bool = GameState.factions.has(0) and GameState.factions[0].get("is_founded") == true
	if not boss_defeated:
		var steps: Array[Dictionary] = [{"text": "Enter the cave", "done": entered}]
		if not cache_taken:
			steps.append({"text": "Collect four spears", "done": spears_taken})
			steps.append({"text": "Collect the wood shield", "done": shield_taken})
		elif checkpoint < 2 and not defeated.has(Foes.WHELP[0]) and not shrine_awake:
			steps.append({"text": "Pass the cave lion" if contextual_lessons_enabled() else "Defeat the cave lion", "done": false})
		else:
			steps.append({"text": "Investigate the sound", "done": checkpoint >= BOSS_ROOM or shrine_awake})
			steps.append({"text": "Activate the shrine", "done": shrine_awake})
			if shrine_awake:
				steps.append({"text": "Defeat " + (Boss.ASCENDANT if ascended else Boss.DISPLAY_NAME), "done": false})
		return steps
	var done := [entered, boss_defeated, tribesman_taken, left_cave, founded]
	var rows: Array[Dictionary] = []
	for i in OBJECTIVE_TEXT.size():
		rows.append({"text": OBJECTIVE_TEXT[i], "done": bool(done[i])})
	if story != null and not tribesman_taken and not left_cave:
		if story.rescue.stage == "free":
			rows[2]["text"] = "Invite Barrius of Ugh"
	elif (refused or left_cave) and not tribesman_taken:
		rows[2] = {"text": "Barrius of Ugh stayed behind" if left_cave else "Barrius of Ugh remains bound", "done": false, "bypassed": true}
	return rows


func contextual_lessons_enabled() -> bool:
	return "--opening-contextual-lessons-review" in OS.get_cmdline_user_args() and is_instance_valid(story)


func open_lesson_library() -> bool:
	var hud: Node = GameState.hud_controller
	if not contextual_lessons_enabled() or not active or not is_pending() or story.filming or boss_engaged():
		return false
	if not is_instance_valid(hud) or hud.blocks_world_input() or GameState.is_paused:
		return false
	hud.open_dialogue({"lesson": "library"})
	return true


func current_hint() -> String:
	var interact := Preferences.keybind_text("interact")
	var lesson := command_hint()
	if left_cave and not lesson.is_empty():
		return lesson
	if left_cave:
		return "Open [%s] Build and light a Campfire anywhere on valid ground. This is your tribe's home." % Preferences.keybind_text("build_drawer")
	if not active:
		if entered:
			return "Return to the cave mouth and press [%s] to go back into the Waking Hollow." % interact
		return CALL + "  Press [%s] to enter the Waking Hollow." % interact
	if not boss_defeated:
		var room_hint := _room_hint(interact)
		if not room_hint.is_empty():
			return room_hint
		return "Follow the glow through the Hollow to Ash Horn's den, past the low lip ([%s] crouch)." % Preferences.keybind_text("crouch")
	if is_instance_valid(story) and not tribesman_taken:
		if story.rescue.stage == "free":
			return "Talk to Barrius of Ugh [%s] about setting up camp." % interact
		return "Follow the cleared path to the Captive Pen. Press [%s] beside Barrius of Ugh." % interact
	if refused:
		return "You left %s bound. Press [%s] beside him to talk again, or climb the Exit Slope and press [%s] to leave without him." % [
			Captive.DISPLAY_NAME, interact, interact]
	if not loot_taken and story == null:
		return "Ash Horn's bundle lies by the den fire: press [%s] beside it, or the button below. The bone gate stands open beyond." % interact
	if not tribesman_taken:
		return "The bone gate is open. Go through to the Captive Pen, find the captive and press [%s] to talk." % interact
	if not lesson.is_empty():
		return lesson
	return "Climb the Exit Slope and press [%s] to step out into daylight." % interact


## The command tutorial's card text while it runs, or "". Keys follow the live bindings and layout.
func command_hint() -> String:
	match command_tutorial:
		COMMAND_FOLLOW:
			return "%s is yours to command. Click him to inspect him, then order Follow: %s, or the Follow button. He walks at your heel." % [
				Captive.DISPLAY_NAME, order_keys(Data.SquadOrder.FOLLOW)]
		COMMAND_HOLD:
			return "Now order Hold Position: %s, or the Hold button, then walk away. He stays put until you call him with Follow." % \
				order_keys(Data.SquadOrder.HOLD)
	return ""


## How to give an order with the live controls: [G] then a number on the order strip, or F1-F6 in layout A.
static func order_keys(order: int) -> String:
	var row := 0
	for spec: Dictionary in HUDDrawers.TACTICAL_ORDER_SPECS:
		if int(spec["id"]) == order:
			if "--combat-layout-a" in OS.get_cmdline_user_args():
				return "[%s]" % str(spec["direct"])
			return "[%s] then [%d]" % [Preferences.keybind_text("orders"), row + 1]
		row += 1
	return "[%s]" % Preferences.keybind_text("orders")


## Phase 2 coaching for the room the chieftain stands in, or "" once that room's lesson is done.
func _room_hint(interact: String) -> String:
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if not is_instance_valid(leader):
		return ""
	var local: Vector3 = leader.global_position - INTERIOR_ORIGIN
	var room := Layout.room_index_at(local)
	if contextual_lessons_enabled() and story.beat == "joined" and not cache_taken:
		var sector := Layout.walkable_sector_at(Vector2(local.x,local.z))
		if sector == "Mouth Tunnel" and local.z >= 58.0:
			return "Walk towards the embers with WASD or the arrow keys. Kou-ugh follows."
		if sector == "Waking Hollow" and local.z > 52.0 and not leader.is_crouching and not GameState.player_controller.is_foot_airborne():
			return "On clear ground, try [%s] to jump if you wish. Continue towards the fire." % Preferences.keybind_text("jump")
	var guard := Preferences.keybind_text("arm_left")
	var throw := Preferences.keybind_text("javelin")
	if not cache_taken:
		if spears_taken or shield_taken:
			return "Press [%s] at the cache to take %s." % [interact, "the shield" if spears_taken else "the spears"]
		if room == 0 and gathered_count() < GATHER_ORDER.size():
			return "Press [%s] beside forage, flint or deadwood (%d/3). Follow the glow to the spears and shield by the low passage." % [interact, gathered_count()]
		return "Follow the glow to the hunter’s gear by the low passage. Press [%s] to take each item." % interact
	if room <= 1 and checkpoint < 2 and not defeated.has(Foes.WHELP[0]):
		if contextual_lessons_enabled():
			var sector := Layout.walkable_sector_at(Vector2(local.x,local.z))
			if sector in ["Mouth Tunnel", "Waking Hollow"]:
				return "Follow the glow towards the low passage. Your shield and spear are ready."
			if sector in ["Crawl Run", "Low Lip"] or local.distance_to(Layout.LIP) < 5.0 and local.z > Layout.LIP.z:
				return "Keep low through the stone passage." if leader.is_crouching else "Crouch [%s] before the low stone." % Preferences.keybind_text("crouch")
			if sector == "Nook Entry" and leader.is_crouching:
				return "The ceiling rises here. Stand [%s] once clear." % Preferences.keybind_text("crouch")
			if GameState.ammo.spears == 0:
				return "Guard with LMB or [%s] when the lion coils. Recover a gold-bound spear [%s]." % [guard, interact]
			if sector in ["Whelp Nook", "Nook Entry"]:
				return "When the lion coils, guard with LMB or [%s]. [%s] throws a spear; continue past the nook when safe." % [guard, throw]
		if GameState.ammo.spears == 0:
			return "Crouch [%s]. Raise your shield with LMB or [%s] when the lion coils. Recover a gold-bound spear with [%s]." % [Preferences.keybind_text("crouch"), guard, interact]
		return "Crouch [%s] under the low stone. When the cave lion coils, raise your shield with LMB or [%s]. Aim your spear as it lands. [%s] throws." % [Preferences.keybind_text("crouch"), guard, throw]
	if room == 2 and not target_struck:
		if GameState.ammo.spears == 0:
			return "Recover a gold-bound spear with [%s], or skip the target and follow the red coals." % interact
		return "Follow the red coals. Practise on the hide target with [%s] if you wish. Recover your spear with [%s]." % [throw, interact]
	if room == 3 and not gallery_cleared():
		return "Two hyenas at once! Keep both in front of you, steer your shield with LMB or [%s] to block their snaps and strike as they recover. The captive waits beyond the chasm." % guard
	if room == BOSS_ROOM and not boss_defeated:
		if Boss.phase(_boss) == "VOW":
			return "Shockwave! Move out of the marked ground or roll [%s] as it lands." % Preferences.keybind_text("roll")
		if Boss.phase(_boss) == "RISING":
			return "The mask is splitting. Back away and watch the wings."
		if ascended:
			return "Ash Horn Ascendant! Get clear of the marked ground. Roll [%s] past the charge and strike as he recovers." % Preferences.keybind_text("roll")
		if not boss_engaged():
			return "The sound comes from the shrine at the threshold. Press [%s] to awaken it." % interact if not shrine_awake else "Ash Horn waits beyond the shrine. Press [%s] to challenge him again." % interact
		return "Ash Horn! Move your shield across his thrust with LMB or [%s], or raise it just as he strikes to parry. Step aside or roll ([%s]) from his shield bash. Strike while he recovers." % [guard, Preferences.keybind_text("roll")]
	if _trail_lit():
		return "A deep rumble shakes the stone. Follow the red coals past the hide target to the shrine."
	return ""


## True once Ash Horn has noticed the chieftain or been challenged, until he is reset.
func boss_engaged() -> bool:
	return is_instance_valid(_boss) and Boss.state_of(_boss).get("engaged") == true


func gathered_count() -> int:
	var count := 0
	for gather_id: String in GATHER_ORDER:
		if gathered.has(gather_id):
			count += 1
	return count


func gallery_cleared() -> bool:
	for foe_id: String in Foes.GALLERY:
		if not defeated.has(foe_id):
			return false
	return true


## What Interact would do where the chieftain stands, as a short action label for the objective card's
## button, or "" when there is nothing to use. The button and the Interact key share interact().
func context_action() -> String:
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if not is_instance_valid(leader):
		return ""
	if not active:
		return "Enter the Waking Hollow" if not get_outside_interact_target(leader, GameState.player_controller).is_empty() else ""
	var target := _interact_target(leader.global_position - INTERIOR_ORIGIN)
	if target.begins_with("gather:"):
		return "Gather %s" % str(GATHERABLES[target.trim_prefix("gather:")]["label"]).to_lower()
	match target:
		"entry":
			return "Step back outside"
		"exit":
			return "Climb out into daylight"
		"cache":
			return "Take four spears"
		"shield":
			return "Take the wood shield"
		"boss":
			return "Challenge " + (Boss.ASCENDANT if ascended else Boss.DISPLAY_NAME) if shrine_awake else "Activate the shrine"
		"loot":
			return "Take Ash Horn's bundle"
		"gate":
			return "Go through the bone gate"
		"captive":
			return "Talk to Barrius" if story != null and story.rescue.stage == "free" else "Talk to the captive"
	return ""


func use_context_action() -> bool:
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if context_action().is_empty() or not is_instance_valid(leader):
		return false
	return interact(leader, GameState.player_controller) if active else try_interact_outside(leader, GameState.player_controller)


func _can_exit() -> bool:
	return not is_instance_valid(story) or (boss_defeated and tribesman_taken)


func _interact_target(local: Vector3) -> String:
	if story == null and _near(local, Layout.ENTRY, 3.0):
		return "entry"
	if _near(local, Layout.EXIT, 3.2) and _can_exit():
		return "exit"
	for gather_id: String in GATHER_ORDER:
		if not gathered.has(gather_id) and _near(local, GATHERABLES[gather_id]["at"], GATHER_REACH):
			return "gather:" + gather_id
	if not cache_taken and _near(local, CACHE_POINT, INTERACT_REACH):
		return "shield" if spears_taken or (not shield_taken and local.x > CACHE_POINT.x) else "cache"
	if cache_taken and not boss_defeated and not boss_engaged() and _near(local, SHRINE, BOSS_CHALLENGE_REACH):
		return "boss"
	if boss_defeated and not loot_taken and _near(local, Layout.LOOT_POINT, LOOT_REACH):
		return "loot"
	if boss_defeated and _near(local, _gate_center(), GATE_REACH) and _side_of_gate(local) < 0.0:
		return "gate"
	if boss_defeated and not tribesman_taken and _near(local, CAPTIVE_POINT, INTERACT_REACH):
		return "captive"
	return ""


func _gate_center() -> Vector3:
	return Vector3((Layout.GATE_A.x + Layout.GATE_B.x) * 0.5, 0.0, (Layout.GATE_A.y + Layout.GATE_B.y) * 0.5)


## Signed side of the bone gate line for a local point: negative on the den side.
func _side_of_gate(local: Vector3) -> float:
	var along := Layout.GATE_B - Layout.GATE_A
	var den := Vector2(Layout.DEN.x, Layout.DEN.z) - Layout.GATE_A
	return along.cross(Vector2(local.x, local.z) - Layout.GATE_A) * -signf(along.cross(den))


## The next route point toward the current objective, in world space, for the in-cave ground pointer.
## INF outside the cave or once the leader stands at the goal.
func route_waypoint(from_world: Vector3) -> Vector3:
	if not active or state != "pending":
		return Vector3.INF
	var here := from_world - INTERIOR_ORIGIN
	if not cache_taken and not boss_defeated and here.z < 49.0 and here.z >= 35.0 and here.x < 9.0:
		return _local(CACHE_POINT)
	if cache_taken and not shrine_awake and not boss_defeated and here.x > 38.0 and here.z > -36.0:
		return _local(SHRINE)
	if story == null and boss_defeated and not loot_taken and not refused and Layout.room_index_at(here) == BOSS_ROOM:
		return _local(Layout.LOOT_POINT)
	var goal := Layout.ROUTE_DEN if not boss_defeated or (story == null and not loot_taken) else Layout.ROUTE_PEN
	if boss_defeated and (tribesman_taken or (story == null and refused)):
		goal = Layout.ROUTE_EXIT
	var flat := Vector2(here.x, here.z)
	# The leg the leader is nearest to; head for its far end, or the goal if that lies behind.
	var best_leg := 0
	var best_d := INF
	for i in Layout.ROUTE.size() - 1:
		var a: Vector3 = Layout.ROUTE[i]
		var b: Vector3 = Layout.ROUTE[i + 1]
		var d := flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, Vector2(a.x, a.z), Vector2(b.x, b.z)))
		if d < best_d:
			best_d = d
			best_leg = i
	if not cache_taken and not boss_defeated and best_leg >= 2:
		var back: Vector3 = Layout.ROUTE[best_leg]
		if flat.distance_to(Vector2(back.x, back.z)) < 2.5:
			back = Layout.ROUTE[best_leg - 1]
		return _local(back)
	var next := mini(best_leg + 1, goal) if best_leg < goal else goal
	var point: Vector3 = Layout.ROUTE[next]
	if next < goal and flat.distance_to(Vector2(point.x, point.z)) < 2.5:
		point = Layout.ROUTE[next + 1]
	return _local(Vector3(point.x, Layout.floor_y(Vector2(point.x, point.z)), point.z))


## Puts the chieftain back at the start of the furthest room reached, keeping all progress.
func return_to_checkpoint() -> bool:
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if not active or not is_instance_valid(leader):
		return false
	_teleport(leader, _checkpoint_position(), GameState.player_controller, _checkpoint_yaw())
	if is_instance_valid(story):
		story.down_guide()
	# An undefeated Ash Horn is back at full health by his fires, waiting, for a clean retry.
	if not boss_defeated:
		_reset_boss()
	GameState.push_log("Back at the last checkpoint: %s." % str(Layout.ROOMS[clampi(checkpoint, 0, Layout.ROOMS.size() - 1)][0]), "info")
	_refresh_hud()
	return true


## Ash Horn's blow would have felled the chieftain: come to at the den threshold, healed, and face him anew.
func on_chieftain_bested() -> void:
	var leader: CharacterBody3D = GameState.get_faction_leader(0) as CharacterBody3D
	if not active or not is_instance_valid(leader):
		return
	var controller: Node = GameState.player_controller
	if is_instance_valid(controller) and controller.leader_unit == leader:
		controller._chieftain_combat.reset()
		controller.reset_cooldowns()
	leader._stagger_remaining = 0.0
	leader._stun_remaining = 0.0
	leader.set("_knockback_vel", Vector3.ZERO)
	leader.heal(leader.max_hp)
	checkpoint = maxi(checkpoint, BOSS_ROOM)
	_teleport(leader, _checkpoint_position(), controller, _checkpoint_yaw())
	_reset_boss()
	if is_instance_valid(story):
		story.down_guide()
	_play_sfx("cave_rockfall_c", leader.global_position, 0.0, -10.0)
	GameState.push_log("Ash Horn's blow knocks you senseless. You come to at the den threshold, and he waits by his fires again.", "warning")
	_refresh_hud()


## Where the guide beacon should point while the opening is pending outside the cave.
func mouth_target() -> Vector3:
	if not mouth_position.is_finite():
		return Vector3.INF
	return mouth_position + _facing() * 3.0


func begin_new_campaign(leader: Node3D, controller: Node) -> bool:
	reset()
	if not is_instance_valid(leader) or GameState.valley_layout == null:
		return false
	var site := _choose_mouth_site(GameState.valley_layout.camp_position(0))
	if site.is_empty():
		GameState.push_log("The Waking Hollow could not be placed; the campaign begins in the valley.", "warning")
		return false
	mouth_position = site["at"]
	mouth_yaw = site["yaw"]
	state = "pending"
	_clear_mouth_ground()
	# The Chieftain's own tree and rock stand clear of the approach the mouth just cleared.
	if is_instance_valid(GameState.world_node) and GameState.world_node.has_method("place_player_nodes"):
		GameState.world_node.place_player_nodes(mouth_position, mouth_yaw)
	_build_exterior()
	_teleport(leader, _exterior_spawn(), controller, mouth_yaw)
	_remove_day_one_wanderers()
	GameState.ammo.spears = 0
	GameState.push_log(CALL, "info")
	_refresh_hud()
	return true


func get_outside_interact_target(leader: Node3D, controller: Node) -> Dictionary:
	if state.is_empty() or active or not is_instance_valid(leader) or not is_instance_valid(_exterior):
		return {}
	if leader.global_position.distance_squared_to(mouth_target()) > MOUTH_REACH * MOUTH_REACH:
		return {}
	if state != "pending" or left_cave:
		return {}
	if not _entry_refusal(leader, controller).is_empty():
		return {}
	return {
		"id": "outside:waking_hollow",
		"target": _exterior,
		"position": _exterior.to_global(Vector3(0.0, 4.4, 1.2)) + Vector3.UP * 0.45,
		"verb": "Enter",
		"label": "The Waking Hollow",
		"kind": "cavern_entry",
	}


func get_active_interact_target(leader: Node3D, _controller: Node) -> Dictionary:
	if not active or not is_instance_valid(leader):
		return {}
	var target := _interact_target(leader.global_position - INTERIOR_ORIGIN)
	if target.is_empty():
		return {}
	if target.begins_with("gather:"):
		var gid: String = target.trim_prefix("gather:")
		var pos: Vector3 = _local((GATHERABLES[gid]["at"] as Vector3) + Vector3.UP * 1.15)
		return {
			"id": "cavern:" + target,
			"target": null,
			"position": pos,
			"verb": "Gather",
			"label": str(GATHERABLES[gid]["label"]),
			"kind": "cavern_gather",
		}
	match target:
		"entry":
			return {"id": "cavern:entry", "target": null, "position": _local(Layout.ENTRY + Vector3(0.0, 2.5, -0.4)), "verb": "Exit", "label": "Step Outside", "kind": "cavern_entry"}
		"exit":
			return {"id": "cavern:exit", "target": null, "position": _local(Layout.EXIT + Vector3.UP * 2.8), "verb": "Climb Out", "label": "Daylight", "kind": "cavern_exit"}
		"cache", "shield":
			return {"id": "cavern:cache", "position": _local(CACHE_POINT + Vector3.UP * 1.45),
				"verb": "Take spears" if target == "cache" else "Take shield", "kind": "cavern_cache"}
		"boss":
			return {"id": "cavern:boss", "position": _local(SHRINE + Vector3.UP * 1.85),
				"verb": "Challenge" if shrine_awake else "Activate shrine", "kind": "cavern_boss"}
		"loot":
			return {"id": "cavern:loot", "target": null, "position": _local(Layout.LOOT_POINT + Vector3.UP * 1.45), "verb": "Loot", "label": "Ash Horn's Bundle", "kind": "cavern_loot"}
		"gate":
			return {"id": "cavern:gate", "target": null, "position": _local(Vector3(53.0, 2.5, -40.0)), "verb": "Pass", "label": "Bone Gate", "kind": "cavern_gate"}
		"captive":
			return {"id": "cavern:captive", "target": _captive if is_instance_valid(_captive) else null, "position": _local(CAPTIVE_POINT + Vector3.UP * 1.85), "verb": "Talk", "label": Captive.DISPLAY_NAME, "kind": "cavern_captive"}
	return {}


func _target_hint() -> String:
	if not cache_taken:
		return ""
	if GameState.ammo.spears == 0:
		return "Optional · [%s] recover a spear" % Preferences.keybind_text("interact")
	return "[%s] Throw Spear" % Preferences.keybind_text("javelin")


func get_overlay_prompts(_leader_pos: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not active or not is_instance_valid(_interior):
		return out
	if spears_taken and GameState.ammo.spears == 0:
		var leader := GameState.get_faction_leader(0) as Node3D
		if is_instance_valid(leader):
			var drop := GameState.ammo.nearest(GameState, leader, 14.0)
			if drop != null and drop.global_position.distance_to(leader.global_position) > GameState.Ammo.REACH:
				out.append({"id": "cavern:recovery", "interact_id": "spear:%d" % drop.get_instance_id(),
					"position": drop.global_position + Vector3.UP * 1.2, "title": "Fallen spear",
					"tier": "regular", "color": Color("f6be54"), "max_dist": 18.0, "interactable": false})
	# The den header projects into the encounter bar at close range.
	for i in Layout.ROOMS.size():
		if i == BOSS_ROOM and not boss_defeated and boss_engaged():
			continue
		var room_marker: Label3D = _labels.get("Room%d" % (i + 1)) as Label3D
		if is_instance_valid(room_marker) and room_marker.visible and not room_marker.text.is_empty():
			out.append({
				"id": "cavern:room_%d" % (i + 1),
				"position": room_marker.global_position,
				"title": room_marker.text,
				"subtitle": "",
				"tier": "landmark",
				"color": Color("d9c4a3"),
				"max_dist": 18.0,
				"interactable": false,
			})
	var entry_m: Label3D = _labels.get("EntryPrompt") as Label3D
	if is_instance_valid(entry_m) and entry_m.visible:
		out.append({"id": "cavern:entry_lbl", "interact_id": "cavern:entry", "position": entry_m.global_position, "title": "Cave Mouth", "subtitle": "Step back outside", "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 9.0, "interactable": true, "approach_dist": 6.5})
	out.append({"id": "cavern:exit_lbl", "interact_id": "cavern:exit", "position": _local(Layout.EXIT + Vector3.UP * 3.1), "title": "Daylight Exit", "subtitle": "Climb out" if _can_exit() else "Return to the Captive Pen", "tier": "landmark", "color": Color(1.0, 0.93, 0.48), "max_dist": 14.0, "interactable": _can_exit(), "approach_dist": 7.5})
	out.append({"id": "cavern:lip", "position": _local(Layout.LIP + Vector3.UP * 1.6), "title": "Low Lip", "subtitle": "[%s] Crouch" % Preferences.keybind_text("crouch"), "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 9.0, "interactable": false})
	if not cache_taken:
		out.append({"id": "cavern:cache_lbl", "interact_id": "cavern:cache", "position": _local(CACHE_POINT + Vector3.UP * 1.35), "title": "Hunter’s cache", "subtitle": "Shield" if spears_taken else ("Spears" if shield_taken else "Spears & shield"), "tier": "landmark", "color": Color(1.0, 0.93, 0.48), "max_dist": 10.0, "interactable": true, "approach_dist": 7.0})
	if not target_struck:
		var t_sub := _target_hint()
		out.append({"id": "cavern:target", "position": _local(TARGET_POINT + Vector3.UP * 2.5), "title": "Hide Target", "subtitle": t_sub, "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 14.0, "interactable": false})
	for gather_id: String in GATHER_ORDER:
		if not gathered.has(gather_id):
			out.append({"id": "cavern:gather_lbl_" + gather_id, "interact_id": "cavern:gather:" + gather_id, "position": _local((GATHERABLES[gather_id]["at"] as Vector3) + Vector3.UP * 1.05), "title": str(GATHERABLES[gather_id]["label"]), "subtitle": "", "tier": "regular", "color": Color("f1ddbf"), "max_dist": 8.5, "interactable": true, "approach_dist": 6.0})
	if not boss_defeated and not shrine_awake:
		out.append({"id": "cavern:altar", "interact_id": "cavern:boss", "position": _local(SHRINE + Vector3.UP * 1.9),
			"title": "Ash shrine", "subtitle": "Dormant" if cache_taken else "Find the hunter’s gear first",
			"tier": "landmark", "color": Color("ffac76"), "max_dist": 14.0, "interactable": cache_taken, "approach_dist": 6.0})
	if not boss_defeated and is_instance_valid(_boss) and not Boss.BossMechanics.engaged(_boss):
		var b_pos: Vector3 = (_boss as Node3D).global_position + Vector3.UP * (3.55 if ascended else 2.85)
		out.append({"id": "cavern:boss_lbl", "interact_id": "cavern:boss", "position": b_pos, "title": _boss.unit_name, "subtitle": "The mask breaks" if Boss.phase(_boss) == "RISING" else ("Winged demon" if ascended else "Keeper of the shrine"), "tier": "boss", "color": Color(0.96, 0.56, 0.42), "max_dist": 26.0, "interactable": not boss_engaged(), "approach_dist": BOSS_CHALLENGE_REACH + 4.5})
	if boss_defeated and not loot_taken:
		out.append({"id": "cavern:loot_lbl", "interact_id": "cavern:loot", "position": _local(Layout.LOOT_POINT + Vector3.UP * 1.25), "title": "Ash Horn's Bundle", "subtitle": "5 Food · Hide", "tier": "landmark", "color": Color(1.0, 0.93, 0.48), "max_dist": 12.0, "interactable": true, "approach_dist": 7.5})
	if not tribesman_taken:
		var c_title := "%s, a captive" % Captive.DISPLAY_NAME if boss_defeated else "A captive behind the bone fence"
		if is_instance_valid(story) and story.rescue.stage == "free":
			c_title = Captive.DISPLAY_NAME
		out.append({"id": "cavern:captive_lbl", "interact_id": "cavern:captive", "position": _local(CAPTIVE_POINT + Vector3.UP * 2.25), "title": c_title, "subtitle": "", "tier": "leader", "color": Color(1.0, 0.93, 0.48), "max_dist": 20.0, "interactable": boss_defeated, "approach_dist": INTERACT_REACH + 4.5})
	out.append({"id": "cavern:gate_lbl", "interact_id": "cavern:gate", "position": _local(Vector3(53.0, 2.8, -40.0)), "title": "Bone Gate", "subtitle": "Open" if boss_defeated else "Opens when Ash Horn falls", "tier": "landmark", "color": Color("b6dbbf") if boss_defeated else Color("e1b598"), "max_dist": 14.0, "interactable": boss_defeated, "approach_dist": GATE_REACH + 4.0})
	return out


func try_interact_outside(leader: Node3D, controller: Node) -> bool:
	if state.is_empty() or active or not is_instance_valid(leader) or not is_instance_valid(_exterior):
		return false
	if leader.global_position.distance_squared_to(mouth_target()) > MOUTH_REACH * MOUTH_REACH:
		return false
	if state != "pending" or left_cave:
		GameState.push_log("Fallen rock seals the Waking Hollow.", "info")
		return true
	var refusal := _entry_refusal(leader, controller)
	if not refusal.is_empty():
		GameState.push_log(refusal, "warning")
		return true
	return _enter(leader, controller)


func interact(leader: Node3D, controller: Node) -> bool:
	if not active or not is_instance_valid(leader):
		return false
	var target := _interact_target(leader.global_position - INTERIOR_ORIGIN)
	if target.begins_with("gather:"):
		return _gather(target.trim_prefix("gather:"), leader, controller)
	match target:
		"entry":
			return step_outside(leader, controller)
		"exit":
			return emerge(leader, controller)
		"cache", "shield":
			return _take_hunter_gear(leader, target)
		"boss":
			if not shrine_awake:
				shrine_awake = true
				_sync_trail()
				_spawn_boss()
				_play_sfx("cave_rockfall_c", _local(SHRINE), 0.0, -7.0)
				if is_instance_valid(story) and story.play_den_scene(false):
					return true
			Boss.engage(self, _boss)
			return true
		"loot":
			return _take_loot(leader)
		"gate":
			_teleport(leader, _local(Vector3(Layout.GATE_THROUGH.x, Layout.floor_y(Vector2(Layout.GATE_THROUGH.x, Layout.GATE_THROUGH.z)) + 0.04,
				Layout.GATE_THROUGH.z)), controller, atan2(-(CAPTIVE_POINT.x - Layout.GATE_THROUGH.x), -(CAPTIVE_POINT.z - Layout.GATE_THROUGH.z)))
			GameState.push_log("You step through the open bone gate. The Captive Pen lies west.", "info")
			_refresh_hud()
			return true
		"captive":
			return open_captive_dialogue(leader)
	GameState.push_log(current_hint(), "info")
	return true


func seal_story_entry() -> void:
	# Keep the original mouth and daylight for legacy saves.
	if not active or _interior.has_node("StoryRockfall"):
		return
	_interior.get_node("Daylight").hide()
	if not boss_defeated:
		_stones = Node3D.new()
		_interior.add_child(_stones)
		_stones.position = _gate_center()
		_slide = 0.0
		for i in 6:
			var stone := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radial_segments = 7
			mesh.rings = 4
			stone.mesh = mesh
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("56483d").darkened(i * 0.05)
			stone.material_override = material
			_stones.add_child(stone)
			var span := Layout.GATE_B - Layout.GATE_A
			stone.position = Vector3(span.x, 0, span.y) * ((i - 2.5) / 6.0) + Vector3.UP * 0.85
			stone.scale = Vector3(2.2, 1.75 + 0.4 * sin(i), 1.9)
			stone.rotation.z = 0.28 * cos(i)
	var rocks := Node3D.new()
	rocks.name = "StoryRockfall"
	_interior.add_child(rocks)
	rocks.position = Layout.ENTRY + Vector3.BACK * 1.1
	for i in 5:
		var offset := Vector3((i - 2) * 1.1, 1.2, 0.2 * cos(i * 2.0))
		var slab := _box(rocks, "Stone", offset, Vector3(1.8, 4.6, 1.1), Color("605348").darkened(i * 0.06), 0.0)
		slab.rotation.z = 0.22 * sin(i * 2.5)


func step_outside(leader: Node3D, controller: Node) -> bool:
	if not active or story != null:
		return false
	active = false
	_set_cave_mode(false)
	_teleport(leader, _exterior_spawn(), controller, mouth_yaw + PI)
	_retire_interior()
	_bring_follower_out(leader.global_position)
	GameState.push_log("You step back into the clearing. The Waking Hollow waits behind you.", "info")
	_refresh_hud()
	return true


func emerge(leader: Node3D, controller: Node) -> bool:
	if not active or not _can_exit():
		return false
	active = false
	_set_cave_mode(false)
	left_cave = true
	entered = true
	var outside := _exit_to_camp(leader, controller)
	_retire_interior()
	_apply_seal()
	_play_sfx("cave_rockfall_a", mouth_target(), 0.0, -4.0)
	if tribesman_taken:
		_bring_follower_out(outside)
	else:
		_chronicle_left_behind()
	GameState.push_log("Daylight! A rockfall seals the Waking Hollow behind you. Found your own place: light a Campfire on clear ground.", "success")
	founding_pending = is_instance_valid(story) and story.rescue.stage == "party"
	if founding_pending:
		GameState.shrines.camp.prepare_road(GameState, outside, leader)
		# Gathering in the Hollow is optional. Do not fabricate harvests or award XP.
		if not GameState.tutorial_skipped and GameState.tutorial_step == 1:
			GameState.tutorial_step = 2
		_offer_founding()
	else:
		_show_lesson("settlement")
	_refresh_hud()
	return true


func _offer_founding() -> void:
	if not is_pending() or GameState.tutorial_skipped or GameState.factions[0].get("is_founded") == true:
		founding_pending = false
		return
	var hud: Node = GameState.hud_controller
	if not is_instance_valid(hud) or hud.dialogue() != null or GameState.is_paused:
		return
	var lesson: Control = hud.open_dialogue({"lesson": "founding"})
	if is_instance_valid(lesson):
		lesson.closed.connect(_finish_founding_lesson, CONNECT_ONE_SHOT)


func _finish_founding_lesson() -> void:
	founding_pending = false


## Skip from the Awakening Guide: leave the cave and receive everything it would have given.
func skip_opening() -> void:
	if not holds_world():
		return
	if is_instance_valid(story) and story.rescue.stage != "party":
		if story.rescue.stage == "listening":
			story.restore()
		story.rescue.stage = ""
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	var controller: Node = GameState.player_controller
	if active:
		active = false
		_set_cave_mode(false)
		if is_instance_valid(leader):
			_exit_to_camp(leader, controller)
		_retire_interior()
	var needs_follower := not tribesman_taken or follower_unit() == null
	entered = true
	left_cave = true
	if not cache_taken and is_instance_valid(leader):
		if not spears_taken:
			GameState.ammo.spears = GameState.Ammo.CAPACITY
		spears_taken = true
		shield_taken = true
		cache_taken = true
		_equip_cache(leader)
	if not boss_defeated:
		boss_defeated = true
		_grant_level_two()
	if is_instance_valid(leader):
		if needs_follower:
			tribesman_taken = true
			_spawn_follower(leader.global_position)
		else:
			_bring_follower_out(leader.global_position)
	refused = false
	if command_tutorial != COMMAND_DONE:
		command_tutorial = COMMAND_DONE
	GameState.tutorial_harvest_count = maxi(int(GameState.tutorial_harvest_count), 3)
	GameState.tutorial_ordered = true
	state = "skipped"
	preload("res://scripts/core/named_party_companions.gd").on_explicit_skip(self)
	_apply_seal()


func handle_leader_change(old_leader: Node3D, new_leader: Node3D, controller: Node) -> void:
	if not active or old_leader == new_leader:
		return
	active = false
	_set_cave_mode(false)
	if is_instance_valid(old_leader):
		_teleport(old_leader, _exterior_spawn(), controller if controller != null and controller.leader_unit == old_leader else null)
	_retire_interior()


# ---- Interior contract shared with CaveExpedition ----------------------------------------------

func map_focus() -> Vector3:
	return mouth_target() if mouth_position.is_finite() else GameState.valley_layout.camp_position(0)


func is_cave_position(point: Vector3) -> bool:
	var local := point - INTERIOR_ORIGIN
	return point.is_finite() and Vector2(local.x, local.z).length() < Layout.SPACE_RADIUS


func is_valid_saved_actor_position(point: Vector3) -> bool:
	return _is_valid_interior_position(point)


func is_hand_l_loaned(_unit: Node = null) -> bool:
	return false


func movement_multiplier(_point: Vector3) -> float:
	return 1.0


func opening_mouth_camera_limit(point: Vector3) -> float:
	# The sealed prologue rockfall is visual dressing at local z ~= 63.7.
	# Keep the third-person rear boom inside the narrow entry while teaching movement.
	var local := point - INTERIOR_ORIGIN
	if contextual_lessons_enabled() and Layout.sector_at(Vector2(local.x, local.z)) == "Mouth Tunnel":
		return clampf(62.0 - local.z, 1.25, 4.0)
	return 0.0


func third_person_boom_limit(point: Vector3) -> float:
	var local := point - INTERIOR_ORIGIN
	var sector := Layout.sector_at(Vector2(local.x, local.z))
	var mouth_limit := opening_mouth_camera_limit(point)
	if mouth_limit > 0.0:
		return mouth_limit
	return 2.5 if sector in ["Low Lip", "Nook Entry", "Whelp Nook"] else 6.5


func player_animation(_leader: Node3D, _speed: float) -> String:
	return ""


func toggle_torch(_leader: Node3D) -> bool:
	if active:
		GameState.push_log("No torch is needed here. Embers, glow fungus and daylight light the Waking Hollow.", "info")
	return active


func play_footstep(at: Vector3, crouched: bool = false) -> void:
	var cue := "cave_footstep_stone_echo_b" if (_step_index & 1) == 0 else "cave_footstep_stone_echo_c"
	_step_index += 1
	_play_sfx(cue, at, 0.06, -24.0 if crouched else -19.0)


func rock_hit(from: Vector3, to: Vector3) -> Dictionary:
	return CaveCommon.rock_hit(self, from, to, Layout.ROCK_LAYER)


func ground_aim_point(origin: Vector3, direction: Vector3) -> Vector3:
	return CaveCommon.ground_aim_point(self, origin, direction, Layout.ROCK_LAYER)


# ---- Save -------------------------------------------------------------------------------------

func serialize() -> Dictionary:
	if state.is_empty():
		return {}
	var block := {
		"story_beat": story.beat if is_instance_valid(story) else "",
		"state": state,
		"active": active,
		"ascended": ascended,
		"rise_remaining": float(Boss.state_of(_boss).timer) if Boss.phase(_boss) == "RISING" else 0.0,
		"boss_hp": float(_boss.hp) if is_instance_valid(_boss) and not boss_defeated else Boss.MAX_HP,
		"entered": entered,
		"cache_taken": cache_taken,
		"spears_taken": spears_taken,
		"shield_taken": shield_taken,
		"shrine_awake": shrine_awake,
		"boss_defeated": boss_defeated,
		"tribesman_taken": tribesman_taken,
		"left_cave": left_cave,
		"checkpoint": checkpoint,
		"gathered": _sorted_ids(gathered),
		"defeated": _sorted_ids(defeated),
		"target_struck": target_struck,
		"loot_taken": loot_taken,
		"captive_unit_id": captive_unit_id,
		"refused": refused,
		"command_tutorial": command_tutorial,
		"mouth_position": CampaignSave.pack_position(mouth_position),
		"mouth_yaw": snappedf(mouth_yaw, 0.0001),
	}
	if is_instance_valid(story) and story.beat == "joined":
		if story.den_scene != null and not story.den_scene.rising:
			block["den_intro"] = true
		elif Boss.phase(_boss) == "VOW":
			block["vow_at"] = CampaignSave.pack_position(Boss.state_of(_boss).center)
		if story.rescue.stage != "":
			block["pen_stage"] = story.rescue.stage
			if not healer_released and not story.rescue.protected_profile.is_empty():
				block["protected_healer_profile"] = story.rescue.protected_profile.duplicate(true)
			if active and story.holding and is_instance_valid(story.rescue.member):
				block["healer_post"] = CampaignSave.pack_position(story.rescue.member.global_position)
		if GameState.shrines.camp.stage != "":
			block["first_camp"] = GameState.shrines.camp.pack()
		if founding_pending:
			block["founding_pending"] = true
		if guide_unit_id > 0:
			block["guide_unit_id"] = guide_unit_id
			block["guide_released"] = guide_released
			block["guide_warning_complete"] = guide_warning_complete
		if healer_released:
			block["healer_released"] = true
		block["story_lessons"] = story.lessons.duplicate()
		if active and story.holding and is_instance_valid(story.companion):
			block["guide_post"] = CampaignSave.pack_position(story.companion.global_position)
	if block.rise_remaining > 0.0:
		block["rise_at"] = CampaignSave.pack_position(_boss.global_position)
	return block


## CampaignSave has already validated the block. A missing block leaves the opening off; a pending
## opening without a usable mouth is treated as completed so the campaign continues in the valley.
func restore_from_save(saved: Dictionary, leader: Node3D, controller: Node) -> void:
	reset()
	if saved.is_empty():
		_rescue_leader(leader, controller)
		return
	var mouth: Vector3 = saved.get("mouth_position", Vector3.INF)
	state = str(saved.get("state", ""))
	if not state in STATES or state.is_empty():
		state = ""
		_rescue_leader(leader, controller)
		return
	mouth_position = mouth
	mouth_yaw = float(saved.get("mouth_yaw", 0.0))
	entered = saved.get("entered") == true
	spears_taken = saved.get("cache_taken") == true or saved.get("spears_taken") == true
	shield_taken = saved.get("cache_taken") == true or saved.get("shield_taken") == true
	cache_taken = spears_taken and shield_taken
	shrine_awake = saved.get("shrine_awake") == true or saved.get("boss_defeated") == true
	boss_defeated = saved.get("boss_defeated") == true
	ascended = saved.get("ascended") == true
	tribesman_taken = saved.get("tribesman_taken") == true
	left_cave = saved.get("left_cave") == true
	founding_pending = saved.get("founding_pending") == true
	checkpoint = clampi(int(saved.get("checkpoint", 0)), 0, Layout.ROOMS.size() - 1)
	# Phase 2 keys are optional: a Phase 1 save starts every gather, foe and the target fresh.
	for gather_id: Variant in saved.get("gathered", []):
		if GATHERABLES.has(str(gather_id)):
			gathered[str(gather_id)] = true
	for foe_id: Variant in saved.get("defeated", []):
		if Foes.is_foe(str(foe_id)):
			defeated[str(foe_id)] = true
	target_struck = saved.get("target_struck") == true
	# Phase 3's key is optional too: an older v5 block leaves a defeated Ash Horn's bundle waiting.
	loot_taken = saved.get("loot_taken") == true
	# Phase 4's keys are optional: an older block has no follower id, no refusal and no tutorial to run.
	captive_unit_id = maxi(0, int(saved.get("captive_unit_id", 0))) if tribesman_taken else 0
	guide_unit_id = int(saved.get("guide_unit_id",0))
	guide_released = saved.get("guide_released") == true
	guide_warning_complete = saved.get("guide_warning_complete") == true
	healer_released = saved.get("healer_released") == true
	refused = saved.get("refused") == true and not tribesman_taken
	command_tutorial = clampi(int(saved.get("command_tutorial", COMMAND_NONE)), COMMAND_NONE, COMMAND_DONE)
	if not tribesman_taken:
		command_tutorial = COMMAND_NONE
	elif command_tutorial == COMMAND_NONE:
		command_tutorial = COMMAND_DONE
	if not mouth_position.is_finite():
		if state == "pending":
			state = "completed"
			left_cave = true
		_rescue_leader(leader, controller)
		return
	_build_exterior()
	if state != "pending" or left_cave:
		_apply_seal()
	if saved.get("active") == true and state == "pending" and not left_cave and is_instance_valid(leader):
		_build_interior()
		if is_instance_valid(_boss):
			_boss.hp = minf(float(saved.get("boss_hp", Boss.MAX_HP)), _boss.max_hp)
			_boss._update_hp_bar()
			var remaining := float(saved.get("rise_remaining", 0.0))
			if remaining > 0.0:
				_boss.global_position = saved.get("rise_at", Boss.home())
				Boss._face(_boss, leader.global_position)
				Boss.start_rise(self, _boss, Boss.RISE_SECONDS - remaining)
			else:
				Boss.restore_hp_phase(_boss)
		active = true
		entered = true
		_set_cave_mode(true)
		var point := leader.global_position
		_teleport(leader, _safe_interior_position(point), controller)
	else:
		_rescue_leader(leader, controller)
	_restore_follower(leader)
	_refresh_hud()
	var beat := str(saved.get("story_beat", ""))
	if beat in ["prologue", "wake", "joined"]:
		start_story(beat)
		if is_instance_valid(story):
			story.restore_party(saved)
			story.rescue.restore(story, saved)
			GameState.shrines.camp.restore(GameState, saved.get("first_camp", {}))
			if left_cave and state == "pending" and not saved.has("first_camp") and story.rescue.stage == "party":
				GameState.shrines.camp.prepare_road(GameState, _emerge_position(), leader)
			_refresh_hud()
			if is_instance_valid(_boss) and not boss_defeated:
				if Boss.phase(_boss) == "RISING":
					story.play_den_scene(true)
				elif saved.get("den_intro") == true:
					story.play_den_scene(false)
				elif saved.has("vow_at") and is_valid_saved_actor_position(saved.vow_at):
					Boss.start_vow(self, _boss, saved.vow_at)


func reset() -> void:
	clear_story()
	if active:
		_set_cave_mode(false)
	active = false
	state = ""
	entered = false
	cache_taken = false
	spears_taken = false
	shield_taken = false
	shrine_awake = false
	ascended = false
	boss_defeated = false
	tribesman_taken = false
	left_cave = false
	founding_pending = false
	checkpoint = 0
	gathered.clear()
	defeated.clear()
	target_struck = false
	loot_taken = false
	captive_unit_id = 0
	guide_unit_id = 0
	guide_released = false
	healer_released = false
	guide_warning_complete = false
	refused = false
	command_tutorial = COMMAND_NONE
	voice_log.clear()
	_leader_trail.clear()
	_pebble_hint_given = false
	mouth_position = Vector3.INF
	mouth_yaw = 0.0
	_step_index = 0
	_retire_interior()
	_retire_exterior()


static func _sorted_ids(ids: Dictionary) -> Array:
	var result: Array = ids.keys()
	result.sort()
	return result


# ---- Transitions -------------------------------------------------------------------------------

func _show_lesson(lesson: String) -> void:
	var hud: Node = GameState.hud_controller
	if is_pending() and is_instance_valid(hud) and not GameState.is_paused:
		hud.open_dialogue({"lesson": lesson})


func _enter(leader: Node3D, controller: Node) -> bool:
	var first := not entered
	if controller != null and controller.has_method("exit_build_mode"):
		controller.exit_build_mode()
	leader.is_crouching = false
	_build_interior()
	_entry_prompt_armed = false
	active = true
	entered = true
	_set_cave_mode(true)
	_teleport(leader, _local(Layout.SPAWN), controller, 0.0)
	_bring_follower_in(leader)
	GameState.push_log("The Waking Hollow · Look for the hunter’s cache beside the low passage.", "info")
	_refresh_hud()
	if first:
		_show_lesson("movement")
	return true


func _entry_refusal(leader: Node3D, controller: Node) -> String:
	if GameState.actor_slot(leader) == 2:
		return "The Chieftain leads the opening story."
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return "The cave is closed while the campaign is paused."
	if controller != null and controller.is_mounted():
		return "Dismount before entering the Waking Hollow."
	if controller != null and controller.is_airborne():
		return "Land before entering the Waking Hollow."
	if leader.get("is_dead") == true or leader.get("is_wounded") == true \
			or leader.has_method("is_out_of_commission") and leader.is_out_of_commission():
		return "Your chieftain needs to recover before entering the Waking Hollow."
	if leader.get("is_arena_combatant") == true or (controller != null and controller.is_spectating_arena):
		return "Finish the Arena bout before entering the Waking Hollow."
	return ""


func _teleport(leader: Node3D, at: Vector3, controller: Node, face_yaw: float = INF) -> void:
	CaveCommon.teleport(leader, at, controller, face_yaw)


func _rescue_leader(leader: Node3D, controller: Node) -> void:
	if is_instance_valid(leader) and is_cave_position(leader.global_position):
		var outside := _exterior_spawn() if mouth_position.is_finite() else _find_safe_world_position(GameState.valley_layout.camp_position(0))
		_teleport(leader, outside, controller)


func _set_cave_mode(value: bool) -> void:
	if not is_instance_valid(GameState.world_node):
		return
	if GameState.world_node.has_method("set_cave_lighting"):
		GameState.world_node.set_cave_lighting(value)
	var mixer := GameState.world_node.find_child("RegionalAmbience", true, false)
	if mixer != null and mixer.has_method("set_cave_active"):
		mixer.set_cave_active(value)
	if not value:
		GameState.clear_opening_combat_music()


func _update_ambience(delta: float) -> void:
	var target := AMBIENCE_GAIN if active else 0.0
	_ambience_gain = move_toward(_ambience_gain, target, delta * AMBIENCE_GAIN)
	if _ambience_gain <= 0.001:
		if _ambience.playing:
			_ambience.stop()
		return
	_ambience.volume_db = linear_to_db(_ambience_gain)
	if not _ambience.playing:
		_ambience.play()


func _refresh_hud() -> void:
	if is_instance_valid(GameState.hud_controller) and GameState.hud_controller.has_method("refresh_awakening_guide"):
		GameState.hud_controller.refresh_awakening_guide()


# ---- Phase 2 beats: Rooms 1-4 -------------------------------------------------------------------

func _gather(gather_id: String, leader: Node3D, controller: Node) -> bool:
	var entry: Dictionary = GATHERABLES[gather_id]
	gathered[gather_id] = true
	var amount: float = entry["amount"]
	GameState.chieftain_inventory.receive(GameState, leader, str(entry["resource"]), amount, "GATHERING")
	var prop: Node3D = _gather_props.get(gather_id)
	if is_instance_valid(prop):
		prop.hide()
	var label := "+%d %s" % [roundi(amount), str(entry["label"])]
	CombatVFX.spawn_damage_popup(leader, label, entry["color"], 0.95)
	var cue := {"flint_nodule": "stone_mine", "deadwood": "wood_chop"}.get(gather_id, "ui_click") as String
	_play_sfx(cue, leader.global_position, 0.08, -6.0)
	# The same credit as a swing or valley hand gather: the guide's harvest step and early solo XP.
	if controller != null and controller.has_method("_credit_solo_harvest"):
		controller._credit_solo_harvest()
	else:
		GameState.tutorial_harvested = true
		GameState.tutorial_harvest_count += 1
	var left := GATHER_ORDER.size() - gathered_count()
	GameState.push_log("%s %s.%s" % [str(entry["verb"]), label,
		(" %d more by the embers." % left) if left > 0 else " The Hollow's gathers are yours; the crawl run lies north-east."], "info")
	if controller != null and controller.has_method("_notify_tutorial_progress"):
		controller._notify_tutorial_progress()
	else:
		_refresh_hud()
	return true


func _take_hunter_gear(leader: Node3D, target: String) -> bool:
	if target == "cache" and not spears_taken:
		spears_taken = true
		GameState.ammo.spears = GameState.Ammo.CAPACITY
		leader.equip_loadout("STONE_SPEAR")
	elif target == "shield" and not shield_taken:
		shield_taken = true
		leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": "WOOD_SHIELD"})
	else:
		return false
	cache_taken = spears_taken and shield_taken
	_sync_cache()
	_play_sfx("ui_click", leader.global_position, 0.05, -4.0)
	GameState.push_log("Four spears, including the one in hand." if target == "cache" else "Wood shield equipped.", "success")
	_refresh_hud()
	return true


func _sync_cache() -> void:
	_hunter_gear.visible = not cache_taken
	_hunter_gear.get_node("Spear").visible = not spears_taken
	_hunter_gear.get_node("Shield").visible = not shield_taken


## Called by WildlifeEntity for the cavern's own foes while the interior is active.
func process_cave_animal(actor: CharacterBody3D, delta: float) -> void:
	if actor.get("is_dead") == true:
		actor._process_dead_wildlife(delta)
		return
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if is_instance_valid(leader):
		if is_instance_valid(story):
			story.scout(actor)
		Foes.tick(self, actor, leader, delta)


func on_wildlife_defeated(actor_id: String) -> void:
	if not Foes.is_foe(actor_id) or defeated.has(actor_id):
		return
	defeated[actor_id] = true
	if actor_id in Foes.WHELP:
		if checkpoint < 2 and not shrine_awake:
			_signal_shrine(_local(Layout.NOOK))
	elif gallery_cleared():
		GameState.push_log("The Trial Gallery falls quiet. Ash Horn's den lies east.", "success")
	else:
		GameState.push_log("One hyena down. Keep your guard toward the other.", "info")
	_refresh_hud()


## Mirrors Hollow Jaw: a foe's contact goes through the chieftain's guard before it lands.
func _apply_cave_strike(actor: CharacterBody3D, leader: Node3D, damage: float) -> void:
	var direction := (leader.global_position - actor.global_position).normalized()
	var controller: Node = GameState.player_controller
	var scale := 1.0
	if is_instance_valid(controller):
		scale = controller.defend_melee(actor, {"point": leader.global_position + Vector3.UP, "direction": direction}, true)
	if scale > 0.0:
		leader.take_damage(damage * scale, actor, -1, {}, direction, GameData.HitZone.TORSO, {})
	GameState.notify_combat_audio(10.0)


func has_line_of_sight(actor: Node3D, target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(actor.global_position + Vector3.UP * 0.6,
		target.global_position + Vector3.UP * 0.85, 1 | Layout.ROCK_LAYER)
	query.exclude = [actor.get_rid(), target.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Projectile3D reports the stone or prop that stopped a shot. A javelin in the hide target completes
## Room 3's throwing lesson; a pebble there points the player at the hunter's spear.
func on_projectile_rock(rock: Dictionary, proj_type: String, shooter: Node) -> void:
	var body := rock.get("collider") as Node
	if body == null or not body.has_meta(TARGET_META) or shooter != GameState.get_faction_leader(0):
		return
	_play_sfx("melee_hit" if proj_type == "JAVELIN" else "sling_impact", rock.get("position", _local(TARGET_POINT)), 0.08, -5.0)
	if proj_type == "JAVELIN":
		if not target_struck:
			target_struck = true
			GameState.push_log("Your spear strikes the hide target. Thrown spears reach foes before they reach you.", "success")
			_refresh_hud()
	elif not cache_taken and not _pebble_hint_given:
		_pebble_hint_given = true
		GameState.push_log("The pebble thuds off the hide. Find the spears beside the low passage and try again.", "info")


## Called by HumanUnit for Ash Horn while the interior is active.
func process_cave_boss(unit: Node, delta: float) -> void:
	Boss.tick(self, unit, delta)


## HumanUnit's lethal blow on Ash Horn lands here instead: he is downed (O17 subdue), never killed.
## The one-time milestone reaches Tribal Level 2, the bone gate opens and his bundle waits in the den.
func on_boss_downed(unit: Node) -> void:
	if unit != _boss or boss_defeated or not Boss.is_boss(unit) or Boss.phase(unit) in ["DOWNED", "RISING"]:
		return
	if not ascended:
		Boss.start_rise(self, unit)
		if is_instance_valid(story):
			story.play_den_scene(true)
		return
	Boss.down(self, unit)
	boss_defeated = true
	_grant_level_two()
	_open_gate()
	if is_instance_valid(_loot):
		_loot.visible = not loot_taken
	_play_sfx("cave_rockfall_c", _local(_gate_center() + Vector3.UP), 0.0, -6.0)
	GameState.world_history.record(int(GameState.day_count), "shrine", "Ash Horn fell. The Waking Hollow shrine was liberated.")
	GameState.push_log("Ash Horn Ascendant falls. The shrine’s hold breaks. The bone gate swings open.", "success")
	_refresh_hud()


## The Ascendant has collapsed and unloaded.
func _boss_gone() -> void:
	_boss = null
	_refresh_hud()


func _spawn_boss() -> void:
	if not shrine_awake or boss_defeated or not is_instance_valid(_interior) or is_instance_valid(_boss):
		return
	_boss = Boss.spawn(_interior, ascended)


func finish_den_scene(rising: bool) -> void:
	if not active or boss_defeated or not is_instance_valid(_boss):
		return
	if rising and Boss.phase(_boss) == "RISING":
		Boss._rise(self, _boss, Boss.state_of(_boss), float(Boss.state_of(_boss).timer))
	elif not rising and not ascended:
		Boss.start_vow(self, _boss, story.chief.global_position)
	GameState._sync_campaign_music()


## Put an undefeated Ash Horn back at home at full health, not engaged.
func _reset_boss() -> void:
	if is_instance_valid(story) and story.den_scene != null:
		story.restore()
	if is_instance_valid(_boss):
		# A retry during the transformation must honour the completed first fight.
		if Boss.phase(_boss) == "RISING":
			ascended = true
		Boss.unload(_boss)
	_boss = null
	_spawn_boss()


func _take_loot(leader: Node3D) -> bool:
	if loot_taken or not boss_defeated:
		return false
	loot_taken = true
	for resource: String in LOOT:
		# The legacy offer debits this pool. Story recruitment does not.
		if resource == "food":
			GameState.add_resource(0, resource, float(LOOT[resource]), "LOOT")
		else:
			GameState.chieftain_inventory.receive(GameState, leader, resource, float(LOOT[resource]), "LOOT")
	if is_instance_valid(_loot):
		_loot.hide()
	CombatVFX.spawn_damage_popup(leader, "+%d Food  +%d Hide" % [roundi(float(LOOT["food"])), roundi(float(LOOT["hide"]))], Color(0.62, 0.86, 0.48), 1.0)
	_play_sfx("ui_click", leader.global_position, 0.05, -4.0)
	GameState.push_log("You take Ash Horn's bundle: %d Food and a hide. The bone gate stands open; the captive waits beyond." % roundi(float(LOOT["food"])), "success")
	_refresh_hud()
	return true


# ---- Phase 4: the captive, the hire and the command tutorial --------------------------------------

## Opens the hiring dialogue (§5). The Chieftain's chosen voice speaks first and the captive answers after the beat.
func open_captive_dialogue(leader: Node3D) -> bool:
	if is_instance_valid(story):
		if boss_defeated and active and not tribesman_taken and not is_instance_valid(_captive):
			_spawn_captive()
		return story.rescue.talk(self)
	if tribesman_taken or not is_instance_valid(_captive):
		return false
	var delay := ChieftainProfile.chieftain_speaks(leader)
	voice_log.append("chieftain:%s" % str(leader.get("voice_id")) if delay > 0.0 else "chieftain:silent")
	# The former recording has different dialogue. Keep the new lines in text.
	voice_log.append("captive:text")
	Captive._face(_captive, leader.global_position)
	var hud: Node = GameState.hud_controller
	if not is_instance_valid(hud) or not hud.has_method("open_dialogue"):
		GameState.push_log("%s: \"%s\"" % [Captive.DISPLAY_NAME, Captive.PLEA], "info")
		return true
	hud.open_dialogue({
		"title": "The Captive Pen",
		"bounds": Vector2(810, 510),
		"speaker": _captive,
		"name": "%s · Ash Horn's captive" % Captive.DISPLAY_NAME,
		"line": Captive.PLEA,
		"replies": [
			{"text": "Free him and share food (%d Food)" % roundi(JOIN_COST), "action": hire_captive, "disabled_reason": join_refusal()},
			{"text": "Leave him for now", "action": refuse_captive},
		],
	})
	return true


## Why "Join me" is unavailable, or "" when the hire can go ahead.
func join_refusal() -> String:
	if tribesman_taken:
		return "He is already yours."
	if is_instance_valid(story):
		return "" if active and boss_defeated and story.rescue.stage == "free" else "Free Barrius first."
	if not loot_taken:
		return "Needs %d Food. Ash Horn's bundle by the den fire holds some." % roundi(JOIN_COST)
	if not GameState.can_afford(0, {"food": JOIN_COST}):
		return "Needs %d Food. You hold %d." % [roundi(JOIN_COST), floori(_food_held())]
	return ""


func _food_held() -> float:
	if not GameState.factions.has(0):
		return 0.0
	return float((GameState.factions[0].get("resources", {}) as Dictionary).get("food", 0.0))


## "Join me": spends the Food, frees the captive and adds him to Faction 0 as a warrior. Acceptance is certain.
func hire_captive() -> bool:
	if is_instance_valid(story):
		return story.rescue.accept(self)
	if not join_refusal().is_empty() or not is_instance_valid(_captive):
		return false
	if not GameState.spend_resources(0, {"food": JOIN_COST}):
		return false
	var at := _captive.global_position
	var follower := Captive.spawn_follower(at)
	if follower == null:
		GameState.add_resource(0, "food", JOIN_COST, "REFUND")
		return false
	_retire_captive()
	tribesman_taken = true
	refused = false
	captive_unit_id = int(follower.get("unit_id"))
	command_tutorial = COMMAND_FOLLOW
	_leader_trail.clear()
	_play_sfx("ui_click", at, 0.05, -4.0)
	CombatVFX.spawn_damage_popup(follower, "-%d Food" % roundi(JOIN_COST), Color(0.62, 0.86, 0.48), 0.95)
	GameState.world_history.record(int(GameState.day_count), "recruit",
		"%s, Ash Horn's captive, joined the tribe in the Waking Hollow." % Captive.DISPLAY_NAME)
	GameState.push_log("You cut %s free. He joins your tribe for %d Food and waits for your orders." % [Captive.DISPLAY_NAME, roundi(JOIN_COST)], "success")
	_refresh_hud()
	if is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.open_dialogue({
			"title": "A place to call home", "speaker": follower, "name": Captive.DISPLAY_NAME,
			"line": Captive.PROMISE, "replies": [{"text": "Come with me."}],
		})
	return true


## "Leave him for now": the captive stays bound and can be asked again before the exit.
func refuse_captive() -> void:
	if tribesman_taken:
		return
	if is_instance_valid(story):
		refused = true
		GameState.push_log("You can speak to Barrius again in the Captive Pen.", "info")
		_refresh_hud()
		return
	if not refused:
		GameState.push_log("You leave %s bound. You can still talk to him before you leave the cave." % Captive.DISPLAY_NAME, "info")
	refused = true
	_refresh_hud()


## GameState.note_awakening_order() reports every warband order; Follow then Hold finish the lesson.
func note_order(order: int) -> void:
	if command_tutorial == COMMAND_FOLLOW and order == Data.SquadOrder.FOLLOW:
		command_tutorial = COMMAND_HOLD
		GameState.push_log("%s falls in at your heel." % Captive.DISPLAY_NAME, "success")
		_refresh_hud()
	elif command_tutorial == COMMAND_HOLD and order == Data.SquadOrder.HOLD:
		command_tutorial = COMMAND_DONE
		GameState.tutorial_ordered = true
		GameState.push_log("%s holds his ground. Charge (%s) sends him at foes, Retreat (%s) pulls him back to camp and Guard Base (%s) keeps him there. Once you found a camp, [%s] Tribe gives him a job." % [
			Captive.DISPLAY_NAME, order_keys(Data.SquadOrder.CHARGE), order_keys(Data.SquadOrder.RETREAT),
			order_keys(Data.SquadOrder.GUARD_BASE), Preferences.keybind_text("command_drawer")], "success")
		GameState.push_log(DESPERATE_NOTE, "info")
		_refresh_hud()


## The hired follower, wherever he stands, or null (never hired, an older save, or lost).
func follower_unit() -> Node3D:
	if is_instance_valid(story) and is_instance_valid(story.rescue.member):
		return story.rescue.member
	if captive_unit_id <= 0 or GameState.units_container == null:
		return null
	for unit: Node in GameState.units_container.get_children():
		if unit is Node3D and int(unit.get("unit_id")) == captive_unit_id and unit.get("is_dead") != true \
				and int(unit.get("faction_id")) == 0:
			return unit as Node3D
	return null


## Called by HumanUnit for the bound captive while the interior is active.
func process_cave_captive(unit: Node, delta: float) -> void:
	Captive.tick_bound(unit, GameState.get_faction_leader(0) as Node3D, delta)


## Called by HumanUnit for the hired follower while he stands in the active cave.
func process_cave_follower(unit: Node, delta: float) -> void:
	Captive.tick_follower(self, unit, GameState.get_faction_leader(0) as Node3D, delta)


func _note_trail(point: Vector3) -> void:
	if _leader_trail.is_empty() or Captive._flat(_leader_trail.back(), point) >= Captive.TRAIL_SPACING:
		_leader_trail.append(point)
		while _leader_trail.size() > Captive.TRAIL_LIMIT:
			_leader_trail.pop_front()


func _spawn_captive() -> void:
	if tribesman_taken or not is_instance_valid(_interior) or is_instance_valid(_captive):
		return
	_captive = Captive.spawn_bound(_interior, CAPTIVE_POINT)


func _retire_captive() -> void:
	if is_instance_valid(_captive):
		_captive.get_parent().remove_child(_captive)
		_captive.queue_free()
	_captive = null
	var stake: Node3D = _interior.get_node_or_null("CaptiveStake") if is_instance_valid(_interior) else null
	if is_instance_valid(stake):
		stake.hide()


## The follower leaves the cave with the chieftain, on Follow at his side.
func _bring_follower_out(near: Vector3) -> void:
	if is_instance_valid(story) and story.rescue.stage == "party":
		story.regroup_at_exit()
		return
	var follower := follower_unit()
	if follower == null:
		# A Phase 1-3 block recorded a hire without a unit: he joins now, as he did then.
		if tribesman_taken and captive_unit_id <= 0 and left_cave:
			_spawn_follower(near)
		return
	if not is_cave_position(follower.global_position):
		return
	var spot := _find_safe_world_position(near + Basis(Vector3.UP, mouth_yaw) * Vector3(1.8, 0.0, 1.2))
	Captive.clear_mobility(follower)
	follower.global_position = spot
	follower.set("velocity", Vector3.ZERO)
	follower.set("hold_position", spot)
	follower.set("travel_target", Vector3.ZERO)
	follower.set("squad_order", Data.SquadOrder.FOLLOW)
	if follower.has_meta(Captive.FOLLOWER_META):
		follower.remove_meta(Captive.FOLLOWER_META)
	if GameState.spatial_index != null:
		GameState.spatial_index.update_unit(follower)


## Going back in through the mouth, the follower comes along and stands behind the chieftain.
func _bring_follower_in(leader: Node3D) -> void:
	if healer_released:
		return
	var follower := follower_unit()
	if follower == null or not is_instance_valid(leader):
		return
	follower.set_meta(Captive.FOLLOWER_META, true)
	Captive.snap_behind(follower, leader)
	follower.set("squad_order", Data.SquadOrder.FOLLOW)
	_leader_trail.clear()


## After a load: the follower stands behind a chieftain restored inside, or outside by the mouth.
func _restore_follower(leader: Node3D) -> void:
	if healer_released:
		return
	var follower := follower_unit()
	if follower == null:
		return
	# Only the saved captive ID with the original default is eligible.
	if follower.unit_name == "Brok":
		follower.unit_name = Captive.DISPLAY_NAME
	if active and is_instance_valid(leader) and is_cave_position(leader.global_position):
		var order: int = follower.get("squad_order")
		if order == Data.SquadOrder.FOLLOW or order == Data.SquadOrder.CHARGE or not is_valid_saved_actor_position(follower.global_position):
			_bring_follower_in(leader)
			follower.set("squad_order", order)
		else:
			follower.set_meta(Captive.FOLLOWER_META, true)
	elif is_cave_position(follower.global_position):
		_bring_follower_out(_exterior_spawn() if mouth_position.is_finite() else leader.global_position)


## Leaving through the Exit Slope without the captive: the rockfall seals him in and the Chronicle remembers.
func _chronicle_left_behind() -> void:
	if not boss_defeated:
		return
	GameState.world_history.record(int(GameState.day_count), "opening",
		"The chieftain left %s bound in the Waking Hollow; the rockfall sealed him in." % Captive.DISPLAY_NAME)
	GameState.push_log("You left %s behind. The rockfall seals him in. Roaming ferals in the valley can be won with Food offerings." % Captive.DISPLAY_NAME, "warning")


func _equip_cache(leader: Node3D) -> void:
	if leader.has_method("equip_loadout"):
		leader.equip_loadout("STONE_SPEAR", "__KEEP__", {"equipped_offhand_id": "WOOD_SHIELD"})


func _grant_level_two() -> void:
	if not GameState.factions.has(0):
		return
	var faction: Dictionary = GameState.factions[0]
	var need := 0.0
	if PerkSystem.get_level(faction) < 2:
		need = PerkSystem.xp_for_next_level(1) - PerkSystem.get_xp(faction)
	GameState.award_milestone_xp(0, LEVEL_MILESTONE, maxf(need, 1.0), XP_SOURCE)


func _spawn_follower(near: Vector3) -> void:
	var spot := _find_safe_world_position(near + Basis(Vector3.UP, mouth_yaw) * Vector3(1.8, 0.0, 1.2))
	var unit := Captive.spawn_follower(spot)
	if is_instance_valid(unit):
		unit.remove_meta(Captive.FOLLOWER_META)
		unit.set("squad_order", Data.SquadOrder.FOLLOW)
		captive_unit_id = int(unit.get("unit_id"))
		GameState.push_log("%s joins your tribe and follows you into the valley." % str(unit.get("unit_name")), "success")


# ---- Exterior mouth ----------------------------------------------------------------------------

func _facing() -> Vector3:
	return Vector3(sin(mouth_yaw), 0.0, cos(mouth_yaw))


func _exterior_spawn() -> Vector3:
	return _find_safe_world_position(mouth_position + _facing() * SPAWN_DISTANCE)


## The exit is offset from the mouth axis. Face the clearing from the actual
## landing point, keeping the player's zoom and pitch.
func _exit_to_camp(leader: Node3D, controller: Node) -> Vector3:
	var outside := _emerge_position()
	var toward: Vector3 = GameState.valley_layout.camp_position(0) - outside
	_teleport(leader, outside, controller, atan2(-toward.x, -toward.z))
	_update_exit_sightline(leader)
	return outside


func _emerge_position() -> Vector3:
	return _find_safe_world_position(mouth_position + Basis(Vector3.UP, mouth_yaw) * Vector3(6.5, 0.0, 4.5))


func _choose_mouth_site(camp: Vector3) -> Dictionary:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	if nav == null:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("waking_hollow:%d" % int(GameState.campaign_seed))
	var start := rng.randf() * TAU
	for distance: float in [11.0, 13.5, 9.0, 16.0, 19.5, 24.0]:
		for i in 16:
			var angle := start + TAU * float(i) / 16.0
			var away := Vector3(cos(angle), 0.0, sin(angle))
			var center: Vector3 = nav.ground(camp + away * distance)
			# The mouth faces back toward the Awakening clearing.
			var yaw := atan2(-away.x, -away.z)
			if _site_is_clear(center, yaw):
				return {"at": center, "yaw": yaw}
	return {}


func _site_is_clear(center: Vector3, yaw: float) -> bool:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	var basis := Basis(Vector3.UP, yaw)
	var low := INF
	var high := -INF
	var lane_low := INF
	var lane_high := -INF
	for ix in range(-4, 5):
		for iz in range(-4, 7):
			var local := Vector3(float(ix) * 1.75, 0.0, float(iz) * 1.5)
			var point: Vector3 = nav.ground(center + basis * local)
			if not _world_position_is_safe(point):
				return false
			low = minf(low, point.y)
			high = maxf(high, point.y)
			if absi(ix) <= 1 and iz >= -1:
				lane_low = minf(lane_low, point.y)
				lane_high = maxf(lane_high, point.y)
	if high - low > 3.2 or lane_high - lane_low > 1.1:
		return false
	# Keep the mouth clear of unique landmarks, which the world generator still tracks.
	if GameState.resources_container != null:
		for child: Node in GameState.resources_container.get_children():
			if child is Node3D and str(child.get_meta("node_type", "")) in PROTECTED_NODE_TYPES 					and (child as Node3D).global_position.distance_squared_to(center) < LANDMARK_CLEARANCE * LANDMARK_CLEARANCE:
				return false
	return true


func _clear_mouth_ground() -> void:
	if GameState.resources_container == null:
		return
	var basis := Basis(Vector3.UP, mouth_yaw)
	var removed := 0
	for child: Node in GameState.resources_container.get_children():
		if not child is Node3D or str(child.get_meta("node_type", "")) in [""] + PROTECTED_NODE_TYPES \
				or child.has_meta("player_node_id"):
			continue
		var local := basis.inverse() * ((child as Node3D).global_position - mouth_position)
		if absf(local.x) <= 9.0 and local.z >= -8.0 and local.z <= SPAWN_DISTANCE + 4.0:
			GameState.resources_container.remove_child(child)
			child.queue_free()
			removed += 1
	if removed > 0:
		GameState.rebuild_spatial_systems()


## The valley start's Day 1 wanderers are its first recruits. Here the Waking Hollow's captive replaces
## them, so the chieftain is not crowded at camp; later wanderers arrive each midnight far out in the valley.
func _remove_day_one_wanderers() -> void:
	for unit: Variant in GameState.get_faction_units(-1, false):
		if not is_instance_valid(unit) or not unit is Node3D or (unit as Node).get_parent() != GameState.units_container:
			continue
		GameState.spatial_index.unregister_unit(unit as Node3D)
		GameState.units_container.remove_child(unit)
		(unit as Node).queue_free()


func _ground_sampler() -> Callable:
	var layout: RefCounted = GameState.valley_layout
	var origin := mouth_position
	var basis := Basis(Vector3.UP, mouth_yaw)
	return func(local: Vector2) -> float:
		var world := origin + basis * Vector3(local.x, 0.0, local.y)
		return layout.at(Vector2(world.x, world.z)).y - origin.y


func _build_exterior() -> void:
	_retire_exterior()
	if not mouth_position.is_finite():
		return
	_exterior = Node3D.new()
	_exterior.name = "WakingHollowMouth"
	add_child(_exterior)
	_exterior.global_position = mouth_position
	_exterior.rotation.y = mouth_yaw
	var sites: Variant = GameState.world_node.get("_world_sites") if is_instance_valid(GameState.world_node) else null
	var ground := _ground_sampler()
	if sites is Node and (sites as Node).has_method("build_cave_mouth"):
		sites.build_cave_mouth(_exterior, ground, "forest")
		Layout.Strata.weather_mouth(_exterior, sites.cave_mouth_plan(ground))
		var landmark: Node3D = sites.build_cave_landmark(ground, "forest")
		landmark.name = "WakingHollowLandmark"
		_exterior.add_child(landmark)
		for piece: Node3D in landmark.get_children():
			if piece.get_meta("landmark_kind", "") == "tree" and piece.position.x > 0.0:
				var meshes := piece.find_children("*", "MeshInstance3D", true, false)
				if not meshes.is_empty():
					_exit_yew = meshes[0] as MeshInstance3D
				break
	_rubble = Node3D.new()
	_rubble.name = "Rockfall"
	_rubble.visible = false
	_exterior.add_child(_rubble)
	var stone := Color("6f6558")
	for row: Array in [[Vector3(-1.2, 0.55, -1.1), Vector3(1.6, 1.3, 1.3)], [Vector3(0.5, 0.75, -1.3), Vector3(1.9, 1.6, 1.4)],
			[Vector3(1.45, 0.45, -0.8), Vector3(1.2, 1.0, 1.1)], [Vector3(-0.2, 1.75, -1.6), Vector3(2.6, 1.1, 1.0)],
			[Vector3(-1.7, 0.25, 0.4), Vector3(0.9, 0.6, 0.8)], [Vector3(1.0, 0.2, 0.9), Vector3(0.7, 0.45, 0.6)]]:
		_box(_rubble, "Boulder", row[0], row[1], stone.darkened(randf_range(0.0, 0.2)), 0.35)


func _apply_seal() -> void:
	if is_instance_valid(_rubble):
		_rubble.visible = true


## Fade only the exit-side canopy between the chase camera and the Chieftain.
## The trunk collider, mouth occluders and first-person view stay intact.
func _update_exit_sightline(leader: Node3D) -> void:
	if not is_instance_valid(_exit_yew):
		return
	var controller: Node = GameState.player_controller
	var fade := 0.0
	if is_instance_valid(leader) and is_instance_valid(controller) and not controller.is_first_person \
			and is_instance_valid(controller.camera) and controller.leader_unit == leader \
			and leader.global_position.distance_squared_to(mouth_position) < 60.0 * 60.0:
		var eye: Vector3 = controller.camera.global_position
		var focus := leader.global_position + Vector3.UP * 1.4
		var crown := _exit_yew.global_transform * _exit_yew.get_aabb().get_center()
		# At full zoom the camera can be 42 m back. Limit the fade to the
		# visible side of the camera and blend across the 1.7 m canopy edge.
		if (crown - focus).dot(eye - focus) > 0.0 and (crown - eye).dot(focus - eye) > 0.0:
			var closest := Geometry3D.get_closest_point_to_segment(crown, eye, focus)
			fade = 0.98 * (1.0 - smoothstep(1.65, 2.35, crown.distance_to(closest)))
	if not is_equal_approx(_exit_yew.transparency, fade):
		_exit_yew.transparency = fade


func _retire_exterior() -> void:
	_exit_yew = null
	if is_instance_valid(_exterior):
		remove_child(_exterior)
		_exterior.queue_free()
	_exterior = null
	_rubble = null
	if is_instance_valid(_prompt):
		_prompt.queue_free()
	_prompt = null


func _update_exterior_prompt(leader: Node3D) -> void:
	if not is_instance_valid(_exterior):
		return
	var show := is_instance_valid(leader) and not active and GameState.game_active and not GameState.is_paused \
		and not GameState.campaign_finished and leader.global_position.distance_to(mouth_target()) <= PROMPT_REACH
	if not show:
		if is_instance_valid(_prompt):
			_prompt.hide()
		return
	if not is_instance_valid(_prompt):
		_prompt = Label3D.new()
		_prompt.name = "WakingHollowPrompt"
		_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_prompt.font = Look.body_font()
		_prompt.font_size = 32
		# Readable from the spawn 6.5 m out through the pixel filter, above the nameplate and guide diamond in both views.
		# Fixed screen size: the same height from the first-person eye and the farther third-person boom.
		_prompt.fixed_size = true
		_prompt.pixel_size = 0.0015
		_prompt.outline_size = 10
		_prompt.outline_modulate = Look.INK
		_prompt.no_depth_test = true
		_prompt.render_priority = 3
		_prompt.modulate = Color(1.0, 0.93, 0.48)
		_prompt.position = Vector3(0.0, 4.4, 1.2)
		_prompt.layers = 0
		_exterior.add_child(_prompt)
	if state != "pending" or left_cave:
		_prompt.text = "The Waking Hollow · sealed by rockfall"
	else:
		var refusal := _entry_refusal(leader, GameState.player_controller)
		_prompt.text = ("[%s] Enter the Waking Hollow" % Preferences.keybind_text("interact")) if refusal.is_empty() else refusal
	_prompt.show()


# ---- Interior blockout -------------------------------------------------------------------------

func _build_interior() -> void:
	if is_instance_valid(_interior):
		return
	_interior = Node3D.new()
	_interior.name = "WakingHollowInterior"
	_interior.position = INTERIOR_ORIGIN
	add_child(_interior)
	Layout.build(_interior)
	_labels.clear()
	_add_lights()
	_add_room_labels()
	_add_props()
	_spawn_foes()
	_spawn_boss()
	_update_interior_labels()


func _spawn_foes() -> void:
	var index := 0
	for foe_id: String in Foes.ROSTER:
		if not defeated.has(foe_id):
			Foes.spawn(_interior, foe_id, index)
		index += 1


func _retire_interior() -> void:
	if is_instance_valid(story) and story.den_scene != null:
		story.restore()
	if is_instance_valid(_interior):
		remove_child(_interior)
		_interior.queue_free()
	_interior = null
	_gate = null
	_stones = null
	_cache_standin = null
	_hunter_gear = null
	_target = null
	_gather_props.clear()
	# Ash Horn is a child of the interior: freeing it unloads him and his exit leaves the spatial index.
	_boss = null
	_loot = null
	# The bound captive is a child of the interior too; a hired follower lives in the units container.
	_captive = null
	_labels.clear()
	_flames.clear()


## Job 14: the art pass's dressing, wall pieces, torches, room lights and daylight shafts.
func _add_lights() -> void:
	_flames = Dressing.build(_interior)
	Layout.Strata.light_chambers(_interior)


func _add_room_labels() -> void:
	var numbered := ["1 · Waking Hollow", "2 · Crawl Run", "3 · Fallen Hunter", "4 · Trial Gallery",
		"5 · Ash Horn's Den", "6 · Captive Pen", "7 · Exit Slope"]
	for i in Layout.ROOMS.size():
		# Room names read from across a room and fade once the leader is inside it, so they never
		# stack on top of the action prompts.
		var room_label := _label("Room%d" % (i + 1), (Layout.ROOMS[i][1] as Vector3) + Vector3.UP * 4.6, 16.0, numbered[i])
		room_label.visibility_range_begin = 6.0
		room_label.visibility_range_begin_margin = 1.0
		room_label.modulate = Color("d8c7aa", 0.85)
	_label("EntryPrompt", Layout.ENTRY + Vector3(0.0, 2.9, -0.4), 7.0, "")
	_label("ExitPrompt", Layout.EXIT + Vector3.UP * 3.3, 10.0, "")
	_label("LipMarker", Layout.LIP + Vector3.UP * 1.6, 7.0, "Low lip · crouch")
	_label("CacheMarker", CACHE_POINT + Vector3.UP * 1.4, 7.0, "")
	_label("TargetMarker", TARGET_POINT + Vector3.UP * 2.6, 14.0, "")
	for gather_id: String in GATHER_ORDER:
		_label("Gather_" + gather_id, (GATHERABLES[gather_id]["at"] as Vector3) + Vector3.UP * 1.1, 5.5, "")
	_label("BossMarker", Layout.DEN + Vector3.UP * 3.4, 14.0, "")
	_label("LootMarker", Layout.LOOT_POINT + Vector3.UP * 1.3, 8.0, "")
	_label("CaptiveMarker", CAPTIVE_POINT + Vector3.UP * 3.0, 18.0, "")
	_label("GateMarker", Vector3(53.0, 3.0, -40.0), 12.0, "")


func _update_interior_labels() -> void:
	if not is_instance_valid(_interior):
		return
	var interact := Preferences.keybind_text("interact")
	_set_label("EntryPrompt", "[%s] Step back outside" % interact)
	_set_label("ExitPrompt", "[%s] Climb out into daylight" % interact if _can_exit() else "")
	_set_label("LipMarker", "Low lip · [%s] crouch" % Preferences.keybind_text("crouch"))
	_set_label("CacheMarker", "" if cache_taken else "Hunter’s cache · [%s] collect gear" % interact)
	_set_label("TargetMarker", "" if target_struck else ("Hide target · " + _target_hint() if cache_taken else "Hide target"))
	for gather_id: String in GATHER_ORDER:
		_set_label("Gather_" + gather_id, "" if gathered.has(gather_id) else "%s · [%s] gather" % [str(GATHERABLES[gather_id]["label"]), interact])
	# The den's name plate shows only while Ash Horn waits by his fires.
	_set_label("BossMarker", (Boss.ASCENDANT if ascended else "Ash Horn, Keeper of the shrine") if not boss_defeated and is_instance_valid(_boss) and not boss_engaged() else "")
	_set_label("LootMarker", "Ash Horn's bundle · [%s] take" % interact if boss_defeated and not loot_taken else "")
	_set_label("CaptiveMarker", "" if tribesman_taken or (story != null and story.rescue.stage == "free") else ("%s, a captive · [%s] talk" % [Captive.DISPLAY_NAME, interact] if boss_defeated else "A captive behind the bone fence"))
	_set_label("GateMarker", "Bone gate · open" if boss_defeated else "Bone gate · opens when Ash Horn falls")


func _add_props() -> void:
	var stone := Color("5d5146")
	var bone := Color("d8cdb4")
	# Keep the authored box colliders for the boss's knockback and walk-back.
	for at: Vector2 in Layout.DEN_PILLARS:
		var pillar := _box(_interior, "DenPillar", Vector3(at.x, 4.0, at.y), Vector3(1.8, 8.0, 1.8), stone, 1.0)
		var rock := CylinderMesh.new()
		rock.top_radius = 0.82
		rock.bottom_radius = 0.9
		rock.height = 8.0
		rock.radial_segments = 8
		rock.rings = 0
		pillar.mesh = rock
		var material := Layout.hollow_material(false)
		material.set_shader_parameter("stone_offset", pillar.position)
		material.set_shader_parameter("pillar_surface", true)
		pillar.material_override = material
	# The chasm keeps the captive in sight but out of reach until the gate opens.
	var lip := _barrier("ChasmLipNear", Layout.CHASM_NEAR[0], Layout.CHASM_NEAR[1], 0.55, stone.darkened(0.15), true)
	(lip.get_node("Lip") as MeshInstance3D).material_override = Layout.hollow_material(false)
	_barrier("BoneFence", Layout.CHASM_FAR[0], Layout.CHASM_FAR[1], 1.5, bone, false)
	_gate = _barrier("BoneGate", Layout.GATE_A, Layout.GATE_B, 3.4, bone, false)
	if boss_defeated:
		_open_gate()
	_add_gatherables()
	_add_fallen_hunter()
	_add_shrine()
	_add_hide_target()
	_add_den_crack()
	_add_loot_bundle()
	_add_captive_stake()
	_spawn_captive()
	# Daylight at both ends of the route.
	for row: Array in [[Layout.ENTRY + Vector3(0.0, 1.6, 1.3), Vector3(4.6, 3.6, 0.1)], [Layout.EXIT + Vector3(0.0, 1.4, -1.3), Vector3(7.0, 3.6, 0.1)]]:
		var daylight := _box(_interior, "Daylight", row[0], row[1], Color("eef3f7"), 0.0)
		var mat := daylight.material_override as StandardMaterial3D
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color("f4f7fa")
		mat.emission_energy_multiplier = 1.6


## Room 6: the post the captive is tied to, with a coil of cord at its foot. Hidden once he is freed.
## Job 14: the post, its bowl and straw mat stay ("CaptivePost"); only the bindings go when he is freed.
func _add_captive_stake() -> void:
	var at := Vector3(CAPTIVE_POINT.x + 0.45, Layout.floor_y(Vector2(CAPTIVE_POINT.x, CAPTIVE_POINT.z)), CAPTIVE_POINT.z + 0.35)
	if Dressing.add_asset(_interior, Dressing.HOLLOW + "hollow_captive_stake.glb", "CaptivePost", at, 1.0, 0.6) == null:
		_box(_interior, "CaptivePost", at + Vector3.UP * 0.9, Vector3(0.16, 1.8, 0.16), Color("6b4a2f"), 0.0)
	var stake := Dressing.add_asset(_interior, Dressing.HOLLOW + "hollow_captive_bindings.glb", "CaptiveStake", at, 1.0, 0.6)
	if stake == null:
		stake = Node3D.new()
		stake.name = "CaptiveStake"
		stake.position = at
		_interior.add_child(stake)
		_box(stake, "Cord", Vector3(0.0, 1.0, 0.0), Vector3(0.24, 0.08, 0.24), Color("3f2f22"), 0.0)
	stake.visible = not tribesman_taken


## Room 1: a cluster of glow-cap forage, a chalky flint nodule and a fallen limb of deadwood.
const GATHER_MODELS := {
	"cave_forage": "res://assets/models/cave/cave_sound_and_lore/shroom_inkcap.glb",
	"flint_nodule": Dressing.HOLLOW + "hollow_flint_nodule.glb",
	"deadwood": Dressing.HOLLOW + "hollow_deadwood.glb",
}


func _add_gatherables() -> void:
	for gather_id: String in GATHER_ORDER:
		var at: Vector3 = GATHERABLES[gather_id]["at"]
		var root := Node3D.new()
		root.name = "Gather_" + gather_id
		root.position = Vector3(at.x, Layout.floor_y(Vector2(at.x, at.z)), at.z)
		_interior.add_child(root)
		# Job 14: a glowing inkcap cluster, a chalk-crusted flint nodule and a dry fallen limb.
		var model: String = GATHER_MODELS[gather_id]
		var piece := Dressing.add_asset(root, model, "Art", Vector3.ZERO, 1.0, float(gather_id.length()) * 0.7)
		if piece == null:
			_box(root, "Art", Vector3.UP * 0.1, Vector3(0.4, 0.2, 0.3), Color("6e6a66"), 0.0)
		elif gather_id == "cave_forage":
			piece.scale = Vector3.ONE * 1.25
			Dressing.add_asset(root, Dressing.FUNGUS, "Glow", Vector3(0.28, 0.0, -0.18), 0.8, 1.1)
		root.visible = not gathered.has(gather_id)
		_gather_props[gather_id] = root


## Room 3: the hunter's bones lie against the wall; his spear and shield rest beside them until taken.
func _add_fallen_hunter() -> void:
	var bone := Color("d8cdb4")
	var root := Node3D.new()
	root.name = "FallenHunter"
	root.position = HUNTER_REMAINS
	root.rotation.y = 0.4
	_interior.add_child(root)
	# Job 14: the skeleton on its rotted hide, skull to the west (local -X).
	if Dressing.add_asset(root, Dressing.HOLLOW + "hollow_hunter_remains.glb", "Remains", Vector3.ZERO) == null:
		_box(root, "Remains", Vector3(-0.1, 0.05, 0.0), Vector3(1.9, 0.1, 0.9), bone, 0.0)
	_hunter_gear = Node3D.new()
	_hunter_gear.name = "HunterGear"
	_interior.add_child(_hunter_gear)
	_hunter_gear.position = CACHE_POINT
	Dressing.add_asset(_hunter_gear, Dressing.HOLLOW + "hollow_sleeping_pelt.glb", "Pelt", Vector3.ZERO)
	var bundle := Node3D.new()
	bundle.name = "Spear"
	_hunter_gear.add_child(bundle)
	for side in [-1, 1]:
		_box(bundle, "Stake", Vector3(-0.53 + side * 0.4, 0.41, -0.18), Vector3(0.07, 0.82, 0.07), Color("583621"), 0.0)
	_box(bundle, "Rail", Vector3(-0.53, 0.68, -0.18), Vector3(1.0, 0.065, 0.08), Color("825331"), 0.0)
	for i in GameState.Ammo.CAPACITY:
		var spear := Dressing.add_asset(bundle, GameData.javelin_model("STONE_SPEAR"), "Shaft%d" % i, Vector3(-0.74 + i * 0.14, 0.76, -0.12))
		spear.rotation = Vector3(-0.22, 0.0, 0.12 - i * 0.075)
	var shield := Dressing.add_asset(_hunter_gear, SHIELD_MODEL, "Shield", Vector3(0.66, 0.42, 0.0))
	shield.rotation = Vector3(-0.35, 0.0, 0.08)
	shield.scale = Vector3.ONE * 1.4
	_sync_cache()
	_cache_standin = root


## Room 3: a stretched hide on a two-post frame, facing the hunter's remains. Only the hide is solid,
## on the rock layer, so a thrown spear stops in it and the cavern hears about it.
func _add_hide_target() -> void:
	_target = Node3D.new()
	_target.name = "HideTarget"
	_target.position = Vector3(TARGET_POINT.x, Layout.floor_y(Vector2(TARGET_POINT.x, TARGET_POINT.z)), TARGET_POINT.z)
	var toward := Vector2(HUNTER_REMAINS.x - TARGET_POINT.x, HUNTER_REMAINS.z - TARGET_POINT.z)
	_target.rotation.y = atan2(toward.x, toward.y)
	_interior.add_child(_target)
	# Job 14: the lashed frame with its ochre-ringed hide facing the remains (local +Z).
	if Dressing.add_asset(_target, Dressing.HOLLOW + "hollow_hide_target.glb", "Frame", Vector3.ZERO) == null:
		_box(_target, "Frame", Vector3(0.0, 1.3, 0.0), Vector3(1.35, 1.25, 0.06), Color("a07a52"), 0.0)
	var hide := Node3D.new()
	hide.name = "Hide"
	hide.position = Vector3(0.0, 1.3, 0.0)
	_target.add_child(hide)
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1 | Layout.ROCK_LAYER
	body.collision_mask = 0
	body.set_meta(TARGET_META, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.45, 1.35, 0.22)
	shape.shape = box
	body.add_child(shape)
	hide.add_child(body)


## Room 5: the dark crack in the east den wall.
func _add_den_crack() -> void:
	var along := Vector2(64.0 - 66.0, -36.0 + 28.0)
	var crack := _box(_interior, "DenCrack", Vector3(Layout.DEN_CRACK.x + 1.15, 1.5, Layout.DEN_CRACK.z - 0.2),
		Vector3(0.2, 3.0, 1.0), Color("15110e"), 0.0)
	crack.rotation.y = atan2(along.x, along.y)
	var mat := crack.material_override as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Room 5: Ash Horn's bundle by the south den fire, a rolled hide tied over a pile of dried meat.
func _add_loot_bundle() -> void:
	_loot = Node3D.new()
	_loot.name = "AshHornBundle"
	_loot.position = Vector3(Layout.LOOT_POINT.x, Layout.floor_y(Vector2(Layout.LOOT_POINT.x, Layout.LOOT_POINT.z)), Layout.LOOT_POINT.z)
	_loot.rotation.y = 0.5
	_interior.add_child(_loot)
	if Dressing.add_asset(_loot, Dressing.HOLLOW + "hollow_loot_bundle.glb", "Bundle", Vector3.ZERO) == null:
		_box(_loot, "Bundle", Vector3(0.0, 0.2, 0.0), Vector3(0.95, 0.4, 0.5), Color("a07a52"), 0.0)
	_glow(_box(_loot, "Glint", Vector3(-0.3, 0.42, -0.05), Vector3(0.08, 0.08, 0.08), Color("f3d488"), 0.0), Color("f3c66a"), 1.6)
	_loot.visible = boss_defeated and not loot_taken


func _glow(mesh: MeshInstance3D, color: Color, energy: float) -> void:
	var mat := mesh.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy


func _open_gate() -> void:
	if not is_instance_valid(_gate):
		return
	_gate.hide()
	for body in _gate.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 0


## A wall of posts across a portal. Solid ones are low rock lips; the rest are bone posts.
func _barrier(label: String, a: Vector2, b: Vector2, height: float, color: Color, solid_lip: bool) -> Node3D:
	var root := Node3D.new()
	root.name = label
	_interior.add_child(root)
	var mid := (a + b) * 0.5
	var along := b - a
	var yaw := atan2(along.x, along.y)
	var base_y: float = Layout.floor_y(mid)
	if solid_lip:
		_box(root, "Lip", Vector3(mid.x, base_y + height * 0.5, mid.y), Vector3(0.6, height, along.length()), color, 0.0).rotation.y = yaw
	else:
		# Job 14: lashed bone fence sections (2 m each, along their local X), stretched to the portal's length
		# and height. The tall gate sections stand inside the tusk frame the dressing leaves behind.
		var sections := maxi(1, roundi(along.length() / FENCE_SECTION))
		var stretch := along.length() / (FENCE_SECTION * float(sections))
		var section_yaw := atan2(-along.y, along.x)
		for i in sections:
			var at := a.lerp(b, (float(i) + 0.5) / float(sections))
			var section := Dressing.add_asset(root, FENCE_MODEL, "Post%d" % i, Vector3(at.x, Layout.floor_y(at), at.y), 1.0, section_yaw)
			if section == null:
				_box(root, "Post", Vector3(at.x, base_y + height * 0.5, at.y), Vector3(0.18, height, 0.18), color, 0.0)
				continue
			section.scale = Vector3(stretch, height / FENCE_HEIGHT, 1.0 + 0.04 * float(i % 2))
	# One invisible collider spans the whole portal, tall enough that nothing climbs over it.
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(mid.x, base_y + 1.6, mid.y)
	body.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 3.2, along.length() + 0.6)
	shape.shape = box
	body.add_child(shape)
	root.add_child(body)
	return root


func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, color: Color, solid: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mesh.material_override = mat
	parent.add_child(mesh)
	if solid > 0.0:
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = 1 | Layout.ROCK_LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var hit := BoxShape3D.new()
		hit.size = size * solid
		shape.shape = hit
		body.add_child(shape)
		mesh.add_child(body)
	return mesh


func _label(key: String, at: Vector3, reach: float, text: String) -> Label3D:
	var marker := Label3D.new()
	marker.name = key
	marker.position = at
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 32
	marker.outline_size = 10
	marker.pixel_size = 0.0068
	marker.modulate = Color("f1ddbf")
	marker.visibility_range_end = reach
	marker.visibility_range_end_margin = 1.0
	marker.text = text
	marker.layers = 0
	_interior.add_child(marker)
	_labels[key] = marker
	return marker


func _set_label(key: String, text: String) -> void:
	var marker: Label3D = _labels.get(key)
	if is_instance_valid(marker) and marker.text != text:
		marker.text = text
		if key != "EntryPrompt":
			marker.visible = not text.is_empty()


# ---- Positions ---------------------------------------------------------------------------------

func _local(offset: Vector3) -> Vector3:
	return INTERIOR_ORIGIN + offset


func _near(local: Vector3, anchor: Vector3, reach: float) -> bool:
	return Vector2(local.x - anchor.x, local.z - anchor.z).length() <= reach and absf(local.y - anchor.y) <= 3.0


func _is_valid_interior_position(point: Vector3) -> bool:
	if not point.is_finite():
		return false
	var local := point - INTERIOR_ORIGIN
	if local.y < -0.3 or local.y > 12.0:
		return false
	return not Layout.walkable_sector_at(Vector2(local.x, local.z)).is_empty()


func _safe_interior_position(point: Vector3) -> Vector3:
	if not _is_valid_interior_position(point):
		return _checkpoint_position()
	var local := point - INTERIOR_ORIGIN
	local.y = Layout.floor_y(Vector2(local.x, local.z)) + 0.04
	return _local(local)


func _checkpoint_position() -> Vector3:
	if checkpoint <= 0:
		return _local(Layout.SPAWN)
	# The den's checkpoint is its threshold, never Ash Horn's own spot by the fires.
	var anchor: Vector3 = Layout.DEN_THRESHOLD if checkpoint == BOSS_ROOM else Layout.ROOMS[clampi(checkpoint, 0, Layout.ROOMS.size() - 1)][1]
	return _local(Vector3(anchor.x, Layout.floor_y(Vector2(anchor.x, anchor.z)) + 0.04, anchor.z))


## At the den threshold the chieftain faces into the den; elsewhere the facing is kept.
func _checkpoint_yaw() -> float:
	if checkpoint != BOSS_ROOM:
		return INF
	return atan2(-(Layout.DEN.x - Layout.DEN_THRESHOLD.x), -(Layout.DEN.z - Layout.DEN_THRESHOLD.z))


func _find_safe_world_position(origin: Vector3) -> Vector3:
	return CaveCommon.find_safe_world_position(origin, false)


func _world_position_is_safe(point: Vector3) -> bool:
	return CaveCommon.world_position_is_safe(point)


func _play_sfx(cue: String, at: Vector3, jitter: float = 0.07, volume_db: float = -2.0) -> void:
	CaveCommon.play_sfx(self, cue, at, jitter, volume_db)


## Keep the centre of the den approach clear for the boss and retry checkpoint.
func _add_shrine() -> void:
	var altar := Node3D.new()
	altar.name = "AshShrine"
	altar.position = SHRINE
	altar.rotation.y = -0.40
	_interior.add_child(altar)
	var stone := Dressing.add_asset(altar, "res://assets/models/cave/shrine/shrine_altar.glb", "Altar", Vector3.ZERO, 0.29)
	for side in [-1, 1]:
		Dressing.add_asset(altar, Dressing.TOTEM,
			"Skull%d" % side, Vector3(1.42 * side, 0, -0.19), 1.05, -0.25 * side)
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color("ff622c")
	ember.emission_enabled = true
	ember.emission = Color("ff3613")
	ember.emission_energy_multiplier = 2.2
	var gem := SphereMesh.new()
	gem.radial_segments = 6
	gem.rings = 3
	gem.material = ember
	# Illuminate the existing ochre animal paintings on this altar only.
	if stone != null:
		for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
			if part.name.to_lower().contains("paint") and part.mesh.get_surface_count() > 1:
				_seal_paint = part
				# The imported cave painting uses two-sided ochre strokes.
				var paint := ember.duplicate() as StandardMaterial3D
				paint.cull_mode = BaseMaterial3D.CULL_DISABLED
				part.material_override = paint
				break
	_coal_trail = Node3D.new()
	_coal_trail.name = "EmberTrail"
	_interior.add_child(_coal_trail)
	# Each group tapers towards the next bend. Use a single draw for the trail.
	var trail := MultiMeshInstance3D.new()
	_coal_trail.add_child(trail)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = gem
	var marks: Array[Transform3D] = []
	for i in range(5, 10):
		var start: Vector3 = Layout.ROUTE[i]
		var path: Vector3 = Layout.ROUTE[i + 1] - start
		var count := ceili(path.length() / 3.0)
		for j in count:
			for k in 3:
				var at := start + path * float(j) / count + path.normalized() * k * 0.24
				at.y = Layout.floor_y(Vector2(at.x, at.z)) + 0.048
				marks.append(Transform3D(Basis.from_scale(Vector3(0.19, 0.06, 0.19) * (1.0 - 0.23 * k)), at))
	mm.instance_count = marks.size()
	for i in marks.size():
		mm.set_instance_transform(i, marks[i])
	trail.multimesh = mm
	_sync_trail()


func _signal_shrine(at: Vector3) -> void:
	_sync_trail()
	_play_sfx("cave_rockfall_c", at + Vector3.FORWARD * 4.0, 0.0, -5.0)
	GameState.push_log("A rumble echoes through the passage. Red coals flare in the dust. Investigate the sound.", "warning")


func _trail_lit() -> bool:
	return (checkpoint >= 2 or defeated.has(Foes.WHELP[0])) and not shrine_awake


func _sync_trail() -> void:
	if is_instance_valid(_coal_trail):
		_coal_trail.visible = _trail_lit()
		if shrine_awake and is_instance_valid(_seal_paint):
			_seal_paint.material_override = null
