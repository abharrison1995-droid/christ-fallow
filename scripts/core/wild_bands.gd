extends RefCounted
## Campaign-owned records and the short-lived exterior units that represent them.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Sites = preload("res://scripts/core/wild_band_placement.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const Rig = preload("res://scripts/entities/crag_born_trial.gd")

const NATIVES := {
	"forest": GameData.Lineage.STALKER, "shore": GameData.Lineage.SWIFT_KIN,
	"ridge": GameData.Lineage.CRAG_BORN, "canyon": GameData.Lineage.ASH_WALKER,
	"badlands": GameData.Lineage.GOLIATH, "marsh": GameData.Lineage.FEN_TIDAL,
	"peaks": GameData.Lineage.PEAKSMEN,
}
const DISPOSITIONS := ["wary", "friendly", "hostile"]
const LOAD_RADIUS := 250.0
const UNLOAD_RADIUS := 300.0
const PREFETCH_RADIUS := 370.0
const HOME_AGGRESSION_CLEARANCE := 150.0
const DEFENCE_RADIUS := 20.0
const MAX_MEMBERS := 6
const FRIENDLY_FIRST_OFFER_BONUS := 0.15
## Camp dressing lives under this world child. settlement_props.gd loads lazily: it reads GameState.
const CAMP_HOLDER := "WildBandCamps"
const SETTLEMENT_PROPS := "res://scripts/systems/settlement_props.gd"


static func native_lineage(region: String, home_lineage: int) -> int:
	return int(NATIVES.get(region, home_lineage))


static func kit_pool(region: String, lineage: int) -> Array:
	return Generations.BASELINE_KITS if region == "home" else Generations.LINEAGE_KITS[lineage]


static func seed_bands(state: Node) -> void:
	var rng := Placement.seeded_rng(state.campaign_seed, "wild_bands")
	var by_region := Sites.choose(state, rng)
	var home_lineage: int = state.factions[0]["primary_lineage"]
	for region: String in by_region:
		var area: Dictionary = by_region[region]
		state.wild_band_reserves[region] = area["reserves"]
		var homes: Array = area["homes"]
		for i in homes.size():
			var roll := rng.randf()
			var temperament := "wary"
			if region == "home":
				temperament = "friendly" if roll < 0.375 else "wary"
			elif roll < 0.2:
				temperament = "hostile"
			elif roll < 0.5:
				temperament = "friendly"
			var id := "%s:%d" % [region, i + 1]
			var size := rng.randi_range(2, 3 if region == "home" else 5)
			var initial := Scaling.at(state, homes[i])
			var band := {"id": id, "region": region, "home": homes[i], "disposition": temperament,
				"provoked": false, "level": initial, "target_size": size, "members": [], "reform_day": 0}
			for j in size:
				band["members"].append(new_member(state, region, home_lineage, initial, rng))
			state.wild_bands[id] = band


