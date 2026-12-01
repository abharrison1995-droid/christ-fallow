extends RefCounted
## Rival mounts in detail and off camera: daily acquisition, bonds, drill, care and mounted strength.

const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Records = preload("res://scripts/core/mounted_records.gd")

const RIDING := "res://scripts/entities/ground_riding.gd"
const FLIGHT := "res://scripts/entities/flight_controller.gd"
const ACQUIRE_INTERVAL := Data.DAY_LENGTH_SECONDS
const ACQUIRE_COST := Farming.TAME_COST + float(Farming.MOUNT_TRAINING) * Farming.FEED_COST
## Species a warrior can bond with, best first.
const SPECIES := ["TERATORN", "TRICERATOPS", "BOAR", "DEER"]
const HP_POWER := 0.15
const ATTACK_BONUS := 0.30


## One planning step of a rival colony. Returns the seconds left before it may acquire another mount.
static func step(state: Node, fid: int, timer: float) -> float:
	var level: int = PerkSystem.get_level(state.factions[fid])
	var simplified: bool = state.colony_simulation.is_simplified(fid)
	for species: String in SPECIES:
		if level < int(Farming.MOUNT_RULES[species]["min_level"]):
			continue
		var cap: int = Farming.bond_cap(species)
		if cap >= 0 and Records.bond_count(state, fid, species) >= cap:
			continue
		var rider: Variant = _free_rider(state, fid, species, level, simplified)
		if rider == null:
			continue
		var idle := _idle_mount(state, fid, species)
		if idle != null:
			if simplified:
				Records.embed(state, rider.snapshot, idle)
			else:
				load(RIDING).link(rider, idle)
			return timer
		if timer > 0.0 or not _can_pay(state, fid):
			continue
		var home := _home_with_room(state, fid, species, simplified)
		if home == Vector3.INF or not state.spend_resources(fid, {"food": ACQUIRE_COST}):
			continue
		var mount := _new_mount(state, fid, species, home, int(rider.unit_id))
		if simplified:
			rider.snapshot["mount"] = mount
			rider.snapshot["bonded_mount_id"] = int(mount["livestock_id"])
			rider.snapshot["riding_drill"] = 0.0
		else:
			rider.riding_drill = 0.0
			Records.unstow(state, rider, mount, true)
		return ACQUIRE_INTERVAL
	return timer


## The reserve below which a colony counts as short of food.
static func _can_pay(state: Node, fid: int) -> bool:
	var food := float(state.factions[fid]["resources"].get("food", 0.0))
	return food - ACQUIRE_COST >= maxf(30.0, float(state.get_daily_food_cost(fid)) * 2.0)


static func _rank(warrior) -> int:
	return int(warrior.ranged_rank) if PerkSystem.trains_ranged(int(warrior.warrior_class)) else int(warrior.melee_rank)


static func _free_rider(state: Node, fid: int, species: String, level: int, simplified: bool) -> Variant:
	var best: Variant = null
	var warriors: Array = state.colony_simulation.get_members(fid) if simplified else state.get_faction_units(fid, true)
	for warrior in warriors:
		var bond: int = int(warrior.snapshot.get("bonded_mount_id", 0)) if simplified else int(warrior.bonded_mount_id)
		if bond > 0 or warrior.is_leader or warrior.is_child or warrior.is_caveman or warrior.is_wounded \
				or int(warrior.role) != Data.Role.WARRIOR or (not simplified and int(warrior.travel_group_id) >= 0):
			continue
		if not Farming.can_bond_warrior(species, level, int(warrior.warrior_class), _rank(warrior), 0):
			continue
		if best == null or _rank(warrior) > _rank(best):
			best = warrior
	return best


## A trained mount that lost its rider.
static func _idle_mount(state: Node, fid: int, species: String) -> CharacterBody3D:
	for animal in state.wildlife_container.get_children():
		if not animal.is_queued_for_deletion() and animal.animal_type == species and animal.is_trained_mount(fid) \
				and animal.bonded_rider_id == 0 and animal.rider_unit_id == 0 \
				and (animal.flight == null or not load(FLIGHT).is_airborne(animal)):
			return animal
	return null


static func _home_with_room(state: Node, fid: int, species: String, simplified: bool) -> Vector3:
	var kind: String = Farming.home_building(species)
	var capacity: int = Farming.ROOST_CAPACITY
	if kind == "ANIMAL_PEN":
		capacity = Farming.PEN_CAPACITY + PerkSystem.get_pen_extra_capacity(state.factions[fid])
	var homes: Array[Vector3] = []
	if simplified:
		for b: Dictionary in state.colony_simulation.get_buildings(fid):
			if b["building_type"] == kind and b["is_constructed"] == true and float(b["hp"]) > 0.0:
				homes.append(CampaignSave._position(b["pos"]))
	else:
		for b: Node3D in state.get_faction_buildings(fid, kind, true):
			homes.append(b.global_position)
	for home in homes:
		if Records.herd_size(state, fid, home) < capacity:
			return home
	return Vector3.INF


