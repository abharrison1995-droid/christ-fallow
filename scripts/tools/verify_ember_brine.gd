extends "res://scripts/tools/verify_crag_born.gd"
## Isolated campaign. Run with -- --ember-brine --brine-id=32001.

const Layout = preload("res://scripts/core/world_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const PROFILE := {"body_variant": "broad", "skin_tone": "dark", "face_preset": "ochre_mask", "tribal_attire": "ash_grey"}
const RECRUIT := 32001


func _run() -> void:
	if not _check(Harness.isolated_user_data(), "Use isolated application data"):
		quit(1)
		return
	_data = root.get_node("GameData")
	_state = root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.start_new_campaign("Ena", "Ember", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 0, false, PROFILE), "Start campaign")
	var leader: Node = _state.get_faction_leader(0)
	var faction: Node = _state.faction_controllers[0]
	var at: Vector3 = leader.global_position + Vector3(8, 0, 6)
	faction.spawn_building("SLEEPING_HUT", at + Vector3(-10, 0, 0))
	var recruit: Node = faction.spawn_colonist(at, _data.Lineage.FEN_TIDAL, _data.Gender.FEMALE,
		_data.Role.FORAGER, false, false, false, "Brine", "", {"body_variant": "twin_knots", "unit_id": RECRUIT})
	recruit.faction_id = -1
	recruit.original_faction_id = -1
	recruit._rebuild_visual()
	_check(recruit._skinned_trial._attire.is_empty(), "Outsider has no uniform")
	recruit.convert_to_faction(0)
	var stock: Dictionary = _state.factions[0]["stockpile"]
	stock[_data.WEAPON_DEFS["HUNTING_BOW"]["stock_key"]] = 4
	_check(_state.assign_player_role(recruit, _data.Role.HUNTER) and _state.equip_unit_weapon(recruit, "HUNTING_BOW"), "Equip recruit")
	_check(Trial.pilot_body(_data.Lineage.FEN_TIDAL, "twin_knots", false, RECRUIT + 1).is_empty(), "Other recruits keep their body")
	var before := _pair("ash_grey")
	_check(_state.set_tribal_attire("moss_wrap"), "Change uniform")
	_check(before == _pair("moss_wrap"), "Uniform preserves both bodies and hair")
	var path := OS.get_user_data_dir().path_join("ember-brine.json")
	if _check(_state.save_game(path), "Save"):
		_state.end_campaign()
		root.remove_child(main)
		main.queue_free()
		await process_frame
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		if _check(_state.load_game(path), "Cold load"):
			_check(before == _pair("moss_wrap"), "Cold load preserves identity")
	if _issues.is_empty():
		print("EMBER BRINE PASSED")
	quit(0 if _issues.is_empty() else 1)


func _pair(attire: String) -> Array:
	var result := []
	for unit in _state.get_faction_units(0):
		if not unit.is_leader and unit.unit_id != RECRUIT:
			continue
		var rig := unit._skinned_trial as Trial
		var body := rig.get_child(0).find_child("TribesmanMesh", true, false) as MeshInstance3D
		var expected := "EmberChief" if unit.is_leader else "Brine"
		_check(body.get_meta("pilot_body", "") == expected, expected + " mesh")
		_check(rig._skeleton.get_bone_count() == 17 and body.skin.get_bind_count() == 17
			and body.get_node(body.skeleton) == rig._skeleton, expected + " binding")
		_check(rig._attire == attire and rig._skeleton.has_node(Trial.UNIFORM_NODE), expected + " uniform")
		if unit.is_leader:
			# The pilot's own ochre band paints the skin around its pigment eyes; the lineage band found only 4.
			_check(rig.look_key == "dark/ochre_mask" and body.mesh.get_meta("face_paint_triangles", 0) >= 16,
				"Creator look and face paint")
		else:
			_check(unit.equipped_weapon_id == "HUNTING_BOW", "Recruit gear")
		var arrays := body.mesh.surface_get_arrays(0)
		print(expected, " ", attire, " vertices ", arrays[Mesh.ARRAY_VERTEX].size(), " paint ", body.mesh.get_meta("face_paint_triangles", 0))
		result.append([unit.unit_id, hash(arrays[Mesh.ARRAY_COLOR]), hash(arrays[Mesh.ARRAY_VERTEX])])
	_check(result.size() == 2, "Both units present")
	result.sort()
	return result
