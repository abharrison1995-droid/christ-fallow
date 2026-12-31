extends RefCounted
## O14C/O14D/O14E NPCBrain & NPCNeeds: deterministic traits, dynamic needs, 8-level priority hierarchy,
## evening society, and off-duty / between-task relaxation behaviors.

const DailyCycle = preload("res://scripts/core/daily_cycle.gd")
const HousingSystem = preload("res://scripts/core/housing_system.gd")
const SocialSystem = preload("res://scripts/core/social_system.gd")
const ActivityRegistry = preload("res://scripts/core/activity_registry.gd")

const ALL_TRAITS := [
	"Industrious", "Sociable", "Reserved", "Brave", "Cautious",
	"Loyal", "Ambitious", "Devout", "ShortTempered",
]

const NEED_HUNGER_DECAY_PER_SEC := 0.032
const NEED_ENERGY_DECAY_WORK := 0.042
const NEED_ENERGY_DECAY_IDLE := 0.012
const NEED_ENERGY_RECOVER_RELAX := 0.18
const NEED_ENERGY_RECOVER_SLEEP := 0.55
const NEED_SOCIAL_DECAY_PER_SEC := 0.022
const NEED_SOCIAL_RECOVER_TALK := 0.45

const RELAX_COMMIT_MIN := 6.0
const RELAX_COMMIT_MAX := 14.0


