extends RefCounted
## Waking Hollow Phase 4: Ash Horn's captive and the follower they become (docs/design/OPENING_CAVERN_DESIGN.md §5–§6).
## Stateless. Before the hire the captive is a bound HumanUnit under the cavern interior, never a valley unit and
## never in the spatial index, so nothing can strike or recruit them. The hire spawns a Faction 0 warrior in the
## units container with the same name, lineage, body and look; inside the cave OpeningCavern drives that follower's
## frames here: Follow walks the chieftain's trail, every other order stays put. OpeningCavern owns all state.

const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")
const HumanUnitScript = preload("res://scripts/entities/human_unit.gd")

const CAPTIVE_META := "opening_captive"
const FOLLOWER_META := "opening_follower"
const NODE_NAME := "BoundCaptive"
const DISPLAY_NAME := "Barrius of Ugh"
const APPEARANCE_SEED := 4421
const AGE_YEARS := 27
## The line the captive speaks, shown as text for players with audio off.
const PLEA := "I saw what came out of that shrine. Some of our people have turned to the deep forces. They’re trying to command things no one should control. I don’t know how they do it.\n\nI want to help you. But I haven’t eaten in days. Have you anything to spare?"
const PROMISE := "There’ll be others who want no part of this. Find a place you trust and light a fire. We can build there. I’ll come with you."
## The captive faces the gate he expects his rescuer through.
const FACE_POINT := Vector3(40.0, 0.0, -45.0)

const HEEL_DISTANCE := 2.2
const WALK_SPEED := 4.2
const CATCH_UP_SPEED := 6.2
const CATCH_UP_DISTANCE := 7.0
const SNAP_DISTANCE := 24.0
const STUCK_SECONDS := 1.6
const TRAIL_SPACING := 0.8
const TRAIL_LIMIT := 48


static func is_captive(unit: Node) -> bool:
	return is_instance_valid(unit) and unit.has_meta(CAPTIVE_META)


static func is_follower(unit: Node) -> bool:
	return is_instance_valid(unit) and unit.has_meta(FOLLOWER_META)


static func lineage() -> int:
	return GameData.Lineage.CRAG_BORN


## The bound captive in the Captive Pen, a child of the interior like Ash Horn.
static func spawn_bound(host: Node3D, local: Vector3, protected_profile: Dictionary = {}) -> CharacterBody3D:
	var unit := CharacterBody3D.new()
	unit.set_script(HumanUnitScript)
	unit.name = NODE_NAME
	unit.set_meta(CAPTIVE_META, true)
	host.add_child(unit)
	var at := Layout.ORIGIN + Vector3(local.x, Layout.floor_y(Vector2(local.x, local.z)) + 0.04, local.z)
	var params := _identity({
		"faction_id": -1, "original_faction_id": -1, "pos": at, "_preserve_cave_position": true,
		"feral_state": "wary", "role": GameData.Role.FORAGER, "equipped_weapon_id": "UNARMED", "equipped_armor_id": "NONE",
	})
	params.merge(protected_profile,true)
	unit.setup(params)
	if protected_profile.has("hp"):
		unit.hp = clampf(float(protected_profile.hp),0.0,unit.max_hp)
		unit._update_hp_bar()
	unit.global_position = at
	_face(unit, Layout.ORIGIN + FACE_POINT)
	unit.collision_layer = 0
	# Setup registers every unit; the bound captive stays out of the index so no valley query sees a wanderer.
	unit._unregister_from_index()
	return unit


## Params shared by the bound captive and the hired follower, so the follower is the same person.
static func _identity(params: Dictionary) -> Dictionary:
	params.merge({
		"unit_name": DISPLAY_NAME, "lineage": lineage(), "gender": GameData.Gender.MALE, "is_caveman": false,
		"outfit_kit": "bone_toggles", "curated_outfit_id": "", "appearance_seed": APPEARANCE_SEED, "age_years": AGE_YEARS,
	}, true)
	return params


