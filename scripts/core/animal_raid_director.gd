extends RefCounted
## One live pack at a time. Wildlife snapshots carry the active members.

const Sites = preload("res://scripts/core/raid_sites.gd")
const Weather = preload("res://scripts/core/weather_system.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const FIRST_RAID := 245.0
const LOOT_KEYS := ["food", "hide", "bone"]

var remaining := FIRST_RAID
var sequence := 0
var loot := {}
var active := false


func reset() -> void:
	remaining = FIRST_RAID
	sequence = 0
	active = false
	loot.clear()


func tick(state: Node, delta: float) -> void:
	if active or state.is_raid_grace_active() or not is_instance_valid(state.get_faction_leader(0)):
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0 and not launch(state):
		remaining = 25.0


func launch(state: Node) -> bool:
	if active or not state.game_active or state.is_paused or state.campaign_finished or state.is_raid_grace_active() \
			or not is_instance_valid(state.world_node) or not is_instance_valid(state.get_faction_leader(0)):
		return false
	var rng := Placement.seeded_rng(int(state.campaign_seed), "animal raid %d" % sequence)
	var camp: Vector3 = state.factions[0]["camp_position"]
	var points := Sites.approach(state, camp, rng, 59.0, 81.0)
	if points.is_empty():
		return false
	var level := int(state.factions[0]["level"])
	var spawn: Vector3 = points[0]
	var region: String = state.valley_layout.source.region_at(Vector2(spawn.x, spawn.z))
	var pool: Array = ["WOLF", "BOAR"]
	if level >= 5:
		pool = ["SABERTOOTH", "REEDJAW", "BOAR"]
	if level >= 9:
		pool = ["CAVE_BEAR", "SABERTOOTH", "REEDJAW"]
		var apex: Array = Placement.APEXES.get(region, [])
		if not apex.is_empty():
			pool.append(apex[0])
	var regional: Array = Placement.HABITATS.get(region, [])
	for species: String in regional:
		if species in pool:
			pool.append(species)
	var seasonal: String = ["BOAR", "SABERTOOTH", "REEDJAW", "WOLF"][int(state.get_season_index())]
	if seasonal in pool:
		pool.append(seasonal)
	var nav: RefCounted = state.get_overhaul_navigation()
	var count := clampi(3 + floori(level / 4.0), 3, 6)
	var lateral := (points[1] - spawn).cross(Vector3.UP).normalized()
	for index in range(count):
		var spot: Vector3 = nav.ground(spawn + lateral * (index - (count - 1) * 0.5) * 1.5)
		if not Sites.open(nav, spot):
			spot = spawn
		var species: String = pool[rng.randi_range(0, pool.size() - 1)]
		var animal: CharacterBody3D = state.world_node._spawn_animal(species, spot)
		animal.begin_animal_raid(points[1])
		if index == 0 and level >= 9 and rng.randf() < 0.45:
			Weather.promote_rare_alpha(animal)
	active = true
	sequence += 1
	loot.clear()
	remaining = rng.randf_range(490.0, 730.0)
	state.raid_alert.emit(-1, 0, "Wild Beasts Attacking!")
	state.push_log("Wild Beasts Attacking! A pack is closing on the camp.", "danger")
	SoundManager.play_sfx_3d("animal_roar", points[1], 0.08, -4.0)
	return true


func on_kill(state: Node, gains: Dictionary) -> void:
	for key: String in LOOT_KEYS:
		loot[key] = float(loot.get(key, 0.0)) + float(gains.get(key, 0.0))
	for animal in state.wildlife_container.get_children():
		if animal.is_raiding and not animal.is_dead:
			return
	active = false
	state.push_log("Wild beast raid defeated. Recovered %.1f Food, %.1f Hide and %.1f Bone." % [
		float(loot.get("food", 0.0)), float(loot.get("hide", 0.0)), float(loot.get("bone", 0.0)),
	], "success")
	loot.clear()


func serialize() -> Dictionary:
	return {"remaining": remaining, "sequence": sequence, "loot": loot.duplicate()}


func restore(data: Dictionary, wildlife: Array) -> void:
	reset()
	remaining = float(data.get("remaining", FIRST_RAID))
	sequence = int(data.get("sequence", 0))
	loot = (data.get("loot", {}) as Dictionary).duplicate()
	for snap: Dictionary in wildlife:
		if snap.get("is_raiding") == true:
			active = true
			break
