extends RefCounted
## Campaign shrine selection and lifecycle. Encounter actors and progress are transient.

const Regions = preload("res://scripts/core/regional_liberation.gd")
const FirstCamp = preload("res://scripts/core/first_liberation.gd")
const Infestation = preload("res://scripts/core/infestation.gd")
const Mask = preload("res://scripts/systems/ash_horn_body.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const DistanceRings = preload("res://scripts/core/distance_ring_rules.gd")
const Arena = preload("res://scripts/core/arena_rules.gd")
const Data = preload("res://scripts/core/game_data.gd")

const INTERACT_RANGE := 4.8
const EVENT_RADIUS := 60.0
const DORMANT_DAYS := 3.0
const TITLES := {
	"beast_onslaught": "Beast Onslaught", "apex_hunt": "Apex Hunt",
	"raid_waves": "Raid Waves", "hold_the_ritual": "Hold the Ritual",
}

const OBJECTIVES := {
	"beast_onslaught": "Defeat the beasts drawn to the shrine.",
	"apex_hunt": "Bring down the apex creature.",
	"raid_waves": "Drive off every wave of raiders.",
	"hold_the_ritual": "Defend the site until the ritual ends.",
}

var regions := Regions.new()
var camp := FirstCamp.new()
var infestation := Infestation.new()
var sites: Dictionary = {}
var active: Dictionary = {}


static func is_opponent(node: Node) -> bool:
	return is_instance_valid(node) and node.has_meta("shrine_opponent")


static func day_clock(state: Node) -> float:
	return float(state.day_count) + float(state.time_of_day) / 24.0


func reset() -> void:
	if is_instance_valid(camp.model):
		camp.model.get_parent().remove_child(camp.model)
		camp.model.queue_free()
	regions = Regions.new()
	camp = FirstCamp.new()
	infestation = Infestation.new()
	sites.clear()
	active.clear()


func generate(state: Node) -> void:
	reset()
	var layout = state.valley_layout
	var selected := Placement.shrine_candidates(layout.source, state.valley_nav, layout, state.campaign_seed)
	var index := {"bone_shrine": 0, "ritual_site": 0}
	for site in selected:
		var kind: String = site["kind"]
		var event: String = Placement.EVENTS[kind][index[kind] % 2]
		index[kind] += 1
		sites[site["id"]] = {"event": event, "clears": 0, "ready_at": 0.0}


func restore(state: Node, records: Variant) -> void:
	reset()
	if records == null:
		generate(state)
	else:
		sites = records.duplicate(true)


func serialize() -> Dictionary:
	return sites.duplicate(true)


func status(id: String, state: Node) -> String:
	var site: Dictionary = sites[id]
	if int(site["clears"]) == 3:
		return "spent"
	if day_clock(state) < float(site["ready_at"]):
		return "dormant"
	return "armed"


func map_icon(id: String, state: Node) -> String:
	var site: Dictionary = state.valley_layout.source.item_by_id(state.valley_layout.source.shrine_candidates, id)
	return "%s_%s" % [site["kind"], status(id, state)]


func nearby_armed(state: Node, leader: Node3D) -> String:
	if not _eligible_leader(state, leader):
		return ""
	var nearest := INTERACT_RANGE ** 2
	var result := ""
	for id: String in sites:
		if status(id, state) != "armed":
			continue
		var pos: Vector3 = state.world_node.shrine_interact_position(id)
		var distance := leader.global_position.distance_squared_to(pos)
		if distance <= nearest:
			nearest = distance
			result = id
	return result


func _eligible_leader(state: Node, leader: Node3D) -> bool:
	return state.game_active and not state.is_paused and not state.campaign_finished and active.is_empty() \
		and not state.is_arena_bout_active() and is_instance_valid(leader) and leader == state.get_faction_leader(0) \
		and not leader.is_dead and not leader.is_wounded and leader.hp > 0.0 and not leader.is_out_of_commission()


func offer(state: Node, id: String) -> Dictionary:
	if id == FirstCamp.ID:
		return {"title": "Tainted camp", "event": Infestation.EVENT, "pos": camp.point,
			"danger": 1 + camp.pressure(state), "reward": Infestation.COST}
	var layout = state.valley_layout
	var site: Dictionary = layout.source.item_by_id(layout.source.shrine_candidates, id)
	var record: Dictionary = sites[id]
	var rank := int(record["clears"]) + 1
	var ring: String = layout.source.ring_at(site["at"])
	var level := int(state.factions[0].get("level", 1))
	var danger := DistanceRings.shrine_tier(ring) + rank - 1 + (1 if level >= 7 else 0)
	if infestation.threatened(id):
		danger += int(infestation.fronts[id])
		return {"title": "The Horned One", "event": Infestation.EVENT, "site_rank": rank, "danger": danger,
			"region": site.region, "objective": "Kill the masked demon to free the possessed villager. Watch for the worshipper’s javelins.",
			"xp": 0, "reward_label": "End local pressure", "pos": layout.at(site.at)}
	var arena_tier := mini(danger, 5)
	var arena_reward: Dictionary = Arena.BOUT_TIERS[arena_tier]["rewards"]
	var stock: Array = arena_reward["gear"]
	var event: String = record["event"]
	var resource := ""
	var gear := ""
	var amount := 0
	match event:
		"apex_hunt":
			gear = stock[0] if not stock.is_empty() else "javelins"
		"hold_the_ritual":
			resource = Data.signature_resource_for(site["region"])
			amount = 3 + 2 * danger
		"raid_waves":
			resource = "flint"
			amount = 7 + 5 * danger
		"beast_onslaught":
			resource = "hide" if arena_tier < 4 else "obsidian"
			amount = 6 + 4 * danger
	var label := Data.resource_label(resource) if gear.is_empty() else gear.replace("_", " ").capitalize()
	return {"title": TITLES[event], "event": event, "site_rank": rank, "danger": danger,
		"region": site["region"], "objective": OBJECTIVES[event], "xp": int(arena_reward["xp"]), "gear": gear,
		"resource": resource, "amount": amount, "reward_label": ("×%d %s" % [amount, label]) if amount > 0 else label, "pos": layout.at(site["at"])}


func start(state: Node, id: String, leader: Node3D) -> bool:
	regions.begin(state)
	if regions.locked(id):
		return false
	if not _eligible_leader(state, leader):
		return false
	if id == FirstCamp.ID:
		if not camp.pending() or camp.contact != "hostile" or not is_instance_valid(camp.life.chief) or leader.global_position.distance_to(camp.point) > camp.CONTACT:
			return false
	elif not sites.has(id) or status(id, state) != "armed" or leader.global_position.distance_to(state.world_node.shrine_interact_position(id)) > INTERACT_RANGE:
		return false
	var terms := offer(state, id)
	var event: String = terms["event"]
	active = {"id": id, "leader": leader, "leader_id": leader.get_instance_id(), "terms": terms, "enemies": [], "wave": 0,
		"wave_delay": 0.0, "remaining": 24.0 + float(terms["danger"]) * 6.0}
	if id == FirstCamp.ID:
		_muster_camp(state)
	elif event == Infestation.EVENT:
		if not _summon(state):
			_finish(state, false)
			state.push_log("The encounter needs clear ground. Try another side.", "warning")
			return false
	elif not _spawn_wave(state):
		active.clear()
		return false
	if id == FirstCamp.ID:
		camp.warning_pending = false
		camp.life.clear()
		camp.marker.text = "Defeat the possessed chieftain"
	else:
		state.world_node.flash_shrine(id)
		state.world_node.shrine_fanfare(id, "activate", terms["region"])
	state.notify_combat_audio(18.0)
	return true


func _muster_camp(state) -> void:
	for i in 7:
		if i > 0 and (camp.sheltered or not (camp.living & (1 << (i - 1)))):
			continue
		var resident: Node3D = camp.life.chief if i == 0 else camp.life.workers[i - 1]
		var pos: Vector3 = resident.global_position
		var scale := 1.35 + float(active.terms.danger) * 0.12 if i == 0 else 0.5
		var actor := _make_raider(state, pos, false, i, active.terms.danger, scale)
		if i > 0:
			actor.set_meta("camp_lane", i - 1)
		actor.unit_name = "Possessed chieftain" if i == 0 else "Tainted worker"
		actor.set_meta("shrine_opponent", true)
		actor.set_meta("shrine_spawn", pos)
		active.enemies.append(actor)


func _summon(state) -> bool:
	var center: Vector3 = active.terms.pos
	var rng := Placement.seeded_rng(state.campaign_seed, "possession:" + active.id)
	var spots: Array[Vector3] = []
	for attempt in 60:
		var point := Placement.dry_point(state.valley_nav, state.valley_layout, center, 5.0, 12.0, rng)
		if point == Vector3.INF or not state.valley_nav.can_traverse(point, active.leader.global_position):
			continue
		if spots.all(func(other): return point.distance_squared_to(other) > 9.0):
			spots.append(point)
		if spots.size() == 3:
			break
	if spots.size() < 3:
		return false
	var danger: int = active.terms.danger
	var demon := _make_raider(state, spots[0], false, 0, danger, 1.35 + danger * 0.12)
	var guard := _make_raider(state, spots[1], false, 2, danger, 0.75, "worshipper")
	demon.unit_name = "Horned Demon"
	guard.unit_name = "Shrine Worshipper"
	active.enemies = [demon, guard]
	for unit in active.enemies:
		unit.set_meta("shrine_opponent", true)
		unit.set_meta("shrine_spawn", unit.global_position)
	var mask := Mask.new()
	mask.mount(demon, false)
	active.mask = mask
	# A victim is scenery for this encounter, never a recruit or combat target.
	var victim := CharacterBody3D.new()
	victim.set_script(load("res://scripts/entities/human_unit.gd"))
	# The shrine root is rebuilt on every load, including a warm F10.
	var parent: Node3D = state.world_node._world_sites.shrine_models[active.id]
	victim.set_meta("roster_identity", "possessed")
	parent.add_child(victim)
	victim.setup({"pos": spots[2], "faction_id": -1, "original_faction_id": -1, "unit_name": "Possessed villager",
		"lineage": Data.Lineage.CRAG_BORN, "gender": Data.Gender.FEMALE, "role": Data.Role.FORAGER})
	victim.global_position = spots[2]
	victim._unregister_from_index()
	victim.collision_layer = 0
	victim.set_physics_process(false)
	victim._skinned_trial.update_action("WOUNDED", 0.3, 0.0, false, 0.0)
	active.victim = victim
	return true


func _spawn_wave(state: Node) -> bool:
	var terms: Dictionary = active["terms"]
	var center: Vector3 = terms["pos"]
	var layout = state.valley_layout
	var nav = state.valley_nav
	var danger: int = terms["danger"]
	var event: String = terms["event"]
	var wave := int(active["wave"]) + 1
	var region: String = terms["region"]
	var rng := Placement.seeded_rng(state.campaign_seed, "%s:%d:%d" % [active["id"], terms["site_rank"], wave])
	var count := 1 if event == "apex_hunt" else clampi(danger + (1 if event == "beast_onslaught" else 0), 2, 5)
	var enemies: Array = active["enemies"]
	var spawned := 0
	for i in range(count):
		var point := Vector3.INF
		var anchor: Vector3 = active["leader"].global_position
		# Find dry ground with a clear approach so waves cannot become trapped behind a barrier.
		for attempt in range(10):
			var trial := Placement.dry_point(nav, layout, center, 7.0, 17.0, rng)
			if trial != Vector3.INF and nav.can_traverse(trial, anchor) and enemies.all(func(enemy) -> bool:
					return not is_instance_valid(enemy) or enemy.global_position.distance_squared_to(trial) > 2.2 ** 2):
				point = trial
				break
		if point == Vector3.INF:
			continue
		var scale := 0.70 + float(danger) * 0.15
		var opponent: Node3D
		if event == "apex_hunt" or event == "beast_onslaught":
			var roster: Array = Placement.HABITATS[region]
			var species: String = Placement.APEXES[region][0] if event == "apex_hunt" else roster[i % roster.size()]
			opponent = state.world_node.spawn_shrine_animal(species, point)
			opponent.apply_ring_scale(scale)
			opponent.is_aggro = true
			opponent.flees_when_hit = false
			opponent.home_pos = center
		else:
			var caveman := event == "raid_waves" and wave % 2 == 1
			opponent = _make_raider(state, point, caveman, i, danger, scale)
		opponent.set_meta("shrine_opponent", true)
		opponent.set_meta("shrine_spawn", point)
		enemies.append(opponent)
		spawned += 1
	active["wave"] = wave
	return spawned > 0


func _make_raider(state: Node, pos: Vector3, cave: bool, index: int, danger: int, stat_scale: float, identity: String = "") -> Node3D:
	var raider := CharacterBody3D.new()
	raider.set_script(load("res://scripts/entities/human_unit.gd"))
	state.units_container.add_child(raider)
	var ranged := index % 3 == 2
	var resident: bool = active.get("id") == FirstCamp.ID
	var variant := ""
	if resident:
		variant = "broad" if index == 0 else camp.life.JOBS[index - 1][0]
		identity = "possessed_chief" if index == 0 else "possessed"
	if not identity.is_empty():
		raider.set_meta("roster_identity", identity)
	raider.setup({
		"faction_id": Placement.OPPONENT_FACTION, "original_faction_id": Placement.OPPONENT_FACTION, "pos": pos,
		"lineage": Data.Lineage.CAVEMAN if cave else Data.Lineage.CRAG_BORN,
		"body_variant": variant, "face_preset": "ochre_mask" if resident else "",
		"gender": Data.Gender.MALE if cave else (maxi(0, index - 1) % 2 if resident else index % 2), "role": Data.Role.WARRIOR,
		"warrior_class": Data.WarriorClass.JAVELINEER if ranged else (Data.WarriorClass.BRUTE if cave else Data.WarriorClass.SPEARMAN),
		"is_caveman": cave, "has_equipped_weapon": true, "weapon_tier": clampi(danger - 1, 0, 3),
		"unit_name": "Cave Raider" if cave else "Nomad Raider",
	})
	raider.base_hp_stat *= stat_scale
	raider.base_melee_stat *= stat_scale
	raider.base_ranged_stat *= stat_scale
	raider.recalculate_stats(true)
	raider.hp = raider.max_hp
	return raider


func tick(state: Node, delta: float) -> void:
	camp.tick(state, delta)
	regions.begin(state)
	if active.is_empty():
		return
	var leader: Node3D = active["leader"] if is_instance_valid(active["leader"]) else null
	var terms: Dictionary = active["terms"]
	var center: Vector3 = terms["pos"]
	if leader == null or leader != state.get_faction_leader(0) or leader.is_dead or leader.is_wounded \
			or leader.hp <= 0.0 or Vector2(leader.global_position.x - center.x, leader.global_position.z - center.z).length() > EVENT_RADIUS:
		_finish(state, false)
		return
	if terms.event == Infestation.EVENT:
		var demon = active.enemies[0]
		if not is_instance_valid(demon) or demon.is_dead or demon.is_wounded:
			_finish(state, is_instance_valid(demon))
			return
		if active.id != FirstCamp.ID:
			active.mask.advance(demon, delta, "", {})
		for unit in active.enemies:
			if is_instance_valid(unit) and not unit.is_dead:
				_leash_enemy(unit, center)
		return
	var living := 0
	for enemy in active["enemies"]:
		if is_instance_valid(enemy) and not enemy.is_dead and enemy.get("is_wounded") != true:
			living += 1
			_leash_enemy(enemy, center)
	var event: String = terms["event"]
	if event == "hold_the_ritual":
		active["remaining"] -= delta
		if float(active["remaining"]) <= 0.0:
			_finish(state, true)
		elif int(active["wave"]) < 3 and float(active["remaining"]) < (3 - int(active["wave"])) * 10.0:
			_spawn_wave(state)
	elif living == 0:
		if event != "raid_waves" or int(active["wave"]) >= (3 if int(terms["danger"]) >= 4 else 2):
			_finish(state, true)
		else:
			active["wave_delay"] += delta
			if float(active["wave_delay"]) >= 2.5:
				active["wave_delay"] = 0.0
				if not _spawn_wave(state):
					_finish(state, false)


func _leash_enemy(enemy: Node3D, center: Vector3) -> void:
	var offset := Vector2(enemy.global_position.x - center.x, enemy.global_position.z - center.z)
	if offset.length_squared() <= EVENT_RADIUS ** 2:
		return
	if "animal_type" in enemy:
		enemy._set_aggro_target(null)
	else:
		enemy._self_defense_target = null
	enemy.global_position = enemy.get_meta("shrine_spawn")
	enemy.velocity = Vector3.ZERO


## Takes the instance ID: Godot 4.8 refuses a freed leader as a typed argument to the deferred call.
func leader_fell(state: Node, leader_id: int) -> void:
	if not active.is_empty() and int(active.get("leader_id", 0)) == leader_id:
		_finish(state, false)


func _finish(state: Node, won: bool) -> void:
	if active.is_empty():
		return
	var id: String = active["id"]
	var terms: Dictionary = active["terms"]
	var enemies: Array = active["enemies"]
	var victim = active.get("victim")
	if is_instance_valid(victim):
		victim.get_parent().remove_child(victim)
		victim.queue_free()
	active.clear()
	for projectile in state.projectiles_container.get_children():
		if projectile.get_meta("shrine_shot", false) == true:
			state.projectiles_container.remove_child(projectile)
			projectile.queue_free()
	Arena._clear_references_to_opponents(state, enemies)
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.get_parent() != null:
			enemy.get_parent().remove_child(enemy)
			enemy.queue_free()
	if id == FirstCamp.ID:
		if won:
			camp.finish(state)
			regions.advance(state)
		else:
			camp.marker.text = "Tainted camp"
		return
	if not won:
		return
	if terms.event == Infestation.EVENT:
		infestation.conquer(state, id)
		state.world_node.shrine_fanfare(id, "victory", terms.region)
		if is_instance_valid(state.hud_controller):
			state.hud_controller.show_shrine_victory("Shrine liberated", "Villager freed · Local pressure ended")
		return
	var record: Dictionary = sites[id]
	record["clears"] = int(record["clears"]) + 1
	regions.advance(state)
	record["ready_at"] = day_clock(state) + DORMANT_DAYS if int(record["clears"]) < 3 else 0.0
	var gear: String = terms["gear"]
	if gear.is_empty():
		state.add_resource(0, terms["resource"], float(terms["amount"]))
	else:
		var stockpile: Dictionary = state.factions[0]["stockpile"]
		stockpile[gear] = int(stockpile.get(gear, 0)) + 1
		state.resources_changed.emit(0)
	state.world_node.shrine_fanfare(id, "victory", terms["region"])
	if is_instance_valid(state.hud_controller) and state.hud_controller.has_method("show_shrine_victory"):
		state.hud_controller.show_shrine_victory(str(terms["title"]), "+%d Tribal XP · %s" % [int(terms["xp"]), str(terms["reward_label"])])
	state.award_xp(0, float(terms["xp"]), "Shrine victory")
	state.push_log("%s complete. +%d Tribal XP · %s" % [terms["title"], terms["xp"], terms["reward_label"]], "success")