## The hire: a Faction 0 warrior at the captive's spot, holding there until the first order.
static func spawn_follower(at: Vector3) -> Node3D:
	var fc0: Node = GameState.faction_controllers.get(0)
	if not is_instance_valid(fc0) or not fc0.has_method("spawn_colonist"):
		return null
	var unit: Node = fc0.spawn_colonist(at, lineage(), GameData.Gender.MALE, GameData.Role.WARRIOR, false, false, false,
		DISPLAY_NAME, "", _identity({"_preserve_cave_position": true, "equipped_weapon_id": "UNARMED"}))
	if not is_instance_valid(unit):
		return null
	var body := unit as Node3D
	body.global_position = at
	unit.set("squad_order", GameData.SquadOrder.HOLD)
	unit.set("hold_position", at)
	unit.set("travel_target", Vector3.ZERO)
	unit.set_meta(FOLLOWER_META, true)
	if GameState.spatial_index != null:
		GameState.spatial_index.update_unit(body)
	return body


## The bound captive's frame: idle, turning to watch the chieftain once he is close.
static func tick_bound(unit: Node, leader: Node3D, delta: float) -> void:
	unit.velocity = Vector3.ZERO
	if is_instance_valid(leader) and leader.global_position.distance_to(unit.global_position) < 9.0:
		_face(unit, leader.global_position)
	unit._update_procedural_animation(delta)


## The follower's frame inside the cave. Follow walks the chieftain's trail to his heel; Hold and the other
## orders stand where the order found them. A teleport or a long stall puts the follower behind the chieftain.
static func tick_follower(cavern, unit: Node, leader: Node3D, delta: float) -> void:
	if unit.get("is_dead") == true or not is_instance_valid(leader):
		return
	unit.tick_mobility_cooldowns(delta)
	if UnitCombatAI.advance_mobility(unit, delta):
		return
	unit.velocity = Vector3.ZERO
	var order := int(unit.get("squad_order"))
	var trail: Array = cavern._leader_trail
	var distance := _flat(unit.global_position, leader.global_position)
	if order != GameData.SquadOrder.FOLLOW and order != GameData.SquadOrder.CHARGE:
		if not unit.has_meta("opening_hold_at"):
			unit.set_meta("opening_hold_at", unit.global_position)
		if distance < 10.0:
			_face(unit, leader.global_position)
	else:
		if unit.has_meta("opening_hold_at"):
			unit.remove_meta("opening_hold_at")
		if distance > SNAP_DISTANCE:
			snap_behind(unit, leader)
			trail.clear()
		elif _react_to_threat(cavern, unit):
			return
		elif distance > HEEL_DISTANCE:
			var goal := leader.global_position
			if not cavern.has_line_of_sight(unit, leader):
				# Take the furthest visible step along the trail. Old steps can be behind Barrius of Ugh,
				# especially when Hold was lifted after the chieftain doubled back.
				var eye: Vector3 = unit.global_position + Vector3.UP * 0.9
				for i in range(trail.size() - 1, -1, -1):
					var point: Vector3 = trail[i]
					if _flat(unit.global_position, point) > 0.6 and cavern.rock_hit(eye, point + Vector3.UP * 0.9).is_empty():
						goal = point
						break
			var speed := CATCH_UP_SPEED if distance > CATCH_UP_DISTANCE else WALK_SPEED
			var moved := _step(unit, goal, speed, delta)
			var stalled := float(unit.get_meta("opening_stalled", 0.0))
			stalled = 0.0 if moved > 0.002 else stalled + delta
			unit.set_meta("opening_stalled", stalled)
			if stalled > STUCK_SECONDS and distance > 4.0:
				snap_behind(unit, leader)
				trail.clear()
				unit.set_meta("opening_stalled", 0.0)
		else:
			var toward: Vector3 = leader.global_position - unit.global_position
			if Vector2(toward.x, toward.z).length_squared() > 0.01:
				unit.turn_while_following(atan2(-toward.x, -toward.z), delta)
	unit._update_procedural_animation(delta)
	if GameState.spatial_index != null:
		GameState.spatial_index.update_unit(unit)


