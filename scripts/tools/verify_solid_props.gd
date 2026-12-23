extends SceneTree
## Solid world props and clear building footprints (Job 1 follow-up).
## Holds the real W key to walk the Chieftain into a dressing tree trunk, a dressing boulder, a seeded tree and rock,
## and the player tree, and through low cover, a berry bush and a felled player tree. Checks the tribe's stakes, the
## player tree's seasonal art, streamed bodies dropping inside the Waking Hollow, and Build placement refusing trees,
## rocks, deposits, player nodes and other buildings' footprints.

const Data = preload("res://scripts/core/game_data.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const SEED := 424242
const WALKABLE_ASSETS := ["flora_valley_meadow_tuft", "flora_valley_flowering_tussock", "flora_highlands_wind_turf",
	"flora_forest_fern_cluster", "flora_peaks_alpine_cushion", "flora_marsh_grass_hummocks"]
const DIRECTIONS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1),
	Vector3(0.707, 0, 0.707), Vector3(-0.707, 0, 0.707), Vector3(0.707, 0, -0.707), Vector3(-0.707, 0, -0.707)]

var _state: Node
var _scene: Node
var _pc: Node
var _leader: Node3D
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to isolated campaign data.")
		quit(1)
		return
	_state = root.get_node("GameState")
	_check_footprint_math()
	_mount()
	await process_frame
	if await _start(false):
		_check_records()
		_check_stakes_and_seasons_at_start()
		await _check_dressing_walls()
		await _check_resource_walls()
		await _check_player_node_walls()
		await _check_walkers()
		await _check_winter_art()
		await _check_placement()
		if await _start(true):
			await _check_cave()
	_unmount()
	await process_frame
	_finish()


# ---- Rules ----------------------------------------------------------------------------------------

func _check_footprint_math() -> void:
	var cylinder := PackedFloat32Array([SolidProps.CYLINDER, 10.0, 0.0, 10.0, 0.0, 0.5, 0.0, 3.0])
	var box := PackedFloat32Array([SolidProps.BOX, 0.0, 0.0, 0.0, PI * 0.5, 2.0, 0.5, 1.0])
	_check(is_equal_approx(SolidProps.footprint_distance(cylinder, 0, Vector2(12.0, 10.0)), 1.5)
		and SolidProps.footprint_distance(cylinder, 0, Vector2(10.2, 10.0)) < 0.0, "Trunk footprints measure from the cylinder edge")
	# Turned a quarter, the long axis runs along world z.
	_check(SolidProps.footprint_distance(box, 0, Vector2(0.0, 1.9)) < 0.0 and SolidProps.footprint_distance(box, 0, Vector2(1.9, 0.0)) > 1.0,
		"Box footprints follow the prop's yaw")


# ---- Campaign -------------------------------------------------------------------------------------

func _check_records() -> void:
	var props: SolidProps = _state.world_node.solid_props()
	var trunks := 0
	var boxes := 0
	if props != null:
		for list: PackedFloat32Array in props._records.values():
			for i in range(0, list.size(), SolidProps.RECORD_STRIDE):
				if int(list[i]) == SolidProps.CYLINDER:
					trunks += 1
				else:
					boxes += 1
	_check(props != null and trunks > 1000 and boxes > 500, "The regional dressing reports solid trunks and boulders (%d trunks, %d boxes)" % [trunks, boxes])
	_check((_leader.collision_mask & SolidProps.LAYER) != 0 and (_leader.collision_mask & 1) != 0,
		"The Chieftain's mask includes the solid prop layer as well as the world")


