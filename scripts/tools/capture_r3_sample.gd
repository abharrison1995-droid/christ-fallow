extends SceneTree
## Phase 6R R3 (Job 17): the settlement and ground-mount sample. On the R0 audit seed it builds the audit's camp 0
## settlement, then captures:
## - the settlement at the gameplay camera, third and first person, with frame times;
## - a close view of each drop-off and work building with its worker band, hearth seats and stand-in workers;
## - the Chieftain on a Deer, close round the saddle in third person and from the first-person seat, plus a
##   riderless tamed Deer for the bare strap fit;
## - the flyer fit on the Azhdarchid and the Teratorn;
## - a close role lineup: one adult per work role in the tribal uniform, front and back, at tech tiers 1 and 2.
## The same adult Crag-Born stands beside every subject as the scale reference. It also writes
## approach_report.csv (one row per settlement prop against its building's worker band, hearth seats, front lane
## and blocked cells, plus clear approach headings per building) and frame_times.csv. Output: scratch only.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 `
##   -Script res://scripts/tools/capture_r3_sample.gd -CaseArgs @('--capture-review')
## Optional: --hold-frames=<n> changes the timed sample (default 90). R4 reuses the stations for each new
## settlement and saddle; see docs/reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md.

const Layout = preload("res://scripts/core/world_layout.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")

const SEED := 17394
const NOON := 13.0
const WARMUP_FRAMES := 30
## The audit's camp 0 settlement (capture_overworld_audit.gd): type, distance from the Campfire and bearing.
const SETTLEMENT := [
	["CAMPFIRE", 0.0, 0.0], ["STORAGE_PIT", 11.0, 0.4], ["FORAGER_LODGE", 13.0, 1.4], ["CRAFTING_PIT", 12.0, 2.5],
	["SLEEPING_HUT", 15.0, 3.4], ["SLEEPING_HUT", 15.0, 4.2], ["CROP_FIELD", 18.0, 5.2],
]
## Where a worker stops at each building, from unit_ai_routines.gd: drop-offs at 3.2 m, the Crafting Pit at 3.0 m.
## The Campfire's hearth seats sit on a 3.1 m ring (npc_brain.gd). Kept here so the before run can use them too.
const WORK_REACH := {"CAMPFIRE": 3.2, "STORAGE_PIT": 3.2, "FORAGER_LODGE": 3.2, "CRAFTING_PIT": 3.0}
const HEARTH_RING := 3.1
const HEARTH_SEATS := 6
const BODY_RADIUS := 0.45
const APPROACH_HEADINGS := 16
const APPROACH_START := 14.0
const WORK_ROLES := [
	["Forager", GameData.Role.FORAGER], ["Lumberjack", GameData.Role.LUMBERJACK],
	["Stoneknapper", GameData.Role.STONEKNAPPER], ["Builder", GameData.Role.BUILDER_CRAFTER],
	["Farmer", GameData.Role.FARMER], ["Hunter", GameData.Role.HUNTER], ["Spearman", GameData.Role.WARRIOR],
	["Trainee", GameData.Role.TRAINEE], ["Shaman", GameData.Role.SHAMAN],
]
const LINEUP_TILE := Vector2i(280, 520)

