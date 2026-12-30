extends "res://scripts/tools/verify_arena_trials.gd"
## Campaign identities must survive a purely visual pilot. No pilot field in v5.

func _snapshot() -> Dictionary:
	var records := {}
	for unit in _state.get_faction_units(0):
		var rig: Node = unit._skinned_trial
		if rig != null and not unit.is_child:
			records[unit.unit_id] = [unit.lineage, unit.gender, unit.role, unit.body_variant, unit.skin_tone,
				unit.face_preset, rig.roster_set, rig.get_child(0).scene_file_path, unit.get_equipped_weapon_id()]
	return records


func _run() -> void:
	_state = root.get_node("GameState")
	_mount()
	await frames(3)
	seed(48219)
	_state.start_new_campaign("Kaelen", "Roster", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 48219)
	await frames(5)
	_state.skip_awakening_guide()
	var fc: Node = _state.faction_controllers[0]
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	for i in 12:
		fc.spawn_colonist(camp + Vector3.RIGHT * i, GameData.Lineage.CRAG_BORN, i % 2, GameData.Role.WARRIOR)
	await frames(6)
	var before := _snapshot()
	var sets := {}
	for item in before.values():
		sets[item[6]] = true
	print("SAVE ROSTER ", before.size(), " sets ", sets)
	check(sets.has("possessed") and sets.has("worshipper") and sets.has("normal"), "Mixed models and normal chief present")
	var path := "user://roster.json"
	check(_state.save_game(path), "Save v5")
	check(_state.load_game(path), "Warm restore")
	await frames(4)
	check(_snapshot() == before, "Warm roster identity, appearance and gear")
	_unmount()
	await frames(4)
	_mount()
	await frames(3)
	check(_state.load_game(path), "Cold restore")
	await frames(4)
	check(_snapshot() == before, "Cold roster identity, appearance and gear")
	_unmount()
	await frames(3)
	if not _failed:
		print("VARIANT SAVE VERIFICATION PASSED")
	quit(int(_failed))
