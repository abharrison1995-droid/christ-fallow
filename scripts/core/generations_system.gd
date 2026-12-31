extends RefCounted
## O14F GenerationsSystem: 4-day seasonal aging (no old-age death), Child -> Adult -> Elder life stages,
## Elder mentorship and Shaman eligibility, individual Level/XP, partner pairing,
## parent-linked births, and Household grouping.

const Calendar = preload("res://scripts/core/daily_cycle.gd")
const HousingSystem = preload("res://scripts/core/housing_system.gd")
const SocialSystem = preload("res://scripts/core/social_system.gd")
const NPCBrain = preload("res://scripts/entities/npc_brain.gd")

enum LifeStage {
	CHILD,
	ADULT,
	ELDER,
}

const DAYS_PER_SEASON := Calendar.DAYS_PER_SEASON
const ADULT_AGE := 16
const ELDER_AGE := 50
const MAX_UNIT_LEVEL := 10
const ELDER_MENTOR_RADIUS := 12.0
const ELDER_MENTOR_XP_BONUS := 0.25

const CURATED_BY_REGION := {
	"forest": ["thorn_weave"], "shore": ["foam_line", "tidecaller"], "ridge": ["frost_mane"],
	"canyon": ["deep_delve"], "peaks": ["frost_mane"], "badlands": ["ember_brand", "magma_scar"],
	"marsh": ["tidecaller"], "home": ["cinder_veil"],
}
const CURATED_OUTFITS := ["cinder_veil", "deep_delve", "ember_brand", "foam_line", "frost_mane",
	"magma_scar", "thorn_weave", "tidecaller", "deeproot", "gloomcap"]


const CAVEMAN_KITS := ["grey_pelt", "bone_toggles", "wind_wrap", "white_stitch"]
const LINEAGE_KITS := {
	GameData.Lineage.PEAKSMEN: CAVEMAN_KITS,
	GameData.Lineage.CRAG_BORN: ["flint_clasp", "fleece_wrap", "ochre_seam", "stone_beads"],
	GameData.Lineage.GOLIATH: ["obsidian_cord", "red_hide", "tusk_toggle", "ash_dust"],
	GameData.Lineage.SWIFT_KIN: ["rush_weave", "shell_cord", "mud_stripe", "net_stitch"],
	GameData.Lineage.STALKER: ["barkwrap", "leaf_fringe", "sun_ochre", "feather_stitch"],
	GameData.Lineage.ASH_WALKER: ["ochre_lines", "chert_flakes", "rim_cloak", "ember_beads"],
	GameData.Lineage.FEN_TIDAL: ["reed_cloak", "shell_scale", "bog_hide", "silt_paint"],
}
const BASELINE_KITS := ["river_clay", "meadow_hide", "split_antler", "hearth_weave"]


static func life_stage_name(stage: int) -> String:
	match stage:
		LifeStage.CHILD: return "Child"
		LifeStage.ELDER: return "Elder"
		_: return "Adult"


static func life_stage_for_age(age_years: int) -> int:
	if age_years < ADULT_AGE:
		return LifeStage.CHILD
	if age_years >= ELDER_AGE:
		return LifeStage.ELDER
	return LifeStage.ADULT


static func can_become_shaman(unit: Node) -> bool:
	if not is_instance_valid(unit) or unit.get("is_dead") == true:
		return false
	return int(unit.get("life_stage")) == LifeStage.ELDER and not (unit.get("is_child") == true)


static func xp_for_next_level(level: int) -> float:
	var lv: int = clampi(level, 1, MAX_UNIT_LEVEL)
	return 40.0 + float(lv - 1) * 30.0


static func pick_outfit_kit(lineage: int, is_caveman: bool, seed_val: int) -> String:
	var kits: Array = CAVEMAN_KITS if is_caveman else LINEAGE_KITS.get(lineage, BASELINE_KITS)
	if kits.is_empty():
		return "hearth_weave"
	return str(kits[posmod(seed_val, kits.size())])