var _state: Node
var _leader: CharacterBody3D
var _controller: Node
var _nav: RefCounted
var _out_dir := ""
var _hold_frames := 90
var _failures := 0
var _captures := 0
var _camp := Vector3.ZERO
var _camera: Camera3D
var _reference: Node3D
var _markers: Node3D
var _hidden_layers: Array[CanvasLayer] = []
var _times: PackedStringArray = ["view,frame_median_ms,frame_p95_ms,frame_max_ms"]
var _approach: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			_out_dir = argument.trim_prefix("--out-dir=")
		elif argument.begins_with("--hold-frames="):
			_hold_frames = maxi(10, int(argument.trim_prefix("--hold-frames=")))
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") \
			or FileAccess.file_exists("user://christ_fallow_save.json") or _out_dir.is_empty() \
			or not "--capture-review" in OS.get_cmdline_user_args():
		_fail("Use run-case.ps1 with --capture-review and an isolated empty save slot.")
		return
	if DisplayServer.get_name() == "headless":
		_fail("The sample captures need the Forward+ renderer.")
		return
	_state = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	seed(SEED)
	if not _state.start_new_campaign("Sample Leader", "Sample Tribe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, false, SEED):
		_fail("Campaign failed to start.")
		return
	for frame in 30:
		await process_frame
	_leader = _state.get_faction_leader(0)
	_controller = _state.player_controller
	_nav = _state.get_overhaul_navigation()
	if not is_instance_valid(_leader) or _nav == null:
		_fail("The leader or navigation did not populate.")
		return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining = 100000.0
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	_state.factions[0]["level"] = 14
	_state.factions[0]["tech_tier"] = 1
	_camp = _state.factions[0]["camp_position"]
	_camera = Camera3D.new()
	_camera.name = "R3SampleCamera"
	_camera.fov = 50.0
	root.add_child(_camera)
	_setup_settlement()
	_reference = _spawn_member(_camp + Vector3(0, 0, 3.0), GameData.Role.FORAGER, "broad", GameData.Gender.MALE)
	_report_approaches()
	await _capture_settlement()
	await _capture_ground_mount()
	await _capture_flyers()
	await _capture_lineup()
	_write_outputs()
	if _failures == 0:
		print("R3 SAMPLE CAPTURE COMPLETE (%d captures)" % _captures)
	quit(0 if _failures == 0 else 1)


func _setup_settlement() -> void:
	var faction: Node = _state.faction_controllers[0]
	for entry: Array in SETTLEMENT:
		var offset := Vector3(cos(float(entry[2])), 0.0, sin(float(entry[2]))) * float(entry[1])
		faction.spawn_building(str(entry[0]), _state.ground_for_overhaul(_camp + offset), float(entry[2]), true)
	_state.factions[0]["is_founded"] = true
	_state.world_node.refresh_all_settlement_props()


## An adult tribe member who stands still: a fixed appearance seed and body keep every run the same.
func _spawn_member(at: Vector3, role: int, variant: String, gender: int) -> Node3D:
	var overrides := {"curated_outfit_id": "", "appearance_seed": 14, "body_variant": variant}
	var unit: Node3D = _state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(at), GameData.Lineage.CRAG_BORN,
		gender, role, false, false, false, "", "", overrides)
	unit.set_physics_process(false)
	return unit


