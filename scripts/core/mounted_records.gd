extends RefCounted
## Mounts of bonded riders who are records in a travelling group or a simplified colony.
## A mount is either live wildlife or inside its rider's snapshot, never both.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")

const PEN_SPREAD := 3.0
const ROOST_SPREAD := 6.8


## Move a live unit's mount into its snapshot. Call before the unit leaves the tree.
static func stow(state: Node, unit: Node, snapshot: Dictionary) -> void:
	snapshot.erase("scout_task")
	if int(snapshot.get("bonded_mount_id", 0)) <= 0:
		return
	var animal: Variant = unit._bonded_mount
	unit._bonded_mount = null
	if not is_instance_valid(animal):
		_drop_bond(snapshot)
		return
	animal._bonded_rider = null
	if animal.is_dead or (animal.flight != null and animal.flight.cause == animal.flight.DYING):
		_drop_bond(snapshot)
		if animal.is_dead:
			return
	else:
		snapshot["mount"] = _pack(animal)
	state.wildlife_container.remove_child(animal)
	animal.queue_free()


static func _pack(animal: CharacterBody3D) -> Dictionary:
	var mount: Dictionary = animal.serialize()
	for key in ["pos", "home_pos", "rot_y"]:
		mount.erase(key)
	if mount.has("flight_state"):
		mount["flight_state"] = "grounded"
	return mount


## A negotiated mount travels home as unbonded livestock in the raid ledger.
static func take_tribute_mount(state: Node, animal: CharacterBody3D) -> Dictionary:
	var mount := _pack(animal)
	state.wildlife_container.remove_child(animal)
	animal.queue_free()
	return mount


## Bond a live mount without a rider to a record.
static func embed(state: Node, snapshot: Dictionary, animal: CharacterBody3D) -> void:
	var mount := _pack(animal)
	mount["bonded_rider_id"] = int(snapshot["unit_id"])
	mount["rider_unit_id"] = 0
	snapshot["mount"] = mount
	snapshot["bonded_mount_id"] = int(mount["livestock_id"])
	snapshot["riding_drill"] = 0.0
	state.wildlife_container.remove_child(animal)
	animal.queue_free()


## The rider of a record is lost. The mount goes home to its pen or Roost without a bond.
static func release(state: Node, snapshot: Dictionary) -> void:
	var mount := take(snapshot)
	_drop_bond(snapshot)
	if mount.is_empty():
		return
	mount["bonded_rider_id"] = 0
	spawn(state, mount, state.factions[int(mount["owner_faction"])]["camp_position"], true)


static func _drop_bond(snapshot: Dictionary) -> void:
	snapshot["bonded_mount_id"] = 0
	snapshot["riding_drill"] = 0.0


## Take the mount out of a snapshot that is about to become a live unit.
static func take(snapshot: Dictionary) -> Dictionary:
	var mount: Dictionary = snapshot.get("mount", {})
	snapshot.erase("mount")
	return mount


## Put a stowed mount back in the world beside its rider, or at its pen or Roost.
static func unstow(state: Node, unit: CharacterBody3D, mount: Dictionary, at_home: bool) -> CharacterBody3D:
	if mount.is_empty():
		return null
	var animal := spawn(state, mount, unit.global_position, at_home)
	load("res://scripts/entities/ground_riding.gd").link(unit, animal)
	return animal


static func spawn(state: Node, mount: Dictionary, at: Vector3, at_home: bool) -> CharacterBody3D:
	var data := mount.duplicate(true)
	var pen: Variant = CampaignSave._position(data.get("pen_position"))
	if pen is Vector3:
		data["pen_position"] = pen
	else:
		data.erase("pen_position")
	if at_home and pen is Vector3:
		var angle := float(int(data["livestock_id"])) * 2.399
		var spread := ROOST_SPREAD if Farming.FLIGHT.has(data["animal_type"]) else PEN_SPREAD
		at = state.ground_for_overhaul((pen as Vector3) + Vector3(cos(angle), 0.0, sin(angle)) * spread)
	data["home_pos"] = pen if pen is Vector3 else at
	data["rot_y"] = 0.0
	data["rider_unit_id"] = 0
	var animal: CharacterBody3D = state.world_node._spawn_animal(data["animal_type"], at)
	animal.restore_snapshot(data)
	return animal


## Every record that holds a mount, as the snapshot of its rider.
static func riders(state: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if state.travelling_groups != null:
		for group: Dictionary in state.travelling_groups.groups.values():
			if group.get("finished") != true:
				for member: Dictionary in group["members"]:
					if member.has("mount"):
						found.append(member)
	if state.colony_simulation != null:
		for colony: Dictionary in state.colony_simulation.colonies.values():
			for member: RefCounted in colony["members"]:
				if member.snapshot.has("mount"):
					found.append(member.snapshot)
	return found


## Recorded mounts that eat a midnight ration.
static func trained(state: Node, fid: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for rider in riders(state):
		var mount: Dictionary = rider["mount"]
		if int(mount["owner_faction"]) == fid and int(mount["training_feeds"]) >= Farming.MOUNT_TRAINING \
				and float(mount.get("maturity_remaining", 0.0)) <= 0.0:
			found.append(mount)
	return found


## Animals that live at one pen or Roost, live and recorded.
static func herd_size(state: Node, fid: int, home: Vector3) -> int:
	var count := 0
	for animal in state.wildlife_container.get_children():
		if not animal.is_queued_for_deletion() and not animal.is_dead and animal.owner_faction == fid \
				and animal.pen_position is Vector3 and home.is_equal_approx(animal.pen_position):
			count += 1
	for rider in riders(state):
		var mount: Dictionary = rider["mount"]
		var pen: Variant = CampaignSave._position(mount.get("pen_position"))
		if int(mount["owner_faction"]) == fid and pen is Vector3 and home.is_equal_approx(pen):
			count += 1
	return count


## The live herd of a conquered tribe joins the victor with its pens, or is lost with them.
static func settle_conquest(state: Node, fid: int, victor: int) -> void:
	for animal in state.wildlife_container.get_children():
		if animal.is_queued_for_deletion() or animal.owner_faction != fid:
			continue
		if is_instance_valid(animal._bonded_rider):
			load("res://scripts/entities/ground_riding.gd").release(animal._bonded_rider)
		if victor < 0:
			state.wildlife_container.remove_child(animal)
			animal.queue_free()
		else:
			animal.owner_faction = victor


## Warrior bonds of one tribe and species, live and recorded.
static func bond_count(state: Node, fid: int, species: String) -> int:
	var count := 0
	for animal in state.wildlife_container.get_children():
		if not animal.is_queued_for_deletion() and animal.owner_faction == fid and animal.animal_type == species \
				and animal.bonded_rider_id != 0:
			count += 1
	for rider in riders(state):
		var mount: Dictionary = rider["mount"]
		if int(mount["owner_faction"]) == fid and mount["animal_type"] == species:
			count += 1
	return count


## True for a live unit's snapshot or a record whose bird can leave on a scout.
static func is_ready_scout(snapshot: Dictionary, mount: Dictionary) -> bool:
	if mount.is_empty() or not Farming.FLIGHT.has(mount["animal_type"]):
		return false
	var full := float(GameData.WILDLIFE_DATA[mount["animal_type"]]["hp"]) * float(mount.get("ring_scale", 1.0))
	return float(snapshot.get("riding_drill", 0.0)) >= Farming.RIDING_DRILL_TIME \
		and int(mount.get("missed_rations", 0)) < Farming.MISSED_RATION_LIMIT \
		and float(mount["hp"]) >= full * Farming.SCOUT_RETREAT_HP
