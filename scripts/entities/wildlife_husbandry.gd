extends RefCounted
## Taming, pen assignment and routing, livestock training, and mount readiness.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OverhaulRoute = preload("res://scripts/core/overhaul_route_follower.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const MountRiderFit = preload("res://scripts/entities/mount_rider_fit.gd")


static func can_interact(animal: CharacterBody3D, faction_id: int) -> bool:
	if animal.is_arena_opponent or animal.is_dead or animal.has_meta("shrine_opponent"):
		return false
	if is_trained_mount(animal, faction_id):
		return animal.rider_unit_id == 0
	return animal.owner_faction < 0 and Farming.TAME_CHANCES.has(animal.animal_type) \
		and GameState.has_building(faction_id, Farming.home_building(animal.animal_type), true)


static func can_mount(animal: CharacterBody3D, faction_id: int) -> bool:
	return is_trained_mount(animal, faction_id) and animal.rider_unit_id == 0 and animal.bonded_rider_id == 0 \
		and animal.missed_rations < Farming.MISSED_RATION_LIMIT \
		and PerkSystem.get_level(GameState.factions.get(faction_id, {})) >= int(animal.mount_profile["min_level"])


static func is_trained_mount(animal: CharacterBody3D, faction_id: int) -> bool:
	return not animal.is_dead and animal.owner_faction == faction_id and not animal.mount_profile.is_empty() \
		and animal.training_feeds >= Farming.MOUNT_TRAINING and animal.maturity_remaining <= 0.0


static func is_protected_from(animal: CharacterBody3D, faction_id: int) -> bool:
	if animal.rider_unit_id > 0 and animal.owner_faction >= 0 and faction_id >= 0 \
			and not GameState.is_hostile(animal.owner_faction, faction_id):
		return true
	return animal.owner_faction >= 0 and faction_id >= 0 \
		and (GameState.is_treaty_ally(animal.owner_faction, faction_id) or GameState.has_truce(animal.owner_faction, faction_id))


static func attempt_tame(animal: CharacterBody3D, leader: Node3D) -> bool:
	if leader == null or animal.owner_faction >= 0 or animal.is_dead or not Farming.TAME_CHANCES.has(animal.animal_type) \
			or not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return false
	if animal.global_position.distance_to(leader.global_position) > Layout.SCAN_RANGE_LIVESTOCK:
		return false
	var faction: int = leader.faction_id
	if animal._tame_cooldown > 0.0:
		GameState.push_log("%s needs time to settle." % animal.animal_name, "info")
		return false
	var pen := _nearest_available_pen(animal, faction)
	if pen == null:
		GameState.push_log("Build %s with room before taming wildlife." % _home_name(animal), "info")
		return false
	if not GameState.spend_resources(faction, {"food": Farming.TAME_COST}):
		GameState.push_log("Taming needs %d Food." % Farming.TAME_COST, "warning")
		return false
	if randf() >= float(Farming.TAME_CHANCES[animal.animal_type]):
		animal._tame_cooldown = 6.0
		if animal._nests_in_wild:
			pass
		elif animal.flees_when_hit:
			animal._flee_timer = 4.0
			animal._flee_dir = (animal.global_position - leader.global_position).normalized()
		else:
			animal._set_aggro_target(leader)
		GameState.push_log("%s rejected the food." % animal.animal_name, "warning")
		return false
	domesticate(animal, faction, pen.global_position)
	animal._pen = pen
	GameState.award_xp(faction, 8.0, "Tamed wildlife")
	GameState.push_log("%s is tamed and heading to its %s." % [animal.animal_name, "Roost" if animal._nests_in_wild else "pen"], "success")
	return true


static func domesticate(animal: CharacterBody3D, faction: int, destination: Vector3, young_for: float = 0.0) -> void:
	if animal.livestock_id == 0:
		animal.livestock_id = GameState.allocate_livestock_id()
	animal.owner_faction = faction
	animal.pen_position = destination
	animal.home_pos = destination
	animal._roam_target = animal.home_pos
	animal.is_aggro = false
	animal.flees_when_hit = false
	animal._set_aggro_target(null)
	animal._bite_target = null
	animal._bite_remaining = 0.0
	animal._flee_timer = 0.0
	animal._tame_cooldown = 0.0
	animal.maturity_remaining = young_for
	_sync_livestock_size(animal)
	refresh_saddle(animal)
	leave_nest(animal)


static func leave_nest(animal: CharacterBody3D) -> void:
	var nest := animal.get_node_or_null("Nest")
	if nest != null:
		animal.remove_child(nest)
		nest.queue_free()