func _check_stakes_and_seasons_at_start() -> void:
	var staked := true
	var bodies := true
	var bush_clear := true
	var seeded := 0
	for child: Node in _state.resources_container.get_children():
		var kind := str(child.get_meta("node_type", ""))
		if kind in ["TREE", "STONE", "FLINT"]:
			seeded += 1
			var stake := child.get_node_or_null("TribeStake") as Node3D
			staked = staked and stake != null and stake.has_meta("season_keep")
			var body := child.get_node_or_null("SolidBody") as StaticBody3D
			bodies = bodies and body != null and body.collision_layer == SolidProps.LAYER and body.collision_mask == 0
		elif kind == "BERRY_BUSH":
			bush_clear = bush_clear and child.get_node_or_null("SolidBody") == null and child.get_node_or_null("TribeStake") == null
	_check(seeded > 100 and staked, "Every seeded tree, rock and flint node carries the tribe's ochre stake (%d)" % seeded)
	_check(bodies and bush_clear, "Seeded trees, rocks and flint are solid on the prop layer; berry bushes stay open")
	var player_tree := _node("pn:0")
	var player_rock := _node("pn:1")
	_check(player_tree.get_node_or_null("TribeStake") == null and player_rock.get_node_or_null("TribeStake") == null
		and PlayerGathering.blocks_movement(player_tree) and PlayerGathering.blocks_movement(player_rock),
		"Player nodes have no stake and stand solid while unfelled")
	_check(_state.get_season_index() == 0 and _season_id(_tree_visual()) != "" and _season_id(_tree_visual()) == _expected_season_id(player_tree.get_node("Pivot/Visual"), 0),
		"The player tree wears this spring's art, picked like a seeded tree (%s)" % _season_id(_tree_visual()))


func _check_dressing_walls() -> void:
	var props: SolidProps = _state.world_node.solid_props()
	var trunk := _find_open_record(props, SolidProps.CYLINDER)
	if _check(not trunk.is_empty(), "Found an open dressing tree to walk into"):
		var walk: Dictionary = await _walk_toward(trunk["at"], trunk["from"], 4.5, 80)
		_check(walk["closest"] >= float(trunk["radius"]) + 0.25 and walk["travel"] > 2.0,
			"Holding W stops the Chieftain at a dressing trunk (closest %.2f m, radius %.2f, walked %.1f m)" % [walk["closest"], trunk["radius"], walk["travel"]])
	var boulder := _find_open_record(props, SolidProps.BOX)
	if _check(not boulder.is_empty(), "Found an open dressing boulder to walk into"):
		var list: PackedFloat32Array = boulder["list"]
		var walk: Dictionary = await _walk_toward(boulder["at"], boulder["from"], 4.5 + float(list[boulder["index"] + 5]), 90, list, boulder["index"])
		_check(walk["edge"] >= 0.2 and walk["travel"] > 1.5,
			"Holding W stops the Chieftain at a dressing boulder's face (closest %.2f m from its edge, walked %.1f m)" % [walk["edge"], walk["travel"]])
	_check(props.live_cells() > 0 and props.live_cells() <= (SolidProps.KEEP_CELLS * 2 + 1) ** 2,
		"Out in the dressing only the cells around the Chieftain hold bodies (%d)" % props.live_cells())
	if not trunk.is_empty():
		await _check_auto_travel_around(trunk)
	var cover := _find_walkable_cover(props)
	if _check(not cover.is_empty(), "Found low cover in the open"):
		var walk: Dictionary = await _walk_toward(cover["at"], cover["from"], 4.0, 70)
		_check(walk["closest"] < 0.45, "Low cover stays walkable (passed %.2f m from its centre)" % walk["closest"])


## A map route straight through a trunk: Auto-Travel turns along the trunk's face and carries on past it.
func _check_auto_travel_around(trunk: Dictionary) -> void:
	var at: Vector3 = trunk["at"]
	var from: Vector3 = trunk["from"]
	var start := at + from * 4.5
	var goal: Vector3 = _state.ground_for_overhaul(at - from * 8.0)
	_leader.velocity = Vector3.ZERO
	_place(_leader, start)
	await _steps(2)
	var hud: Node = _state.hud_controller
	hud._world_map.set_waypoint(goal)
	_pc.set_auto_travel(true)
	var closest := INF
	var passed := false
	for frame in 360:
		await physics_frame
		var here := _leader.global_position
		closest = minf(closest, Vector2(here.x - at.x, here.z - at.z).length())
		if (here - at).dot(-from) > 1.5:
			passed = true
			break
	_pc.set_auto_travel(false)
	_check(passed and closest >= float(trunk["radius"]) + 0.25,
		"Auto-Travel walks around a dressing trunk on its route (passed %s, closest %.2f m)" % [passed, closest])