static func initialize_profile(unit: Node, data: Dictionary, world: RefCounted) -> void:
	if not is_instance_valid(unit):
		return
	var uid: int = int(unit.get("unit_id"))
	var seed_val: int = int(data.get("appearance_seed", abs(uid * 2654435761 + int(unit.get("lineage")) * 97 + int(unit.get("gender")) * 31) % 9973))
	unit.appearance_seed = maxi(1, seed_val)
	var kit: String = str(data.get("outfit_kit", ""))
	if kit.is_empty():
		kit = pick_outfit_kit(int(unit.get("lineage")), unit.get("is_caveman") == true, unit.appearance_seed)
	unit.outfit_kit = kit
	unit.curated_outfit_id = str(data.get("curated_outfit_id", ""))
	if not data.has("unit_id") and not data.has("curated_outfit_id") and unit.appearance_seed % 3 == 0 \
			and not unit.is_leader and not unit.is_caveman and unit.archetype.is_empty():
		var point: Vector3 = data.get("pos", Vector3.ZERO)
		var region: String = world.source.region_at(Vector2(point.x, point.z)) if world != null else "home"
		var options: Array = CURATED_BY_REGION.get(region, CURATED_BY_REGION["home"])
		unit.curated_outfit_id = options[posmod(floori(float(unit.appearance_seed) / 3.0), options.size())]

	if data.has("age_years"):
		unit.age_years = clampi(int(data["age_years"]), 0, 120)
	else:
		var child_flag: bool = unit.get("is_child") == true
		if child_flag:
			unit.age_years = 6 + posmod(unit.appearance_seed, 7)
		elif unit.get("is_leader") == true:
			unit.age_years = 26 + posmod(unit.appearance_seed, 9)
		else:
			unit.age_years = 18 + posmod(unit.appearance_seed, 19)

	if data.has("life_stage"):
		unit.life_stage = clampi(int(data["life_stage"]), LifeStage.CHILD, LifeStage.ELDER)
	else:
		unit.life_stage = LifeStage.CHILD if (unit.get("is_child") == true) else life_stage_for_age(unit.age_years)
	# Sync is_child strictly with life_stage
	unit.is_child = (unit.life_stage == LifeStage.CHILD)

	unit.unit_level = clampi(int(data.get("unit_level", 1)), 1, MAX_UNIT_LEVEL)
	unit.unit_xp = maxf(0.0, float(data.get("unit_xp", 0.0)))
	unit.partner_id = int(data.get("partner_id", -1))
	unit.household_id = int(data.get("household_id", 0))

	unit.parent_ids.clear()
	var saved_parents: Variant = data.get("parent_ids", [])
	if saved_parents is Array:
		for pid in saved_parents:
			var iv: int = int(pid)
			if iv > 0 and not unit.parent_ids.has(iv):
				unit.parent_ids.append(iv)

	unit.children_ids.clear()
	var saved_children: Variant = data.get("children_ids", [])
	if saved_children is Array:
		for cid in saved_children:
			var iv: int = int(cid)
			if iv > 0 and not unit.children_ids.has(iv):
				unit.children_ids.append(iv)


static func level_work_speed_mult(unit: Node) -> float:
	if not is_instance_valid(unit):
		return 1.0
	var lv: int = clampi(int(unit.get("unit_level")), 1, MAX_UNIT_LEVEL)
	return 1.0 + float(lv - 1) * 0.025


static func level_hp_bonus(unit: Node) -> float:
	if not is_instance_valid(unit):
		return 0.0
	var lv: int = clampi(int(unit.get("unit_level")), 1, MAX_UNIT_LEVEL)
	return float(lv - 1) * 2.5


