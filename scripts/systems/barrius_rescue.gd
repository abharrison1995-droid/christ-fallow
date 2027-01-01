extends RefCounted
## Story-only rescue. The existing captive becomes a protected personal companion,
## never a second unit in the campaign, workforce or combat command registers.
const Wounds = preload("res://scripts/core/wound_rules.gd")
const PARTY_ID := "barrius_of_ugh"
const LISTEN_SECONDS := 3.4

var stage := ""
var member: CharacterBody3D
var trail: Array[Vector3] = []
var elapsed := 0.0
var protected_profile := {}


func check_gate(story) -> void:
	var room = story.cavern
	if not room.active or not room.boss_defeated or room.tribesman_taken or stage != "" or is_instance_valid(room._stones):
		return
	var local: Vector3 = story.chief.global_position - room.INTERIOR_ORIGIN
	if local.distance_to(room._gate_center()) > 6.0 and room.checkpoint < 5:
		return
	if GameState.hud_controller.blocks_world_input():
		return
	listen(story)


func listen(story) -> void:
	if not story._lock_camera():
		return
	if not is_instance_valid(story.companion):
		story._spawn_guide()
	stage = "listening"
	elapsed = 0.0
	story.fade.color = Color.TRANSPARENT
	story.holding = false
	story.trail.clear()
	story.recovery = 0.0
	var toward: Vector3 = story.cavern._local(story.cavern.CAPTIVE_POINT) - story.chief.global_position
	toward = toward.slide(Vector3.UP).normalized()
	if toward.is_zero_approx():
		toward = Vector3.LEFT
	var spot: Vector3 = story.chief.global_position + toward * 1.5
	story.companion.global_position = story.cavern._safe_interior_position(spot) if story.cavern.is_valid_saved_actor_position(spot) else story.chief.global_position
	var target: Vector3 = story.companion.global_position + Vector3.UP * 1.4
	var eye: Vector3 = target - toward * 1.1 + toward.cross(Vector3.UP) * 1.7
	var hit: Dictionary = story.cavern.rock_hit(target, eye)
	if not hit.is_empty():
		eye = target.lerp(hit.position, 0.85)
	story.camera.global_position = eye
	story.camera.look_at(target)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.78, 0.54)
	light.light_energy = 1.8
	light.omni_range = 4.0
	story.camera.add_child(light)
	story.companion.rotation.y = atan2(toward.x, toward.z)
	story.caption.text = "Kou-ugh\nI hear something."


func advance(story, delta: float) -> void:
	elapsed += delta
	story.companion.update_action("ELDER_IDLE", 0.0, delta, false)
	if elapsed > 1.25:
		story.caption.text = "" if elapsed < 1.9 else "Kou-ugh\nBy the exit."
		var goal: Vector3 = story.cavern._local(story.cavern.CAPTIVE_POINT) - story.companion.global_position
		story.companion.rotation.y = rotate_toward(story.companion.rotation.y, atan2(-goal.x, -goal.z), delta * 3.0)
	if elapsed >= LISTEN_SECONDS:
		story._advance()


func talk(room) -> bool:
	if not room.boss_defeated or not room.active or room.tribesman_taken or not is_instance_valid(room._captive):
		return false
	if stage == "":
		listen(room.story)
		return true
	if stage not in ["heard", "free"]:
		return false
	var bound := stage == "heard"
	var speaker: Node3D = room._captive
	room.Captive._face(speaker, room.story.chief.global_position)
	GameState.hud_controller.open_dialogue({
		"title": "The Captive Pen", "bounds": Vector2(810, 510),
		"speaker": speaker, "name": room.Captive.DISPLAY_NAME,
		"line": "I’m a healer. They tied me here because I refused to live under the demon rule of my tribe." if bound else
			"Promise me you’ll set up camp. I’ll come with you and help you build a settlement.",
		"replies": [
			{"text": "Free Barrius" if bound else "I promise. Come with us.",
				"action": free_bindings.bind(room) if bound else room.hire_captive},
			{"text": "Leave him for now" if bound else "Not yet", "action": room.refuse_captive},
		],
	})
	return true


func free_bindings(room) -> void:
	if stage != "heard" or not room.active or not room.boss_defeated or not is_instance_valid(room._captive):
		return
	stage = "free"
	room.refused = false
	room._interior.get_node("CaptiveStake").hide()
	room._refresh_hud()
	talk(room)


func accept(room) -> bool:
	if stage != "free" or not room.active or not room.boss_defeated or room.tribesman_taken or not is_instance_valid(room._captive):
		return false
	member = room._captive
	member.reparent(room.story)
	room._captive = null
	room.captive_unit_id = member.unit_id
	room.tribesman_taken = true
	room.refused = false
	room.command_tutorial = room.COMMAND_DONE
	stage = "party"
	attach(room.story)
	preload("res://scripts/core/named_party_companions.gd").accept_healer(room.story)
	if preload("res://scripts/core/named_party_companions.gd").enabled():
		protected_profile = profile(member)
	room.story.give_order(GameData.SquadOrder.FOLLOW)
	room._play_sfx("ui_click", member.global_position, 0.05, -4.0)
	GameState.world_history.record(int(GameState.day_count), "recruit", "Barrius of Ugh joined the party in the Waking Hollow.")
	GameState.push_log("Barrius of Ugh joins your party. He can stop bleeding when he’s close.", "success")
	room._refresh_hud()
	return true