func _check_resource_walls() -> void:
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	for kind in ["TREE", "STONE"]:
		var target := _open_resource(kind, camp)
		if not _check(not target.is_empty(), "Found an open seeded %s near camp" % kind.to_lower()):
			continue
		var node: Node3D = target["node"]
		var walk: Dictionary = await _walk_toward(node.global_position, target["from"], 5.0, 90)
		var reach: float = 0.55 if kind == "TREE" else 0.95
		_check(walk["closest"] >= reach and walk["travel"] > 1.5,
			"Holding W stops the Chieftain at a seeded %s (closest %.2f m)" % [kind.to_lower(), walk["closest"]])
	var bush := _open_resource("BERRY_BUSH", camp)
	if _check(not bush.is_empty(), "Found an open berry bush near camp"):
		var walk: Dictionary = await _walk_toward((bush["node"] as Node3D).global_position, bush["from"], 4.0, 70)
		_check(walk["closest"] < 0.45, "Berry bushes stay walkable (passed %.2f m from the centre)" % walk["closest"])


func _check_player_node_walls() -> void:
	var tree := _node("pn:0")
	var from := _open_direction(tree.global_position, 4.5, [tree])
	if not _check(from != Vector3.ZERO, "Found an open approach to the player tree"):
		return
	var walk: Dictionary = await _walk_toward(tree.global_position, from, 4.5, 80)
	_check(walk["closest"] >= 0.55, "Holding W stops the Chieftain at the standing player tree (closest %.2f m)" % walk["closest"])
	var trunk_at := tree.global_position
	_check(SolidProps.clearance(trunk_at, 0.4) != trunk_at, "Villagers and animals keep out of the standing player tree")
	_state.player_resource_nodes["pn:0"] = {"hits_left": 0, "respawn_at_hour": PlayerGathering.absolute_hour(_state) + 36.0}
	_state.world_node.sync_player_node("pn:0")
	await _steps(2)
	walk = await _walk_toward(tree.global_position, from, 4.5, 70)
	_check(not PlayerGathering.blocks_movement(tree) and walk["closest"] < 0.45,
		"A felled player tree leaves a stump the Chieftain walks over (passed %.2f m)" % walk["closest"])
	_check(SolidProps.clearance(trunk_at, 0.4) == trunk_at, "Villagers and animals walk over the felled stump too")
	_state.player_resource_nodes.clear()
	_state.world_node.sync_player_node("pn:0")
	await _steps(2)
	_check(PlayerGathering.blocks_movement(tree), "A regrown player tree is solid again")