static func has_nearby_elder_mentor(state: Node, unit: Node) -> bool:
	if state == null or not is_instance_valid(unit) or unit.get("is_dead") == true:
		return false
	if int(unit.get("life_stage")) == LifeStage.ELDER:
		return false
	var fid: int = int(unit.get("faction_id"))
	if fid < 0:
		return false
	var pos: Vector3 = (unit as Node3D).global_position
	var r2 := ELDER_MENTOR_RADIUS * ELDER_MENTOR_RADIUS
	for other in state.get_faction_units(fid, true):
		if not is_instance_valid(other) or other == unit:
			continue
		if int(other.get("life_stage")) != LifeStage.ELDER:
			continue
		var op: Vector3 = (other as Node3D).global_position
		var dx := op.x - pos.x
		var dz := op.z - pos.z
		if dx * dx + dz * dz <= r2:
			return true
	return false


static func award_unit_xp(state: Node, unit: Node, amount: float, reason: String = "") -> int:
	if not is_instance_valid(unit) or unit.get("is_dead") == true or amount <= 0.0:
		return 0
	var cur_lv: int = clampi(int(unit.get("unit_level")), 1, MAX_UNIT_LEVEL)
	if cur_lv >= MAX_UNIT_LEVEL:
		return 0
	var mult := 1.0 + (ELDER_MENTOR_XP_BONUS if has_nearby_elder_mentor(state, unit) else 0.0)
	unit.unit_xp = float(unit.get("unit_xp")) + amount * mult
	var gained_levels := 0
	while int(unit.unit_level) < MAX_UNIT_LEVEL:
		var needed: float = xp_for_next_level(int(unit.unit_level))
		if unit.unit_xp < needed:
			break
		unit.unit_xp -= needed
		unit.unit_level += 1
		gained_levels += 1
		if unit.has_method("recalculate_stats"):
			unit.recalculate_stats()
		if unit.has_method("add_history"):
			var tag := (" (%s)" % reason) if not reason.is_empty() else ""
			unit.add_history("Reached Level %d%s" % [int(unit.unit_level), tag])
	if int(unit.unit_level) >= MAX_UNIT_LEVEL:
		unit.unit_xp = 0.0
	return gained_levels


## Advances all living units by +1 year on every 4-day season boundary.
## Per owner design: NO villager ever dies of old age; Elders unlock mentorship and consecration.
static func on_new_day(state: Node) -> Dictionary:
	var summary := {"aged_season": false, "graduated": 0, "new_elders": 0, "new_partners": 0, "births": 0}
	if state == null:
		return summary
	var day: int = maxi(1, int(state.day_count))
	var is_season_turn: bool = (day > 1 and ((day - 1) % DAYS_PER_SEASON) == 0)
	summary["aged_season"] = is_season_turn

	for fid: int in state.get_settled_faction_ids(true, true):
		var units: Array = state.get_faction_units(fid, true)
		if is_season_turn:
			for u in units:
				if not is_instance_valid(u) or u.get("is_dead") == true:
					continue
				var prev_stage: int = int(u.life_stage)
				u.age_years = int(u.age_years) + 1
				var next_stage: int = life_stage_for_age(u.age_years)
				if prev_stage == LifeStage.CHILD and next_stage >= LifeStage.ADULT:
					u.life_stage = LifeStage.ADULT
					u.is_child = false
					u.growth_progress = 1.0
					if u.has_method("recalculate_stats"):
						u.recalculate_stats()
					if u.has_method("_rebuild_visual"):
						u._rebuild_visual()
					if u.has_method("add_history"):
						u.add_history("Came of age at %d yrs (Day %d)" % [u.age_years, day])
					summary["graduated"] = int(summary["graduated"]) + 1
					if fid == 0:
						state.daily_report.record_event("%s came of age and joined the adult workforce." % str(u.unit_name))
						state.push_log("%s has grown into an adult!" % str(u.unit_name), "success")
				elif prev_stage != LifeStage.ELDER and next_stage == LifeStage.ELDER:
					u.life_stage = LifeStage.ELDER
					if u.has_method("_rebuild_visual"):
						u._rebuild_visual()
					if u.has_method("add_history"):
						u.add_history("Became a Tribal Elder at %d yrs (Day %d)" % [u.age_years, day])
					summary["new_elders"] = int(summary["new_elders"]) + 1
					if fid == 0:
						state.daily_report.record_event("%s became a Tribal Elder (mentors nearby tribesfolk)." % str(u.unit_name))
						state.push_log("%s is now a Tribal Elder!" % str(u.unit_name), "info")
						if state.world_history != null:
							state.world_history.record(day, "ELDER", "%s became a Tribal Elder." % str(u.unit_name))

		summary["new_partners"] = int(summary["new_partners"]) + _pair_compatible_partners(state, fid, units)
		sync_households(state, fid)
		summary["births"] = int(summary["births"]) + _try_household_birth(state, fid, units, day)

	return summary


