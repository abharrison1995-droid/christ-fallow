extends SceneTree
## Rendered frame intervals and fixed-step simulation timings for seed 17394.

const Layout = preload("res://scripts/core/world_layout.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const VoiceTestTones = preload("res://scripts/tools/voice_test_tones.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const SEED := 17394
const CUSTOM_CAPS := ["custom-600", "custom-1500", "custom-3000"]
const SCENARIOS := ["opening", "settlement", "battle-on", "battle-off"]
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const TRAVEL_ROUTES := ["home_ridge_main", "home_badlands_main", "ridge_shore_rim"]
const TRAVEL_HITCH_MS := 50.0
## Travel frames slower than this print a breakdown: monitors, object counts and terrain commits.
const TRAVEL_DETAIL_MS := 40.0
## The routes do not join, so each new leg starts with a jump of several kilometres that play never makes. The
## chieftain waits at the start of each leg, unsampled, until terrain streaming and colony changes settle.
const TRAVEL_JOIN_FRAME_LIMIT := 900
const TRAVEL_MOUNTS := {"gallop": "DEER", "flight": "AZHDARCHID"}
const TRAVEL_FLIGHT_HEIGHT := 50.0
## Q6A: each side of the mounted battle has four Triceratops and six Deer or Boar riders among its 30.
const BATTLE_MOUNTS := ["TRICERATOPS", "DEER", "BOAR", "TRICERATOPS", "DEER", "BOAR", "TRICERATOPS", "DEER", "BOAR", "TRICERATOPS"]
const WORK_ROLES := [
	GameData.Role.FORAGER, GameData.Role.LUMBERJACK, GameData.Role.STONEKNAPPER,
	GameData.Role.BUILDER_CRAFTER, GameData.Role.FARMER, GameData.Role.HUNTER,
	GameData.Role.TRAINEE,
]

## Optional per-frame boundaries. Performance.TIME_PHYSICS_PROCESS is a rolling
## monitor, so it can report physics time on a frame with zero physics ticks.
class HitchTrace extends RefCounted:
	var added := PackedStringArray()
	var process_us := 0
	var draw_us := 0
	var pipelines := {}
	var previous := {}
	var lines: Array[String] = []

	func start(tree: SceneTree) -> void:
		tree.node_added.connect(note)
		tree.process_frame.connect(_process_start)
		RenderingServer.frame_pre_draw.connect(_draw_start)
		for key in ClassDB.class_get_integer_constant_list("RenderingServer"):
			if "PIPELINE_COMPILATIONS" in key:
				pipelines[key.trim_prefix("RENDERING_INFO_PIPELINE_COMPILATIONS_")] = ClassDB.class_get_integer_constant("RenderingServer", key)
		_snapshot()

	func note(node: Node) -> void:
		if node is MeshInstance3D and node.mesh != null:
			var kind: String = node.mesh.get_class()
			if node.name == "Base_Structure" and node.get_parent().name == "Stage_Intact":
				kind = node.get_parent().get_parent().scene_file_path.get_file()
			elif kind == "ArrayMesh" and node.name != "BloodSpurt":
				return
			added.append("%s/%s" % [node.name, kind])
		elif node is Sprite3D or node is Label3D:
			added.append(node.name)

	func _process_start() -> void:
		process_us = Time.get_ticks_usec()

	func _draw_start() -> void:
		draw_us = Time.get_ticks_usec()

	func _snapshot() -> String:
		var changes := PackedStringArray()
		for key in pipelines:
			var count := int(RenderingServer.get_rendering_info(pipelines[key]))
			if count != previous.get(key, count):
				changes.append("%s=%d" % [key, count - previous[key]])
			previous[key] = count
		return ",".join(changes)

	func sample(index: int, last: int, now: int, ticks: int, swing: int, hits: int) -> void:
		var changes := _snapshot()
		if now - last < 16667 and changes.is_empty() and not added.has("BloodPool/CylinderMesh") and not added.has("WoundIndicator"):
			added.clear()
			return
		lines.append("HITCH frame=%d wall=%.2f pre_process=%.2f process=%.2f draw=%.2f ticks=%d swing=%d hits=%d pipelines=%s added=%s" % [
			index, (now - last) / 1000.0, (process_us - last) / 1000.0, (draw_us - process_us) / 1000.0,
			(now - draw_us) / 1000.0, ticks, swing, hits, changes, ",".join(added)])
		added.clear()

	func finish(tree: SceneTree) -> void:
		tree.node_added.disconnect(note)
		tree.process_frame.disconnect(_process_start)
		RenderingServer.frame_pre_draw.disconnect(_draw_start)
		print("HITCH MONITORS ", pipelines.keys())
		for line in lines:
			print(line)


class TickSampler extends Node:
	var began: int
	var samples: Array[float] = []

	func begin() -> void:
		began = Time.get_ticks_usec()

	func _physics_process(_delta: float) -> void:
		samples.append((Time.get_ticks_usec() - began) / 1000.0)


class EngineBreakdown extends EngineProfiler:
	const PROFILER_NAME := "campaign_frame_breakdown"

	var results: Dictionary = {}
	var sampler: TickSampler
	var starting_frame: int
	var rendered: bool
	var _scene_samples := 0
	var _draw_started := 0
	var _draw_time := 0.0

	func start(tick_sampler: TickSampler, draws: bool) -> void:
		sampler = tick_sampler
		rendered = draws
		starting_frame = Engine.get_process_frames()
		if rendered:
			RenderingServer.frame_pre_draw.connect(_before_draw)
			RenderingServer.frame_post_draw.connect(_after_draw)
		EngineDebugger.register_profiler(PROFILER_NAME, self)
		EngineDebugger.profiler_enable(PROFILER_NAME, true)

	func stop() -> void:
		EngineDebugger.unregister_profiler(PROFILER_NAME)
		if rendered:
			RenderingServer.frame_pre_draw.disconnect(_before_draw)
			RenderingServer.frame_post_draw.disconnect(_after_draw)

	func _before_draw() -> void:
		_draw_started = Time.get_ticks_usec()

	func _after_draw() -> void:
		_draw_time = (Time.get_ticks_usec() - _draw_started) / 1000.0

	func _record(label: String, value: float) -> void:
		if not results.has(label):
			results[label] = []
		results[label].append(value)

	func _tick(frame_time: float, process_time: float, physics_time: float, _physics_frame_time: float) -> void:
		var sample_end := sampler.samples.size()
		if Engine.get_process_frames() > starting_frame:
			var scene_total := 0.0
			for i in range(_scene_samples, sample_end):
				scene_total += sampler.samples[i]
			var tick_count := sample_end - _scene_samples
			_record("physics ticks per frame", tick_count)
			_record("main iteration ms", frame_time * 1000.0)
			_record("scene physics per frame ms", scene_total)
			_record("process including rendering ms", process_time * 1000.0)
			_record("pre-process outside scene samples ms", (frame_time - process_time) * 1000.0 - scene_total)
			if tick_count == 1:
				_record("one-tick physics outside scene sample ms", physics_time * 1000.0 - scene_total)
			if rendered:
				_record("draw signal interval ms", _draw_time)
				_record("process outside draw signals ms", process_time * 1000.0 - _draw_time)
		_scene_samples = sample_end


var _state: Node
var _voice_mode := ""
var _battle_fighters: Array[Node] = []
var _travel: Dictionary = {}
var _band_crossing: Dictionary = {}
## GameState signals and distant colony changes since the last sampled travel frame.
var _frame_events: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _option(key: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.get_slice("=", 1)
	return fallback


func _setup_settlement(camp: Vector3) -> void:
	var faction: Node = _state.faction_controllers[0]
	var buildings := [
		"CAMPFIRE", "STORAGE_PIT", "FORAGER_LODGE", "BARRACKS", "CRAFTING_PIT",
		"CROP_FIELD", "CROP_FIELD", "CROP_FIELD", "CROP_FIELD", "CROP_FIELD",
		"SLEEPING_HUT", "SLEEPING_HUT", "SLEEPING_HUT", "SLEEPING_HUT",
	]
	for i in range(buildings.size()):
		var angle := TAU * i / buildings.size()
		faction.spawn_building(buildings[i], camp + Vector3(cos(angle), 0, sin(angle)) * 15.0, angle, true)
	for i in range(4):
		faction.spawn_building("PALISADE_WALL", camp + Vector3(25.0, 0, (i - 1.5) * 6.0), 0.0, false)
	_state.factions[0]["is_founded"] = true
	for i in range(105):
		var role: int = WORK_ROLES[i % WORK_ROLES.size()]
		var pos := camp + Vector3((i % 11 - 5) * 2.0, 0.1, (i / 11 - 4) * 2.0)
		faction.spawn_colonist(pos, i % 6, i % 2, role)


func _setup_battle(camp: Vector3) -> void:
	_state.factions[0]["is_founded"] = true
	# Keep the passive player leader clear so defeat cannot end the fight mid-sample.
	var leader: Node = _state.get_faction_leader(0)
	leader.global_position = _state.ground_for_overhaul(camp + Vector3(0.0, 0.0, -90.0))
	_state.spatial_index.update_unit(leader)
	for fid in range(4):
		var faction: Node = _state.faction_controllers[fid]
		var lineage: int = _state.get_faction_leader(fid).lineage
		var basis := Basis(Vector3.UP, TAU * fid / 4)
		for i in range(32):
			var grid := Vector3((i % 8 - 3.5) * 2.2, 0.1, 9.0 + (i / 8) * 2.2)
			var warrior: Node = faction.spawn_colonist(camp + basis * grid, lineage, i % 2, GameData.Role.WARRIOR)
			warrior.set_role_and_class(GameData.Role.WARRIOR, i % 5)
			if fid != 0:
				warrior.is_raiding = true
				warrior.raid_target_pos = camp
		for other in range(fid):
			_state.set_diplomatic_state(fid, other, GameData.DiplomaticState.AT_WAR)
	_state.combat_command_system.issue_player_order(GameData.SquadOrder.GUARD_BASE)


## W30 travel: the chieftain moves along authored roads across region boundaries under the campaign camera.
func _setup_travel() -> void:
	var source: Resource = _state.valley_layout.source
	var legs: Array[PackedVector2Array] = []
	for route_id in TRAVEL_ROUTES:
		legs.append(source.item_by_id(source.routes, route_id)["line"])
	var mode := _option("--travel-mode", "foot")
	var speed := float(_option("--travel-speed", "12"))
	if mode != "foot":
		speed = _mount_for_travel(mode)
	_travel = {"mode": mode,"legs": legs, "leg": 0, "meters": 0.0, "start": 0.0, "speed": speed, "regions": PackedStringArray(),
		"settling": true, "join_frames": 0, "join_max": 0.0}
	var line: PackedVector2Array = legs[0]
	# Begin shortly before the first region change so the sample crosses it early.
	var home: String = source.region_at(line[0])
	var meters := 0.0
	while meters < World.line_length(line) and source.region_at(World.point_at_distance(line, meters)) == home:
		meters += 10.0
	_travel["meters"] = maxf(0.0, meters - 160.0)
	_travel["start"] = _travel["meters"]
	_advance_travel(0.0)
	if _option("--travel-pov", "third") == "first":
		_state.player_controller.set_first_person(true)
		_travel["first_person"] = true


## Seat the chieftain and hold the ride keys, so the mount animates as it does in play. Returns the travel speed.
func _mount_for_travel(mode: String) -> float:
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var pc: Node = _state.player_controller
	_state.factions[0]["level"] = 14
	var animal: CharacterBody3D = _state.world_node._spawn_animal(TRAVEL_MOUNTS[mode], leader.global_position)
	animal.domesticate(0, leader.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	pc._mount_livestock(animal, true)
	_hold(KEY_W)
	if mode == "gallop":
		_hold(KEY_SHIFT)
		return load("res://scripts/entities/mounted_combat.gd").gallop_speed(leader, animal)
	animal.flight.take_off(animal, leader)
	animal.flight.phase = animal.flight.Phase.CRUISE
	animal.flight.speed = Farming.FLIGHT_SPEED
	return Farming.FLIGHT_SPEED


## Pick a walkable stretch that crosses both streaming thresholds during one sample window.
func _prepare_band_crossing() -> bool:
	var bands: Dictionary = _state.wild_bands
	if bands.size() != 48:
		push_error("Wild Bands benchmark requires all 48 records, found %d." % bands.size())
		return false
	var nav: RefCounted = _state.valley_nav
	var closest := INF
	for a: Dictionary in bands.values():
		for b: Dictionary in bands.values():
			if a["id"] == b["id"]:
				continue
			var origin: Vector3 = a["home"]
			var destination: Vector3 = b["home"]
			var offset := destination - origin
			offset.y = 0.0
			var length := offset.length()
			var toward := offset.normalized()
			var incoming := length - WildBands.LOAD_RADIUS
			var outgoing := WildBands.UNLOAD_RADIUS
			var score := absf(incoming - outgoing) + absf(destination.y - origin.y) * 0.5
			if score >= closest:
				continue
			var start: Vector3 = nav.ground(origin + toward * (minf(incoming, outgoing) - 10.0))
			var end: Vector3 = nav.ground(origin + toward * (maxf(incoming, outgoing) + 12.0))
			var warm: Vector3 = nav.ground(origin + toward * (WildBands.LOAD_RADIUS - 12.0))
			if not nav.can_traverse(start, end) or warm.distance_to(origin) >= WildBands.LOAD_RADIUS \
					or start.distance_to(origin) >= WildBands.UNLOAD_RADIUS or start.distance_to(destination) < WildBands.LOAD_RADIUS + 5.0 \
					or end.distance_to(origin) < WildBands.UNLOAD_RADIUS + 6.0 or end.distance_to(destination) >= WildBands.LOAD_RADIUS:
				continue
			closest = score
			_band_crossing = {"first": a, "second": b, "start": start, "end": end, "warm": warm, "toward": toward}
	if _band_crossing.is_empty():
		push_error("Could not find a walkable Wild Bands streaming crossing.")
		return false
	var pc: Node = _state.player_controller
	var toward: Vector3 = _band_crossing["toward"]
	pc.cam_yaw = rad_to_deg(atan2(-toward.x, -toward.z))
	_place_band_crossing_point(_band_crossing["warm"])
	for frame in 900:
		await process_frame
		if _live_band_members(_band_crossing["first"]) > 0 and _state.world_node.landing_ready(_band_crossing["warm"]):
			break
	_place_band_crossing_point(_band_crossing["start"])
	for frame in 900:
		await process_frame
		if _state.world_node.landing_ready(_band_crossing["start"]):
			break
	return true


func _place_band_crossing_point(point: Vector3) -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	Harness.place_unit(_state, leader, point)
	var toward: Vector3 = _band_crossing["toward"]
	leader.rotation.y = atan2(-toward.x, -toward.z)


func _live_band_members(band: Dictionary) -> int:
	var count := 0
	for member: Dictionary in band["members"]:
		if _state.wild_band_units.has(int(member["unit_id"])):
			count += 1
	return count


func _hold(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)


func _advance_travel(seconds: float) -> void:
	var legs: Array = _travel["legs"]
	var line: PackedVector2Array = legs[_travel["leg"]]
	var meters := float(_travel["meters"]) + float(_travel["speed"]) * minf(seconds, 0.1)
	if meters >= World.line_length(line) and int(_travel["leg"]) + 1 == legs.size():
		# The route is complete; sampling stops so every run covers the same roads.
		meters = World.line_length(line)
		_travel["done"] = true
	if meters > World.line_length(line) and int(_travel["leg"]) + 1 < legs.size():
		_travel["leg"] = int(_travel["leg"]) + 1
		_travel["settling"] = true
		_travel["join_frames"] = 0
		_travel["join_max"] = 0.0
		_travel["start"] = float(_travel["start"]) - meters
		meters = 0.0
		line = legs[_travel["leg"]]
	_travel["meters"] = meters
	var point := World.point_at_distance(line, meters)
	var ahead := World.point_at_distance(line, meters + 6.0) - point
	var leader: Node3D = _state.get_faction_leader(0)
	var pc: Node = _state.player_controller
	leader.global_position = _state.ground_for_overhaul(Vector3(point.x, 0.0, point.y)) + Vector3.UP * 0.04
	if _travel["mode"] == "foot":
		leader.velocity = Vector3.ZERO
	else:
		# Every frame rides at full stamina. The mount must not stop, land or lose its rider mid-route.
		var animal: CharacterBody3D = pc._mounted_animal
		animal.mount_stamina = 1.0
		if _travel["mode"] == "flight":
			animal.flight_stamina = 1.0
			leader.global_position.y += TRAVEL_FLIGHT_HEIGHT
			animal.flight.heading = atan2(-ahead.x, -ahead.y)
	_state.spatial_index.update_unit(leader)
	if ahead.length_squared() > 0.01:
		pc.cam_yaw = rad_to_deg(atan2(-ahead.x, -ahead.y))
		# The chieftain is placed each frame rather than walked, so face the road as the controller would.
		leader.rotation.y = atan2(-ahead.x, -ahead.y)
	var region: String = _state.valley_layout.source.region_at(point)
	var seen: PackedStringArray = _travel["regions"]
	if seen.is_empty() or seen[-1] != region:
		seen.append(region)
		_travel["regions"] = seen


func _travel_still_rides() -> bool:
	var pc: Node = _state.player_controller
	var leader: Node = _state.get_faction_leader(0)
	if _travel["mode"] != "foot" and (not is_instance_valid(pc._mounted_animal) or leader._mounted != true
			or leader.airborne != (_travel["mode"] == "flight")):
		return false
	return pc.is_first_person == (_travel.get("first_person") == true)


func _counts() -> Array:
	return [
		_state.units_container.get_child_count(), _state.buildings_container.get_child_count(),
		_state.wildlife_container.get_child_count(), _state.resources_container.get_child_count(),
	]


func _setup_battle_30(center: Vector3) -> bool:
	_state.factions[0]["is_founded"] = true
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	var leader: Node3D = _state.get_faction_leader(0)
	leader.global_position = _state.ground_for_overhaul(center + Vector3.BACK * 11.0)
	_state.spatial_index.update_unit(leader)
	_battle_fighters.clear()
	var classes := [GameData.WarriorClass.SPEARMAN, GameData.WarriorClass.BRUTE, GameData.WarriorClass.KNIFE_RAIDER]
	for fid in [0, 1]:
		for i in range(30):
			var side := 1.0 if fid == 0 else -1.0
			var point := center + Vector3((i % 10 - 4.5) * 1.25, 0.0, side * (1.7 + floorf(i / 10.0) * 1.25))
			var fighter: Node = _state.faction_controllers[fid].spawn_colonist(
				point, GameData.Lineage.CRAG_BORN if fid == 0 else GameData.Lineage.FEN_TIDAL,
				i % 2, GameData.Role.WARRIOR)
			fighter.set_role_and_class(GameData.Role.WARRIOR, classes[i % classes.size()])
			fighter.melee_rank = 1 + i % 5
			fighter.recalculate_stats(true)
			fighter.squad_order = GameData.SquadOrder.CHARGE
			fighter.is_raiding = fid == 1
			fighter.raid_target_pos = center
			_battle_fighters.append(fighter)
			if "--mounted" in OS.get_cmdline_user_args() and i < BATTLE_MOUNTS.size():
				_saddle_fighter(fighter, BATTLE_MOUNTS[i], center + Vector3((i - 4.5) * 3.0, 0.0, side * 10.0))
	var raid_start: Vector3 = _state.ground_for_overhaul(center + Vector3.FORWARD * 4.0)
	# The raid stays live independently of its distant home colony.
	var group_id: int = _state.travelling_groups.launch_group(
		_state, "raid", 1, _battle_fighters.slice(30), raid_start, center, 0)
	return group_id >= 0


## A campaign builds the large-mount route layer once, on a worker, when its first large mount is ridden.
func _build_large_layer() -> bool:
	var nav: RefCounted = _state.get_overhaul_navigation()
	var began := Time.get_ticks_msec()
	while not nav.agent(true).is_large_layer():
		if Time.get_ticks_msec() - began > 120000:
			return false
		await process_frame
	print("LARGE LAYER built in %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	return true


## A drilled rider behind the foot line. Both sides charge, so riders run through the melee and wheel.
func _saddle_fighter(fighter: CharacterBody3D, species: String, point: Vector3) -> void:
	var riding: Script = load("res://scripts/entities/ground_riding.gd")
	_state.factions[fighter.faction_id]["level"] = 12
	fighter.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	fighter.melee_rank = maxi(3, fighter.melee_rank)
	fighter.recalculate_stats(true)
	fighter.global_position = _state.ground_for_overhaul(point)
	fighter.rotation.y = 0.0 if fighter.faction_id == 0 else PI
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, fighter.global_position)
	animal.domesticate(fighter.faction_id, fighter.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	riding.link(fighter, animal)
	fighter.riding_drill = Farming.RIDING_DRILL_TIME
	riding.mount(fighter, animal)
	fighter.squad_order = GameData.SquadOrder.CHARGE


func _battle_30_snapshot(label: String) -> bool:
	var standing := [0, 0]
	var swings := [0, 0]
	var defenders := [0, 0]
	var riders := [0, 0]
	for fighter in _battle_fighters:
		if not is_instance_valid(fighter) or fighter.is_dead or fighter.is_wounded:
			continue
		var fid: int = fighter.faction_id
		standing[fid] += 1
		swings[fid] += int(fighter._npc_melee_swing != null)
		defenders[fid] += int(fighter._npc_guard_remaining > 0.0)
		riders[fid] += int(fighter._mounted == true)
	print("BATTLE 30 %s standing=%s active contact swings=%s guards=%s riders=%s" % [label, standing, swings, defenders, riders])
	if "--mounted" in OS.get_cmdline_user_args() and label != "after samples" and mini(riders[0], riders[1]) < BATTLE_MOUNTS.size() - 2:
		push_error("The mounted battle must sample with its riders in the saddle.")
		return false
	return mini(standing[0], standing[1]) > 0 and swings[0] + swings[1] > 0


func _report_settlement(start_stock: Dictionary) -> void:
	var targets := {}
	var hauling := 0
	var largest_group := 0
	for worker in _state.get_faction_units(0, true):
		hauling += int(worker._carry_amount > 0.0)
		var target: Node = worker._target_node
		if is_instance_valid(target):
			targets[target] = int(targets.get(target, 0)) + 1
			largest_group = maxi(largest_group, targets[target])
	var stock: Dictionary = _state.factions[0]["resources"]
	print("SETTLEMENT hauling=%d largest shared gather target=%d stock delta food/wood/flint/stone=%s" % [
		hauling, largest_group, [stock["food"] - start_stock["food"], stock["wood"] - start_stock["wood"],
			stock["flint"] - start_stock["flint"], stock["stone"] - start_stock["stone"]],
	])


func _percentile(sorted: Array, fraction: float) -> float:
	return sorted[ceili(sorted.size() * fraction) - 1]


func _summarize(label: String, values: Array) -> void:
	var sorted := values.duplicate()
	sorted.sort()
	var middle := sorted.size() / 2
	var median: float = sorted[middle] if sorted.size() % 2 else (sorted[middle - 1] + sorted[middle]) / 2.0
	print("%s median=%.3f p95=%.3f p99=%.3f max=%.3f" % [
		label, median, _percentile(sorted, 0.95), _percentile(sorted, 0.99), sorted[-1],
	])


func _measure(scenario: String, frames: int, fixed: bool, sampler: TickSampler) -> bool:
	var viewport := root.get_viewport_rid()
	var elapsed: Array[float] = []
	var physics: Array[float] = []
	var process: Array[float] = []
	var gpu: Array[float] = []
	var render_cpu: Array[float] = []
	var draw_calls: Array[int] = []
	var visible_draws: Array[int] = []
	var shadow_draws: Array[int] = []
	var visible_primitives: Array[int] = []
	var shadow_primitives: Array[int] = []
	var ticks: Array[int] = []
	var start_counts := _counts()
	var start_stock: Dictionary = _state.factions[0]["resources"].duplicate() if scenario == "settlement" else {}
	sampler.samples.clear()
	var breakdown: EngineBreakdown
	if "--engine-breakdown" in OS.get_cmdline_user_args():
		breakdown = EngineBreakdown.new()
		breakdown.start(sampler, not fixed)
	var trace: HitchTrace
	if not fixed and "--trace-hitches" in OS.get_cmdline_user_args() and (scenario in CUSTOM_CAPS or scenario == "chieftain-melee"):
		trace = HitchTrace.new()
		trace.start(self)
	var last_tick := Engine.get_physics_frames()
	var last_time := Time.get_ticks_usec()
	var first_tick := last_tick
	var first_time := last_time
	var terrain: Node = _state.world_node.get("_terrain") if not _travel.is_empty() else null
	var last_objects := [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
	var last_terrain: Dictionary = terrain.metrics() if terrain != null else {}
	var last_colonies := ""
	if not _travel.is_empty():
		for info: Dictionary in _state.get_signal_list():
			var signal_name: String = info["name"]
			if signal_name == "time_changed":
				continue
			if signal_name == "notification_pushed":
				_state.notification_pushed.connect(func(message: String, _severity: String) -> void:
					_frame_events.append("notification:" + message.left(40)))
				continue
			var note := func() -> void: _frame_events.append(signal_name)
			var argc := (info["args"] as Array).size()
			_state.connect(signal_name, note.unbind(argc) if argc > 0 else note)
	var sample_index := -1
	while sample_index + 1 < frames:
		sample_index += 1
		if fixed:
			await physics_frame
		else:
			await RenderingServer.frame_post_draw
		if not _state.game_active or _state.is_paused or _state.campaign_finished:
			if breakdown != null:
				breakdown.stop()
			if trace != null:
				trace.finish(self)
			push_error("Campaign paused or ended while sampling %s." % scenario)
			return false
		var now := Time.get_ticks_usec()
		var tick := Engine.get_physics_frames()
		if _travel.get("settling") == true:
			var join_ms := (now - last_time) / 1000.0
			_travel["join_frames"] = int(_travel["join_frames"]) + 1
			_travel["join_max"] = maxf(float(_travel["join_max"]), join_ms)
			var colony_busy: bool = (not (_state.colony_simulation.get("_releasing") as Dictionary).is_empty()
				or not (_state.colony_simulation.get("_capturing") as Dictionary).is_empty())
			var settled: bool = (terrain == null or terrain.pending() == 0) and not colony_busy
			if settled or int(_travel["join_frames"]) >= TRAVEL_JOIN_FRAME_LIMIT:
				print("TRAVEL JOIN leg=%d frames=%d max=%.1f ms settled=%s" % [
					int(_travel["leg"]), int(_travel["join_frames"]), float(_travel["join_max"]), settled])
				_travel["settling"] = false
			last_tick = tick
			last_time = now
			_frame_events.clear()
			if terrain != null:
				last_terrain = terrain.metrics()
			last_objects = [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
			sample_index -= 1
			continue
		if not _travel.is_empty():
			if (now - last_time) / 1000.0 > TRAVEL_HITCH_MS:
				var at: Vector3 = _state.get_faction_leader(0).global_position
				print("TRAVEL HITCH frame=%d wall=%.1f ms at=(%.0f, %.0f) region=%s leg=%d process_frame=%d physics_ticks=%d" % [
					elapsed.size(), (now - last_time) / 1000.0, at.x, at.z,
					_state.valley_layout.source.region_at(Vector2(at.x, at.z)), int(_travel["leg"]), Engine.get_process_frames(),
					tick - last_tick])
			var objects := [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
			var terrain_now: Dictionary = terrain.metrics() if terrain != null else {}
			var colony_sim: RefCounted = _state.colony_simulation
			var colonies := "simplified=%s releasing=%s capturing=%s" % [colony_sim.colonies.keys(),
				(colony_sim.get("_releasing") as Dictionary).keys(), (colony_sim.get("_capturing") as Dictionary).keys()]
			if colonies != last_colonies:
				_frame_events.append(colonies)
				last_colonies = colonies
			if (now - last_time) / 1000.0 > TRAVEL_DETAIL_MS:
				print("TRAVEL FRAME frame=%d wall=%.1f process=%.1f physics=%.1f gpu=%.1f render_cpu=%.1f ticks=%d objects=%+d nodes=%+d resources=%+d terrain_meshes=%+d terrain_colliders=%+d collider_commit_max_us=%d mesh_commit_max_us=%d stream_max_us=%d collision_stream_us=%d lod_us=%d retire_us=%d dispatch_us=%d units=%d at=(%.0f, %.0f) region=%s events=%s" % [
					elapsed.size(), (now - last_time) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
					Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
					RenderingServer.viewport_get_measured_render_time_gpu(viewport),
					RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu(),
					tick - last_tick, int(objects[0] - last_objects[0]), int(objects[1] - last_objects[1]), int(objects[2] - last_objects[2]),
					int(terrain_now.get("mesh_commits", 0)) - int(last_terrain.get("mesh_commits", 0)),
					int(terrain_now.get("collision_commits", 0)) - int(last_terrain.get("collision_commits", 0)),
					int(terrain_now.get("collision_commit_usec_max", 0)), int(terrain_now.get("mesh_commit_usec_max", 0)),
					int(terrain_now.get("stream_usec_max", 0)), int(terrain_now.get("collision_stream_usec_max", 0)),
					int(terrain_now.get("lod_usec_max", 0)), int(terrain_now.get("retire_usec_max", 0)),
					int(terrain_now.get("dispatch_usec_max", 0)), _state.units_container.get_child_count(),
					_state.get_faction_leader(0).global_position.x, _state.get_faction_leader(0).global_position.z,
					_state.valley_layout.source.region_at(Vector2(_state.get_faction_leader(0).global_position.x, _state.get_faction_leader(0).global_position.z)),
					",".join(_frame_events)])
			elif not _frame_events.is_empty():
				print("TRAVEL EVENT frame=%d wall=%.1f %s" % [elapsed.size(), (now - last_time) / 1000.0, ",".join(_frame_events)])
			_frame_events.clear()
			if terrain != null:
				# Per-frame maxima for the next breakdown; the streamer only ever raises them.
				var raw: Dictionary = terrain.get("_metrics")
				for key in ["collision_commit_usec_max", "mesh_commit_usec_max", "stream_usec_max", "lod_usec_max",
						"retire_usec_max", "dispatch_usec_max", "collision_stream_usec_max"]:
					raw[key] = 0
			last_objects = objects
			last_terrain = terrain_now
			if not _travel_still_rides():
				push_error("The chieftain left the saddle, the air or the view being measured.")
				return false
			_advance_travel((now - last_time) / 1000000.0)
		if scenario == "wild-bands":
			var start: Vector3 = _band_crossing["start"]
			var end: Vector3 = _band_crossing["end"]
			_place_band_crossing_point(start.lerp(end, minf(float(sample_index + 1) / maxf(1.0, frames - 12.0), 1.0)))
		if trace != null:
			var solid: Variant = _state.player_controller._chieftain_combat.solid if scenario == "chieftain-melee" else null
			var hits: int = solid.hit_count if solid != null else 0
			trace.sample(sample_index + 1, last_time, now, tick - last_tick, _swing_tick, hits)
		elapsed.append((now - last_time) / 1000.0)
		if _travel.get("done") == true:
			frames = sample_index + 1
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		ticks.append(tick - last_tick)
		last_tick = tick
		last_time = now
		if not fixed:
			process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
			draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			visible_draws.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			shadow_draws.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			visible_primitives.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			shadow_primitives.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		if sample_index + 1 == frames:
			break
	if trace != null:
		trace.finish(self)
	print("SCENARIO %s seed=%d layout=%s fixed=%s frames=%d window=%s viewport=%s counts(units/buildings/wildlife/resources)=%s -> %s" % [
		scenario, SEED, _state.valley_layout.id, fixed, frames, root.size, root.get_visible_rect().size, start_counts, _counts(),
	])
	_summarize("physics monitor ms", physics)
	if not sampler.samples.is_empty():
		_summarize("scene physics tick ms", sampler.samples)
	if breakdown != null:
		breakdown.stop()
		if breakdown.results.is_empty():
			push_error("Engine breakdown did not collect a complete iteration.")
			return false
		for label in breakdown.results:
			var samples: Array = breakdown.results[label]
			_summarize("ENGINE BREAKDOWN %s (n=%d)" % [label, samples.size()], samples)
	if scenario == "settlement":
		_report_settlement(start_stock)
	if fixed:
		return true
	_summarize("wall frame ms", elapsed)
	_summarize("process monitor ms", process)
	_summarize("viewport GPU ms", gpu)
	_summarize("render CPU ms", render_cpu)
	_summarize("draw calls", draw_calls)
	_summarize("visible draw calls", visible_draws)
	_summarize("shadow draw calls", shadow_draws)
	_summarize("visible primitives", visible_primitives)
	_summarize("shadow primitives", shadow_primitives)
	var over_budget := 0
	for sample in elapsed:
		if sample > 16.7:
			over_budget += 1
	print("budget over 16.7 ms: %d/%d" % [over_budget, frames])
	if scenario == "wild-bands":
		_band_crossing["over_budget"] = over_budget
	# Below 60 / max_physics_steps_per_frame fps the simulation falls behind the wall clock.
	var sim_ticks := last_tick - first_tick
	var wall_sec := (last_time - first_time) / 1000000.0
	print("SIM RATE ticks=%d wall=%.2f s speed=%.3f max_physics_steps=%d" % [
		sim_ticks, wall_sec, sim_ticks / maxf(wall_sec * Engine.physics_ticks_per_second, 0.001),
		Engine.max_physics_steps_per_frame])
	if scenario == "travel":
		print("TRAVEL mode=%s speed=%.1f m/s pov=%s" % [_travel["mode"], float(_travel["speed"]), _option("--travel-pov", "third")])
		var hitches := elapsed.filter(func(sample: float) -> bool: return sample > TRAVEL_HITCH_MS).size()
		print("TRAVEL distance=%.1f m regions=%s hitches over %.0f ms=%d" % [
			float(_travel["meters"]) - float(_travel["start"]), ",".join(_travel["regions"]), TRAVEL_HITCH_MS, hitches])
	var sorted := elapsed.duplicate()
	sorted.sort()
	var threshold := _percentile(sorted, 0.95)
	var spikes: Array[String] = []
	for i in range(frames):
		if elapsed[i] >= threshold:
			spikes.append("%d:%.1f/%.1f/%.1f/%.1f/%d" % [i + 1, elapsed[i], gpu[i], render_cpu[i], physics[i], ticks[i]])
	print("p95+ frames (index:wall/GPU/render CPU/physics/ticks) %s" % " ".join(spikes))
	return true


# The cap battles spectate. This separate lane keeps the live player,
# first-person hands and collision sweeps active at the same time.
var _opponent: CharacterBody3D
var _lane: Vector3
var _swing_tick := 0


func _start_melee() -> void:
	var player: Node = _state.player_controller
	var leader: CharacterBody3D = player.leader_unit
	_state.colony_simulation.auto_hysteresis = false
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	_lane = _state.ground_for_overhaul(_state.valley_layout.camp_position(0) + Vector3(4.5, 0, 5))
	Harness.place_unit(_state, leader, _lane)
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "NONE"})
	leader.rotation.y = 0.0
	player.cam_yaw = 0.0
	player.fp_pitch = 0.0
	player.set_first_person(true)
	player._update_camera(0.0)
	_opponent = _state.faction_controllers[1].spawn_colonist(_lane + Vector3.FORWARD * 1.41, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	for other in _state.spatial_index.query_units_in_radius(_lane, 50.0):
		if other != leader:
			other.set_physics_process(false)
			if other != _opponent and other.global_position.distance_to(_lane) < 12.0:
				Harness.place_unit(_state, other, _lane + Vector3(16, 0, 0))
	_opponent.equip_loadout("UNARMED", "NONE", {"equipped_offhand_id": "NONE"})
	_opponent.rotation.y = PI
	Harness.steady_reaction_target(_opponent, 3000.0)
	physics_frame.connect(_melee_tick)


func _hold_spear(down: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.position = root.get_visible_rect().get_center()
	button.pressed = down
	root.push_input(button, true)


func _melee_tick() -> void:
	if not is_instance_valid(_opponent):
		return
	var phase := _swing_tick % 58
	_swing_tick += 1
	if phase == 0:
		Harness.place_unit(_state, _opponent, _lane + Vector3.FORWARD * 1.41)
		_hold_spear(true)
	elif phase in [6, 24, 25]:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(55, 0) if phase == 6 else Vector2(-103, 12)
		motion.position = root.get_visible_rect().get_center()
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		root.push_input(motion, true)
	elif phase == 46:
		_hold_spear(false)


func _run() -> void:
	var selection := _option("--scenario", "opening")
	var frames := int(_option("--samples", "180"))
	var warmup := int(_option("--warmup", "45"))
	var fixed := "--fixed-step" in OS.get_cmdline_user_args()
	if "--engine-breakdown" in OS.get_cmdline_user_args() and not EngineDebugger.is_active():
		push_error("Use --debug to collect --engine-breakdown.")
		quit(1)
		return
	var diagnostic := _option("--diagnostic", "")
	# Trial option: limits how many physics ticks one rendered frame may run.
	var max_steps := int(_option("--max-physics-steps", "0"))
	if max_steps > 0:
		Engine.max_physics_steps_per_frame = max_steps
	_voice_mode = _option("--battle-voices", "")
	var scenarios := [selection]
	if selection == "custom-caps":
		scenarios = CUSTOM_CAPS
	elif selection == "all":
		scenarios = SCENARIOS
	elif selection == "battle":
		scenarios = ["battle-on", "battle-off"]
	if _option("--travel-mode", "foot") not in ["foot", "gallop", "flight"] or _option("--travel-pov", "third") not in ["third", "first"]:
		push_error("Use --travel-mode=foot, gallop or flight and --travel-pov=third or first.")
		quit(1)
		return
	if (selection not in ["all", "battle", "battle-30", "travel", "wild-bands", "chieftain-melee"] and selection not in SCENARIOS
			and selection != "custom-caps" and selection not in CUSTOM_CAPS) or frames < 1 or warmup < 1 or (not fixed and DisplayServer.get_name() == "headless"):
		push_error("Use a valid scenario and sample counts. Wall-frame mode requires a display.")
		quit(1)
		return
	_state = root.get_node("GameState")
	if not _voice_mode.is_empty() and not _prepare_voice_benchmark():
		quit(1)
		return
	for scenario in scenarios:
		if not await _run_scenario(scenario, frames, warmup, fixed, diagnostic):
			quit(1)
			return
	print("CAMPAIGN FRAME BENCHMARK COMPLETE")
	quit()


func _prepare_voice_benchmark() -> bool:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA for the voice benchmark.")
		return false
	var sound := root.get_node("SoundManager")
	if _voice_mode == "control":
		sound._sfx_streams["voice_hit"] = null
		return true
	if _voice_mode == "production":
		if sound._get_sfx_stream("voice_hit") is AudioStreamRandomizer:
			return true
		push_error("The production voice_hit variants did not load.")
		return false
	if _voice_mode == "tones" and VoiceTestTones.install(sound):
		return true
	push_error("Use --battle-voices=control, --battle-voices=production, or --battle-voices=tones.")
	return false


func _run_scenario(scenario: String, frames: int, warmup: int, fixed: bool, diagnostic: String) -> bool:
	var session: Node
	var main: Node
	if scenario in CUSTOM_CAPS:
		session = load("res://scripts/systems/custom_battle_session.gd").new()
		root.add_child(session)
	else:
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
	var sampler := TickSampler.new()
	sampler.process_physics_priority = 1000
	physics_frame.connect(sampler.begin)
	root.add_child(sampler)
	await process_frame
	seed(SEED)
	if session != null:
		# Finish off-thread preparation before fixed-step sampling can outrun it.
		if not _state._use_campaign_world():
			return false
		var cap := int(scenario.get_slice("-", 1))
		if not await session.launch({"cap": cap, "seed": SEED, "spectate": true}):
			return false
		main = session._battle
		for fid in [0, 1]:
			var army: Dictionary = _state.custom_battle["player" if fid == 0 else "cpu"]
			print("CUSTOM cap=%d side=%d spent=%d warriors=%d chief=T%d" % [
				cap, fid, army.spent, army.units, army.chieftain_tier])
			if army.cap != cap or army.units + 1 != _state.get_faction_units(fid).size():
				push_error("Custom army does not match benchmark setup.")
				return false
	elif not _state.start_new_campaign("Bench Leader", "Bench Tribe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, SEED if scenario in ["wild-bands", "chieftain-melee"] else 0):
		return false
	_state._knockback_rng.seed = SEED
	var voice_probe := not _voice_mode.is_empty() and scenario.begins_with("battle")
	var sound := root.get_node("SoundManager")
	if voice_probe:
		sound.reset_telemetry()
	var camp: Vector3 = _state.factions[0]["camp_position"]
	if scenario == "chieftain-melee":
		_state.skip_awakening_guide()
		_start_melee()
	elif scenario == "wild-bands":
		if not await _prepare_band_crossing():
			return false
	elif scenario == "settlement":
		_setup_settlement(camp)
	elif scenario == "battle-30":
		camp = _state.ground_for_overhaul(camp + Vector3(46.0, 0.0, 31.0))
		if "--mounted" in OS.get_cmdline_user_args() and not await _build_large_layer():
			push_error("The large-mount route layer did not finish building.")
			return false
		if not _setup_battle_30(camp):
			push_error("Could not stage the rival travelling raid.")
			return false
		_battle_30_snapshot("spawned")
	elif scenario == "travel":
		_setup_travel()
	elif scenario.begins_with("battle"):
		_setup_battle(camp)
		if int(_counts()[0]) != 171:
			push_error("The four-faction benchmark requires the full 171-unit setup.")
			return false
	if diagnostic == "freeze-sky":
		_state.world_node.freeze_daylight = true
		print("DIAGNOSTIC frozen world lighting")
	elif diagnostic == "half-resolution":
		root.scaling_3d_scale = 0.5
		print("DIAGNOSTIC half 3D render scale")
	elif diagnostic == "no-sun-shadows":
		_state.world_node._sun_light.shadow_enabled = false
		print("DIAGNOSTIC disabled directional shadows")
	elif diagnostic == "no-radar":
		var hud: Node = main.get_node("UILayer/GameHUD")
		hud._minimap_panel.visible = false
		hud._minimap_panel.modulate.a = 0.0
		print("DIAGNOSTIC hidden Valley Radar")
	elif diagnostic == "no-hud":
		main.get_node("UILayer").visible = false
		print("DIAGNOSTIC hidden HUD layer")
	if session == null and scenario not in ["opening", "travel", "wild-bands", "chieftain-melee"]:
		var view_center: Vector3 = _state.ground_for_overhaul(camp + Vector3(130, 0, 55)) if scenario == "battle-off" else camp
		var camera: Camera3D
		if voice_probe:
			# Use the campaign camera's command-zoom audio at the ordinary benchmark viewpoint.
			var player: Node = _state.player_controller
			player.set_physics_process(false)
			player.camera_pivot.global_position = view_center
			player.cam_distance = Vector3(0, 50, 20).length()
			camera = player.camera
			camera.fov = 75.0
		else:
			camera = Camera3D.new()
			main.add_child(camera)
			camera.far = _state.valley_layout.camera_far
		var offset := Vector3(0, 17, 14) if scenario == "battle-30" else Vector3(0, 50, 20)
		camera.global_position = view_center + offset
		camera.look_at(view_center)
		camera.make_current()
	if fixed:
		RenderingServer.set_render_loop_enabled(false)
	else:
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
		var camera := root.get_camera_3d()
		print("RENDER %s warmup=%d scale=%s msaa=%d sun_shadows=%s camera=%s forward=%s fov=%s" % [
			scenario, warmup, root.scaling_3d_scale, root.msaa_3d, _state.world_node._sun_light.shadow_enabled,
			camera.global_position, -camera.global_basis.z, camera.fov,
		])
	for i in range(warmup):
		if fixed:
			await physics_frame
		else:
			await RenderingServer.frame_post_draw
	if scenario == "battle-30" and not _battle_30_snapshot("before samples"):
		push_error("The battle must have live fighters on both sides exchanging contact attacks before sampling.")
		return false
	if scenario == "wild-bands":
		var first: Dictionary = _band_crossing["first"]
		var second: Dictionary = _band_crossing["second"]
		var first_live := _live_band_members(first)
		var second_live := _live_band_members(second)
		print("WILD BANDS start departing=%s live=%d arriving=%s live=%d" % [first["id"], first_live, second["id"], second_live])
		if first_live == 0 or second_live != 0:
			push_error("Band crossing did not start with only the departing band's members materialised.")
			return false
	var warmup_grunts: int = sound.get_cue_play_count("voice_hit") if voice_probe else 0
	var hp_before := 0.0
	var hits_before := 0
	if scenario == "chieftain-melee":
		if not is_instance_valid(_opponent) or _state.player_controller._chieftain_combat.solid == null:
			push_error("Melee benchmark lost its target or weapon during warmup.")
			return false
		hp_before = _opponent.hp
		hits_before = _state.player_controller._chieftain_combat.solid.hit_count
	if not await _measure(scenario, frames, fixed, sampler):
		return false
	if scenario == "chieftain-melee":
		physics_frame.disconnect(_melee_tick)
		_hold_spear(false)
		var pc: Node = _state.player_controller
		if not is_instance_valid(_opponent) or pc._chieftain_combat.solid == null:
			push_error("Melee benchmark lost its target or weapon.")
			return false
		var hits: int = pc._chieftain_combat.solid.hit_count - hits_before
		print("MELEE first-person=", pc.is_first_person, " k1j=", pc.k1j_enabled, " hits=", hits, " damage=", hp_before - _opponent.hp)
		if not pc.is_first_person or pc.is_mounted() or not is_instance_valid(pc.leader_unit._physical_body) \
				or hits <= 0 or _opponent.hp >= hp_before or ("--k1j" in OS.get_cmdline_user_args() and not pc.k1j_enabled):
			push_error("No first-person on-foot combat during measurement.")
			return false
	if scenario == "wild-bands":
		var departing := _live_band_members(_band_crossing["first"])
		var arriving := _live_band_members(_band_crossing["second"])
		var start: Vector3 = _band_crossing["start"]
		var end: Vector3 = _band_crossing["end"]
		print("WILD BANDS records=%d distance=%.1f m departing=%s live=%d arriving=%s live=%d" % [
			_state.wild_bands.size(), start.distance_to(end), _band_crossing["first"]["id"], departing,
			_band_crossing["second"]["id"], arriving])
		if departing != 0 or arriving == 0:
			push_error("Band crossing must unload the first band and load the second during measurement.")
			return false
		if not fixed and int(_band_crossing["over_budget"]) != 0:
			push_error("Wild Bands exceeded the 16.7 ms frame budget.")
			return false
	if scenario == "battle-30":
		_battle_30_snapshot("after samples")
	if voice_probe:
		var sample_grunts: int = sound.get_cue_play_count("voice_hit") - warmup_grunts
		print("BATTLE VOICES %s %s warmup=%d samples=%d" % [scenario, _voice_mode, warmup_grunts, sample_grunts])
		if scenario == "battle-on" and _voice_mode != "control" and sample_grunts == 0:
			push_error("No voices played in the sampled on-camera battle.")
			return false
	await process_frame
	if session != null:
		var hurt := 0
		for fid in [0, 1]:
			for fighter in _state.get_faction_units(fid):
				if fighter.hp < fighter.max_hp:
					hurt += 1
		print("CUSTOM contact damaged=%d casualties=%d" % [hurt, session._casualties.size()])
		if hurt == 0 and session._casualties.is_empty():
			push_error("No custom battle contact. Increase warmup or samples.")
			return false
		session.return_to_title()
		await process_frame
		root.remove_child(session)
		session.queue_free()
	else:
		_state.end_campaign()
		root.remove_child(main)
		main.queue_free()
	root.remove_child(sampler)
	sampler.queue_free()
	await process_frame
	return true