## Villagers and animals move without the streamed bodies, so they read the footprints through the walker grid.
## A colonist runs its real steering and ground mover across a dressing trunk, a boulder and a seeded tree, and
## towards a spot inside a trunk. An animal runs its own mover across a trunk.
func _check_walkers() -> void:
	var props: SolidProps = _state.world_node.solid_props()
	var seeded := SolidProps._node_flat.size() / SolidProps.RECORD_STRIDE
	var solid_count := 0
	for spec: Dictionary in PlayerGathering.NODES:
		if not PlayerGathering.is_hand_id(spec.id):
			solid_count += 1
	_check(not SolidProps._dressing_cells.is_empty() and seeded > 100 and SolidProps._live_nodes.size() == solid_count
		and PlayerGathering.blocks_movement(_state.world_node.player_node("pn:23")),
		"The walker grid holds the dressing, %d seeded nodes and all %d player trees, boulders and flint veins" % [seeded, solid_count])
	var trunk := _find_open_record(props, SolidProps.CYLINDER, true)
	if _check(not trunk.is_empty(), "Found a dressing tree with open ground on both sides"):
		var at: Vector3 = trunk["at"]
		var walk: Dictionary = await _walk_colonist(at + trunk["from"] * 5.5, at - trunk["from"] * 5.5, trunk["list"], trunk["index"])
		_check(walk["arrived"] and walk["edge"] >= -0.03,
			"A villager walks around a dressing trunk on its way past (arrived %s, closest %.2f m from its edge)" % [walk["arrived"], walk["edge"]])
		var inside: Dictionary = await _walk_colonist(at + trunk["from"] * 5.5, at, trunk["list"], trunk["index"], 300)
		_check(inside["stopped"] and inside["edge"] >= -0.03 and inside["finish_edge"] < 0.35,
			"A villager sent to a spot inside a trunk stops at its edge (stopped %s, %.2f m from it)" % [inside["stopped"], inside["finish_edge"]])
		var beast: Dictionary = await _walk_animal(at + trunk["from"] * 5.5, at - trunk["from"] * 5.5, trunk["list"], trunk["index"])
		_check(beast["arrived"] and beast["edge"] >= -0.03,
			"A %s walks around a dressing trunk (arrived %s, closest %.2f m from its edge)" % [beast["kind"], beast["arrived"], beast["edge"]])
	var boulder := _find_open_record(props, SolidProps.BOX, true)
	if _check(not boulder.is_empty(), "Found a dressing boulder with open ground on both sides"):
		var at: Vector3 = boulder["at"]
		var far := 5.5 + float(boulder["list"][boulder["index"] + 5])
		var walk: Dictionary = await _walk_colonist(at + boulder["from"] * far, at - boulder["from"] * far, boulder["list"], boulder["index"])
		_check(walk["arrived"] and walk["edge"] >= -0.03,
			"A villager walks around a dressing boulder (arrived %s, closest %.2f m from its edge, %.1f m short)" % [walk["arrived"], walk["edge"], walk["left"]])
	var forest := _find_forest_crossing(props)
	if _check(not forest.is_empty(), "Found a stand of forest to cross (%d footprints)" % int(forest.get("count", 0))):
		var walk: Dictionary = await _walk_colonist(forest["start"], forest["goal"], PackedFloat32Array(), -1, 3000)
		_check(walk["arrived"] and walk["overlaps"] == 0,
			"A villager crosses the forest stand without passing through a tree or rock (arrived %s in %.1f s, %d overlapping frames, %.1f m short)"
			% [walk["arrived"], walk["seconds"], walk["overlaps"], walk["left"]])
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var crossing := _open_resource("TREE", camp, true)
	if _check(not crossing.is_empty(), "Found a seeded tree with open ground on both sides"):
		var node: Node3D = crossing["node"]
		var record := SolidProps.record_from_body(node.get_node("SolidBody") as StaticBody3D)
		var walk: Dictionary = await _walk_colonist(node.global_position + crossing["from"] * 5.0,
			node.global_position - crossing["from"] * 5.0, record, 0)
		_check(walk["arrived"] and walk["edge"] >= -0.03,
			"A villager walks around a seeded tree (arrived %s, closest %.2f m from its edge)" % [walk["arrived"], walk["edge"]])


## The densest dressing cell within reach of camp 0 whose two ends, 14 or 20 m either side of its middle, stand on
## flat open ground, crossed along whichever axis has more footprints in the way.
func _find_forest_crossing(props: SolidProps) -> Dictionary:
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var nav: RefCounted = _state.get_overhaul_navigation()
	var cells: Array = []
	for cell: Vector2i in props._records:
		var middle := Vector2((cell.x + 0.5) * SolidProps.CELL_M, (cell.y + 0.5) * SolidProps.CELL_M)
		var away := middle.distance_to(Vector2(camp.x, camp.z))
		var count: int = (props._records[cell] as PackedFloat32Array).size() / SolidProps.RECORD_STRIDE
		if away > 40.0 and away < 900.0 and count >= 8:
			cells.append([count, cell, middle])
	cells.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in cells:
		var middle: Vector2 = entry[2]
		for pair: Array in [[Vector3(1, 0, 0), 14.0], [Vector3(0, 0, 1), 14.0], [Vector3(1, 0, 0), 20.0], [Vector3(0, 0, 1), 20.0]]:
			var axis: Vector3 = pair[0]
			var center := Vector3(middle.x, 0.0, middle.y)
			var start: Vector3 = _state.ground_for_overhaul(center - axis * float(pair[1]))
			var goal: Vector3 = _state.ground_for_overhaul(center + axis * float(pair[1]))
			var open := true
			for point: Vector3 in [start, goal]:
				open = open and nav.terrain_flags(nav.world_to_cell(point)) == 0 and not props.overlaps(point, 1.2) \
					and not _resource_near(point, 2.5) and _state.spatial_index.query_buildings_in_radius(point, 6.0).is_empty()
			if open and absf(start.y - goal.y) < 6.0:
				return {"start": start, "goal": goal, "count": entry[0]}
	return {}