static func _find_unit_by_id(units: Array, uid: int) -> Node:
	if uid <= 0:
		return null
	for u in units:
		if is_instance_valid(u) and int(u.unit_id) == uid:
			return u
	return null


static func _pair_compatible_partners(state: Node, faction_id: int, units: Array) -> int:
	var paired := 0
	var singles: Array = []
	for u in units:
		if not is_instance_valid(u) or u.get("is_dead") == true or u.get("is_child") == true:
			continue
		if int(u.partner_id) > 0:
			var existing := _find_unit_by_id(units, int(u.partner_id))
			if existing == null or existing.get("is_dead") == true:
				u.partner_id = -1
			else:
				continue
		singles.append(u)

	var used := {}
	for i in range(singles.size()):
		var a: Node = singles[i]
		if used.has(int(a.unit_id)):
			continue
		for j in range(i + 1, singles.size()):
			var b: Node = singles[j]
			if used.has(int(b.unit_id)):
				continue
			if int(a.gender) == int(b.gender):
				continue
			if a.parent_ids.has(int(b.unit_id)) or b.parent_ids.has(int(a.unit_id)):
				continue
			var rec: Dictionary = state.social_system.get_record(int(a.unit_id), int(b.unit_id))
			var aff: float = float(rec.get("affinity", 0.0))
			var same_hut: bool = (a.home_hut_pos != Vector3.ZERO and b.home_hut_pos != Vector3.ZERO
				and Vector2(a.home_hut_pos.x - b.home_hut_pos.x, a.home_hut_pos.z - b.home_hut_pos.z).length_squared() <= HousingSystem.HUT_MATCH_RADIUS_SQ)
			if aff >= 45.0 or (same_hut and aff >= 20.0):
				bond_partners(state, a, b)
				used[int(a.unit_id)] = true
				used[int(b.unit_id)] = true
				paired += 1
				break
	return paired


static func bond_partners(state: Node, a: Node, b: Node) -> bool:
	if not is_instance_valid(a) or not is_instance_valid(b) or a == b:
		return false
	if a.get("is_child") == true or b.get("is_child") == true:
		return false
	a.partner_id = int(b.unit_id)
	b.partner_id = int(a.unit_id)
	if state != null and state.social_system != null:
		state.social_system.form_partner(state, int(a.unit_id), int(b.unit_id), str(a.unit_name), str(b.unit_name))
	if a.has_method("add_history"):
		a.add_history("Bonded with %s" % str(b.unit_name))
	if b.has_method("add_history"):
		b.add_history("Bonded with %s" % str(a.unit_name))
	# Try to co-locate into the same hut if one has a hut with room
	if state != null:
		_colocate_family_to_hut(state, a, b)
	return true