func _stand(unit: Node3D, at: Vector3, facing: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(at)
	unit.rotation.y = atan2(facing.x, facing.z)
	_state.spatial_index.update_unit(unit)
	var rig: Variant = unit.get("_skinned_trial")
	if rig != null and is_instance_valid(rig):
		rig._animation.stop()
		rig.update_locomotion(0.0, 0.0, true)
		rig._animation.seek(0.15, true)


func _buildings() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for building: Node in _state.get_faction_buildings(0, "", true):
		out.append(building as Node3D)
	return out


## One row per prop. A prop is clear when its footprint plus a worker's body stays outside the building's worker
## band and off every hearth seat, behind the front lane and off blocked cells. Each building row counts the
## headings from which a worker walking straight in reaches the band without crossing any prop or building.
func _report_approaches() -> void:
	_approach.append("building,prop,local_x,local_z,half_width,distance,band_inner_edge,band_clear,seats_clear,front_clear,cell_clear")
	var all_props: Array = []
	for building: Node3D in _buildings():
		var root_props: Node3D = building.get("_settlement_props")
		if root_props == null:
			continue
		for prop: Node3D in root_props.get_children():
			if prop.visible:
				all_props.append([prop, float(prop.get_meta("dressing_radius", 0.5))])
	var totals := {"props": 0, "band": 0, "seats": 0, "front": 0, "cell": 0}
	for building: Node3D in _buildings():
		var kind: String = building.get("building_type")
		var root_props: Node3D = building.get("_settlement_props")
		var reach: float = WORK_REACH.get(kind, 0.0)
		var centre := building.global_position
		if root_props != null:
			for prop: Node3D in root_props.get_children():
				if not prop.visible:
					continue
				var half: float = float(prop.get_meta("dressing_radius", 0.5))
				var local: Vector3 = building.to_local(prop.global_position)
				var distance := Vector2(local.x, local.z).length()
				var inner := distance - half
				# 2 cm of tolerance for the ground snap, as verify_settlement_assets allows.
				var band_clear := reach <= 0.0 or inner >= reach + BODY_RADIUS - 0.02
				var seats_clear := true
				if kind == "CAMPFIRE":
					for i in HEARTH_SEATS:
						if _seat(centre, i).distance_to(prop.global_position * Vector3(1, 0, 1) + Vector3(0, centre.y, 0)) < half + BODY_RADIUS:
							seats_clear = false
				var front_clear: bool = float(building.get("physics_reach")) < 0.0 or local.z < float(building.get("physics_reach"))
				var cell_clear: bool = not _nav.is_cell_blocked(_nav.world_to_cell(prop.global_position))
				totals["props"] += 1
				totals["band"] += int(band_clear)
				totals["seats"] += int(seats_clear)
				totals["front"] += int(front_clear)
				totals["cell"] += int(cell_clear)
				_approach.append("%s,%s,%.2f,%.2f,%.2f,%.2f,%.2f,%s,%s,%s,%s" % [kind, prop.name, local.x, local.z, half, distance,
					inner, band_clear, seats_clear, front_clear, cell_clear])
		if reach > 0.0:
			var clear := 0
			for h in APPROACH_HEADINGS:
				var direction := Vector3(0, 0, 1).rotated(Vector3.UP, TAU * h / APPROACH_HEADINGS)
				if _lane_clear(building, centre + direction * APPROACH_START, centre + direction * reach, all_props):
					clear += 1
			_approach.append("%s,LANES,,,,,,%d/%d,,," % [kind, clear, APPROACH_HEADINGS])
			print("R3 APPROACH %s lanes_clear=%d/%d" % [kind, clear, APPROACH_HEADINGS])
	print("R3 APPROACH props=%d band_clear=%d seats_clear=%d front_clear=%d cell_clear=%d" % [totals["props"], totals["band"],
		totals["seats"], totals["front"], totals["cell"]])


func _seat(centre: Vector3, i: int) -> Vector3:
	var angle := TAU * float(i) / float(HEARTH_SEATS)
	return centre + Vector3(cos(angle) * HEARTH_RING, 0.0, sin(angle) * HEARTH_RING)


## True when the straight walk from `from` to `to` keeps a body clear of every prop and of other buildings.
func _lane_clear(target: Node3D, from: Vector3, to: Vector3, props: Array) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for entry: Array in props:
		var p: Node3D = entry[0]
		if _segment_distance(a, b, Vector2(p.global_position.x, p.global_position.z)) < float(entry[1]) + BODY_RADIUS:
			return false
	for other: Node3D in _buildings():
		if other == target or other.get("physics_reach") == null or float(other.get("physics_reach")) < 0.0:
			continue
		if _segment_distance(a, b, Vector2(other.global_position.x, other.global_position.z)) < float(other.get("physics_reach")) + BODY_RADIUS:
			return false
	return true


func _segment_distance(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _capture_settlement() -> void:
	var stand: Vector3 = _state.ground_for_overhaul(_camp + Vector3(-16.0, 0.0, 22.0))
	_place(stand)
	await _terrain_ready(stand)
	_stand(_reference, _camp + Vector3(-3.4, 0, 3.4), Vector3(-1, 0, 1))
	for first: bool in [false, true]:
		await _gameplay_shot("settlement-%s" % ("first-person" if first else "third-person"), _camp + Vector3.UP * 2.0, first, 9.0)
	# The close views: a stand-in worker on the band behind and beside each work building, where dressing sits,
	# and a sitter on each hearth seat.
	var stand_ins: Array[Node3D] = []
	_markers = Node3D.new()
	_markers.name = "R3Markers"
	_state.world_node.add_child(_markers)
	for building: Node3D in _buildings():
		var kind: String = building.get("building_type")
		if not WORK_REACH.has(kind):
			continue
		var reach: float = WORK_REACH[kind]
		_ring(building.global_position, reach, Color(1.0, 0.85, 0.15))
		for angle: float in [PI, PI * 0.5, -PI * 0.5]:
			var local := Vector3(sin(angle), 0, cos(angle)) * reach
			var worker := _spawn_member(building.to_global(local), GameData.Role.FORAGER, "cropped", GameData.Gender.MALE)
			_stand(worker, building.to_global(local), building.global_position - building.to_global(local))
			stand_ins.append(worker)
		if kind == "CAMPFIRE":
			for i in HEARTH_SEATS:
				var seat := _seat(building.global_position, i)
				var sitter := _spawn_member(seat, GameData.Role.FARMER, "braided", GameData.Gender.FEMALE)
				_stand(sitter, seat, building.global_position - seat)
				stand_ins.append(sitter)
				_disc(seat, Color(0.2, 0.9, 1.0))
	_hide_hud(true)
	for building: Node3D in _buildings():
		var kind: String = building.get("building_type")
		if not WORK_REACH.has(kind):
			continue
		var centre := building.global_position
		var back := building.global_basis.z.normalized() * -1.0
		var side := building.global_basis.x.normalized()
		_stand(_reference, centre - back * 4.6 + side * 3.0, back)
		await _still_shot("approach-%s-back" % kind.to_lower(), centre + back * 7.5 + side * 2.0 + Vector3.UP * 6.5, centre + Vector3.UP * 0.6)
		await _still_shot("approach-%s-top" % kind.to_lower(), centre + Vector3.UP * 15.0 + back * 2.0, centre)
	_hide_hud(false)
	for worker: Node3D in stand_ins:
		_despawn(worker)
	_markers.queue_free()
	_markers = null


func _capture_ground_mount() -> void:
	var stand: Vector3 = _state.ground_for_overhaul(_camp + Vector3(-16.0, 0.0, 22.0))
	_place(stand)
	await _terrain_ready(stand)
	_leader.rotation.y = 0.0
	await _set_mounted("DEER")
	var deer: Node3D = _controller._mounted_animal
	if deer == null:
		return
	var spare: CharacterBody3D = _state.world_node._spawn_animal("DEER", stand + Vector3(5.0, 0, -3.0))
	spare.domesticate(0, spare.global_position)
	spare.set_physics_process(false)
	spare.rotation.y = 0.0
	for frame in 20:
		await process_frame
	for animal: Node3D in [deer, spare]:
		_report_saddle(animal)
	var forward: Vector3 = -deer.global_basis.z.normalized()
	var right: Vector3 = deer.global_basis.x.normalized()
	_stand(_reference, deer.global_position + right * 2.2 + forward * 1.4, -right)
	await _gameplay_shot("deer-third-person", deer.global_position + forward * 6.0 + Vector3.UP * 1.4, false, 6.0)
	await _gameplay_shot("deer-first-person", deer.global_position + forward * 8.0 + Vector3.UP * 0.4, true, 6.0)
	_controller.fp_pitch = -48.0
	await _gameplay_shot("deer-first-person-down", Vector3.INF, true, 6.0)
	_controller.set_first_person(false)
	_hide_hud(true)
	var seat: Vector3 = deer.global_position + Vector3.UP * 1.35
	for azimuth: Array in [["left", -right], ["front-left", (forward - right).normalized()], ["right", right],
			["rear-right", (right - forward).normalized()]]:
		await _still_shot("deer-saddle-%s" % azimuth[0], seat + (azimuth[1] as Vector3) * 2.6 + Vector3.UP * 0.55, seat)
	var bare: Vector3 = spare.global_position + Vector3.UP * 1.3
	var spare_right: Vector3 = spare.global_basis.x.normalized()
	var spare_forward: Vector3 = -spare.global_basis.z.normalized()
	_stand(_reference, spare.global_position + spare_right * 1.8 + spare_forward * 1.2, -spare_right)
	await _still_shot("deer-bare-saddle-left", bare - spare_right * 2.2 + Vector3.UP * 0.5, bare)
	await _still_shot("deer-bare-saddle-top", bare + Vector3.UP * 1.9 - spare_forward * 0.6 - spare_right * 0.4, bare)
	_hide_hud(false)
	_despawn(spare)
	await _set_mounted("")


func _capture_flyers() -> void:
	for species: String in ["AZHDARCHID", "TERATORN"]:
		var stand: Vector3 = _state.ground_for_overhaul(_camp + Vector3(-22.0, 0.0, 30.0))
		_place(stand)
		await _terrain_ready(stand)
		_leader.rotation.y = 0.0
		await _set_mounted(species)
		var flyer: Node3D = _controller._mounted_animal
		if flyer == null:
			continue
		for frame in 20:
			await process_frame
		var forward: Vector3 = -flyer.global_basis.z.normalized()
		var right: Vector3 = flyer.global_basis.x.normalized()
		_report_saddle(flyer)
		var tag := species.to_lower()
		_stand(_reference, flyer.global_position + right * 3.2 + forward * 2.0, -right)
		await _gameplay_shot("%s-third-person" % tag, flyer.global_position + forward * 8.0 + Vector3.UP * 2.0, false, 9.0)
		await _gameplay_shot("%s-first-person" % tag, flyer.global_position + forward * 10.0 + Vector3.UP * 0.5, true, 9.0)
		_controller.set_first_person(false)
		_hide_hud(true)
		var seat: Vector3 = _leader.global_position + Vector3.UP * 1.0
		await _still_shot("%s-fit-left" % tag, seat - right * 4.2 + Vector3.UP * 1.0, seat)
		await _still_shot("%s-fit-front-right" % tag, seat + (forward + right).normalized() * 4.2 + Vector3.UP * 1.2, seat)
		_hide_hud(false)
		await _set_mounted("")


## One adult per work role, in the tribe's uniform, with the role gear the live path gives it: front and back at
## tech tier 1 and tier 2. The Hunter carries a bow and the Spearman a spear and bone guard from the stockpile.
func _capture_lineup() -> void:
	var stand: Vector3 = _state.ground_for_overhaul(_camp + Vector3(-16.0, 0.0, 22.0))
	_place(stand)
	await _terrain_ready(stand)
	var stock: Dictionary = _state.factions[0]["stockpile"]
	stock[GameData.WEAPON_DEFS["HUNTING_BOW"]["stock_key"]] = 2
	stock[GameData.WEAPON_DEFS["STONE_SPEAR"]["stock_key"]] = 2
	stock[GameData.ARMOR_DEFS["BONE_GUARD"]["stock_key"]] = 2
	var members: Array[Node3D] = []
	var origin := stand + Vector3(4.0, 0, 0)
	for i in WORK_ROLES.size():
		var entry: Array = WORK_ROLES[i]
		var member := _spawn_member(origin + Vector3(i * 3.0, 0, 0), GameData.Role.FORAGER, "broad" if i % 2 == 0 else "braided",
			GameData.Gender.MALE if i % 2 == 0 else GameData.Gender.FEMALE)
		var role: int = entry[1]
		if role == GameData.Role.WARRIOR:
			_state.assign_player_role(member, role, GameData.WarriorClass.SPEARMAN)
			_state.equip_unit_weapon(member, "STONE_SPEAR")
			_state.equip_unit_armor(member, "BONE_GUARD")
		elif role != GameData.Role.FORAGER:
			_state.assign_player_role(member, role)
		if role == GameData.Role.HUNTER:
			_state.equip_unit_weapon(member, "HUNTING_BOW")
		members.append(member)
	_hide_hud(true)
	_stand(_reference, origin + Vector3(-3.0, 0, 0), Vector3(0, 0, 1))
	for tier in [1, 2]:
		_state.factions[0]["tech_tier"] = tier
		var sheet := Image.create(LINEUP_TILE.x * (members.size() + 1), LINEUP_TILE.y * 2, false, Image.FORMAT_RGB8)
		for row in 2:
			var subjects: Array[Node3D] = [_reference]
			subjects.append_array(members)
			for column in subjects.size():
				var member: Node3D = subjects[column]
				member.call("_refresh_gear_visual")
				_stand(member, member.global_position, Vector3(0, 0, 1))
				var facing := Vector3(0, 0, 1) if row == 0 else Vector3(0, 0, -1)
				# 520 px of the 900 px frame covers 2.3 m at 50 degrees from 4.3 m: the whole body and its gear.
				var focus: Vector3 = member.global_position + Vector3.UP * 0.95
				_camera.global_position = focus + facing * 4.3 + Vector3.UP * 0.35
				_camera.look_at(focus)
				_camera.make_current()
				for frame in 4:
					_state.time_of_day = NOON
					await process_frame
				await RenderingServer.frame_post_draw
				var centre := Vector2i(_camera.unproject_position(focus))
				var tile := root.get_texture().get_image().get_region(Rect2i(centre - LINEUP_TILE / 2, LINEUP_TILE))
				tile.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, LINEUP_TILE), Vector2i(column * LINEUP_TILE.x, row * LINEUP_TILE.y))
		var path := _out_dir.path_join("role-lineup-tier%d.png" % tier)
		if sheet.save_png(path) != OK:
			_fail_soft("Could not save " + path)
		else:
			_captures += 1
		for member: Node3D in members:
			_report_gear(member, tier)
	_hide_hud(false)
	_controller.camera.make_current()
	_state.factions[0]["tech_tier"] = 1


