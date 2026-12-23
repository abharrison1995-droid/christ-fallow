extends RefCounted
## Temporary warbands with a reserved hostility identity outside the settled-faction registry.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const Sites = preload("res://scripts/core/raid_sites.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const FIRST_RAID := 395.0
const BREAK_AFTER := 125.0
## Job 35: the band breaks and runs once this share of it is down. The raid ends when every runner is at least
## ROUT_CLEAR from the place it raided and ROUT_RUN further away than where it broke.
const ROUT_SHARE := 0.5
const ROUT_CLEAR := 40.0
const ROUT_RUN := 15.0
const WEAPONS := ["STONE_SPEAR", "WAR_CLUB", "RAWHIDE_SLING"]
const CLASSES := [GameData.WarriorClass.SPEARMAN, GameData.WarriorClass.BRUTE, GameData.WarriorClass.SLINGER]
const REGIONAL_LINEAGES := {
	"home": GameData.Lineage.CRAG_BORN, "forest": GameData.Lineage.STALKER,
	"shore": GameData.Lineage.FEN_TIDAL, "marsh": GameData.Lineage.FEN_TIDAL,
}

var remaining := FIRST_RAID
var sequence := 0
var elapsed := 0.0
var members: Array[int] = []
var pending: Array[int] = []
var routed := false


func reset() -> void:
	remaining = FIRST_RAID
	sequence = 0
	elapsed = 0.0
	members.clear()
	pending.clear()
	routed = false


func tick(state: Node, delta: float) -> void:
	if not pending.is_empty():
		show_pending(state)
		return
	if not is_instance_valid(state.get_faction_leader(0)):
		return
	if members.is_empty():
		if state.is_raid_grace_active() or state.animal_raids.active:
			return
		remaining = maxf(0.0, remaining - delta)
		if remaining <= 0.0 and not launch(state):
			remaining = 25.0
		return

	elapsed += delta
	var survivors := _members_in(state, -3)
	var fighters := _members_in(state, GameData.NOMADIC_FACTION_ID)
	if not routed and members.size() >= 2 and not fighters.is_empty() \
			and float(fighters.size()) <= float(members.size()) * (1.0 - ROUT_SHARE):
		_rout(state, fighters)
	if not fighters.is_empty() and elapsed < BREAK_AFTER and not (routed and _runners_clear(fighters)):
		return
	routed = false
	for fighter: Node in fighters:
		_release(fighter, -1)
	members.clear()
	elapsed = 0.0
	for survivor: Node in survivors:
		pending.append(survivor.unit_id)
	if not pending.is_empty():
		show_pending(state)


func launch(state: Node) -> bool:
	if not members.is_empty() or not pending.is_empty() or not state.game_active or state.is_paused \
			or state.campaign_finished or state.is_raid_grace_active() or not is_instance_valid(state.get_faction_leader(0)):
		return false
	var camp: Vector3 = state.factions[0]["camp_position"]
	var rng := Placement.seeded_rng(int(state.campaign_seed), "nomadic raid %d" % sequence)
	# The first raid on a camp at camp 0 comes up Job 30's east lane, in view of the hearth.
	var bearing: Vector3 = state.valley_layout.route_raid_bearing(camp) if sequence == 0 else Vector3.ZERO
	var points := Sites.approach(state, camp, rng, 65.0, 95.0, bearing)
	if points.is_empty():
		return false
	var spawn: Vector3 = points[0]
	var region: String = state.valley_layout.source.region_at(Vector2(spawn.x, spawn.z))
	var nav: RefCounted = state.get_overhaul_navigation()
	var controller: Node = state.faction_controllers[0]
	var count := clampi(3 + floori(float(state.factions[0]["level"]) / 5.0), 3, 5)
	var raid_level := Scaling.at(state, spawn)
	var across := (points[1] - spawn).cross(Vector3.UP).normalized()
	for i in range(count):
		var point: Vector3 = nav.ground(spawn + across * (i - (count - 1) * 0.5) * 1.7)
		if not Sites.open(nav, point):
			point = spawn
		var gender := rng.randi_range(0, 1)
		var lineage := int(REGIONAL_LINEAGES.get(region, GameData.Lineage.CRAG_BORN)) if i == 0 \
			else rng.randi_range(GameData.Lineage.GOLIATH, GameData.Lineage.FEN_TIDAL)
		var names: Array = GameData.FIRST_NAMES_MALE if gender == GameData.Gender.MALE else GameData.FIRST_NAMES_FEMALE
		var given: String = names[rng.randi_range(0, names.size() - 1)]
		var gear := rng.randi_range(0, WEAPONS.size() - 1)
		var unit: Node = controller.spawn_colonist(point, lineage, gender, GameData.Role.WARRIOR, false, false, false,
			given, "", {
				"unit_level": raid_level, "faction_id": GameData.NOMADIC_FACTION_ID, "warrior_class": CLASSES[gear], "equipped_weapon_id": WEAPONS[gear],
				"base_hp_stat": rng.randf_range(88.0, 114.0) * 0.75, "base_melee_stat": 9.5, "base_ranged_stat": 9.5,
				"appearance_seed": rng.randi_range(1, 9973), "age_years": rng.randi_range(18, 38),
				"original_faction_id": GameData.NOMADIC_FACTION_ID, "is_raiding": true, "raid_target_pos": points[1],
			})
		members.append(unit.unit_id)
	sequence += 1
	elapsed = 0.0
	remaining = rng.randf_range(650.0, 900.0)
	state.raid_alert.emit(GameData.NOMADIC_FACTION_ID, 0, "Nomadic Raiders!")
	state.push_log("Nomadic Raiders! A warband is approaching the camp.", "danger")
	return true