static func _new_mount(state: Node, fid: int, species: String, home: Vector3, rider_id: int) -> Dictionary:
	var mount := {
		"animal_type": species, "hp": float(GameData.WILDLIFE_DATA[species]["hp"]), "owner_faction": fid,
		"maturity_remaining": 0.0, "training_feeds": Farming.MOUNT_TRAINING, "rider_unit_id": 0,
		"livestock_id": state.allocate_livestock_id(), "bonded_rider_id": rider_id,
		"missed_rations": 0, "mount_stamina": 1.0, "pen_position": CampaignSave.pack_position(home),
	}
	if Farming.FLIGHT.has(species):
		mount["flight_state"] = "grounded"
		mount["flight_stamina"] = 1.0
	return mount


## Daylight drill of a recorded rider. Returns true when it takes the place of rank training.
static func drill(simulation: RefCounted, faction: Dictionary, fid: int, member: RefCounted, dt: float) -> bool:
	var mount: Dictionary = member.snapshot.get("mount", {})
	var done := float(member.snapshot.get("riding_drill", 0.0))
	if mount.is_empty() or int(member.role) != Data.Role.WARRIOR or done >= Farming.RIDING_DRILL_TIME \
			or int(mount.get("missed_rations", 0)) >= Farming.MISSED_RATION_LIMIT:
		return false
	var flies: bool = Farming.FLIGHT.has(mount["animal_type"])
	if not simulation.has_building(fid, "SKY_ROOST" if flies else "BARRACKS", true):
		return false
	var rate: float = 1.0 if flies else PerkSystem.get_training_xp_mult(faction)
	member.snapshot["riding_drill"] = minf(Farming.RIDING_DRILL_TIME, done + dt * rate)
	return true


## Rest of a recorded mount at home. A drilled ground mount is ridden through the working day.
static func rest(simulation: RefCounted, fid: int, member: RefCounted, dt: float, daylight: bool) -> void:
	var mount: Dictionary = member.snapshot.get("mount", {})
	if mount.is_empty():
		return
	var species: String = mount["animal_type"]
	mount["mount_stamina"] = minf(1.0, float(mount.get("mount_stamina", 1.0)) + dt / Farming.GALLOP_REFILL_SECONDS)
	if Farming.FLIGHT.has(species):
		mount["flight_stamina"] = minf(1.0, float(mount.get("flight_stamina", 1.0))
			+ Farming.FLIGHT_RECOVERY * dt / Farming.flight_time(species, false))
	if (daylight and is_cavalry(member.snapshot)) or not simulation.has_building(fid, Farming.home_building(species), true):
		return
	var full := max_hp(mount)
	mount["hp"] = minf(full, float(mount["hp"]) + full * dt / Data.DAY_LENGTH_SECONDS)


## Feed neglected recorded mounts, and release bonds whose riders may no longer ride.
static func tend(state: Node, simulation: RefCounted, fid: int) -> void:
	for member in simulation.get_members(fid):
		var mount: Dictionary = member.snapshot.get("mount", {})
		if mount.is_empty():
			continue
		if member.is_leader or int(member.role) != Data.Role.WARRIOR:
			Records.release(state, member.snapshot)
		elif int(mount.get("missed_rations", 0)) >= Farming.MISSED_RATION_LIMIT \
				and simulation.has_building(fid, Farming.home_building(mount["animal_type"]), true) \
				and state.spend_resources(fid, {"food": Farming.FEED_COST}):
			mount["missed_rations"] = 0


static func max_hp(mount: Dictionary) -> float:
	return float(GameData.WILDLIFE_DATA[mount["animal_type"]]["hp"]) * float(mount.get("ring_scale", 1.0))


## Whether a record can fight from the saddle. Scouts fight on foot.
static func is_cavalry(snapshot: Dictionary) -> bool:
	var mount: Dictionary = snapshot.get("mount", {})
	return not mount.is_empty() and not Farming.FLIGHT.has(mount["animal_type"]) \
		and float(snapshot.get("riding_drill", 0.0)) >= Farming.RIDING_DRILL_TIME \
		and int(mount.get("missed_rations", 0)) < Farming.MISSED_RATION_LIMIT


static func is_live_cavalry(unit) -> bool:
	var animal: Variant = unit._bonded_mount
	return is_instance_valid(animal) and not animal.is_dead and animal.flight == null \
		and unit.riding_drill >= Farming.RIDING_DRILL_TIME and animal.missed_rations < Farming.MISSED_RATION_LIMIT


static func record_power(snapshot: Dictionary, attack: float) -> float:
	if not is_cavalry(snapshot):
		return 0.0
	return HP_POWER * max_hp(snapshot["mount"]) + ATTACK_BONUS * attack * 3.0


static func unit_power(unit) -> float:
	if not is_live_cavalry(unit):
		return 0.0
	return HP_POWER * float(unit._bonded_mount.max_hp) + ATTACK_BONUS * float(unit.attack_damage) * 3.0


static func record_speed(snapshot: Dictionary) -> float:
	var speed := float(snapshot.get("travel_move_speed", 5.8))
	if is_cavalry(snapshot):
		speed *= float(Farming.MOUNTS[snapshot["mount"]["animal_type"]]["speed_mult"])
	return speed


static func unit_speed(unit) -> float:
	var speed := float(unit.move_speed)
	if unit._mounted and is_live_cavalry(unit):
		speed *= float(unit._bonded_mount.mount_profile["speed_mult"])
	return speed