static func _home_name(animal: CharacterBody3D) -> String:
	return "a Sky Roost" if animal._nests_in_wild else "an Animal Pen"


static func _home_capacity(animal: CharacterBody3D, faction: int) -> int:
	if animal._nests_in_wild:
		return Farming.ROOST_CAPACITY
	return Farming.PEN_CAPACITY + PerkSystem.get_pen_extra_capacity(GameState.factions.get(faction, {}))


static func feed_livestock(animal: CharacterBody3D) -> void:
	animal.missed_rations = 0
	if not animal.mount_profile.is_empty() and animal.maturity_remaining <= 0.0:
		animal.training_feeds = mini(Farming.MOUNT_TRAINING, animal.training_feeds + 1)


static func harvest_livestock(animal: CharacterBody3D) -> void:
	animal.hp = 0.0
	animal._die(null, animal.owner_faction)


static func get_mount_shape(animal: CharacterBody3D) -> CapsuleShape3D:
	return animal._collider.shape as CapsuleShape3D


const SADDLES := {
	"DEER": "saddle_deer", "BOAR": "saddle_boar", "TRICERATOPS": "saddle_triceratops",
	"AZHDARCHID": "saddle_flyer", "TERATORN": "saddle_flyer",
}


static func refresh_saddle(animal: CharacterBody3D) -> void:
	if animal._animal_pivot == null or not SADDLES.has(animal.animal_type):
		return
	var saddle := animal._animal_pivot.get_node_or_null("Saddle") as Node3D
	var show_saddle: bool = animal.owner_faction >= 0 and animal.maturity_remaining <= 0.0
	if not show_saddle:
		if saddle != null:
			saddle.hide()
		return
	if saddle == null:
		var fit: Dictionary = animal.get_meta("mount_rider_fit", {})
		var path: String = fit.get("saddle", "res://assets/models/gear/mounts/%s.glb" % SADDLES[animal.animal_type])
		var scene := load(path) as PackedScene
		if scene == null:
			return
		saddle = scene.instantiate() as Node3D
		saddle.name = "Saddle"
		animal._animal_pivot.add_child(saddle)
	saddle.show()
	var mount_pose := Transform3D(Basis(Vector3.UP, PI), animal._seat_offset)
	if animal._seat_bone >= 0:
		var skeleton: Skeleton3D = animal._seat_skeleton
		var rest: Basis = skeleton.get_bone_global_rest(animal._seat_bone).basis
		var animated: Transform3D = skeleton.get_bone_global_pose(animal._seat_bone)
		mount_pose = animal._animal_pivot.global_transform.affine_inverse() * skeleton.global_transform * animated \
			* Transform3D(rest.inverse(), animal._seat_offset)
		if animal.has_meta("mount_rider_fit"):
			var world_rest: Basis = animal._animal_pivot.global_transform.basis.inverse() * skeleton.global_transform.basis
			mount_pose.basis = (mount_pose.basis * world_rest.inverse() * Basis(Vector3.UP, PI)).orthonormalized()
	mount_pose.origin -= mount_pose.basis.y.normalized() * 0.08
	saddle.transform = mount_pose


static func _setup_rider_seat(animal: CharacterBody3D) -> void:
	var marker: Marker3D = animal._animal_pivot.get_node_or_null("Seat") as Marker3D
	var slug := str(animal._visual_root.get_meta("mount_fit_slug", ""))
	var fit := MountRiderFit.profile(slug)
	if not fit.is_empty():
		var rigs: Array[Node] = animal._visual_root.find_children("*", "Skeleton3D", true, false)
		if not rigs.is_empty():
			var rig := rigs[0] as Skeleton3D
			var bone := rig.find_bone("Body")
			if bone >= 0:
				var fitted_seat: Vector3 = fit.seat
				animal._seat_skeleton = rig
				animal._seat_bone = bone
				animal._seat_offset = rig.get_bone_global_rest(bone).affine_inverse() * rig.to_local(animal.to_global(fitted_seat))
				animal.mount_profile = animal.mount_profile.duplicate()
				animal.mount_profile["seat"] = fitted_seat
				if marker != null:
					marker.position = animal._animal_pivot.to_local(animal.to_global(fitted_seat))
				animal.set_meta("mount_rider_fit", fit)
				return
	if marker != null:
		animal._seat_offset = marker.position
		return
	var seat: Vector3 = animal.mount_profile["seat"]
	var skeletons: Array[Node] = animal._visual_root.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		animal._seat_skeleton = skeletons[0] as Skeleton3D
		animal._seat_bone = animal._seat_skeleton.find_bone("Body")
	if animal._seat_bone >= 0:
		var bone_rest: Transform3D = animal._seat_skeleton.get_bone_global_rest(animal._seat_bone)
		animal._seat_offset = bone_rest.affine_inverse() * animal._seat_skeleton.to_local(animal.to_global(seat))
	else:
		# The procedural meshes have different back heights and move as one pivot.
		var procedural_heights := {"MAMMOTH": 3.32, "BOAR": 1.12, "DEER": 1.22}
		seat.y = float(procedural_heights.get(animal.animal_type, seat.y))
		animal._seat_offset = animal._animal_pivot.to_local(animal.to_global(seat))