static func _colocate_family_to_hut(state: Node, anchor: Node, mover: Node) -> void:
	if HousingSystem.review_enabled(state,int(anchor.faction_id)):
		HousingSystem.colocate_family(state,anchor,mover)
		return
	if anchor.home_hut_pos == Vector3.ZERO:
		return
	var fid: int = int(anchor.faction_id)
	var hut := HousingSystem.find_hut_at(state, fid, anchor.home_hut_pos)
	if hut == null:
		return
	var cap: int = HousingSystem.beds_per_hut(state, fid)
	var occ: Array = HousingSystem.occupants_of_hut(state, fid, hut)
	if occ.has(mover) or occ.size() >= cap:
		return
	var used := {}
	for o in occ:
		used[int(o.bed_slot_index)] = true
	var slot := 0
	while used.has(slot):
		slot += 1
	mover.home_hut_pos = hut.global_position
	mover.bed_slot_index = slot


static func _try_household_birth(state: Node, faction_id: int, units: Array, day: int) -> int:
	if state == null or faction_id < 0 or faction_id == 5:
		return 0
	var fdata: Dictionary = state.factions.get(faction_id, {})
	if fdata.is_empty():
		return 0
	var food: float = float(fdata.get("stockpile", {}).get("food", 0.0))
	var pop_cap: int = state.get_housing_capacity(faction_id)
	# Candidate only: the actual daily ration/gathering ledger is resources.food.
	# The ordinary campaign retains its original birth gate until integration review.
	var town_review: bool = faction_id == 0 and state.has_meta("regional_town_growth_review")
	if "--earthroot-settlement-network" in OS.get_cmdline_user_args() and faction_id in state.get_meta("earthroot_review_owners", []):
		town_review = true
	if town_review:
		food = float(fdata.get("resources", {}).get("food", 0.0))
		pop_cap = 0
		for hut in state.get_faction_buildings(faction_id, "SLEEPING_HUT", true):
			pop_cap += HousingSystem.rest_slots(state, hut, faction_id).filter(func(p): return p.is_finite()).size()
	if units.size() >= pop_cap or food < 16.0:
		return 0
	var ctrl: Node = state.faction_controllers.get(faction_id, null)
	if not is_instance_valid(ctrl) or not ctrl.has_method("spawn_colonist"):
		return 0

	var checked := {}
	for u in units:
		if not is_instance_valid(u) or u.get("is_dead") == true or u.get("is_child") == true:
			continue
		var pid: int = int(u.partner_id)
		if pid <= 0 or checked.has(int(u.unit_id)) or checked.has(pid):
			continue
		var partner := _find_unit_by_id(units, pid)
		if partner == null or partner.get("is_dead") == true:
			continue
		checked[int(u.unit_id)] = true
		checked[pid] = true
		if u.children_ids.size() >= 3:
			continue
		if u.home_hut_pos == Vector3.ZERO and partner.home_hut_pos == Vector3.ZERO:
			continue
		if town_review:
			var family_hut := HousingSystem.find_hut_at(state, faction_id, u.home_hut_pos)
			if not is_instance_valid(family_hut) or partner.home_hut_pos != u.home_hut_pos or HousingSystem._free_slots(state, family_hut, faction_id).is_empty():
				continue
		# Deterministic seeded birth roll per partnered household (~20% per season / ~6% per day)
		var roll_seed: int = abs((day * 7919 + int(u.unit_id) * 104729 + pid * 31) % 1000)
		if roll_seed >= 65:
			continue
		var child_pos: Vector3 = u.home_hut_pos if u.home_hut_pos != Vector3.ZERO else partner.home_hut_pos
		child_pos = state.ground_for_overhaul(child_pos + Vector3(1.6, 0.0, 1.4))
		var child_gender: int = GameData.Gender.MALE if (roll_seed % 2 == 0) else GameData.Gender.FEMALE
		var child_lineage: int = int(u.lineage) if (roll_seed % 3 != 0) else int(partner.lineage)
		var child: Node = ctrl.spawn_colonist(child_pos, child_lineage, child_gender, GameData.Role.FORAGER, false, true)
		if is_instance_valid(child):
			register_child_birth(state, child, u, partner, day)
			return 1
	return 0