func _report_gear(member: Node3D, tier: int) -> void:
	var rig: Variant = member.get("_skinned_trial")
	if rig == null:
		_fail_soft("A lineup member has no rig")
		return
	var skeleton: Skeleton3D = rig.get("_skeleton")
	var parts: PackedStringArray = []
	for child: Node in skeleton.get_children():
		if child is BoneAttachment3D and child.get_child_count() > 0:
			var piece := child.get_child(0)
			parts.append("%s=%s" % [child.name, piece.scene_file_path.get_file() if not piece.scene_file_path.is_empty() else piece.name])
	var uniform := skeleton.get_node_or_null("TribalUniform") != null
	print("R3 LINEUP tier=%d class=%s uniform=%s gear=%s" % [tier, member.call("_get_class_key"), uniform, ",".join(parts)])


## The saddle's pose in its animal's skeleton space, so a refit can be authored against the body mesh.
func _report_saddle(animal: Node3D) -> void:
	var pivot: Node3D = animal.get("_animal_pivot")
	var saddle := pivot.get_node_or_null("Saddle") as Node3D if pivot != null else null
	if saddle == null:
		_fail_soft("%s has no saddle" % animal.get("animal_type"))
		return
	# Skinned mounts seat on their Body bone; the flyers seat on a "Seat" marker under the pivot.
	var skeleton: Skeleton3D = animal.get("_seat_skeleton")
	var space: Node3D = skeleton if skeleton != null else pivot
	var local: Transform3D = space.global_transform.affine_inverse() * saddle.global_transform
	print("R3 SADDLE %s file=%s rider=%s space=%s origin=%s basis=%s" % [animal.get("animal_type"),
		saddle.scene_file_path.get_file(), animal.get("rider_unit_id"),
		"skeleton" if skeleton != null else "pivot", local.origin, local.basis])