## Follow and Charge allow a reaction to a nearby fight while the follower stays on the cavern path.
static func _react_to_threat(cavern, unit: CharacterBody3D) -> bool:
	var target: Node3D
	var distance := 8.0
	for other: Node3D in GameState.spatial_index.query_units_in_radius(unit.global_position, distance):
		var gap := unit.global_position.distance_to(other.global_position)
		if (gap < distance and not other.is_dead and not other.is_wounded and GameState.is_hostile(unit.faction_id, other.faction_id)
				and cavern.has_line_of_sight(unit, other)):
			target = other
			distance = gap
	for animal: Node3D in GameState.spatial_index.query_wildlife_in_radius(unit.global_position, distance):
		var gap := unit.global_position.distance_to(animal.global_position)
		if gap < distance and animal.is_aggro and not animal.is_dead and cavern.has_line_of_sight(unit, animal):
			target = animal
			distance = gap
	return target != null and UnitCombatAI.try_combat_mobility(unit, target)


## Puts a unit on walkable floor just behind the chieftain (or beside, or on his spot when walls are close).
static func snap_behind(unit: Node, leader: Node3D) -> void:
	var back := leader.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.001 else Vector3.BACK
	var side := back.cross(Vector3.UP)
	for offset: Vector3 in [back * 1.6, side * 1.4, -side * 1.4, back * 0.9, -back * 1.4, Vector3.ZERO]:
		var point := leader.global_position + offset
		var local := point - Layout.ORIGIN
		if not Layout.walkable_sector_at(Vector2(local.x, local.z)).is_empty():
			place(unit, point)
			_face(unit, leader.global_position)
			return


## Places a unit on the cave floor at a world point's XZ.
static func place(unit: Node, point: Vector3) -> void:
	var local := point - Layout.ORIGIN
	var at := Layout.ORIGIN + Vector3(local.x, Layout.floor_y(Vector2(local.x, local.z)) + 0.04, local.z)
	(unit as Node3D).global_position = at
	unit.velocity = Vector3.ZERO
	clear_mobility(unit)
	unit.set("hold_position", at)
	unit.set("travel_target", Vector3.ZERO)
	if unit.has_meta("opening_hold_at"):
		unit.set_meta("opening_hold_at", at)
	if GameState.spatial_index != null and not is_captive(unit):
		GameState.spatial_index.update_unit(unit as Node3D)


static func clear_mobility(unit: Node) -> void:
	unit._npc_jumps = 0
	unit._npc_roll_remaining = 0.0
	unit._npc_air_attack_age = -1.0
	unit._npc_air_target = null


static func _step(unit: Node, goal: Vector3, speed: float, delta: float) -> float:
	var from: Vector3 = unit.global_position
	var offset := Vector2(goal.x - from.x, goal.z - from.z)
	if offset.length() < 0.05 or delta <= 0.0:
		return 0.0
	var flat := offset.limit_length(speed * delta)
	var motion := Vector3(flat.x, 0.0, flat.y)
	var blocked: KinematicCollision3D = unit.move_and_collide(motion, true)
	if blocked != null:
		motion = motion.slide(blocked.get_normal())
		motion.y = 0.0
	var landing := from + motion - Layout.ORIGIN
	if motion.length_squared() < 0.000001 or Layout.walkable_sector_at(Vector2(landing.x, landing.z)).is_empty():
		return 0.0
	unit.move_and_collide(motion)
	var after: Vector3 = unit.global_position
	var local := after - Layout.ORIGIN
	unit.global_position = Vector3(after.x, Layout.ORIGIN.y + Layout.floor_y(Vector2(local.x, local.z)) + 0.04, after.z)
	var moved: Vector3 = unit.global_position - from
	moved.y = 0.0
	unit.velocity = moved / delta
	if moved.length_squared() > 0.00001:
		unit.turn_while_following(atan2(-moved.x, -moved.z), delta)
	return moved.length()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _face(unit: Node, point: Vector3) -> void:
	var flat: Vector3 = point - unit.global_position
	if Vector2(flat.x, flat.z).length_squared() > 0.0004:
		unit.rotation.y = atan2(-flat.x, -flat.z)