## Spawns a forager at `start` and drives it with its own steering and ground mover, frame by frame, towards
## `goal`. Reports how close its body came to the footprint at `index` and whether it arrived or stopped.
func _walk_colonist(start: Vector3, goal: Vector3, list: PackedFloat32Array, index: int, frames: int = 1200) -> Dictionary:
	var unit: CharacterBody3D = _state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(start),
		Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.FORAGER)
	unit.set_physics_process(false)
	await physics_frame
	var nav: RefCounted = _state.get_overhaul_navigation()
	var radius := OverhaulMotion.solid_radius(unit)
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var edge := INF
	var arrived := false
	var still := 0
	var overlaps := 0
	var used := 0
	for frame in frames:
		used = frame
		unit._steer_toward(goal, unit.move_speed)
		if unit._overhaul_motion == null:
			unit._overhaul_motion = OverhaulMotion.new()
		if not unit._overhaul_motion.move_open_ground_npc(unit, nav, dt, _state.spatial_index):
			unit.move_on_ground(dt)
		_state.spatial_index.update_unit(unit)
		var here := unit.global_position
		if index >= 0:
			edge = minf(edge, SolidProps.footprint_distance(list, index, Vector2(here.x, here.z)) - radius)
		if SolidProps.clearance(here, radius - 0.04) != here:
			overlaps += 1
		still = still + 1 if unit.velocity.x == 0.0 and unit.velocity.z == 0.0 else 0
		if Vector2(here.x - goal.x, here.z - goal.z).length() < 0.5:
			arrived = true
			break
		if still > 10:
			break
		await physics_frame
	var finish := unit.global_position
	var result := {"arrived": arrived, "stopped": still > 10, "edge": edge,
		"left": Vector2(finish.x - goal.x, finish.z - goal.z).length(), "overlaps": overlaps, "seconds": used / 60.0,
		"finish_edge": SolidProps.footprint_distance(list, index, Vector2(finish.x, finish.z)) - radius if index >= 0 else INF}
	_state.spatial_index.unregister_unit(unit)
	unit.get_parent().remove_child(unit)
	unit.queue_free()
	return result


## Moves a wild animal with its own ground mover across the footprint at `index`.
func _walk_animal(start: Vector3, goal: Vector3, list: PackedFloat32Array, index: int) -> Dictionary:
	var animal: CharacterBody3D = null
	for child: Node in _state.wildlife_container.get_children():
		if child is CharacterBody3D and child.get("rider_unit_id") == 0 and child.get("is_dead") != true \
				and OverhaulMotion.solid_radius(child) <= 0.7:
			animal = child
			break
	if animal == null:
		return {"arrived": false, "edge": -INF, "kind": "wild animal"}
	animal.set_physics_process(false)
	animal.global_position = _state.ground_for_overhaul(start)
	_state.spatial_index.update_wildlife(animal)
	await physics_frame
	var nav: RefCounted = _state.get_overhaul_navigation()
	var radius := OverhaulMotion.solid_radius(animal)
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	if animal._overhaul_motion == null:
		animal._overhaul_motion = OverhaulMotion.new()
	var edge := INF
	var arrived := false
	for frame in 600:
		var to_goal := goal - animal.global_position
		to_goal.y = 0.0
		if to_goal.length() < 0.6:
			arrived = true
			break
		var speed := 3.0
		animal.velocity.x = to_goal.normalized().x * speed
		animal.velocity.z = to_goal.normalized().z * speed
		animal._overhaul_motion.move(animal, nav, dt, true)
		var here := animal.global_position
		edge = minf(edge, SolidProps.footprint_distance(list, index, Vector2(here.x, here.z)) - radius)
		await physics_frame
	var kind := str(animal.get("animal_type"))
	animal.velocity = Vector3.ZERO
	animal.set_physics_process(true)
	return {"arrived": arrived, "edge": edge, "kind": kind.to_lower()}


func _check_winter_art() -> void:
	_state.day_count = 13
	await process_frame
	await process_frame
	var seeded_ok := true
	var seeded_winter := 0
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) == "TREE":
			var layer := child.get_node_or_null("SeasonVisual") as Node3D
			var stake := child.get_node_or_null("TribeStake") as Node3D
			seeded_winter += 1 if layer != null else 0
			seeded_ok = seeded_ok and stake != null and stake.visible
	var visual := _node("pn:0").get_node("Pivot/Visual") as Node3D
	var mark := visual.get_node_or_null("WorkedMark") as Node3D
	_check(seeded_winter > 0 and seeded_ok, "Winter dresses the seeded trees and their stakes stay visible (%d)" % seeded_winter)
	_check(_season_id(visual) == _expected_season_id(visual, 3) and _season_id(visual) != "" and mark != null and mark.visible,
		"The player tree turns to winter art and keeps its worked blaze (%s)" % _season_id(visual))
	_state.day_count = 1
	await process_frame
	await process_frame


