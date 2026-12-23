extends SceneTree
## Job 34 pilot: one afternoon-to-dusk stretch at the dressed camp. Cargo shows in a villager's arms and goes when
## set down, tiredness is a soft cap, a hostile band warns before it attacks, prey flees and comes back, and a
## dusk save keeps the cargo. The A3 clips play for the pick-up, the walk, the set-down, the hearth and the bed.
## Add -- --out-dir=<absolute directory> for the carry, warning and bed captures.

const Harness = preload("res://scripts/tools/verify_harness.gd")
const SEED := 3012
const SAVE_PATH := "user://campaign_save.json"

var _issues: Array[String] = []
var _checks := 0
var _state: Node
var _out := ""
var _log: Array[String] = []
var DailyCycle: GDScript
var Activity: GDScript
var CarryLoad: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	if not _check(Harness.isolated_user_data() and not FileAccess.file_exists(SAVE_PATH), "Fresh isolated application data"):
		quit(1)
		return
	_state = root.get_node("GameState")
	DailyCycle = load("res://scripts/core/daily_cycle.gd")
	Activity = load("res://scripts/entities/wild_band_activity.gd")
	CarryLoad = load("res://scripts/entities/carry_load.gd")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	_state.notification_pushed.connect(func(msg: String, _severity: String) -> void: _log.append(msg))
	if _check(_state.start_new_campaign("Ena", "Living", GameData.Lineage.CRAG_BORN, "crown_ridges", true, SEED),
			"Seeded valley campaign starts"):
		await _steps(30)
		_state.bandit_grace_remaining = 0.0
		_state.time_of_day = 15.0
		await _check_carry()
		await _check_fatigue()
		await _check_prey()
		await _check_band_warning()
		await _check_dusk_save()
		await _check_bedtime()
	if _issues.is_empty():
		print("LIVING WORLD VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _issues.is_empty() else 1)


func _carrier() -> Node3D:
	for unit: Node in _state.get_faction_units(0):
		if unit.get("is_leader") != true and unit.get("is_child") != true and unit.get("is_dead") != true:
			return unit as Node3D
	# The valley start has only the Chieftain, so a Forager joins at the fire.
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	return _state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(camp + Vector3(4.0, 0, 3.0)),
		GameData.Lineage.CRAG_BORN, 0, GameData.Role.FORAGER) as Node3D


func _check_carry() -> void:
	var worker := _carrier()
	if not _check(worker != null, "A villager is at camp for the carry check"):
		return
	_check_clip_table(worker)
	worker._carry_type = "wood"
	worker._carry_amount = 6.0
	# A new load starts PickUpBundle: the villager stands still and takes hold at the grip frame.
	await _steps(6)
	var rig: Node = worker._skinned_trial
	var start: Vector3 = worker.global_position
	_check(CarryLoad.handling(worker) == CarryLoad.PICK_UP and rig._current_clip == &"village/pick_up_bundle"
		and worker.get_node_or_null(CarryLoad.NODE) == null,
		"A new load plays PickUpBundle with empty hands before the grip (clip %s)" % rig._current_clip)
	await _steps(24)
	var lifted := worker.get_node_or_null(CarryLoad.NODE) as Node3D
	_check(lifted != null and lifted.position.y < 0.5,
		"After the grip frame the bundle is in the hands near the ground (%.2f m)" % (lifted.position.y if lifted != null else -1.0))
	await _steps(24)
	_check(CarryLoad.handling(worker) == CarryLoad.PICK_UP and _flat(worker.global_position, start) < 0.05,
		"The villager stands still through the pick-up (%.2f m)" % _flat(worker.global_position, start))
	await _steps(14)
	_check(CarryLoad.handling(worker).is_empty(), "PickUpBundle ends after its second")
	var bundle := worker.get_node_or_null(CarryLoad.NODE) as Node3D
	_check(bundle != null and bundle.get_meta("carry_kind") == "wood" and bundle.visible,
		"Carried wood shows as a bundle in %s's arms" % worker.unit_name)
	if bundle != null:
		var front := -worker.global_basis.z
		var reach := (bundle.global_position - worker.global_position).dot(front)
		_check(reach > 0.15 and bundle.global_position.y - worker.global_position.y > 0.7,
			"The bundle sits in front of the chest (%.2f m ahead, %.2f m up)" % [reach,
				bundle.global_position.y - worker.global_position.y])
	if not _out.is_empty():
		await _capture(worker, "carry-wood")
	worker._carry_type = "food"
	await _steps(4)
	bundle = worker.get_node_or_null(CarryLoad.NODE) as Node3D
	_check(bundle != null and bundle.get_meta("carry_kind") == "food", "Switching cargo swaps the bundle for a food basket")
	if not _out.is_empty():
		await _capture(worker, "carry-food")
	worker._carry_amount = 0.0
	worker._carry_type = ""
	await _steps(4)
	_check(worker.get_node_or_null(CarryLoad.NODE) == null, "Setting the cargo down removes the bundle")
	# The real drop-off: a carrier at the camp storage hands the load in and the bundle goes with it.
	worker._carry_type = "wood"
	worker._carry_amount = 4.0
	var wood: float = float(_state.factions[0]["resources"]["wood"])
	var delivered := false
	var walked_clip := false
	for i in range(1200):
		await physics_frame
		if Vector2(worker.velocity.x, worker.velocity.z).length() > 0.25 and rig._current_clip == &"village/carry_bundle":
			walked_clip = true
		if float(worker._carry_amount) <= 0.0:
			delivered = true
			break
	_check(walked_clip, "The villager walks the load with CarryBundle")
	await _steps(3)
	var held := worker.get_node_or_null(CarryLoad.NODE) as Node3D
	_check(CarryLoad.handling(worker) == CarryLoad.SET_DOWN and rig._current_clip == &"village/set_bundle_down"
		and held != null and held.get_meta("carry_kind") == "wood",
		"At the drop-off SetBundleDown plays with the wood still in the hands (clip %s)" % rig._current_clip)
	await _steps(75)
	_check(delivered and float(_state.factions[0]["resources"]["wood"]) >= wood + 3.9
		and worker.get_node_or_null(CarryLoad.NODE) == null and CarryLoad.handling(worker).is_empty(),
		"A villager walks the load to the drop-off, sets it down and the stock rises (delivered %s)" % delivered)