static func register_child_birth(state: Node, child: Node, parent_a: Node, parent_b: Node = null, day: int = 1) -> void:
	if not is_instance_valid(child):
		return
	child.age_years = 1
	child.life_stage = LifeStage.CHILD
	child.is_child = true
	child.parent_ids.clear()
	if is_instance_valid(parent_a):
		var ida: int = int(parent_a.unit_id)
		if ida > 0:
			child.parent_ids.append(ida)
			if not parent_a.children_ids.has(int(child.unit_id)):
				parent_a.children_ids.append(int(child.unit_id))
			if parent_a.has_method("add_history"):
				parent_a.add_history("Welcomed child %s (Day %d)" % [str(child.unit_name), day])
	if is_instance_valid(parent_b):
		var idb: int = int(parent_b.unit_id)
		if idb > 0 and not child.parent_ids.has(idb):
			child.parent_ids.append(idb)
			if not parent_b.children_ids.has(int(child.unit_id)):
				parent_b.children_ids.append(int(child.unit_id))
			if parent_b.has_method("add_history"):
				parent_b.add_history("Welcomed child %s (Day %d)" % [str(child.unit_name), day])
	if child.has_method("add_history"):
		child.add_history("Born into the tribe on Day %d" % day)
	if state != null and is_instance_valid(parent_a):
		_colocate_family_to_hut(state, parent_a, child)
		sync_households(state, int(child.faction_id))
		if int(child.faction_id) == 0:
			var pnames: String = str(parent_a.unit_name) + ((" & " + str(parent_b.unit_name)) if is_instance_valid(parent_b) else "")
			state.daily_report.record_event("%s was born to %s!" % [str(child.unit_name), pnames])
			state.push_log("%s was born to %s!" % [str(child.unit_name), pnames], "success")
			if state.world_history != null:
				state.world_history.record(day, "BIRTH", "%s born to %s." % [str(child.unit_name), pnames])


## Assigns deterministic household_id values based on Sleeping Hut or Partner/Family clusters.
static func sync_households(state: Node, faction_id: int) -> void:
	if state == null:
		return
	var units: Array = state.get_faction_units(faction_id, true)
	if units.is_empty():
		return
	var huts: Array = state.get_faction_buildings(faction_id, "SLEEPING_HUT", true)
	var hut_keys: Array[Dictionary] = []
	for i in range(huts.size()):
		var b := huts[i] as Node3D
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		hut_keys.append({"hid": 100 + i + 1, "pos": b.global_position, "hut":b})

	# 1. Assign everyone with a valid Sleeping Hut to that hut's household ID
	for u in units:
		if not is_instance_valid(u):
			continue
		var matched_hid := 0
		if u.home_hut_pos != Vector3.ZERO:
			var exact:=HousingSystem.find_hut_at(state,faction_id,u.home_hut_pos) if HousingSystem.review_enabled(state,faction_id) else null
			for hk in hut_keys:
				var hp: Vector3 = hk["pos"]
				if (exact==hk["hut"] if HousingSystem.review_enabled(state,faction_id) else Vector2(u.home_hut_pos.x - hp.x, u.home_hut_pos.z - hp.z).length_squared() <= HousingSystem.HUT_MATCH_RADIUS_SQ):
					matched_hid = int(hk["hid"])
					break
		u.household_id = matched_hid

	# 2. Group unhoused partners & their children together under a shared family household ID (2000 + min_partner_id)
	for u in units:
		if not is_instance_valid(u) or int(u.household_id) > 0:
			continue
		if int(u.partner_id) > 0:
			var p := _find_unit_by_id(units, int(u.partner_id))
			if p != null and int(p.household_id) > 0:
				u.household_id = int(p.household_id)
			elif p != null:
				var fam_id: int = 2000 + mini(int(u.unit_id), int(p.unit_id))
				u.household_id = fam_id
				p.household_id = fam_id

	# 3. Attach children to their first living parent's household if still unassigned
	for u in units:
		if not is_instance_valid(u) or int(u.household_id) > 0:
			continue
		for pid in u.parent_ids:
			var par := _find_unit_by_id(units, int(pid))
			if par != null and int(par.household_id) > 0:
				u.household_id = int(par.household_id)
				break