static func _sync_livestock_size(animal: CharacterBody3D) -> void:
	animal._visual_root.scale = Vector3.ONE * (0.68 if animal.maturity_remaining > 0.0 else 1.0)


static func _nearest_available_pen(animal: CharacterBody3D, faction: int) -> Node:
	var nearest: Node = null
	var distance := INF
	var pen_cap := _home_capacity(animal, faction)
	for building in GameState.get_faction_buildings(faction, Farming.home_building(animal.animal_type), true):
		var d := animal.global_position.distance_squared_to((building as Node3D).global_position)
		if d < distance and building.get_herd().size() < pen_cap:
			nearest = building
			distance = d
	return nearest


static func _create_interaction_label(animal: CharacterBody3D) -> void:
	var font := preload("res://scripts/ui/fallow_theme.gd").body_font()
	animal._interaction_label = Label3D.new()
	animal._interaction_label.font = font
	animal._interaction_label.font_size = 21
	animal._interaction_label.pixel_size = 0.012
	animal._interaction_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	animal._interaction_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animal._interaction_label.position.y = 3.1 if animal.is_boss else 1.9
	animal._interaction_label.layers = 0
	animal._interaction_label.hide()
	animal.add_child(animal._interaction_label)


static func _refresh_interaction_label(animal: CharacterBody3D) -> void:
	if animal._interaction_label == null:
		return
	var leader := GameState.get_faction_leader(0) as Node3D
	animal._interaction_label.visible = leader != null and animal.rider_unit_id == 0 \
		and animal.global_position.distance_to(leader.global_position) <= Layout.SCAN_RANGE_LIVESTOCK
	if not animal._interaction_label.visible:
		return
	var caption: String = animal.animal_name
	var ikey: String = Preferences.keybind_text("interact")
	if animal.owner_faction < 0:
		caption += "  ·  [%s] Tame" % ikey if GameState.has_building(0, Farming.home_building(animal.animal_type), true) \
			else "  ·  Build " + _home_name(animal)
	elif can_mount(animal, 0) and animal._nests_in_wild:
		caption += "  ·  [%s] Mount" % ikey
	elif can_mount(animal, 0):
		caption += "  ·  [%s] Mount (+%d%% speed)" % [ikey, roundi((float(animal.mount_profile["speed_mult"]) - 1.0) * 100.0)]
	elif is_trained_mount(animal, 0):
		caption += "  ·  " + mount_refusal(animal)
	elif animal.owner_faction == 0:
		if animal.maturity_remaining > 0.0:
			caption += "  ·  Young"
		elif not animal.mount_profile.is_empty():
			caption += "  ·  Training %d/%d" % [animal.training_feeds, Farming.MOUNT_TRAINING]
		else:
			caption += "  ·  Tamed"
	if animal._interaction_label.text != caption:
		animal._interaction_label.text = caption


static func mount_refusal(animal: CharacterBody3D) -> String:
	if animal.missed_rations >= Farming.MISSED_RATION_LIMIT:
		return "Needs a feeding at its %s" % ("Roost" if animal._nests_in_wild else "pen")
	if animal.bonded_rider_id != 0:
		return "Bonded to a warrior"
	return "Mount at Tribal Level %d" % int(animal.mount_profile["min_level"])


const LEAD_RANGE := 12.0