static func new_member(state: Node, region: String, home_lineage: int, level: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var lineage := native_lineage(region, home_lineage)
	var kits := kit_pool(region, lineage)
	return {"unit_id": state.allocate_unit_id(), "lineage": lineage,
		"gender": rng.randi_range(GameData.Gender.MALE, GameData.Gender.FEMALE),
		"appearance_seed": rng.randi_range(1, 9972), "outfit_kit": kits[rng.randi_range(0, kits.size() - 1)],
		"unit_level": level, "hp": 0.0, "unit_name": "", "base_hp_stat": rng.randf_range(88.0, 114.0),
		"base_melee_stat": rng.randf_range(9.5, 14.5), "base_ranged_stat": rng.randf_range(8.5, 13.5),
		"food_offer_count": 0, "unit_xp": 0.0}


static func warm_models(state: Node) -> void:
	if RenderingServer.get_rendering_device() == null:
		return
	var paths := {}
	for band: Dictionary in state.wild_bands.values():
		for member: Dictionary in band["members"]:
			var path := Rig.regional_body_path(member["outfit_kit"], int(member["gender"]), false)
			if not path.is_empty():
				paths[path] = true
	Rig.warm_regional_bodies(state.get_node("/root/MeshFactory"), paths, GameData.NEUTRAL_UNIT_COLOR)


static func disposition(state: Node, unit: Node) -> String:
	return band_disposition(state.wild_bands.get(unit.get("band_id"), {}))


static func band_disposition(band: Dictionary) -> String:
	return "hostile" if band.get("provoked") == true else str(band.get("disposition", "wary"))


static func register_live(state: Node, unit: Node) -> void:
	var id: int = unit.unit_id
	state.wild_band_units[id] = unit


## The reason feeds the transient ledger the band-life checks use to prove population is conserved.
static func detach(state: Node, unit: Node, reason: String = "left") -> void:
	var band_id: String = unit.band_id
	if band_id.is_empty():
		return
	var id: int = unit.unit_id
	var band: Dictionary = state.wild_bands.get(band_id, {})
	if not band.is_empty():
		var members: Array = band["members"]
		for i in members.size():
			if int(members[i]["unit_id"]) == id:
				members.remove_at(i)
				state.wild_band_ledger["left"] = int(state.wild_band_ledger.get("left", 0)) + 1
				state.wild_band_ledger[reason] = int(state.wild_band_ledger.get(reason, 0)) + 1
				break
	state.wild_band_units.erase(id)
	state.wild_band_rig_requests.erase(id)
	unit.band_id = ""


static func provoke(state: Node, unit: Node, attacker: Node) -> void:
	var band: Dictionary = state.wild_bands.get(unit.get("band_id"), {})
	if band.is_empty():
		return
	band["provoked"] = true
	var attacker_body := attacker as CharacterBody3D
	for member: Dictionary in band["members"]:
		var other: Node = state.wild_band_units.get(int(member["unit_id"]))
		if is_instance_valid(other) and other.faction_id == -1:
			other.feral_state = "hostile"
			other._self_defense_target = attacker_body


static func tick(state: Node) -> void:
	var leader: Node3D = state.get_faction_leader(0)
	var guest: Node3D = state.commander(2)
	if not is_instance_valid(leader):
		leader = guest
	if not is_instance_valid(leader):
		return
	var focus: Vector3 = leader.global_position
	var camera: Camera3D = leader.get_viewport().get_camera_3d()
	var view := camera.global_position if camera != null else focus
	var interior: Node = state.interior_at(focus)
	_unload_distant(state, focus, view)
	if Engine.get_process_frames() % 15 == 0:
		sync_camps(state, focus, view)
	if interior != null and interior.is_active() and (guest == null or state.interior_at(guest.global_position) != null):
		return
	if Rig.has_scene_requests():
		Rig.poll_scene_requests()
	var next_band: Dictionary = {}
	var next_member: Dictionary = {}
	var closest := LOAD_RADIUS ** 2
	for band: Dictionary in state.wild_bands.values():
		var home: Vector3 = band["home"]
		var distance := _distance_sq(state, home, focus, view)
		if distance >= PREFETCH_RADIUS ** 2:
			continue
		for member: Dictionary in band["members"]:
			var id := int(member["unit_id"])
			if state.wild_band_units.has(id):
				continue
			if not state.wild_band_rig_requests.has(id):
				_request_rig(state, member)
			if distance < closest and not Rig.scene_requests_pending(state.wild_band_rig_requests[id]):
				next_band = band
				next_member = member
				closest = distance
	# Spreading setup over frames keeps the same approach cadence and avoids a burst of rig creation.
	if not next_member.is_empty():
		_materialise(state, next_band, next_member)


## Camps follow the band records: one appears as a band comes in range, and it goes when the band
## leaves range, empties, or moves home after a takeover. A load reconciles the same way.
static func _distance_sq(state: Node, home: Vector3, focus: Vector3, view: Vector3) -> float:
	var distance := minf(focus.distance_squared_to(home), view.distance_squared_to(home))
	var guest: Node3D = state.commander(2)
	if guest != null:
		distance = minf(distance, guest.global_position.distance_squared_to(home))
	return distance


static func sync_camps(state: Node, focus: Vector3, view: Vector3) -> void:
	var world := state.world_node as Node3D
	if not is_instance_valid(world):
		return
	var holder := world.get_node_or_null(CAMP_HOLDER) as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = CAMP_HOLDER
		world.add_child(holder)
	var mounted := {}
	for camp: Node in holder.get_children():
		var band: Dictionary = state.wild_bands.get(str(camp.get_meta("band_id", "")), {})
		var keep: bool = not band.is_empty() and not (band["members"] as Array).is_empty() and camp.get_meta("home") == band["home"]
		if keep:
			var home: Vector3 = band["home"]
			keep = _distance_sq(state, home, focus, view) <= UNLOAD_RADIUS ** 2
		if keep:
			mounted[band["id"]] = true
		else:
			holder.remove_child(camp)
			camp.queue_free()
	for band: Dictionary in state.wild_bands.values():
		var home: Vector3 = band["home"]
		if mounted.has(band["id"]) or (band["members"] as Array).is_empty() \
				or _distance_sq(state, home, focus, view) > LOAD_RADIUS ** 2:
			continue
		load(SETTLEMENT_PROPS).mount_band_camp(holder, band["id"], home, state.valley_nav)
		# One camp per pass keeps the approach smooth.
		return


static func _unload_distant(state: Node, focus: Vector3, view: Vector3) -> void:
	for id: int in state.wild_band_units.keys():
		var unit: Node = state.wild_band_units[id]
		if not is_instance_valid(unit) or not unit.is_inside_tree():
			state.wild_band_units.erase(id)
			continue
		var band: Dictionary = state.wild_bands[unit.band_id]
		var home: Vector3 = band["home"]
		if _distance_sq(state, home, focus, view) <= UNLOAD_RADIUS ** 2 or _pinned(unit, focus):
			continue
		for member: Dictionary in band["members"]:
			if int(member["unit_id"]) == id:
				_snapshot_member(member, unit)
				break
		state.wild_band_units.erase(id)
		unit.get_parent().remove_child(unit)
		unit.queue_free()
		# Tear down one rig per frame when several bands leave view together.
		return


static func _request_rig(state: Node, member: Dictionary) -> void:
	var gender := int(member["gender"])
	var id := int(member["unit_id"])
	var style := Rig.select_body_variant(gender, false, id)
	var paths := Rig.rig_scene_paths(int(member["lineage"]), style, "FORAGER")
	paths.append(Rig.regional_body_path(member["outfit_kit"], gender, false))
	Rig.request_scenes(paths)
	state.wild_band_rig_requests[id] = paths


static func _pinned(unit: Node, leader_pos: Vector3) -> bool:
	var unit_pos: Vector3 = unit.global_position
	return Time.get_ticks_msec() < int(unit._band_moving_until) \
		or unit.is_wounded or float(unit.food_offer_cd) > 0.0 or unit._npc_melee_swing != null or unit._band_engaged \
		or (unit.feral_state == "wary" and unit_pos.distance_squared_to(leader_pos) <= 14.0 ** 2)


static func _materialise(state: Node, band: Dictionary, member: Dictionary) -> void:
	var params := member.duplicate()
	var home: Vector3 = band["home"]
	var angle := TAU * float(posmod(int(member["appearance_seed"]), 1000)) / 1000.0
	var point: Vector3 = state.ground_for_overhaul(home + Vector3(cos(angle), 0.0, sin(angle)) * 3.0)
	params.merge({"faction_id": -1, "pos": point, "hold_position": home, "band_id": band["id"],
		"feral_state": "hostile" if band["disposition"] == "hostile" or band["provoked"] == true else "roaming"})
	var unit := CharacterBody3D.new()
	unit.set_script(load("res://scripts/entities/human_unit.gd"))
	state.units_container.add_child(unit)
	Scaling.outfit(params, int(member["unit_level"]))
	unit.setup(params)
	if float(member["hp"]) > 0.0:
		unit.hp = minf(unit.max_hp, float(member["hp"]))
		unit._update_hp_bar()
	_snapshot_member(member, unit)
	register_live(state, unit)


static func _snapshot_member(member: Dictionary, unit: Node) -> void:
	for field: String in ["unit_level", "unit_xp", "hp", "unit_name", "food_offer_count"]:
		member[field] = unit.get(field)


static func pack(state: Node) -> Dictionary:
	var packed_bands: Dictionary = state.wild_bands.duplicate(true)
	for band: Dictionary in packed_bands.values():
		band["home"] = _pack_pos(band["home"])
		for member: Dictionary in band["members"]:
			var unit: Node = state.wild_band_units.get(int(member["unit_id"]))
			if is_instance_valid(unit):
				_snapshot_member(member, unit)
	var reserves := {}
	for region: String in state.wild_band_reserves:
		var points := []
		for point: Vector3 in state.wild_band_reserves[region]:
			points.append(_pack_pos(point))
		reserves[region] = points
	return {"bands": packed_bands, "reserves": reserves}


static func _pack_pos(point: Vector3) -> Array[float]:
	return [point.x, point.y, point.z]
