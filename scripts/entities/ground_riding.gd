extends RefCounted
## Live rider bonds, eligibility and saddle transitions.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Perks = preload("res://scripts/core/perk_system.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const Records = preload("res://scripts/core/mounted_records.gd")
const RivalMounts = preload("res://scripts/core/rival_mounts.gd")

const APPROACH_RANGE := 2.8
const MARCH_RANGE := 40.0


static func warrior_rank(rider) -> int:
	return rider.ranged_rank if Perks.trains_ranged(rider.warrior_class) else rider.melee_rank


static func eligible(rider, animal) -> bool:
	return not rider.is_dead and not rider.is_leader and not rider.is_child and not rider.is_caveman \
		and rider.role == GameData.Role.WARRIOR \
		and (rider.original_faction_id if rider.is_wounded else rider.faction_id) == animal.owner_faction \
		and Farming.can_bond_warrior(animal.animal_type, Perks.get_level(GameState.factions.get(animal.owner_faction, {})),
			rider.warrior_class, warrior_rank(rider), 0)


static func available(rider) -> bool:
	return not rider.is_out_of_commission() and not rider.is_wounded and not rider.is_arena_combatant \
		and not rider.is_arena_opponent and not rider._is_warhorn_militia()


static func pen_for(animal) -> Node3D:
	if not animal.pen_position is Vector3:
		return null
	var pens := GameState.get_faction_buildings(animal.owner_faction, Farming.home_building(animal.animal_type), true)
	for pen: Node3D in pens:
		if pen.global_position.is_equal_approx(animal.pen_position):
			return pen
	return null


static func can_offer_bond(animal) -> bool:
	if GameState.wildlife_container == null or not is_instance_valid(animal) or animal.owner_faction != 0 \
			or not animal.is_trained_mount(0) \
			or animal.bonded_rider_id != 0 or animal.rider_unit_id != 0:
		return false
	var cap := Farming.bond_cap(animal.animal_type)
	if cap == 0:
		return false
	var pen := pen_for(animal)
	if pen == null or pen.global_position.distance_to(animal.global_position) > Farming.home_radius(animal.animal_type):
		return false
	return cap < 0 or Records.bond_count(GameState, 0, animal.animal_type) < cap


## Riders of ground mounts fight as a squad. Scouts keep their own class on foot.
static func rides_ground(unit) -> bool:
	return is_instance_valid(unit._bonded_mount) and unit._bonded_mount.flight == null


static func link(rider, animal) -> void:
	rider.bonded_mount_id = animal.livestock_id
	rider._bonded_mount = animal
	animal.bonded_rider_id = rider.unit_id
	animal._bonded_rider = rider


## The bond becomes the chieftain's ride. The rider stays in the saddle.
static func hand_to_chieftain(rider) -> void:
	var animal: CharacterBody3D = rider._bonded_mount
	animal.bonded_rider_id = 0
	animal._bonded_rider = null
	animal._drill_handler = null
	_forget(rider)


static func _forget(rider) -> void:
	rider._bonded_mount = null
	rider.bonded_mount_id = 0
	rider.riding_drill = 0.0
	rider.scout_task = {}


static func release(rider) -> void:
	var animal: CharacterBody3D = rider._bonded_mount
	if rider.airborne:
		Flight.drop_body(rider)
	if is_instance_valid(animal):
		dismount(rider, animal)
		animal.bonded_rider_id = 0
		animal._bonded_rider = null
		animal._drill_handler = null
	_forget(rider)


static func mount(rider, animal) -> void:
	rider.add_collision_exception_with(animal)
	rider.global_position = animal.global_position
	rider.velocity = Vector3.ZERO
	GameState.spatial_index.update_unit(rider)
	animal._drill_handler = null
	animal.set_rider(rider.unit_id)
	rider.set_mounted(animal.get_mount_shape(), animal.mount_profile["leg_spread"], animal.animal_type)
	animal.sync_ridden_transform(rider, Vector3.ZERO, 0.0)


## A drilled rider on foot fetches a mount nearby before the march. Returns true while they do.
static func saddle_for_march(rider) -> bool:
	if rider._mounted or not RivalMounts.is_live_cavalry(rider) or not available(rider):
		return false
	var animal: CharacterBody3D = rider._bonded_mount
	var distance: float = rider.global_position.distance_to(animal.global_position)
	if animal.rider_unit_id != 0 or distance > MARCH_RANGE:
		return false
	if distance > APPROACH_RANGE:
		rider._steer_toward(animal.global_position, rider.move_speed)
	else:
		mount(rider, animal)
	return true


static func dismount(rider, animal) -> void:
	if animal.rider_unit_id != rider.unit_id or rider.airborne:
		return
	if not Flight.is_airborne(animal):
		set_down(rider, animal)
	rider.remove_collision_exception_with(animal)
	rider.set_mounted(null)
	animal.set_rider(0)


## Move a rider to clear ground beside the mount.
static func set_down(rider, animal) -> void:
	var nav := GameState.get_overhaul_navigation()
	var step: float = maxf(1.4, animal.get_mount_shape().radius + 0.5)
	var exit_point := Vector3.INF
	var directions: Array[Vector3] = []
	if rider.is_inside_tree() and animal.is_inside_tree():
		var side: Vector3 = rider.global_basis.x
		var back: Vector3 = rider.global_basis.z
		directions = [side, -side, back, -back]
	for direction in directions:
		var point: Vector3 = animal.global_position + direction * step
		if nav != null:
			point = nav.ground(point)
			if not nav.can_traverse(animal.global_position, point):
				continue
			point.y += 0.22
		if rider.can_stand_at(point, animal.get_rid()):
			exit_point = point
			break
	if exit_point == Vector3.INF and nav != null and nav.is_cell_blocked(nav.world_to_cell(rider.global_position)):
		exit_point = nearest_foot_ground(nav, rider, animal)
	if exit_point != Vector3.INF:
		rider.global_position = exit_point
		GameState.spatial_index.update_unit(rider)
	rider.velocity = Vector3.ZERO


## A rider set down in water only a large mount can wade needs the closest bank.
static func nearest_foot_ground(nav: RefCounted, rider, animal) -> Vector3:
	var cell: Vector2i = nav.world_to_cell(rider.global_position)
	for radius in range(1, 8):
		var best := Vector3.INF
		for z in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				var other := cell + Vector2i(x, z)
				if maxi(absi(x), absi(z)) != radius or nav.is_cell_blocked(other):
					continue
				var point: Vector3 = nav.cell_to_world(other) + Vector3.UP * 0.22
				if (best == Vector3.INF or rider.global_position.distance_squared_to(point) < rider.global_position.distance_squared_to(best)) \
						and rider.can_stand_at(point, animal.get_rid()):
					best = point
		if best != Vector3.INF:
			return best
	return Vector3.INF


static func maintain(rider) -> void:
	var animal: CharacterBody3D = rider._bonded_mount
	if not is_instance_valid(animal) or animal.is_dead:
		release(rider)
	elif not rider.airborne and (not rider._mounted or ((Engine.get_physics_frames() + int(rider.unit_id)) & 15) == 0) and not eligible(rider, animal):
		release(rider)
	elif not available(rider):
		dismount(rider, animal)
		animal._drill_handler = null