static func _livestock_velocity(animal: CharacterBody3D, delta: float) -> Vector3:
	var handler: CharacterBody3D = animal._drill_handler
	if is_instance_valid(handler) and GameState.current_phase == GameData.SchedulePhase.DAY_WORK \
			and (handler.faction_id != 0 or handler.squad_order in [GameData.SquadOrder.GUARD_BASE, GameData.SquadOrder.RETREAT]):
		var offset: Vector3 = handler.global_position - animal.global_position
		offset.y = 0.0
		if offset.length_squared() <= 2.2 ** 2:
			return Vector3.ZERO
		var nav := GameState.get_overhaul_navigation()
		if nav != null:
			if animal._overhaul_route == null:
				animal._overhaul_route = OverhaulRoute.new()
			var waypoint: Vector3 = animal._overhaul_route.waypoint(nav, animal.global_position, handler.global_position)
			# A mount pressed against a building has no route. It walks straight to a handler nearby.
			if not waypoint.is_equal_approx(animal.global_position) or offset.length() > LEAD_RANGE:
				offset = waypoint - animal.global_position
				offset.y = 0.0
		return offset.normalized() * animal.move_speed * 0.64
	_find_home(animal, delta)
	if animal._pen == null or not is_instance_valid(animal._pen) or animal.flight != null:
		return Vector3.ZERO
	var offset: Vector3 = animal.home_pos - animal.global_position
	offset.y = 0.0
	if offset.length() > Farming.PEN_RADIUS:
		var overhaul := GameState.get_overhaul_navigation()
		if overhaul != null:
			if animal._overhaul_route == null:
				animal._overhaul_route = OverhaulRoute.new()
			var waypoint: Vector3 = animal._overhaul_route.waypoint(overhaul, animal.global_position, animal.home_pos)
			offset = waypoint - animal.global_position
			offset.y = 0.0
			return offset.normalized() * animal.move_speed * 0.64
		animal._pen_route_cd -= delta
		if animal._pen_route_cd <= 0.0:
			animal._pen_route_cd = 0.75
			animal._pen_route = GameState.valley_nav.find_path(animal.global_position, animal.home_pos)
			animal._pen_route_idx = 0
		while animal._pen_route_idx < animal._pen_route.size() and animal.global_position.distance_to(animal._pen_route[animal._pen_route_idx]) < 1.5:
			animal._pen_route_idx += 1
		if animal._pen_route_idx < animal._pen_route.size():
			offset = animal._pen_route[animal._pen_route_idx] - animal.global_position
			offset.y = 0.0
		return offset.normalized() * animal.move_speed * 0.64
	if animal._overhaul_route != null:
		animal._overhaul_route.cancel()
	offset = animal._roam_target - animal.global_position
	offset.y = 0.0
	if offset.length_squared() > 0.25:
		return offset.normalized() * animal.move_speed * 0.22
	animal._roam_wait -= delta
	if animal._roam_wait <= 0.0:
		animal._roam_wait = randf_range(2.0, 5.0)
		animal._roam_target = animal.home_pos + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	return Vector3.ZERO


static func advance_maturity(animal: CharacterBody3D, delta: float) -> void:
	animal._tame_cooldown = maxf(0.0, animal._tame_cooldown - delta)
	if animal.maturity_remaining > 0.0:
		animal.maturity_remaining = maxf(0.0, animal.maturity_remaining - delta)
		if animal.maturity_remaining <= 0.0:
			_sync_livestock_size(animal)


## A mount without a rider recovers at its pen or Roost, from nothing to full in one game day (C17).
static func heal_at_home(animal: CharacterBody3D, delta: float) -> void:
	if animal.mount_profile.is_empty() or animal.rider_unit_id != 0 or Flight.is_airborne(animal) \
			or not is_instance_valid(animal._pen) or animal._pen.is_destroyed or not animal._pen.is_inside_tree() \
			or animal.global_position.distance_to(animal._pen.global_position) > Farming.home_radius(animal.animal_type):
		return
	animal.hp = minf(animal.max_hp, animal.hp + animal.max_hp * delta / GameData.DAY_LENGTH_SECONDS)
	animal.refresh_health_bar()


## Keep the link to the pen or Roost, and pick another when it is gone.
static func _find_home(animal: CharacterBody3D, delta: float) -> void:
	animal._pen_lookup_cd -= delta
	if animal._pen_lookup_cd <= 0.0:
		animal._pen_lookup_cd = 1.0
		if not is_instance_valid(animal._pen) or animal._pen.is_destroyed or animal._pen.faction_id != animal.owner_faction:
			animal._pen = null
			for candidate in GameState.get_faction_buildings(animal.owner_faction, Farming.home_building(animal.animal_type), true):
				if animal.pen_position is Vector3 and candidate.global_position.is_equal_approx(animal.pen_position):
					animal._pen = candidate
					break
			if animal._pen == null:
				animal._pen = _nearest_available_pen(animal, animal.owner_faction)
			animal.pen_position = animal._pen.global_position if animal._pen != null else null
			animal.home_pos = animal._pen.global_position if animal._pen != null else animal.global_position
			animal._roam_target = animal.home_pos
			animal._pen_route_cd = 0.0