func _set_mounted(species: String) -> void:
	var current: Node3D = _controller._mounted_animal if is_instance_valid(_controller._mounted_animal) else null
	if current != null and (species.is_empty() or current.animal_type != species):
		_controller.dismount_from(current)
		await process_frame
		current.queue_free()
		await process_frame
		current = null
	if species.is_empty() or current != null:
		return
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, _leader.global_position)
	animal.rotation.y = _leader.rotation.y
	animal.domesticate(0, _leader.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	_controller._mount_livestock(animal, true)
	await process_frame
	if not is_instance_valid(_controller._mounted_animal):
		_fail_soft("Could not seat the chieftain on " + species)


## The in-play camera at `distance`, aimed at `aim` (INF keeps the set pitch), timed over the hold.
func _gameplay_shot(name: String, aim: Vector3, first: bool, distance: float) -> void:
	_controller.camera.make_current()
	_controller.set_first_person(first)
	if aim.is_finite():
		var direction := aim - _leader.global_position
		_controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z)) + (0.0 if first else 22.0)
		_controller.fp_pitch = rad_to_deg(atan2(direction.y - _leader.get_eye_height(), Vector2(direction.x, direction.z).length()))
		if not is_instance_valid(_controller._mounted_animal):
			_leader.rotation.y = atan2(-direction.x, -direction.z)
	_controller.cam_pitch = 14.0
	_controller.target_cam_distance = distance
	_controller.cam_distance = distance
	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for frame in WARMUP_FRAMES + _hold_frames:
		_state.time_of_day = NOON
		_leader.heal(_leader.max_hp)
		await process_frame
		var now := Time.get_ticks_usec()
		if frame >= WARMUP_FRAMES:
			samples.append(float(now - last) / 1000.0)
		last = now
	await RenderingServer.frame_post_draw
	_save(name)
	samples.sort()
	var middle := samples.size() / 2
	var median: float = samples[middle] if samples.size() % 2 else (samples[middle - 1] + samples[middle]) * 0.5
	var row := "%s,%.2f,%.2f,%.2f" % [name, median, samples[ceili(samples.size() * 0.95) - 1], samples[-1]]
	_times.append(row)
	print("R3 FRAMES " + row)


