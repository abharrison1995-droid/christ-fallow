extends SceneTree
## Projectile impacts and wildlife damage on the mounted Crown Ridges campaign.

const Data = preload("res://scripts/core/game_data.gd")
const Zones = preload("res://scripts/entities/wildlife_hit_zones.gd")

var _state: Node
var _projectile: Script
var _leader: Node
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Use both isolated app data variables.")
		quit(1)
		return
	seed(7711)
	_state = root.get_node("GameState")
	_projectile = load("res://scripts/entities/projectile_3d.gd")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not _state.start_new_campaign("Ena", "Projectile impacts", Data.Lineage.CRAG_BORN):
		push_error("Could not start Crown Ridges.")
		quit(1)
		return
	_leader = _state.get_faction_leader(0)
	var home: Vector3 = _state.factions[0]["camp_position"]
	var field := home + Vector3(49, 0, 60)
	await _verify_human(field)
	_verify_wildlife(field + Vector3(18, 0, 0))
	_verify_staged_assets(field + Vector3(36, 0, 0))
	_state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	if _failures == 0:
		print("PROJECTILE IMPACT VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("PROJECTILE IMPACT VERIFICATION FAILED (%d of %d failed)" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _spawn_wildlife(species: String, point: Vector3) -> Node:
	var creature: Node = load("res://scripts/entities/wildlife_entity.gd").new()
	_state.wildlife_container.add_child(creature)
	creature.setup(species, point)
	creature.set_physics_process(false)
	return creature


func _shoot(point: Vector3, approach: Vector3, kind: String, damage: float) -> void:
	var shot: Node = _projectile.spawn(_leader, 0, point + approach.normalized() * 4.0, point, damage, 35.0, kind)
	for i in range(45):
		shot._physics_process(1.0 / 60.0)
		if shot.is_queued_for_deletion():
			return


func _stuck(actor: Node) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for visual in get_nodes_in_group("stuck_projectile"):
		if actor.is_ancestor_of(visual):
			result.append(visual)
	return result


func _verify_human(point: Vector3) -> void:
	var rival: Node = _state.faction_controllers[5].spawn_colonist(point, Data.Lineage.CRAG_BORN,
		Data.Gender.FEMALE, Data.Role.WARRIOR)
	rival.set_physics_process(false)
	rival.global_position = _state.ground_for_overhaul(point)
	rival.equip_loadout("OBSIDIAN_CLEAVER", "NONE")
	_state.spatial_index.update_unit(rival)
	var torso: Vector3 = rival.global_position + Vector3.UP * 1.25
	var hp_before: float = rival.hp
	_shoot(torso, rival.global_basis.z, "ARROW", 12.0)
	var attached := _stuck(rival)
	_check(rival.hp < hp_before and attached.size() == 1 and attached[0].is_visible_in_tree(),
		"A live arrow sticks visibly to the surviving human target")
	if attached.size() == 1 and rival._skinned_trial != null:
		var anchor := attached[0].get_parent() as BoneAttachment3D
		_check(anchor != null and anchor.bone_idx >= 0, "The skinned impact attaches to the hit bone")
		if anchor != null:
			var skeleton: Skeleton3D = rival._skinned_trial._skeleton
			var wound := attached[0]
			var prior := wound.global_position
			var bone := anchor.bone_idx
			skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + Vector3(0.0, 0.22, 0.0))
			skeleton.force_update_all_bone_transforms()
			await process_frame
			_check(prior.distance_to(wound.global_position) > 0.1, "The stuck arrow follows an updated bone pose")
	rival.heal(3.0)
	_check(_stuck(rival).is_empty(), "Positive healing removes the embedded arrow")

	rival.equip_loadout("STONE_SPEAR", "NONE")
	var shield: Node3D = rival._projectile_shield()
	_check(shield != null, "The equipped spear resolves its visible shield")
	if shield != null:
		var shield_mesh := shield.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var center := shield_mesh.to_global(shield_mesh.get_aabb().get_center())
		var outward: Vector3 = center - (rival.global_position + Vector3.UP)
		outward.y = 0.0
		_shoot(center, outward, "JAVELIN", 14.0)
		attached = _stuck(rival)
		_check(attached.size() == 1 and attached[0].get_parent() == shield,
			"A live javelin that crosses the shield sticks to the offhand slot")
		rival.treat_bleeding()
		_check(_stuck(rival).is_empty(), "Treatment removes the shield impact")

	rival.equip_loadout("OBSIDIAN_CLEAVER", "NONE")
	for i in range(10):
		_shoot(torso, rival.global_basis.z, "ARROW", 2.0)
	_check(_stuck(rival).size() == 8, "Repeated hits keep at most eight embedded projectiles per target")
	rival.take_damage(9999.0, _leader, 0)
	_check(rival.is_dead and _stuck(rival).is_empty(), "Death removes the embedded visuals immediately")