func _check_placement() -> void:
	var stock: Dictionary = _state.factions[0]["resources"]
	for key in stock.keys():
		stock[key] = 999.0
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	_pc.enter_build_mode("SLEEPING_HUT")
	await _steps(1)
	var tree := _nearest_seeded("TREE", camp)
	_ghost(tree.global_position + Vector3(1.0, 0.0, 0.0))
	var on_tree: String = _pc.blueprint_placement_message()
	_check(on_tree.contains("in the way"), "A hut footprint over a seeded tree is refused: %s" % on_tree)
	_ghost(_node("pn:1").global_position)
	var on_rock: String = _pc.blueprint_placement_message()
	_check(on_rock.contains("in the way"), "A hut footprint over the player rock is refused: %s" % on_rock)
	var props: SolidProps = _state.world_node.solid_props()
	var trunk := _find_open_record(props, SolidProps.CYLINDER)
	if not trunk.is_empty():
		_ghost(trunk["at"] + (trunk["from"] as Vector3) * 1.2)
		var on_prop: String = _pc.blueprint_placement_message()
		_check(on_prop == "Trees or rocks are in the way. Choose open ground.", "A hut footprint over a dressing tree is refused: %s" % on_prop)
	var site := Vector3.INF
	for ring: float in [8.0, 12.0, 16.0, 22.0, 28.0]:
		for slot in 12:
			var candidate: Vector3 = camp + Vector3(cos(TAU * slot / 12.0), 0.0, sin(TAU * slot / 12.0)) * ring
			_ghost(candidate)
			if _pc.blueprint_placement_message().is_empty():
				site = _pc._blueprint_ghost.global_position
				break
		if site.is_finite():
			break
	if not _check(site.is_finite(), "Open ground near camp accepts a hut"):
		_pc.exit_build_mode()
		return
	_pc._try_place_blueprint()
	var huts: Array = _state.get_faction_buildings(0, "SLEEPING_HUT")
	if not _check(huts.size() == 1, "The hut blueprint is placed through Build"):
		return
	# A click places at the cursor, so measure from where the hut actually stands.
	site = (huts[0] as Node3D).global_position
	_pc.enter_build_mode("SLEEPING_HUT")
	await _steps(1)
	var radius := float(Data.BUILDINGS["SLEEPING_HUT"]["radius"])
	var refused := 0
	var opened := 0
	var sample := ""
	for direction: Vector3 in DIRECTIONS:
		_ghost(site + direction * 3.0)
		var message: String = _pc.blueprint_placement_message()
		if message.begins_with("Too close"):
			refused += 1
		elif sample.is_empty():
			sample = "%s (found %d)" % [message, _state.spatial_index.query_buildings_in_radius(_pc._blueprint_ghost.global_position, 9.0).size()]
		_ghost(site + direction * (radius * 2.0 * 0.85 + 0.4))
		if not _pc.blueprint_placement_message().begins_with("Too close"):
			opened += 1
	_check(refused == DIRECTIONS.size(), "A second hut 3 m away overlaps the first and is refused on every side (%d/8) %s" % [refused, sample])
	_check(opened == DIRECTIONS.size(), "Huts whose footprints only brush are not refused for closeness (%d/8)" % opened)
	_pc.exit_build_mode()


func _check_cave() -> void:
	await _steps(4)
	var interact: Key = root.get_node("Preferences").get_keybind("interact")
	_key(interact, true)
	_key(interact, false)
	await _steps(6)
	var interior: Node = _state.active_interior()
	var props: SolidProps = _state.world_node.solid_props()
	_check(interior != null and interior.is_active() and props != null and props.live_cells() == 0,
		"Inside the Waking Hollow no dressing bodies stream around the Chieftain (interior %s, active %s, cells %d)" % [
			interior, interior != null and interior.is_active(), props.live_cells() if props != null else -1])


# ---- Helpers --------------------------------------------------------------------------------------