func _check_fatigue() -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	DailyCycle.advance_awake_clock(_state, 20.5)
	_check(_state.is_exhausted, "20 hours awake marks the Chieftain exhausted")
	await _steps(3)
	var combat: RefCounted = _state.player_controller._chieftain_combat
	_check(is_equal_approx(combat.recovery_scale, DailyCycle.TIRED_STAMINA_RECOVERY), "Stamina refills at half rate while exhausted")
	var gathering: GDScript = load("res://scripts/core/player_gathering.gd")
	var tree: Node3D = _state.world_node.player_node("pn:0")
	if _check(tree != null and gathering.node_class("pn:0") == "TREE", "Camp tree pn:0 stands for the tired harvest"):
		Harness.place_unit(_state, leader, tree.global_position + Vector3(1.4, 0, 0))
		var total := 0.0
		var swings := 0
		while swings < 40:
			var result: Dictionary = _state.harvest_player_node("pn:0", leader, "STONE_AXE")
			if result.get("ok") != true:
				break
			total += float(result.get("amount", 0.0))
			swings += 1
			if result.get("felled") == true:
				break
		var strength: int = gathering.strength("pn:0")
		var full: float = float(gathering.class_data("TREE")["yield"]) * float(gathering.yields_between(strength, strength, 0))
		_check(swings > 0 and is_equal_approx(total, full * DailyCycle.TIRED_YIELD),
			"An exhausted Chieftain still fells a tree, for half the wood (%.1f of %.1f in %d swings)" % [total, full, swings])
	var xp: float = float(_state.factions[0]["xp"])
	_state.award_xp(0, 30.0, "Test")
	_check(is_equal_approx(float(_state.factions[0]["xp"]), xp), "No XP is earned while exhausted")
	_check(not _log.any(func(msg: String) -> bool: return msg.contains("before you")), "Nothing was refused for tiredness")
	_state.is_exhausted = false
	_state.hours_awake = 9.0
	await _steps(2)
	_check(is_equal_approx(combat.recovery_scale, 1.0), "Rest restores the full stamina refill")