static func generate_traits(campaign_seed: int, unit_id: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("o14_traits:%d:%d" % [campaign_seed, unit_id])
	var first: String = ALL_TRAITS[rng.randi_range(0, ALL_TRAITS.size() - 1)]
	var out: Array[String] = [first]
	if rng.randf() < 0.65:
		var second: String = ALL_TRAITS[rng.randi_range(0, ALL_TRAITS.size() - 1)]
		if second != first and not _traits_conflict(first, second):
			out.append(second)
	return out


static func _traits_conflict(a: String, b: String) -> bool:
	return (a == "Sociable" and b == "Reserved") or (a == "Reserved" and b == "Sociable") \
		or (a == "Brave" and b == "Cautious") or (a == "Cautious" and b == "Brave")


static func work_speed_multiplier(unit: Node) -> float:
	var traits: Array = unit.get("personality_traits")
	var mult := 1.0
	if "Industrious" in traits:
		mult *= 1.15
	if float(unit.get("energy")) < 20.0:
		mult *= 0.85
	return mult


static func tick_needs(unit: Node, delta: float, is_working: bool, is_relaxing: bool, is_sleeping: bool, fatigue_scale: float = 1.0) -> void:
	if not is_instance_valid(unit) or unit.is_dead or unit.is_wounded:
		return
	var dt := maxf(delta, 0.0)
	unit.hunger = clampf(float(unit.hunger) - NEED_HUNGER_DECAY_PER_SEC * dt, 0.0, 100.0)
	if is_sleeping:
		unit.energy = clampf(float(unit.energy) + NEED_ENERGY_RECOVER_SLEEP * dt, 0.0, 100.0)
	elif is_relaxing:
		unit.energy = clampf(float(unit.energy) + NEED_ENERGY_RECOVER_RELAX * dt, 0.0, 100.0)
	else:
		var e_decay := NEED_ENERGY_DECAY_WORK if is_working else NEED_ENERGY_DECAY_IDLE
		unit.energy = clampf(float(unit.energy) - e_decay * dt * fatigue_scale, 0.0, 100.0)

	if str(unit.relax_activity) in ["RELAX_TALK", "RELAX_LISTEN", "RELAX_SIT", "RELAX_EAT"]:
		var s_gain := NEED_SOCIAL_RECOVER_TALK * (1.25 if "Sociable" in unit.personality_traits else 1.0)
		unit.social = clampf(float(unit.social) + s_gain * dt, 0.0, 100.0)
	else:
		var s_decay := NEED_SOCIAL_DECAY_PER_SEC * (0.65 if "Reserved" in unit.personality_traits else 1.0)
		unit.social = clampf(float(unit.social) - s_decay * dt, 0.0, 100.0)


## Cultural preference bias for O14E Living Rival Settlements + O14D Player Evening Society.
static func choose_relax_activity(state: Node, unit: Node, is_evening: bool) -> String:
	var traits: Array = unit.personality_traits
	var fid: int = int(unit.faction_id)
	var personality: int = int(state.factions.get(fid, {}).get("ai_personality", GameData.AIPersonality.GUARDIAN))
	var seed_val: int = abs(int(unit.unit_id) * 31 + int(state.day_count) * 17 + int(floorf(state.time_of_day * 4.0)))

	# Urgent hunger/energy biases eat or sit first
	if float(unit.hunger) < 42.0:
		return "RELAX_EAT"
	if float(unit.energy) < 35.0:
		return "RELAX_SIT"
	if unit.is_child and state.is_raining() == false:
		return "CHILD_PLAY"
	if state.is_raining():
		return "RAIN_SHELTER"
	if state.get_season_index() == 3 and (state.time_of_day < 9.0 or state.time_of_day >= 18.0):
		return "SHIVER"
	if is_evening and ("Devout" in traits or personality == GameData.AIPersonality.ZEALOT) and state.has_building(fid, "SACRED_TOTEM", true):
		if seed_val % 3 == 0:
			return "WORK_PRAY"
	if is_evening:
		var social_roll: int = seed_val % 5
		if "Sociable" in traits or social_roll in [0, 1]:
			return "RELAX_TALK" if (int(unit.unit_id) % 2 == 0) else "RELAX_LISTEN"
		if social_roll == 2:
			return "RELAX_EAT"
		if social_roll == 3:
			return "RELAX_SIT"
		return "RELAX_STRETCH"
	# Daytime off-duty / idle gap relaxation (prevents rigid standing statues!)
	match seed_val % 4:
		0: return "RELAX_STRETCH"
		1: return "RELAX_LEAN"
		2: return "RELAX_SIT"
		_: return "RELAX_STROLL"


## Runs Priority 7/8 off-duty & evening relaxation behavior with ActivityRegistry slot seating and social bonding.
static func run_relaxation_routine(state: Node, unit: Node, delta: float, is_evening: bool) -> void:
	unit._relax_timer = maxf(0.0, float(unit._relax_timer) - delta)
	if str(unit.relax_activity).is_empty() or float(unit._relax_timer) <= 0.0:
		unit.relax_activity = choose_relax_activity(state, unit, is_evening)
		unit._relax_timer = lerpf(RELAX_COMMIT_MIN, RELAX_COMMIT_MAX, float(int(unit.unit_id) % 7) / 6.0)
		if is_evening and unit.relax_activity in ["RELAX_TALK", "RELAX_LISTEN", "RELAX_STRETCH"]:
			SocialSystem.try_household_carry(state, unit)

	var act: String = str(unit.relax_activity)
	var fid: int = int(unit.faction_id)
	var camp: Vector3 = unit._get_home_camp_pos()
	var anchor: Vector3 = camp

	if act == "WORK_PRAY":
		var totems: Array = state.get_faction_buildings(fid, "SACRED_TOTEM", true)
		if not totems.is_empty():
			var totem := totems[0] as Node3D
			var slot: int = state.activity_registry.reserve(int(unit.unit_id), "TOTEM_PRAY", totem, 15.0)
			anchor = ActivityRegistry.ring_position(totem.global_position, maxi(slot, 0), 2.8, 4)
	elif act in ["RELAX_SIT", "RELAX_EAT", "RELAX_TALK", "RELAX_LISTEN"]:
		var fires: Array = state.get_faction_buildings(fid, "CAMPFIRE", true)
		if not fires.is_empty():
			var fire := fires[0] as Node3D
			var slot: int = state.activity_registry.reserve(int(unit.unit_id), "HEARTH_SEAT", fire, 16.0)
			anchor = ActivityRegistry.ring_position(fire.global_position, maxi(slot, 0), 3.1, 6)
		else:
			anchor = ActivityRegistry.ring_position(camp, int(unit.unit_id) % 6, 3.2, 6)
	elif act == "CHILD_PLAY":
		anchor = ActivityRegistry.ring_position(camp, int(unit.unit_id) % 6, 4.1, 6)
	elif act == "RAIN_SHELTER":
		var home: Vector3 = unit.home_hut_pos
		anchor = home.move_toward(camp, 2.5) if home != Vector3.ZERO else unit.global_position
	elif act == "RELAX_STROLL":
		var angle: float = fmod(float(unit._patrol_angle) + delta * 0.35, TAU)
		unit._patrol_angle = angle
		anchor = camp + Vector3(cos(angle) * 6.5, 0.0, sin(angle) * 6.5)
	else:
		# RELAX_STRETCH / RELAX_LEAN stay near current peaceful spot
		anchor = unit.global_position

	var dist: float = unit.global_position.distance_to(anchor)
	if dist > 1.8:
		unit._steer_toward(anchor, float(unit.move_speed) * 0.62)
		return

	unit.velocity.x = 0.0
	unit.velocity.z = 0.0
	if act in ["RELAX_SIT", "RELAX_EAT", "RELAX_TALK", "RELAX_LISTEN"]:
		unit._face_point(camp)
	if act == "RELAX_EAT":
		unit.hunger = minf(100.0, float(unit.hunger) + 12.0 * delta)
	elif act in ["RELAX_TALK", "RELAX_LISTEN"]:
		# Periodically build sparse social affinity with a nearby relaxing tribesperson
		unit._social_tick_cd = maxf(0.0, float(unit._social_tick_cd) - delta)
		if float(unit._social_tick_cd) <= 0.0:
			unit._social_tick_cd = 6.0
			for other in state.spatial_index.query_units_in_radius(unit.global_position, 4.5):
				if can_converse(unit, other) and str(other.relax_activity) in ["RELAX_TALK", "RELAX_LISTEN", "RELAX_SIT", "RELAX_EAT"]:
					var delta_aff: float = 4.0 if not ("ShortTempered" in unit.personality_traits and "ShortTempered" in other.personality_traits) else -3.5
					state.social_system.modify_affinity(state, int(unit.unit_id), int(other.unit_id), delta_aff, str(unit.unit_name), str(other.unit_name))
					break


static func can_converse(unit: Node, partner: Node) -> bool:
	return partner != unit and is_instance_valid(partner) and not partner.is_dead \
		and not partner.is_wounded and int(partner.faction_id) == int(unit.faction_id)


static func run_festival_leisure(state: Node, unit: Node, delta: float) -> void:
	var center: Vector3 = state.festival_center
	var angle := float(unit.unit_id) * 2.399963
	var radius := 4.0 + float(int(unit.unit_id) % 4) * 0.52
	var seat: Vector3 = center
	for i in range(8):
		var heading := angle + PI * float(i) / 4.0
		seat = state.ground_for_overhaul(center + Vector3(cos(heading), 0.0, sin(heading)) * radius)
		if not state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(seat)):
			break
	if unit.global_position.distance_squared_to(seat) > 1.7 ** 2:
		unit.relax_activity = ""
		unit._steer_toward(seat, float(unit.move_speed) * 0.76, true)
		return
	unit.velocity.x = 0.0
	unit.velocity.z = 0.0
	unit._face_point(center)
	unit.energy = minf(100.0, float(unit.energy) + 4.2 * delta)
	unit._relax_timer -= delta
	if str(unit.relax_activity).is_empty() or unit._relax_timer <= 0.0:
		const ACTIVITIES := ["RELAX_SIT", "RELAX_EAT", "RELAX_TALK", "RELAX_STRETCH", "RELAX_CHEER"]
		var choice := posmod(int(unit.unit_id) + floori(float(state.time_of_day) * 17.0), ACTIVITIES.size())
		unit.relax_activity = "RELAX_EAT" if unit.hunger < 42.0 else ACTIVITIES[choice]
		unit._relax_timer = 4.0 + float(int(unit.unit_id) % 5)
	if unit.relax_activity == "RELAX_EAT":
		unit.hunger = minf(100.0, float(unit.hunger) + 9.0 * delta)
	unit._social_tick_cd -= delta
	if unit._social_tick_cd <= 0.0:
		unit._social_tick_cd = 7.0
		for other: Node3D in state.spatial_index.query_units_in_radius(unit.global_position, 4.5):
			if other != unit and other.faction_id == 0 and not other.is_dead and not other.is_wounded and str(other.relax_activity).begins_with("RELAX_"):
				state.social_system.modify_affinity(state, unit.unit_id, other.unit_id, 2.5, unit.unit_name, other.unit_name)
				break


