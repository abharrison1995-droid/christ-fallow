extends SceneTree
## Mount Crown Ridges in the campaign scene and exercise its actual player, HUD and actors.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const Terrain = preload("res://scripts/core/overhaul_chunked_terrain.gd")
const Appearance = preload("res://scripts/core/overhaul_terrain_appearance.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")

var _game: Node
var _main: Node
var _player: Node
var _hud: Control
var _layout: Layout
var _heightfield := Heightfield.new()
var _nav := Navigation.new()
var _terrain: Terrain
var _leader: CharacterBody3D
var _human_script: Script
var _wildlife_script: Script
var _failures := 0
var _output := ""


func _initialize() -> void:
	_run.call_deferred()


func _arg(prefix: String) -> String:
	for option in OS.get_cmdline_user_args():
		if option.begins_with(prefix):
			return option.trim_prefix(prefix).replace("\\", "/")
	return ""


func _run() -> void:
	_game = root.get_node("GameState")
	_layout = load("res://data/world/crown_ridges.tres") as Layout
	var status := _heightfield.load_tiles(_arg("--height-dir="), _layout.id)
	if status != OK or DisplayServer.get_name() == "headless":
		push_error("Crown Ridges grounding requires baked tiles and Forward+.")
		quit(1)
		return
	_output = _arg("--out-dir=")
	if not _output.is_empty() and DirAccess.make_dir_recursive_absolute(_output) != OK:
		push_error("The grounding capture directory is unavailable.")
		quit(1)
		return

	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_human_script = load("res://scripts/entities/human_unit.gd")
	_wildlife_script = load("res://scripts/entities/wildlife_entity.gd")
	_game.initialize_new_campaign("Enoch", "Crown Ridges Check", GameData.Lineage.CRAG_BORN)
	_game.skip_awakening_guide()
	_game.valley_layout.unit_half_extent = 2998.0
	_game.valley_layout.wildlife_roam_half_extent = 2998.0
	_game.valley_layout.blueprint_half_extent = 2998.0
	_game.valley_layout.ground_size = Vector2(6000, 6000)
	_game.valley_layout.camera_far = 4000.0
	_game.map_exploration.reset(Vector2(6000, 6000), {"enabled": true})
	_game.obsidian_cache_claimed = true
	_terrain = Terrain.new()
	_game.world_node.add_child(_terrain)
	var appearance := Appearance.new(_layout)
	var mesh_factory := root.get_node("MeshFactory")
	_terrain.start(_heightfield, appearance.surface(mesh_factory.get_gritty_texture("ground")))
	appearance.add_water(_game.world_node)
	_game.valley_nav = _nav
	_nav.configure_overhaul(_layout, _heightfield)
	var started := Time.get_ticks_msec()
	while not _nav.is_ready() and Time.get_ticks_msec() - started < 60000:
		await process_frame
	if not _nav.is_ready():
		_check(false, "the campaign polls portal setup")
		_finish()
		return

	var camp: Vector2 = _layout.colony("home")["at"]
	_game.factions[0]["camp_position"] = _ground(camp)
	_player = _game.player_controller
	_hud = _game.hud_controller
	_leader = _spawn_human(Vector2(-105.0, -51.0), true)
	_player.setup(_leader)
	_hud.activate_campaign()
	_player.cam_yaw = 90.0
	process_frame.connect(_stream)
	await _settle()
	await _check_camera_and_walk()
	await _check_build()
	await _check_mount()
	await _check_large_mount_limits()
	await _check_wildlife_and_hazards()
	await _check_cached_steering()
	_finish()


func _finish() -> void:
	if process_frame.is_connected(_stream):
		process_frame.disconnect(_stream)
	if is_instance_valid(_main):
		_main.free()
	_game.end_campaign()
	if _failures == 0:
		print("CROWN RIDGES GAMEPLAY GROUNDING PASSED")
	quit(0 if _failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)


func _ground(at: Vector2) -> Vector3:
	return _heightfield.ground(Vector3(at.x, 0.0, at.y))


func _spawn_human(at: Vector2, leader: bool) -> CharacterBody3D:
	var actor := CharacterBody3D.new()
	actor.set_script(_human_script)
	_game.units_container.add_child(actor)
	actor.setup({"faction_id": 0, "pos": Vector3(at.x, 0.0, at.y), "is_leader": leader,
		"lineage": GameData.Lineage.CRAG_BORN, "role": GameData.Role.WARRIOR})
	return actor