func _check_prey() -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	var deer: Node3D = null
	for animal in _state.wildlife_container.get_children():
		if animal.get("animal_type") == "DEER" and animal.get("is_dead") != true \
				and animal.global_position.distance_to(leader.global_position) < 200.0:
			deer = animal
			break
	if not _check(deer != null, "A deer grazes near camp"):
		return
	var home: Vector3 = deer.global_position
	Harness.place_unit(_state, leader, home + Vector3(6.0, 0, 0))
	var fled := false
	for i in range(240):
		await physics_frame
		if deer.get("ecology_state") == "FLEE" or float(deer.get("_flee_timer")) > 0.0:
			fled = true
		if fled and deer.global_position.distance_to(home) > 8.0:
			break
	var far := deer.global_position.distance_to(home)
	_check(fled and far > 6.0, "The deer bolts from the Chieftain (%.1f m from where it grazed)" % far)
	Harness.place_unit(_state, leader, home + Vector3(90.0, 0, 0))
	var settled := false
	for i in range(1800):
		await physics_frame
		if float(deer.get("_flee_timer")) <= 0.0 and _flat(deer.global_position, deer.home_pos) <= float(deer.get("_home_range")) + 6.0 \
				and str(deer.get("ecology_state")) != "FLEE":
			settled = true
			break
	_check(settled, "Once the Chieftain leaves, the deer calms and grazes in its home range (%s, %.1f m from home)"
		% [deer.get("ecology_state"), deer.global_position.distance_to(deer.home_pos)])


func _check_band_warning() -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	var band: Dictionary = {}
	for record: Dictionary in _state.wild_bands.values():
		if str(record.get("disposition")) == "hostile":
			band = record
			break
	if not _check(not band.is_empty(), "A hostile band exists"):
		return
	var home: Vector3 = band["home"]
	Harness.place_unit(_state, leader, home + Vector3(60.0, 0, 0))
	await _steps(20)
	var member: Node3D = _state.wild_band_units.get(int(band["members"][0]["unit_id"]))
	if not _check(is_instance_valid(member), "The band streams in around the Chieftain"):
		return
	var approach: Vector3 = (Vector3(member.hold_position) + Vector3(26.0, 0, 0))
	Harness.place_unit(_state, leader, _state.ground_for_overhaul(approach))
	_log.clear()
	var cried := false
	for i in range(30):
		await physics_frame
		if member.village_emote == "WAR_CRY":
			cried = true
	_check(cried and not member._band_engaged and member.velocity.length() < 0.2,
		"At 26 m the band stands, faces the Chieftain and gives a war cry instead of attacking")
	_check(_log.filter(func(msg: String) -> bool: return msg.contains("warns you away")).size() == 1,
		"One warning line is logged for the band")
	if not _out.is_empty():
		await _capture(member, "band-warning")
	Harness.place_unit(_state, leader, _state.ground_for_overhaul(Vector3(member.hold_position) + Vector3(12.0, 0, 0)))
	var engaged := false
	for i in range(60):
		await physics_frame
		engaged = engaged or member._band_engaged
	_check(engaged, "Within the defence radius the band attacks")
	Harness.place_unit(_state, leader, _state.valley_layout.camp_position(0) + Vector3(3, 0, 3))
	await _steps(20)


## The A3 clips are in the village library with the right loop modes, and each living state plays its clip.
func _check_clip_table(worker: Node) -> void:
	var rig: Node = worker._skinned_trial
	var player: AnimationPlayer = rig._animation
	var loops := {"carry_bundle": true, "carry_bundle_idle": true, "set_bundle_down": false, "pick_up_bundle": false,
		"campfire_sit": true, "campfire_sit_talk": true, "sleep_lie": true, "lie_down": false}
	var wrong: Array[String] = []
	for id: String in loops:
		var clip := player.get_animation(StringName("village/" + id)) if player.has_animation(StringName("village/" + id)) else null
		if clip == null or (clip.loop_mode != Animation.LOOP_NONE) != bool(loops[id]) or clip.get_track_count() != 18:
			wrong.append(id)
	_check(wrong.is_empty(), "The eight A3 clips load with 18 tracks and their loop modes (wrong: %s)" % str(wrong))
	var states := {"CARRY_HEAVY": &"village/carry_bundle", "CARRY_IDLE": &"village/carry_bundle_idle",
		"RELAX_SIT": &"village/campfire_sit", "RELAX_LISTEN": &"village/campfire_sit",
		"RELAX_TALK": &"village/campfire_sit_talk", "RELAX_SLEEP": &"village/sleep_lie",
		"LIE_DOWN": &"village/lie_down", "CARRIED_SIT": &"ga/Relax_SitFire"}
	var off: Array[String] = []
	for state: String in states:
		if rig._resolve_clip(state) != states[state]:
			off.append("%s=%s" % [state, rig._resolve_clip(state)])
	_check(off.is_empty(), "Carry, hearth and bed states play the A3 clips; a carried child keeps its seat (%s)" % str(off))
	# A wild band talking over a takeover stays standing; at the hearth RELAX_TALK sits.
	worker.relax_activity = "RELAX_TALK"
	worker._band_talk_until = Time.get_ticks_msec() + 5000
	worker._update_procedural_animation(0.016)
	_check(rig._current_clip == &"village/emote_gesticulate", "Takeover talk stays on its feet (clip %s)" % rig._current_clip)
	worker._band_talk_until = 0
	worker._update_procedural_animation(0.016)
	_check(rig._current_clip == &"village/campfire_sit_talk" and rig.last_living_pose == "RELAX_TALK",
		"Hearth talk sits with CampfireSitTalk (clip %s)" % rig._current_clip)
	worker.relax_activity = ""