## Holds W from `distance` m out along `from` toward `target`. Returns the closest centre distance, the closest
## distance to a box record's edge when given, and how far the Chieftain travelled.
func _walk_toward(target: Vector3, from: Vector3, distance: float, frames: int,
		list: PackedFloat32Array = PackedFloat32Array(), index: int = -1) -> Dictionary:
	var start := target + from.normalized() * distance
	_leader.velocity = Vector3.ZERO
	_place(_leader, start)
	var heading := target - start
	_pc.cam_yaw = rad_to_deg(atan2(-heading.x, -heading.z))
	_pc.fp_pitch = 0.0
	_pc._update_camera(0.0)
	await _steps(3)
	var origin := _leader.global_position
	var closest := INF
	var edge := INF
	_key(KEY_W, true)
	for frame in frames:
		await physics_frame
		var at := _leader.global_position
		closest = minf(closest, Vector2(at.x - target.x, at.z - target.z).length())
		if index >= 0:
			edge = minf(edge, SolidProps.footprint_distance(list, index, Vector2(at.x, at.z)))
	_key(KEY_W, false)
	await _steps(4)
	var end := _leader.global_position
	return {"closest": closest, "edge": edge, "travel": Vector2(end.x - origin.x, end.z - origin.z).length()}


## A record on flat, dry, open ground with a clear 5 m lane on one side, nearest camp 0 first.
func _find_open_record(props: SolidProps, kind: int, both_sides: bool = false) -> Dictionary:
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var candidates: Array = []
	for cell: Vector2i in props._records:
		var middle := Vector2((cell.x + 0.5) * SolidProps.CELL_M, (cell.y + 0.5) * SolidProps.CELL_M)
		var away := middle.distance_to(Vector2(camp.x, camp.z))
		if away > 40.0 and away < 700.0:
			candidates.append([away, cell])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for entry: Array in candidates:
		var list: PackedFloat32Array = props._records[entry[1]]
		for i in range(0, list.size(), SolidProps.RECORD_STRIDE):
			if int(list[i]) != kind or list[i + 7] < 1.2:
				continue
			var at := Vector3(list[i + 1], list[i + 2], list[i + 3])
			var reach := maxf(list[i + 5], list[i + 6])
			for direction: Vector3 in DIRECTIONS:
				if _lane_open(props, at, direction, reach + 0.6, reach + 5.0, list, i) and (not both_sides
						or _lane_open(props, at, -direction, reach + 0.6, reach + 5.0, list, i)):
					return {"at": at, "from": direction, "radius": list[i + 5], "list": list, "index": i}
	return {}


func _lane_open(props: SolidProps, at: Vector3, direction: Vector3, near: float, far: float,
		list: PackedFloat32Array, index: int) -> bool:
	var nav: RefCounted = _state.get_overhaul_navigation()
	var base_y: float = nav.ground(at).y
	var step := near
	while step <= far:
		var point: Vector3 = at + direction * step
		if nav.terrain_flags(nav.world_to_cell(point)) != 0 or absf(nav.ground(point).y - base_y) > 0.6:
			return false
		var center := Vector2(point.x, point.z)
		for z in range(-1, 2):
			for x in range(-1, 2):
				var cell := SolidProps.cell_of(point.x, point.z) + Vector2i(x, z)
				var others: PackedFloat32Array = props._records.get(cell, PackedFloat32Array())
				for j in range(0, others.size(), SolidProps.RECORD_STRIDE):
					if (others != list or j != index) and SolidProps.footprint_distance(others, j, center) < 0.9:
						return false
		if _resource_near(point, 2.0) or not _state.spatial_index.query_buildings_in_radius(point, 6.0).is_empty():
			return false
		step += 0.5
	return true


func _find_walkable_cover(props: SolidProps) -> Dictionary:
	var dressing: Node = _state.world_node._regional_dressing
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var best := {}
	var best_d := INF
	for i in dressing.audit_assets.size():
		if not dressing.audit_assets[i] in WALKABLE_ASSETS:
			continue
		var at := _state.ground_for_overhaul(Vector3(dressing.audit[i * 4], 0.0, dressing.audit[i * 4 + 1])) as Vector3
		var away := Vector2(at.x - camp.x, at.z - camp.z).length()
		if away >= best_d or away < 40.0 or props.overlaps(at, 1.5):
			continue
		for direction: Vector3 in DIRECTIONS:
			if _lane_open(props, at, direction, 0.5, 4.5, PackedFloat32Array(), -1):
				best = {"at": at, "from": direction}
				best_d = away
				break
	return best