func _ride(species: String, at: Vector2, direction: Vector2) -> CharacterBody3D:
	_leader.global_position = _ground(at)
	_leader.velocity = Vector3.ZERO
	await _settle()
	var animal := CharacterBody3D.new()
	animal.set_script(_wildlife_script)
	_game.wildlife_container.add_child(animal)
	animal.setup(species, Vector3(at.x, 0.0, at.y))
	animal.domesticate(0, animal.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	animal.rotation.y = atan2(-direction.x, -direction.y)
	_leader.global_position = _ground(at - direction * 1.2)
	_player.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.y))
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _physics_frames(4)
	_check(_player.is_mounted() and _player._mounted_animal == animal, "E mounts the %s" % species)
	return animal


func _leave(animal: CharacterBody3D) -> void:
	if _player.is_mounted():
		_player.dismount_from(animal)
	animal.free()
	await _physics_frames(2)


## An easy run-up onto a slope a person can climb and a large mount cannot.
func _steep_approach() -> Dictionary:
	var tried := [0, 0]
	for z in range(-2400, 2400, 11):
		for x in range(-2400, 2400, 11):
			var at := Vector2(x, z)
			var rise := Vector2(_ground(at + Vector2(1, 0)).y - _ground(at - Vector2(1, 0)).y,
				_ground(at + Vector2(0, 1)).y - _ground(at - Vector2(0, 1)).y) * 0.5
			var slope := rad_to_deg(atan(rise.length()))
			if slope < 31.0 or slope > 38.0:
				continue
			var direction := rise.normalized()
			tried[0] += 1
			var run: Array[float] = []
			for metre in range(0, 18):
				run.append(rad_to_deg(atan(_ground(at + direction * (metre - 11.0)).y - _ground(at + direction * (metre - 12.0)).y)))
			for steep in range(4, 14):
				if run[steep] <= 30.5 or run[steep + 1] <= 30.5 or run[steep + 2] <= 30.5:
					continue
				var clear := true
				for metre in range(steep - 4, steep + 5):
					var sample := _ground(at + direction * (metre - 12.0))
					if ((_nav.terrain_flags(_nav.world_to_cell(sample)) | _nav.contact_flags(sample)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) != 0 or (metre <= steep + 3 and run[metre] > 39.0) or (metre < steep and run[metre] > 29.5):
						clear = false
						break
				if clear:
					var start := at + direction * (steep - 16.0)
					return {"at": start, "direction": direction, "limit_y": _ground(start + direction * 4.0).y}
				tried[1] += 1
				break
	print("STEEP SEARCH ", tried)
	return {}


func _check_large_mount_limits() -> void:
	_game.factions[0]["level"] = 12
	var origin := _leader.global_position
	var site := _steep_approach()
	if site.is_empty():
		_check(false, "Crown Ridges has a 32-38 degree climb with an easy run-up")
		return
	var at: Vector2 = site["at"]
	var direction: Vector2 = site["direction"]
	print("STEEP SITE ", at, " ", direction)
	var animal := await _ride("TRICERATOPS", at, direction)
	_check(_leader.is_on_large_mount, "the rider carries the large mount class")
	var limit_y: float = site["limit_y"]
	await _walk(240)
	var climbed: float = _nav.ground(_leader.global_position).y - limit_y
	_check(climbed > -1.5 and climbed < 0.6, "a Triceratops stops at a climb over 30 degrees (%.2f m)" % climbed)
	_check(_player.get_mount_refusal() == "Too steep for a Triceratops", "the refused climb names the reason")
	await _physics_frames(20)
	_check(_hud._javelin_label.text == "Too steep for a Triceratops", "the HUD explains the refused climb (%s)" % _hud._javelin_label.text)
	await _physics_frames(100)
	_check(_player.get_mount_refusal().is_empty(), "the explanation clears")
	await _leave(animal)
	animal = await _ride("DEER", at, direction)
	await _walk(240)
	climbed = _nav.ground(_leader.global_position).y - limit_y
	_check(not _leader.is_on_large_mount and climbed > 0.8, "a Deer climbs the same slope (%.2f m)" % climbed)
	await _leave(animal)

	var shore := _wade_site()
	if shore.is_empty():
		_check(false, "Lake Reedwater has a wading shore")
	else:
		print("WADE SITE ", shore)
		for species: String in ["TRICERATOPS", "DEER"]:
			animal = await _ride(species, shore["at"], shore["direction"])
			await _walk(420)
			var deepest: float = shore["surface"] - _nav.ground(_leader.global_position).y
			var limit := 1.2 if species == "TRICERATOPS" else 0.8
			_check(deepest > limit - 0.2 and deepest <= limit + 0.05, "a %s wades to %.1f m (%.2f m)" % [species, limit, deepest])
			if species == "TRICERATOPS":
				_check(_player.get_mount_refusal() == "Too deep for a Triceratops", "the refused ford names the reason")
			await _leave(animal)
	_leader.global_position = origin
	_leader.velocity = Vector3.ZERO
	await _settle()


func _wade_site() -> Dictionary:
	for barrier in _layout.barriers:
		if barrier["kind"] != "lake":
			continue
		var surface := float(barrier["surface_y_m"])
		for step in range(32):
			var out := Vector2.RIGHT.rotated(TAU * step / 32.0)
			var center := Vector2(2480, 80)
			var direction := -out
			for metre in range(0, 700):
				var at := center + out * (700.0 - metre)
				if surface - _ground(at).y < 0.1 or (_nav.contact_flags(_ground(at)) & Walkability.SHALLOWS) == 0:
					continue
				# A gentle bed reaches 1.3 m of water within 40 m.
				var previous := _ground(at).y
				for reach in range(1, 41):
					var bed := _ground(at + direction * float(reach)).y
					if previous - bed > 0.35 or bed - previous > 0.2:
						break
					if surface - bed > 1.35:
						return {"at": at - direction * 2.0, "direction": direction, "surface": surface}
					previous = bed
				break
	return {}


func _spawn_deer(at: Vector2) -> CharacterBody3D:
	var actor := CharacterBody3D.new()
	actor.set_script(_wildlife_script)
	_game.wildlife_container.add_child(actor)
	actor.setup("DEER", Vector3(at.x, 0.0, at.y))
	return actor


func _stream() -> void:
	if is_instance_valid(_leader) and is_instance_valid(_player.camera):
		_terrain.stream(_player.camera.global_position, _leader.global_position)


func _physics_frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _settle() -> void:
	for frame in range(420):
		if _terrain.collision_covers(_leader.global_position, 1):
			await _physics_frames(5)
			return
		await process_frame
	_check(false, "collision streams in around the chieftain")


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _walk(ticks: int) -> void:
	_key(KEY_W, true)
	await _physics_frames(ticks)
	_key(KEY_W, false)
	await _physics_frames(2)


func _capture(name: String) -> void:
	if _output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(_output.path_join(name + ".png"))
	_check(status == OK, "saved " + name)


func _check_camera_and_walk() -> void:
	var before := _leader.global_position
	_check(before.y > 45.0 and absf(_nav.ground(before).y - before.y) < 0.14,
		"the chieftain spawns on the elevated ground")
	await _walk(52)
	var after := _leader.global_position
	_check(absf(before.x - after.x) > 2.0 and absf(before.y - after.y) > 0.35 and _leader.is_on_floor(),
		"third-person movement follows the baked grade (%.2f m elevation change)" % absf(before.y - after.y))
	_check(_player.camera.global_position.y > _nav.ground(_player.camera.global_position).y,
		"the orbit camera keeps terrain clearance")
	_key(KEY_Z, true)
	_key(KEY_Z, false)
	await _physics_frames(3)
	_check(_player.is_first_person and _hud._fp_reticle.visible, "Z enters first person and updates the live reticle")
	_player.fp_pitch = -37.0
	await _physics_frames(3)
	var reticle: Vector3 = _player._get_ground_mouse_pos()
	var eye: Vector3 = _player.camera.global_position
	_check(absf(reticle.y - _nav.ground(reticle).y) < 0.01 and eye.y > _nav.ground(eye).y + 0.9,
		"first-person eye and build reticle respect the terrain height")
	await _capture("crown_ridges_first_person")
	_hud._pov_btn.pressed.emit()
	await _physics_frames(3)
	_check(not _player.is_first_person and not _hud._fp_reticle.visible, "the HUD POV button restores the grounded orbit camera")


func _check_build() -> void:
	_game.add_resource(0, "wood", 100.0)
	_game.add_resource(0, "stone", 100.0)
	_player.enter_build_mode("CAMPFIRE")
	_player._blueprint_ghost.global_position = _ground(Vector2(-105.0, -51.0))
	var message: String = _player.blueprint_placement_message()
	_check(message.begins_with("The ground is too steep"), "the Build placement hint explains slope rejection")
	var count: int = _game.buildings_container.get_child_count()
	_player._try_place_blueprint()
	_check(_game.buildings_container.get_child_count() == count, "the steep placement leaves the campaign unchanged")
	var camp: Vector2 = _layout.colony("home")["at"]
	_leader.global_position = _ground(camp + Vector2(11.0, 1.0))
	_leader.velocity = Vector3.ZERO
	await _settle()
	_player._blueprint_ghost.global_position = _ground(camp)
	_check(_player.blueprint_placement_message().is_empty(), "the flat dry pad accepts a Campfire")
	_player._try_place_blueprint()
	var built: Array = _game.get_faction_buildings(0, "CAMPFIRE", true)
	_check(built.size() == 1 and absf(built[0].global_position.y - _ground(camp).y) < 0.01
		and _nav.is_cell_blocked(_nav.world_to_cell(_ground(camp))),
		"Build places the Campfire on the ground and registers its navigation footprint")


func _check_mount() -> void:
	_game.factions[0]["level"] = 7
	_leader.global_position = _ground(Vector2(-105.0, -51.0))
	_leader.velocity = Vector3.ZERO
	_player.cam_yaw = 90.0
	await _settle()
	var deer := _spawn_deer(Vector2(-106.0, -52.5))
	deer.domesticate(0, deer.global_position)
	deer.training_feeds = Farming.MOUNT_TRAINING
	deer.rotation.y = deg_to_rad(90.0)
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _physics_frames(4)
	_check(_player.is_mounted(), "E mounts trained wildlife on a slope")
	var before := _leader.global_position
	await _walk(96)
	var after := _leader.global_position
	_check(absf(after.y - before.y) > 0.4 and after.distance_to(deer.global_position) < 0.08
		and absf(after.y - _nav.ground(after).y) < 0.20, "ridden movement follows the slope and keeps the deer aligned")
	await _capture("crown_ridges_mounted")
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _physics_frames(6)
	_check(not _player.is_mounted() and absf(_leader.global_position.y - _nav.ground(_leader.global_position).y) < 0.24,
		"E dismounts onto local ground")
	deer.free()


func _check_wildlife_and_hazards() -> void:
	var pool := Vector2(-485.0, 2850.0)
	var deer := _spawn_deer(pool)
	_check(absf(deer.global_position.y - _ground(pool).y) < 0.01, "wildlife spawns at the sampled terrain height")
	var before: float = deer.hp
	await _physics_frames(3)
	var first: float = deer.hp
	await _physics_frames(25)
	_check(before > first and first > deer.hp and (_nav.contact_flags(deer.global_position) & Walkability.LAVA) != 0,
		"lava applies repeated contact damage through the wildlife damage path")
	var return_point := _leader.global_position
	var leader_before: float = _leader.hp
	var deer_before: float = deer.hp
	_leader.global_position = deer.global_position - Vector3.RIGHT * 1.1
	deer.domesticate(0, deer.global_position)
	deer.training_feeds = Farming.MOUNT_TRAINING
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _physics_frames(27)
	_check(_player.is_mounted() and _leader.hp < leader_before and deer.hp < deer_before,
		"the rider and mount both take lava contact damage")
	_player.dismount_from(deer)
	_leader.global_position = return_point
	_leader.velocity = Vector3.ZERO
	deer.free()


func _check_cached_steering() -> void:
	var actor := _spawn_human(Vector2(-135.0, -63.0), false)
	actor.set_physics_process(false)
	var goal := _ground(Vector2(-1130.0, -493.0))
	actor._steer_toward(goal, 6.0, true)
	_check(actor.velocity.is_zero_approx(), "an AI unit holds while its asynchronous route is pending")
	for frame in range(180):
		await process_frame
		actor._steer_toward(goal, 6.0, true)
		if Vector2(actor.velocity.x, actor.velocity.z).length() > 1.0:
			break
	_check(Vector2(actor.velocity.x, actor.velocity.z).length() > 1.0, "the same AI steering call resumes with the worker route")
	actor.free()
