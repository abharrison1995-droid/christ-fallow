extends SceneTree
## Live seeded 30v30 + 2 chiefs battle benchmark with exact per-unit breakdown,
## LOD distance accounting, and optional --both-sides full 62/62 normal roster mode.
const Data = preload("res://scripts/core/game_data.gd")
const Trial = preload("res://scripts/entities/crag_born_trial.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var uargs := OS.get_cmdline_user_args()
	var state := root.get_node("GameState")
	var session: Node = load("res://scripts/systems/custom_battle_session.gd").new()
	root.add_child(session)
	await process_frame
	seed(421)
	var size := 15 if "--small" in uargs else 30
	var army := {"counts": {"SPEARMAN_T0": size}, "units": size, "chieftain_tier": 0, "cap": 1500, "spent": 30 * size}
	if not state._use_campaign_world() or not await session.launch({"cap": 1500, "seed": 421,
			"spectate": true, "player": army, "cpu": army.duplicate(true)}):
		push_error("FAIL battle launch")
		quit(1)
		return

	var pilot := "--legacy-roster" not in uargs
	var both_sides := "--both-sides" in uargs
	var held := 0
	if both_sides:
		# Re-dress CPU non-leaders across mixed normal lineages without regional outfit override
		# so both sides (62/62 fighters) exercise full normal42 models under real battle physics + AI.
		var factory := root.get_node("MeshFactory")
		var mix := [Data.Lineage.CRAG_BORN, Data.Lineage.GOLIATH, Data.Lineage.SWIFT_KIN,
			Data.Lineage.STALKER, Data.Lineage.ASH_WALKER, Data.Lineage.FEN_TIDAL, Data.Lineage.PEAKSMEN]
		var idx := 0
		for u in state.get_faction_units(1):
			if u.is_leader:
				continue
			var lid: int = mix[idx % mix.size()]
			var variant := Trial.select_body_variant(u.gender, u.is_child, u.unit_id, u.body_variant)
			if not ("--normal-roster" in uargs or "--mixed-roster" in uargs or "--possessed-roster" in uargs or "--worshipper-roster" in uargs):
				if (lid == Data.Lineage.GOLIATH and variant in ["braided", "twin_knots"]) or (lid == Data.Lineage.PEAKSMEN and variant == "twin_knots"):
					held += 1
			var old_rig: Node = u._skinned_trial
			var col: Color = state.faction_color(1)
			var rig := Trial.new()
			if rig.setup_kit(factory, col, variant, u._active_class_key, lid, "", false, "hearth_ochre", u.skin_tone, u.face_preset):
				if is_instance_valid(old_rig):
					u.remove_child(old_rig)
					old_rig.queue_free()
				rig.name = "SkinnedLineageRig"
				rig.set_rig_scale(rig._base_scale * Vector3(-1, 1, 1))
				u.add_child(rig)
				u._skinned_trial = rig
				rig.equip_gear(factory, u.get_equipped_weapon_id(), u.get_equipped_armor_id(), u.weapon_tier, u.extra_equipment())
				rig.update_action("IDLE", 0.0, 0.0, false, 0.0)
			else:
				rig.free()
			idx += 1

	var leader = state.get_faction_leader(0)
	var rig = leader._skinned_trial
	var body: MeshInstance3D = rig.find_child("TribesmanMesh", true, false)
	var reviewed := 0
	var normal_count := 0
	var breakdown := {}
	var sets := {}
	for fid in [0, 1]:
		for u in state.get_faction_units(fid):
			var r = u._skinned_trial
			if r != null:
				var slot: Node = r._skeleton.get_node_or_null("Weapon")
				if slot != null and slot.get_child_count() and "/gear/review" in slot.get_child(0).scene_file_path:
					reviewed += 1
			var is_norm: bool = r != null and r.normal_pilot
			if is_norm:
				normal_count += 1
				sets[r.roster_set] = int(sets.get(r.roster_set, 0)) + 1
			var src_scene := ""
			if r != null and r.get_child_count() > 0:
				src_scene = r.get_child(0).scene_file_path.get_file()
			var bkey := "f%d:%s:%s:%s:%s" % [fid, Data.Lineage.keys()[u.lineage], "CHIEF" if u.is_leader else u._active_class_key, "normal" if is_norm else "fallback", src_scene]
			breakdown[bkey] = int(breakdown.get(bkey, 0)) + 1

	print("BATTLE sides ", state.get_faction_units(0).size(), " ", state.get_faction_units(1).size(),
		" chief ", body.mesh.get_faces().size() / 3, " pilot ", rig.normal_pilot,
		" normal_units ", normal_count, " both_sides=", both_sides)
	for k in breakdown:
		print("  UNIT_GROUP ", k, " x", breakdown[k])

	if rig.normal_pilot != pilot or state.get_faction_units(0).size() != size + 1 or state.get_faction_units(1).size() != size + 1:
		push_error("FAIL battle roster")
		quit(1)
		return
	print("ROSTER SETS ", sets)
	if "--mixed-roster" in uargs and not (sets.has("possessed") and sets.has("worshipper") and sets.has("normal")):
		push_error("FAIL incomplete mixed roster")
		quit(1)
		return
	if both_sides and pilot and not "--normal-chief" in uargs and normal_count != 2 * (size + 1) - held:
		push_error("FAIL unexpected pilot unit count %d" % normal_count)
		quit(1)
		return

	var samples := []
	var last := Time.get_ticks_usec()
	for i in 225:
		await process_frame
		var now := Time.get_ticks_usec()
		if i >= 45:
			samples.append((now - last) / 1000.0)
		last = now
	var cam := state.player_controller.camera as Camera3D
	var far_cnt := 0
	var near_cnt := 0
	var d_min := INF
	var d_max := 0.0
	for fid in [0, 1]:
		for u in state.get_faction_units(fid):
			if cam != null:
				var d: float = u.global_position.distance_to(cam.global_position)
				d_min = minf(d_min, d)
				d_max = maxf(d_max, d)
			var r = u._skinned_trial
			if r != null and r.normal_pilot:
				if r._normal_is_far:
					far_cnt += 1
				else:
					near_cnt += 1
	samples.sort()
	# Two slowest frames out of 180 (ceil of one percent).
	print("BATTLE weapon_previews=", reviewed, " low1_fps=", 2000.0 / (samples[-1] + samples[-2]))
	if "--weapons30" in uargs and reviewed < size * 2:
		push_error("FAIL preview coverage")
		quit(1)
		return
	print("BATTLE median_fps=", 1000.0 / samples[90], " median_ms=", samples[90], " p95_ms=", samples[170],
		" cam_dist=[%.1f..%.1f]" % [d_min, d_max], " normal_near=", near_cnt, " normal_far=", far_cnt,
		" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	session.return_to_title()
	await session.title_restored
	await process_frame
	print("BATTLE VERIFICATION PASSED")
	quit(0)