func _rout(state: Node, fighters: Array[Node]) -> void:
	routed = true
	for fighter: Node in fighters:
		fighter.clear_combat_target()
		fighter._routing = true
		var broke_at: float = (fighter as Node3D).global_position.distance_to(fighter.raid_target_pos)
		fighter.set_meta("rout_clear", maxf(ROUT_CLEAR, broke_at + ROUT_RUN))
	state.push_log("The raiders break and run!", "success")


func _runners_clear(fighters: Array[Node]) -> bool:
	for fighter: Node in fighters:
		if (fighter as Node3D).global_position.distance_to(fighter.raid_target_pos) < float(fighter.get_meta("rout_clear", ROUT_CLEAR)):
			return false
	return true


func _members_in(state: Node, faction: int) -> Array[Node]:
	var result: Array[Node] = []
	for unit: Node in state.get_faction_units(faction):
		if int(unit.unit_id) in members:
			result.append(unit)
	return result


func survivors(state: Node) -> Array[Node]:
	var result: Array[Node] = []
	for unit: Node in state.get_faction_units(-3):
		if int(unit.unit_id) in pending and unit.original_faction_id == GameData.NOMADIC_FACTION_ID:
			result.append(unit)
	return result


func show_pending(state: Node) -> void:
	if not pending.is_empty() and is_instance_valid(state.hud_controller) and state.set_manual_pause(true):
		state.hud_controller.open_nomadic_recruitment(survivors(state))


func resolve(state: Node, chosen: Array) -> void:
	if pending.is_empty():
		return
	var beds: int = maxi(0, state.get_housing_capacity(0) - state.get_faction_units(0, true).size())
	var cap := mini(3, beds)
	var recruited := 0
	for unit: Node in survivors(state):
		var join: bool = unit.unit_id in chosen and recruited < cap
		_release(unit, 0 if join else -1)
		if join:
			recruited += 1
	pending.clear()
	state.push_log("Nomadic raid defeated. %d survivors joined the tribe." % recruited, "success")
	state.set_manual_pause(false)


func _release(unit: Node, faction: int) -> void:
	unit._routing = false
	unit.remove_meta("rout_clear")
	unit.convert_to_faction(faction, false)
	unit.downed_by_faction = -3
	unit.wounded_timer = 0.0
	unit.combat_wounds.clear()
	unit.recalculate_stats(false)
	unit.hp = unit.max_hp
	if faction == -1:
		unit.feral_state = "roaming"
		var angle := float(unit.unit_id) * 2.399
		var at: Vector3 = unit.global_position
		var away := Vector3(cos(angle), 0.0, sin(angle))
		unit.travel_target = GameState.ground_for_overhaul(at + away * 30.0)
		unit.hold_position = unit.travel_target
	unit._update_hp_bar()


func serialize() -> Dictionary:
	return {"remaining": remaining, "sequence": sequence, "elapsed": elapsed, "members": members.duplicate(), "pending": pending.duplicate()}


func restore(data: Dictionary) -> void:
	reset()
	remaining = float(data.get("remaining", FIRST_RAID))
	sequence = int(data.get("sequence", 0))
	elapsed = float(data.get("elapsed", 0.0))
	for uid in data.get("members", []):
		members.append(int(uid))
	for uid in data.get("pending", []):
		pending.append(int(uid))
