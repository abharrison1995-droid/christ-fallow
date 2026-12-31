extends "res://scripts/tools/verify_map_fog.gd"
## Native map controls and disclosure checks; inherited setup starts an isolated campaign.
const Intel = preload("res://scripts/core/settlement_map_intel.gd")
const SaveFormat = preload("res://scripts/core/campaign_save.gd")

func _verify_scouting_and_save() -> void:
	var sight: RefCounted = _game.map_exploration
	var leader: Node3D = _game.get_faction_leader(0)
	var home: Vector3 = leader.global_position
	var rival: Vector3 = _game.factions[1].camp_position
	var home_faction: Dictionary = _game.factions[0]
	var old_founded := bool(home_faction.is_founded)
	home_faction.is_founded = false
	_check(Intel.marker(_game, 0).is_empty(), "Unfounded home has no settlement marker")
	home_faction.is_founded = true
	_check(not Intel.marker(_game, 0).is_empty(), "Founded home has a settlement marker")
	_check(Intel.marker(_game, 1).is_empty(), "Unscouted rival is not disclosed")
	_check(Intel.marker(_game, 5).is_empty(), "Wild bands are not settlements")
	_key(KEY_M)
	await _frames(4)
	_map.focus_camp(0)
	await _frames(3)
	var home_info := Intel.live(_game, 0, false)
	_check(_map._camp_card.visible and str(leader.unit_name) in _map._camp_chief_label.text, "Home card identifies actual chieftain")
	_check(_map._camp_population_label.text == str(home_info.pop) and _map._camp_level_label.text == str(home_info.level), "Home card shows population and level")
	_check(_map._camp_wealth_label.text == str(home_info.stores) and "raw faction stores" in _map._camp_wealth_note.text, "Home wealth explicitly raw resource units")
	_check(_map._camp_hitboxes.has(0), "Home marker has a hit target")
	await _capture("map-hover-home-pinned")
	_map._clear_camp_card()
	var motion := InputEventMouseMotion.new()
	motion.position = _map._map_area.get_global_rect().position + _map.world_to_map(home_faction.camp_position)
	motion.global_position = motion.position
	root.push_input(motion, true)
	_check(_map._camp_card.visible and _map._camp_card.mouse_filter == Control.MOUSE_FILTER_IGNORE and not _map._camp_diplomacy_btn.visible and _map._camp_hint_label.visible, "Hover card is passive, no interactive button")
	await _capture("map-hover-home-passive")
	_click_map(home_faction.camp_position)
	await _frames(2)
	_check(_map._pinned_camp_fid == 0 and _map.waypoint is Vector3 and not _map._camp_hint_label.visible, "Click pins home without losing waypoint placement")
	_key(KEY_BACKSPACE)
	_map._clear_camp_card()
	_key(KEY_C)
	await _frames(2)
	_check(_map._pinned_camp_fid == 0, "Keyboard C pins disclosed home marker")
	_map._clear_camp_card()

	_key(KEY_M)
	await _frames(2)
	_move_scout(leader, rival + Vector3(0,0,-15))
	await _frames(18)
	var observed: Dictionary = sight.get_last_known_camp(1).duplicate(true)
	_check(observed.has("intel") and observed.has("name"), "Direct scouting writes typed intel and known identity")
	if not observed.has("intel"):
		return
	var record: Dictionary = observed.intel
	_check(Intel.valid_snapshot(record, int(observed.day)), "Snapshot contains bounded values and separate intel day")
	_check(int(record.pop) % 5 == 0 and int(record.stores) % 25 == 0 and bool(record.approximate), "Rival census and stores use coarse estimates")
	_key(KEY_M)
	await _frames(2)
	_map.focus_camp(1)
	await _frames(3)
	_check(_map._camp_card.visible and "Live sight" in _map._camp_seen_label.text, "Scouted centre displays current estimates")
	_check("%d-%d" % [int(record.pop), int(record.pop)+4] in _map._camp_population_label.text, "Live rival shows a population range")
	await _capture("map-hover-rival-live")
	_key(KEY_M)
	await _frames(3)
	_move_scout(leader, home)
	await _frames(18)
	_check(not sight.is_visible(rival), "Return home removes live rival centre sight")
	var stale: Dictionary = sight.get_last_known_camp(1).duplicate(true)
	var mark := Intel.marker(_game, 1)
	_check(not bool(mark.live) and Intel.details(_game, 1, mark) == stale.intel, "Stale details use only snapshot")
	var f: Dictionary = _game.factions[1]
	var original: Dictionary = {"name": f.name, "level": f.level, "food": f.resources.food, "is_defeated": f.is_defeated}
	f.name = "HIDDEN_NAME_TEST"
	f.level = int(f.level) + 23
	f.resources.food = float(f.resources.food) + 9000.0
	f.is_defeated = true
	_check(Intel.marker(_game, 1) == mark and Intel.details(_game, 1, mark) == stale.intel, "Unobserved name, wealth, level and defeat do not leak")
	f.name = original.name
	f.level = original.level
	f.resources.food = original.food
	f.is_defeated = original.is_defeated
	_key(KEY_M)
	await _frames(2)
	_map.focus_camp(1)
	await _frames(3)
	_check("Last seen: Day" in _map._camp_seen_label.text and "%d-%d" % [int(stale.intel.pop), int(stale.intel.pop)+4] in _map._camp_population_label.text, "Stale card displays original estimate, labelled last seen")
	_check(_map._camp_diplomacy_btn.visible, "Pinned rival retains diplomacy access")
	var rect: Rect2 = _map._camp_card.get_rect()
	_check(Rect2(Vector2.ZERO, _map._map_area.size).encloses(rect), "Pinned card is clamped inside map")
	await _capture("map-hover-rival-stale")
	_key(KEY_C)
	await _frames(3)
	_check(_map._pinned_camp_fid >= 0 and _map._pinned_camp_fid != 1, "Keyboard cycles to another disclosed settlement")
	_map._clear_camp_card()
	_map.focus_camp(1)
	_key(KEY_R)
	await _frames(3)
	_check(not _map._camp_card.visible and _map._pinned_camp_fid < 0, "Armed rally suppresses the card")
	_key(KEY_R)
	_map.focus_camp(1)
	_key(KEY_F)
	await _frames(3)
	_check(not _map._camp_card.visible, "Armed scout suppresses the card")
	_key(KEY_F)
	_key(KEY_M)
	await _frames(2)
	# Compare an unshrouded map too; changing a fixture's fog setting never writes live campaign data.
	_game.set_map_fog_enabled(false)
	_key(KEY_M)
	await _frames(3)
	_map.focus_camp(1)
	await _frames(3)
	_check(_map._camp_card.visible and "Live sight" in _map._camp_seen_label.text, "Fog off shows current faction information")
	await _capture("map-hover-unshrouded")
	_check(_map._camp_level_label.text == str(int(f.level)), "Separated level metric uses actual faction level")
	for label in [_map._camp_population_label, _map._camp_level_label, _map._camp_wealth_label, _map._camp_wealth_note]:
		_check(_map._camp_card.get_global_rect().encloses(label.get_global_rect()), "Metric label fits native card at current UI scale")
	_check("C: settlements" in _map._controls.text, "Keyboard cycle is discoverable in the map controls")
	_key(KEY_M)
	await _frames(2)
	_game.set_map_fog_enabled(true)
	await _frames(18)
	var packed: Dictionary = sight.serialize()
	var decoded: Dictionary = SaveFormat._unpack_map_exploration(JSON.parse_string(JSON.stringify(packed)))
	_check(decoded.get("last_known_camps", {}).get(1, {}).get("intel", {}) == stale.intel, "v5 map decode preserves intel exactly")
	var malformed := packed.duplicate(true)
	malformed.last_known_camps["1"].intel.pop = -1
	var clean: Dictionary = SaveFormat._unpack_map_exploration(malformed)
	_check(not clean.is_empty() and not clean.last_known_camps[1].has("intel"), "Malformed optional intel is discarded without destroying valid map save")
	var older := packed.duplicate(true)
	older.last_known_camps["1"].erase("intel")
	older.last_known_camps["1"].erase("name")
	var legacy: Dictionary = SaveFormat._unpack_map_exploration(older)
	_check(not legacy.is_empty() and not legacy.last_known_camps[1].has("intel"), "Older v5 observation remains valid without new fields")
	_key(KEY_F9)
	await _frames(2)
	_check(FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH), "Native F9 saves map intel")
	_key(KEY_P)
	await _frames(2)
	if not _press(_hud._overlays._pause_screen, "Return to Title"):
		return
	await _frames(2)
	if not _press(_hud._overlays._confirmation, "Return to Title"):
		return
	await _frames(5)
	_check(not _game.game_active and sight.last_known_camps.is_empty(), "Title clears previous intel")
	if not _press(_title, "Continue"):
		return
	await _frames(8)
	_bind_maps()
	_hold_background()
	var restored: Dictionary = sight.get_last_known_camp(1).get("intel", {})
	if restored != stale.intel:
		print("INTEL ROUNDTRIP expected=", stale.intel, " restored=", restored)
		for key in stale.intel:
			print("INTEL FIELD ", key, " expected type=", typeof(stale.intel[key]), " actual type=", typeof(restored.get(key)))
	_check(_game.game_active and restored == stale.intel, "Native title Continue restores exact stale intel")
	_key(KEY_M)
	await _frames(3)
	_map.focus_camp(1)
	await _frames(3)
	_check(_map._camp_card.visible and "Last seen: Day" in _map._camp_seen_label.text, "Continued campaign renders stale card")
	await _capture("map-hover-continue")