## Bedtime: a villager walks to their bed, plays LieDown and settles into SleepLie.
func _check_bedtime() -> void:
	var worker := _carrier()
	if not _check(worker != null, "A villager is at camp for bedtime"):
		return
	_state.time_of_day = 22.5
	var rig: Node = worker._skinned_trial
	var lay_down := false
	var slept := false
	for i in range(2400):
		await physics_frame
		if rig._current_clip == &"village/lie_down":
			lay_down = true
		if lay_down and rig._current_clip == &"village/sleep_lie":
			slept = true
			break
	_check(lay_down and slept and str(worker.relax_activity) == "RELAX_SLEEP",
		"At night %s lies down with LieDown and sleeps with SleepLie (lay down %s, slept %s)" % [worker.unit_name, lay_down, slept])
	await _steps(2)
	_check(worker.get_node_or_null(CarryLoad.NODE) == null,
		"A sleeper holds no bundle (cargo %s %.1f waits for the sleep transition)" % [worker._carry_type, worker._carry_amount])
	if not _out.is_empty() and slept:
		await _capture(worker, "bed-sleep")


func _check_dusk_save() -> void:
	_state.time_of_day = 18.6
	# Let the clock leave day work before assigning cargo beside the drop-off.
	await _steps(3)
	_check(_state.current_phase == GameData.SchedulePhase.DUSK_HEARTH, "The carrier has entered the dusk schedule")
	var worker := _carrier()
	if not _check(worker != null, "A villager carries at dusk"):
		return
	worker._carry_type = "stone"
	worker._carry_amount = 3.0
	var id: int = worker.unit_id
	await _steps(2)
	_check(worker._carry_type == "stone" and is_equal_approx(worker._carry_amount, 3.0), "Three stone are present at save time")
	_check(_state.save_game(), "Dusk save succeeds")
	_check(_state.load_game(), "Dusk save reloads")
	await _steps(20)
	var restored: Node3D = Harness.find_unit(_state, id)
	if _check(restored != null, "The carrier is back after the reload"):
		var bundle := restored.get_node_or_null(CarryLoad.NODE) as Node3D
		_check(str(restored._carry_type) == "stone" and (float(restored._carry_amount) <= 0.0
			or (bundle != null and bundle.get_meta("carry_kind") == "stone")),
			"The reload keeps the cargo and its bundle (carry %s %.1f)" % [restored._carry_type, restored._carry_amount])
	_check(absf(float(_state.time_of_day) - 18.6) < 0.3, "The reload resumes at dusk")
	if restored != null and not str(restored.relax_activity).is_empty():
		var resting := restored.get_node_or_null(CarryLoad.NODE) as Node3D
		_check(resting != null and resting.position.y < 0.2,
			"Resting at the hearth, the carrier's load sits on the ground beside them (%s)"
				% (str(resting.position) if resting != null else "none"))


func _capture(subject: Node3D, label: String) -> void:
	for layer in root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	var front := -subject.global_basis.z
	cam.global_position = subject.global_position + front * 2.6 + subject.global_basis.x * 1.2 + Vector3.UP * 1.6
	cam.look_at(subject.global_position + Vector3.UP * 1.0)
	cam.make_current()
	await _steps(4)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_out)
	root.get_texture().get_image().save_png(_out.path_join(label + ".png"))
	cam.queue_free()
	for layer in root.find_children("*", "CanvasLayer", true, false):
		layer.visible = true


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _steps(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		_issues.append(message)
		push_error("FAIL " + message)
	else:
		print("PASS " + message)
	return condition