func _verify_wildlife(point: Vector3) -> void:
	var boar := _spawn_wildlife("SLATEBACK_BOAR", point)
	var body: Vector3 = boar.projectile_hit_center()
	var head: Vector3 = boar.projectile_head_center()
	# Aim at the posed leg marker: since the bone attachments snap into place on bind, a fixed drop under the
	# body centre passes between the fore and hind legs.
	var leg: Vector3 = boar._hit_zones.center(Zones.Zone.LEGS, body - Vector3.UP * 0.55)
	var baseline: float = boar.hp
	_shoot(body, Vector3.RIGHT, "ARROW", 30.0)
	var body_loss: float = baseline - boar.hp
	baseline = boar.hp
	_shoot(head, Vector3.RIGHT, "ARROW", 30.0)
	var head_loss: float = baseline - boar.hp
	baseline = boar.hp
	_shoot(leg, Vector3.RIGHT, "ARROW", 30.0)
	var leg_loss: float = baseline - boar.hp
	_check(is_equal_approx(body_loss, 21.9) and is_equal_approx(head_loss, 33.9) and is_equal_approx(leg_loss, 20.4),
		"Live Slateback shots resolve body, head and legs (%.2f, %.2f, %.2f HP)" % [body_loss, head_loss, leg_loss])
	_check(_stuck(boar).size() == 3 and _stuck(boar)[0].get_parent() is BoneAttachment3D,
		"Living wildlife keeps projectile impacts on rig attachments")
	boar.hp = boar.max_hp
	var measured := []
	for weapon in ["WAR_CLUB", "OBSIDIAN_CLEAVER", "STONE_SPEAR"]:
		boar.hp = boar.max_hp
		boar.take_damage(30.0, _leader, 0, Data.WEAPON_DEFS[weapon])
		measured.append(boar.max_hp - boar.hp)
	_check(is_equal_approx(measured[0], 23.4) and is_equal_approx(measured[1], 20.4)
		and is_equal_approx(measured[2], 21.9), "Slateback body plating distinguishes blunt, slash and stab")
	boar.take_damage(9999.0, _leader, 0)
	_check(boar.is_dead and _stuck(boar).is_empty(), "Wildlife death removes embedded arrows")


func _verify_staged_assets(point: Vector3) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--staged-wildlife="):
			_verify_marker_model(arg.trim_prefix("--staged-wildlife="), point)
		elif arg.begins_with("--staged-arrow=") or arg.begins_with("--staged-javelin="):
			var path := arg.get_slice("=", 1)
			var model := _read_glb(path)
			_check(model != null and not model.find_children("*", "MeshInstance3D", true, false).is_empty()
				and model.find_children("*", "CollisionShape3D", true, false).is_empty(),
				"Staged snapped projectile loads as a rigid visual with no collision")
			if model != null:
				model.free()


func _verify_marker_model(path: String, point: Vector3) -> void:
	var model := _read_glb(path)
	_check(model != null, "The staged wildlife GLB loads without promoting it")
	if model == null:
		return
	var boar := _spawn_wildlife("SLATEBACK_BOAR", point)
	for previous in boar._animal_pivot.get_children():
		boar._animal_pivot.remove_child(previous)
		previous.queue_free()
	model.rotation.y = PI
	boar._animal_pivot.add_child(model)
	boar._hit_zones.bind(boar._visual_root)
	var found := {}
	for marker in model.find_children("HitZone_*", "MeshInstance3D", true, false):
		var zone := Zones._marker_zone(marker)
		if found.has(zone):
			continue
		var center: Vector3 = marker.to_global(marker.get_aabb().get_center())
		var hit: Dictionary = boar.projectile_contact(center, center + Vector3.RIGHT * 0.05)
		_check(not marker.visible and hit.get("zone") == zone, "Staged marker hides and resolves zone %d" % zone)
		found[zone] = true
		if zone == Zones.Zone.HEAD and not hit.is_empty():
			boar.embed_projectile(hit, "JAVELIN", 1, Basis.IDENTITY)
			var impacts := _stuck(boar)
			_check(impacts.size() == 1 and impacts[0].get_parent() is BoneAttachment3D,
				"The authored head marker sends impacts to a bone attachment")
	_check(found.size() == 3, "The supplied staged animal exposes all three zones")


func _read_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var import_state := GLTFState.new()
	if doc.append_from_file(path, import_state) != OK:
		return null
	return doc.generate_scene(import_state) as Node3D