func attach(story) -> void:
	member.name = "Barrius"
	# The unarmed civilian kit can leave a buckler on its off hand.
	for slot in ["Weapon", "Offhand"]:
		var prop: Node3D = member._skinned_trial._skeleton.get_node_or_null(slot)
		if prop != null:
			prop.hide()
	member.remove_meta(story.cavern.Captive.CAPTIVE_META)
	member.set_meta("party_id", PARTY_ID)
	member.faction_id = 0
	member.set_physics_process(false)
	member._unregister_from_index()
	member.collision_layer = 0
	member.collision_mask = 0
	member.squad_order = GameData.SquadOrder.FOLLOW
	trail.clear()


static func profile(unit) -> Dictionary:
	return {"base_hp_stat":unit.base_hp_stat,"base_melee_stat":unit.base_melee_stat,"base_ranged_stat":unit.base_ranged_stat,"hp":unit.hp,"morale":unit.morale,"body_variant":unit.body_variant,"skin_tone":unit.skin_tone,"face_preset":unit.face_preset}


func restore(story, saved: Dictionary) -> void:
	var room = story.cavern
	stage = saved.get("pen_stage", "")
	protected_profile = saved.get("protected_healer_profile",{}).duplicate(true)
	if room.healer_released:
		member = preload("res://scripts/core/named_party_companions.gd").native_member(GameState,room.captive_unit_id,PARTY_ID)
		return
	if stage == "listening":
		stage = ""
		listen(story)
	elif stage == "free":
		room._interior.get_node("CaptiveStake").hide()
	elif stage == "party":
		if room.follower_unit() != null:
			# A legacy unit with this ID already owns the identity.
			stage = ""
			return
		spawn_member(story)
		var post: Vector3 = saved.get("healer_post", Vector3.INF)
		if story.holding and room.active and room.is_valid_saved_actor_position(post):
			member.global_position = room._safe_interior_position(post)


func spawn_member(story) -> void:
	var room = story.cavern
	var params := protected_profile.duplicate(true)
	if preload("res://scripts/core/named_party_companions.gd").enabled() and room.captive_unit_id > 0:
		params["unit_id"] = room.captive_unit_id
	member = room.Captive.spawn_bound(story, room.CAPTIVE_POINT,params)
	if room.captive_unit_id <= 0:
		room.captive_unit_id = member.unit_id
	member.unit_id = room.captive_unit_id
	attach(story)
	preload("res://scripts/core/named_party_companions.gd").accept_healer(story)
	regroup(story)


func regroup(story) -> void:
	trail.clear()
	if story.cavern.healer_released:
		return
	if not is_instance_valid(member):
		return
	var at: Vector3 = story.chief.global_position
	if story.cavern.active:
		var spot: Vector3 = at + story.chief.global_basis.x * 1.25
		member.global_position = story.cavern._safe_interior_position(spot) if story.cavern.is_valid_saved_actor_position(spot) else at
	else:
		member.global_position = story.cavern._find_safe_world_position(at + Vector3.RIGHT * 1.6)


func follow(story, delta: float) -> void:
	if stage != "party" or story.cavern.healer_released:
		return
	if not is_instance_valid(member) or member.is_queued_for_deletion():
		spawn_member(story)
	var chief: CharacterBody3D = story.chief
	var at := chief.global_position
	var distance := member.global_position.distance_to(at)
	var speed := 0.0
	member.squad_order = GameData.SquadOrder.HOLD if story.holding else GameData.SquadOrder.FOLLOW
	if story.recovery > 0.0:
		member._skinned_trial.update_action("WOUNDED", 0.0, delta, false)
		return
	if not story.holding:
		if distance > 12.0 or trail.size() > 48:
			regroup(story)
		if trail.is_empty() or trail.back().distance_to(at) > 0.32:
			trail.append(at)
		if trail.size() > 8 or (distance > 3.0 and not trail.is_empty()):
			var point: Vector3 = trail.front()
			speed = clampf(distance * 1.5, 2.0, 7.0)
			var step := point - member.global_position
			if step.x * step.x + step.z * step.z > 0.0001:
				member.rotation.y = atan2(-step.x, -step.z)
			member.global_position = member.global_position.move_toward(point, speed * delta)
			if member.global_position.distance_squared_to(point) < 0.0001:
				trail.pop_front()
	member._skinned_trial.update_action("WALK" if speed > 0 else "IDLE", speed, delta, false)
	if chief.combat_wounds.has("bleeding") and member.global_position.distance_to(at) <= Wounds.SHAMAN_RADIUS and not chief.is_out_of_commission() and not chief.ArenaRules.is_in_bout(chief):
		if not story.cavern.active or story.cavern.has_line_of_sight(member, chief):
			chief.treat_bleeding()