func _still_shot(name: String, eye: Vector3, focus: Vector3) -> void:
	_camera.global_position = eye
	_camera.look_at(focus, Vector3.UP if absf((focus - eye).normalized().y) < 0.98 else Vector3.FORWARD)
	_camera.make_current()
	for frame in 8:
		_state.time_of_day = NOON
		_leader.heal(_leader.max_hp)
		await process_frame
	await RenderingServer.frame_post_draw
	_save(name)


func _save(name: String) -> void:
	var path := _out_dir.path_join(name + ".png")
	if root.get_texture().get_image().save_png(path) != OK:
		_fail_soft("Could not save " + path)
	else:
		_captures += 1


func _hide_hud(hide: bool) -> void:
	if hide:
		_hidden_layers.clear()
		for node: Node in root.find_children("*", "CanvasLayer", true, false):
			var layer := node as CanvasLayer
			if layer.visible and layer.layer >= 2:
				layer.visible = false
				_hidden_layers.append(layer)
	else:
		for layer: CanvasLayer in _hidden_layers:
			if is_instance_valid(layer):
				layer.visible = true
		_hidden_layers.clear()


func _ring(centre: Vector3, radius: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.05
	torus.outer_radius = radius + 0.05
	torus.rings = 48
	ring.mesh = torus
	ring.material_override = _marker_material(color)
	_markers.add_child(ring)
	ring.global_position = _state.ground_for_overhaul(centre) + Vector3.UP * 0.08


func _disc(at: Vector3, color: Color) -> void:
	var disc := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = BODY_RADIUS
	cylinder.bottom_radius = BODY_RADIUS
	cylinder.height = 0.03
	disc.mesh = cylinder
	disc.material_override = _marker_material(color)
	_markers.add_child(disc)
	disc.global_position = _state.ground_for_overhaul(at) + Vector3.UP * 0.06


func _marker_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _despawn(unit: Node3D) -> void:
	if not is_instance_valid(unit):
		return
	if unit.has_method("unregister_from_spatial_index"):
		unit.call("unregister_from_spatial_index")
	var parent := unit.get_parent()
	if parent != null:
		parent.remove_child(unit)
	unit.queue_free()


func _write_outputs() -> void:
	for pair: Array in [["approach_report.csv", _approach], ["frame_times.csv", _times]]:
		var file := FileAccess.open(_out_dir.path_join(str(pair[0])), FileAccess.WRITE)
		if file == null:
			_fail_soft("Could not write " + str(pair[0]))
			continue
		file.store_string("\n".join(pair[1] as PackedStringArray) + "\n")
		file.close()


func _terrain_ready(at: Vector3) -> void:
	for frame in 400:
		await physics_frame
		if _state.world_node.landing_ready(at):
			return
	_fail_soft("World terrain did not stream for " + str(at))


func _place(at: Vector3) -> void:
	_state.world_node.cave_expedition._teleport(_leader, at, _controller)


func _fail_soft(message: String) -> void:
	print("FAIL " + message)
	_failures += 1


func _fail(message: String) -> void:
	print("FAIL " + message)
	quit(1)