## Runs Priority 6/Night sleeping using explicit HousingSystem bed slots.
static func run_sleep_routine(state: Node, unit: Node, _delta: float) -> void:
	HousingSystem.assign_bed(state, unit)
	var bed_pos: Vector3 = HousingSystem.bed_world_position(state, unit)
	var precise := HousingSystem.review_enabled(state,int(unit.faction_id)) and not HousingSystem.is_homeless(state,unit)
	var distance: float = Vector2(unit.global_position.x-bed_pos.x,unit.global_position.z-bed_pos.z).length() if precise else unit.global_position.distance_to(bed_pos)
	if distance > (HousingSystem.REST_REACH if precise else 2.2):
		unit.relax_activity = ""
		unit._steer_toward(bed_pos, float(unit.move_speed) * 0.85)
		return
	unit.velocity.x = 0.0
	unit.velocity.z = 0.0
	if str(unit.relax_activity) != "RELAX_SLEEP" and str(unit.village_emote).is_empty():
		# Job 34: lie down into the bed pose; LieDown's last frame is SleepLie's first.
		unit.village_emote = "LIE_DOWN"
		unit.village_emote_seconds = 1.5
	unit.relax_activity = "RELAX_SLEEP"
	if unit._night_morale_today != state.day_count:
		unit._night_morale_today = state.day_count
		if not HousingSystem.is_homeless(state, unit):
			unit.modify_morale(8.0)
		else:
			unit.modify_morale(-12.0)
			if int(unit.faction_id) == 0:
				state.push_log("OVERCROWDING: %s had no Sleeping Hut bed (-12 Morale)." % unit.unit_name, "warning")