## Builds sorted household groups for the Colony -> Households directory UI.
static func build_household_groups(state: Node, faction_id: int) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	if state == null:
		return groups
	sync_households(state, faction_id)
	var units: Array = state.get_faction_units(faction_id, true)
	var beds_cap: int = HousingSystem.beds_per_hut(state, faction_id)
	var by_hid: Dictionary = {}

	for u in units:
		if not is_instance_valid(u) or u.get("is_dead") == true:
			continue
		var hid: int = int(u.household_id)
		if not by_hid.has(hid):
			by_hid[hid] = []
		(by_hid[hid] as Array).append(u)

	var sorted_hids: Array = by_hid.keys()
	sorted_hids.sort_custom(func(a: int, b: int) -> bool:
		var a_lead := false
		for m in by_hid[a]:
			if m.get("is_leader") == true:
				a_lead = true
		var b_lead := false
		for m in by_hid[b]:
			if m.get("is_leader") == true:
				b_lead = true
		if a_lead != b_lead:
			return a_lead
		if (a == 0) != (b == 0):
			return a != 0
		return a < b
	)

	var hut_num := 0
	for hid_v in sorted_hids:
		var hid: int = int(hid_v)
		var members: Array = by_hid[hid]
		members.sort_custom(func(a: Node, b: Node) -> bool:
			if (a.get("is_leader") == true) != (b.get("is_leader") == true):
				return a.get("is_leader") == true
			if (a.get("is_child") == true) != (b.get("is_child") == true):
				return not (a.get("is_child") == true)
			return int(a.age_years) > int(b.age_years)
		)
		var is_hut: bool = (hid >= 100 and hid < 2000)
		if is_hut:
			hut_num += 1
		var title := _household_title(hid, hut_num, members)
		groups.append({
			"household_id": hid,
			"title": title,
			"is_hut": is_hut,
			"beds_used": members.size(),
			"beds_max": beds_cap if is_hut else 0,
			"members": members,
		})
	return groups


static func _household_title(hid: int, hut_num: int, members: Array) -> String:
	if hid == 0:
		return "Campfire Hearth (Unhoused)"
	var leader_name := ""
	var couple_names: Array[String] = []
	for m in members:
		if m.get("is_leader") == true:
			leader_name = str(m.unit_name)
			break
	if not leader_name.is_empty():
		return "Chieftain's Hearth · %s" % leader_name
	for m in members:
		if int(m.partner_id) > 0:
			var p := _find_unit_by_id(members, int(m.partner_id))
			if p != null:
				couple_names = [str(m.unit_name), str(p.unit_name)]
				break
	if couple_names.size() == 2:
		return "Hearth of %s & %s" % [couple_names[0], couple_names[1]]
	if not members.is_empty():
		var head: Node = members[0]
		var prefix := ("Hut %d · " % hut_num) if hut_num > 0 else "Kin · "
		return "%s%s's Household" % [prefix, str(head.unit_name)]
	return "%s %d" % [GameData.BUILDINGS["SLEEPING_HUT"]["name"], maxi(1, hut_num)]


static func family_summary(state: Node, unit: Node) -> Dictionary:
	var out := {"partner": null, "parents": [], "children": []}
	if state == null or not is_instance_valid(unit):
		return out
	var units: Array = state.get_faction_units(int(unit.faction_id), true)
	if int(unit.partner_id) > 0:
		out["partner"] = _find_unit_by_id(units, int(unit.partner_id))
	var parents: Array = []
	for pid in unit.parent_ids:
		var p := _find_unit_by_id(units, int(pid))
		if p != null:
			parents.append(p)
	out["parents"] = parents
	var kids: Array = []
	for cid in unit.children_ids:
		var k := _find_unit_by_id(units, int(cid))
		if k != null:
			kids.append(k)
	out["children"] = kids
	return out