func _open_resource(kind: String, camp: Vector3, both_sides: bool = false) -> Dictionary:
	var nodes: Array = []
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) == kind:
			nodes.append(child)
	nodes.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(camp) < b.global_position.distance_squared_to(camp))
	for node: Node3D in nodes:
		var from := _open_direction(node.global_position, 5.0, [node], both_sides)
		if from != Vector3.ZERO:
			return {"node": node, "from": from}
	return {}


## A direction whose 5 m approach is flat, dry, and clear of other nodes, buildings and dressing solids.
func _open_direction(at: Vector3, far: float, ignore: Array, both_sides: bool = false) -> Vector3:
	var props: SolidProps = _state.world_node.solid_props()
	var nav: RefCounted = _state.get_overhaul_navigation()
	for direction: Vector3 in DIRECTIONS:
		var open := true
		for side: Vector3 in ([direction, -direction] if both_sides else [direction]):
			var step := 1.6
			while step <= far and open:
				var point: Vector3 = at + side * step
				open = nav.terrain_flags(nav.world_to_cell(point)) == 0 and absf(nav.ground(point).y - nav.ground(at).y) < 0.6 \
					and not props.overlaps(point, 0.9) and not _resource_near(point, 2.2, ignore) \
					and _state.spatial_index.query_buildings_in_radius(point, 6.0).is_empty()
				step += 0.5
		if open:
			return direction
	return Vector3.ZERO


func _resource_near(point: Vector3, reach: float, ignore: Array = []) -> bool:
	for child: Node in _state.resources_container.get_children():
		if child in ignore or not child is Node3D:
			continue
		if str(child.get_meta("node_type", "")) in ["TREE", "STONE", "FLINT", "BERRY_BUSH", "PLAYER_TREE", "PLAYER_STONE", "PLAYER_FLINT"] \
				and Vector2((child as Node3D).global_position.x - point.x, (child as Node3D).global_position.z - point.z).length() < reach:
			return true
	return false


func _nearest_seeded(kind: String, camp: Vector3) -> Node3D:
	var best: Node3D = null
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) == kind and (best == null
				or (child as Node3D).global_position.distance_squared_to(camp) < best.global_position.distance_squared_to(camp)):
			best = child as Node3D
	return best


func _tree_visual() -> Node3D:
	return _node("pn:0").get_node("Pivot/Visual") as Node3D


func _season_id(visual: Node3D) -> String:
	var layer := visual.get_node_or_null("SeasonVisual") if visual != null else null
	return str(layer.get_meta("id", "")) if layer != null else ""


func _expected_season_id(visual: Node3D, season: int) -> String:
	var variants: Array = load("res://scripts/systems/seasonal_surface.gd").PICKS["TREE"][season]
	if variants.is_empty():
		return ""
	var pick: int = visual.get_meta("seasonal_pick", 0)
	if pick % 8 == 0 and variants.size() > 1:
		return variants[1 + posmod(floori(float(pick) / 8.0), variants.size() - 1)]
	return variants[0]


func _ghost(at: Vector3) -> void:
	_pc._blueprint_ghost.global_position = _state.ground_for_overhaul(at)


func _start(cave: bool) -> bool:
	if _state.game_active:
		_unmount()
		await process_frame
		_mount()
		await process_frame
	if not _state.start_new_campaign("Ada", "Solid Props QA", Data.Lineage.CRAG_BORN, "crown_ridges", true, SEED, cave):
		_check(false, "Start a seeded Crown Ridges campaign")
		return false
	_leader = _state.get_faction_leader(0)
	_state.colony_simulation.auto_hysteresis = false
	_pc.set_first_person(true)
	await _steps(4)
	return _check(_leader != null and _state.world_node.player_nodes().size() == PlayerGathering.NODES.size(),
		"The %s start builds the world" % ("Waking Hollow" if cave else "valley"))


func _node(id: String) -> Node3D:
	return _state.world_node.player_node(id)


func _place(unit: Node3D, at: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(at)
	_state.spatial_index.update_unit(unit)


func _mount() -> void:
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)
	_pc = _state.player_controller


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_scene)
	_scene.queue_free()


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition


func _finish() -> void:
	if _failures == 0:
		print("SOLID PROPS VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("SOLID PROPS VERIFICATION FAILED (%d of %d failed)" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
