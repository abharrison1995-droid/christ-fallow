extends RefCounted
## Arena setup, fighter selection and live bout UI for the Colony drawer.

const Data = preload("res://scripts/core/game_data.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")


static func _get_unit_recovery(u: Node) -> float:
	if u == null or not is_instance_valid(u):
		return 0.0
	var rec_v: Variant = u.get("arena_recovery_remaining")
	return maxf(0.0, float(rec_v)) if rec_v != null else 0.0


static func _is_unit_ooc(u: Node) -> bool:
	if u == null or not is_instance_valid(u):
		return false
	if u.has_method("is_out_of_commission") and u.is_out_of_commission() == true:
		return true
	return _get_unit_recovery(u) > 0.0


static func _unit_arena_badges(u: Node) -> String:
	var badges := ""
	if u.get("is_arena_champion") == true:
		badges += " [Arena Champion]"
	var rec_rem: float = _get_unit_recovery(u)
	if _is_unit_ooc(u):
		if rec_rem > 0.0:
			badges += " [Out of Commission · %ds]" % maxi(1, int(ceilf(rec_rem)))
		else:
			badges += " [Out of Commission]"
	return badges


static func _populate_arena_card(drawer: VBoxContainer, _f0: Dictionary) -> void:
	var status: Dictionary = GameState.get_arena_status()
	if status.get("has_arena", false) != true:
		var card: PanelContainer = drawer._card(drawer, Look.GOLD)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var hdr := Look.label("Trial Arena", &"SectionTitle", 20)
		vb.add_child(hdr)

		var lock_reason: String = GameState.get_building_lock_reason(0, "ARENA_PIT")
		var desc := Look.label(
			"Unlock the Trial Arena at Tribal Level 3 + Barracks Drillmasters ([K] Perks) and build it in [B] Build (Defences) to host Chieftain Trials and Warband Exhibitions.",
			&"QuietLabel",
			14
		)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(desc)

		var status_txt := lock_reason if not lock_reason.is_empty() else "Unlocked — Ready to construct in [B] Build (24 Wood · 20 Stone · 8 Bone)."
		var status_lbl := Look.label(status_txt, &"QuietLabel", 14)
		status_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD if lock_reason.is_empty() else Look.MUTED))
		status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(status_lbl)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 10)
		vb.add_child(btn_row)

		var perks_btn := Button.new()
		perks_btn.text = "Open Perks [K]"
		if not lock_reason.is_empty():
			perks_btn.theme_type_variation = &"PrimaryButton"
		perks_btn.pressed.connect(func():
			perks_btn.release_focus()
			drawer.navigate_requested.emit("PERKS")
		)
		drawer.tag(perks_btn, "arena-open-perks")
		btn_row.add_child(perks_btn)

		var build_btn := Button.new()
		build_btn.text = "Open Build [B]"
		if lock_reason.is_empty():
			build_btn.theme_type_variation = &"PrimaryButton"
		build_btn.pressed.connect(func():
			build_btn.release_focus()
			drawer.navigate_requested.emit("BUILD")
		)
		drawer.tag(build_btn, "arena-open-build")
		btn_row.add_child(build_btn)
		return

	var host := ArenaRules.get_arena_building(GameState)
	if host != null and host.building_type == "GRAND_ARENA":
		drawer._arena_state = _arena_signature()
		var panel: PanelContainer = drawer._card(drawer, Look.GOLD)
		var box := VBoxContainer.new()
		panel.add_child(box)
		var active := GameState.is_arena_bout_active()
		var title: String = GameState.arena_bout.card.name if active else ArenaRules.Grand.gauntlet(GameState.gauntlet_stage).name
		box.add_child(Look.label("Grand Arena · " + title, &"SectionTitle", 19))
		var action := Button.new()
		box.add_child(action)
		if active:
			action.text = "Forfeit bout"
			action.pressed.connect(GameState.forfeit_arena_bout)
		else:
			action.text = "Talk to the Arena Master"
			action.disabled = not ArenaRules.Grand.at_master(host, GameState.get_faction_leader(0))
			if action.disabled:
				box.add_child(Look.label("Meet the Arena Master at the tusked red gate.", &"QuietLabel", 14))
			action.pressed.connect(func():
				GameState.hud_controller.close_drawer()
				preload("res://scripts/ui/arena_master.gd").open(host)
			)
		return
	if drawer._arena_mode != ArenaRules.MODE_CHIEFTAIN and drawer._arena_mode != ArenaRules.MODE_EXHIBITION:
		drawer._arena_mode = ArenaRules.MODE_CHIEFTAIN
	if not ArenaRules.BOUT_TIERS.has(drawer._arena_tier):
		drawer._arena_tier = 1
	_prune_arena_fighters(drawer)
	drawer._arena_state = _arena_signature()

	var is_active: bool = status.get("active", false) == true
	var tier_data: Dictionary = ArenaRules.BOUT_TIERS[drawer._arena_tier]
	var max_tier_fighters: int = int(tier_data.get("max_fighters", 4))
	var guard_limit: int = mini(2, max_tier_fighters - 1)
	var exh_limit: int = mini(4, max_tier_fighters)
	var max_allowed: int = guard_limit if drawer._arena_mode == ArenaRules.MODE_CHIEFTAIN else exh_limit

	# 1. Mode & Bout Tier Card
	var setup_card: PanelContainer = drawer._card(drawer, Look.EDGE)
	var setup_vb := VBoxContainer.new()
	setup_vb.add_theme_constant_override("separation", 8)
	setup_card.add_child(setup_vb)

	var setup_hdr := Look.label("Trial Arena · Bout Setup", &"SectionTitle", 19)
	setup_vb.add_child(setup_hdr)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	setup_vb.add_child(mode_row)
	mode_row.add_child(Look.label("Mode:", &"QuietLabel", 14))

	for mode_spec in [
		[ArenaRules.MODE_CHIEFTAIN, "Chieftain's Trial (Join Fight)"],
		[ArenaRules.MODE_EXHIBITION, "Warband Exhibition (Spectate Fighters)"],
	]:
		var m_key: String = str(mode_spec[0])
		var m_btn := Button.new()
		m_btn.text = str(mode_spec[1])
		m_btn.toggle_mode = true
		m_btn.theme_type_variation = &"ChipButton"
		m_btn.button_pressed = (drawer._arena_mode == m_key)
		m_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_btn.pressed.connect(func():
			m_btn.release_focus()
			drawer._arena_mode = m_key
			_prune_arena_fighters(drawer)
			drawer.refresh()
		)
		drawer.tag(m_btn, "arena-mode:" + m_key)
		mode_row.add_child(m_btn)

	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 8)
	setup_vb.add_child(tier_row)
	tier_row.add_child(Look.label("Bout Tier:", &"QuietLabel", 14))

	var romans := {1: "I", 2: "II", 3: "III", 4: "IV", 5: "V"}
	var tier_opt := OptionButton.new()
	tier_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_opt.fit_to_longest_item = false
	tier_opt.clip_text = true
	for tid_v in [1, 2, 3, 4, 5]:
		var tid: int = int(tid_v)
		var t_info: Dictionary = ArenaRules.BOUT_TIERS[tid]
		var idx: int = tier_opt.item_count
		tier_opt.add_item("Tier %s · %s" % [str(romans.get(tid, str(tid))), str(t_info.get("name", ""))], tid)
		tier_opt.set_item_metadata(idx, tid)
	var sel_idx: int = tier_opt.get_item_index(drawer._arena_tier)
	if sel_idx >= 0:
		tier_opt.selected = sel_idx
	tier_opt.item_selected.connect(func(idx: int):
		tier_opt.release_focus()
		drawer._arena_tier = int(tier_opt.get_item_id(idx))
		_prune_arena_fighters(drawer)
		drawer.refresh()
	)
	drawer.tag(tier_opt, "arena-tier")
	tier_row.add_child(tier_opt)

	var preview_lbl := Look.label(_format_arena_tier_preview(tier_data, drawer._arena_mode), &"QuietLabel", 13)
	preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	setup_vb.add_child(preview_lbl)

	# 2. Action Row & Live Bout Status
	var act_card: PanelContainer = drawer._card(drawer, Look.GOLD if is_active else Look.EDGE)
	var act_vb := VBoxContainer.new()
	act_vb.add_theme_constant_override("separation", 8)
	act_card.add_child(act_vb)

	var check: Dictionary = ArenaRules.can_start_bout(GameState, drawer._arena_mode, drawer._arena_tier, drawer._arena_fighter_ids)
	var can_start: bool = check.get("ok", false) == true
	var reason: String = str(check.get("reason", ""))

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	act_vb.add_child(act_row)

	drawer._arena_status_lbl = Label.new()
	drawer._arena_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer._arena_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	act_row.add_child(drawer._arena_status_lbl)

	drawer._arena_start_btn = Button.new()
	drawer._arena_start_btn.text = "Start Arena Bout"
	drawer._arena_start_btn.theme_type_variation = &"PrimaryButton"
	drawer._arena_start_btn.disabled = not can_start
	drawer._arena_start_btn.pressed.connect(func():
		drawer._arena_start_btn.release_focus()
		var chosen_mode: String = drawer._arena_mode
		if GameState.start_arena_bout(chosen_mode, drawer._arena_tier, drawer._arena_fighter_ids):
			if chosen_mode == ArenaRules.MODE_CHIEFTAIN:
				drawer.close_requested.emit()
			else:
				drawer.refresh()
		else:
			drawer.refresh()
	)
	drawer.tag(drawer._arena_start_btn, "arena-start")
	act_row.add_child(drawer._arena_start_btn)

	if is_active:
		var live_row := HBoxContainer.new()
		live_row.add_theme_constant_override("separation", 10)
		act_vb.add_child(live_row)

		drawer._arena_live_lbl = Look.label("", &"SectionTitle", 16)
		drawer._arena_live_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		drawer._arena_live_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		live_row.add_child(drawer._arena_live_lbl)

		var pc: Node = GameState.player_controller
		var spectating: bool = is_instance_valid(pc) and pc.get("is_spectating_arena") == true
		drawer._arena_spectate_btn = Button.new()
		drawer._arena_spectate_btn.toggle_mode = true
		drawer._arena_spectate_btn.button_pressed = spectating
		drawer._arena_spectate_btn.text = "Stop Spectating" if spectating else "Spectate Ring"
		drawer._arena_spectate_btn.pressed.connect(func():
			drawer._arena_spectate_btn.release_focus()
			var cur_pc: Node = GameState.player_controller
			if is_instance_valid(cur_pc) and cur_pc.has_method("set_arena_spectate"):
				var cur_status: Dictionary = GameState.get_arena_status()
				var cur_spec: bool = cur_pc.get("is_spectating_arena") == true
				var center: Vector3 = cur_status.get("arena_pos", Vector3.ZERO)
				cur_pc.set_arena_spectate(not cur_spec, center)
			drawer.refresh()
		)
		drawer.tag(drawer._arena_spectate_btn, "arena-spectate")
		live_row.add_child(drawer._arena_spectate_btn)

		drawer._arena_forfeit_btn = Button.new()
		drawer._arena_forfeit_btn.text = "Forfeit Bout"
		drawer._arena_forfeit_btn.pressed.connect(func():
			drawer._arena_forfeit_btn.release_focus()
			GameState.forfeit_arena_bout()
			drawer.refresh()
		)
		drawer.tag(drawer._arena_forfeit_btn, "arena-forfeit")
		live_row.add_child(drawer._arena_forfeit_btn)

	# 3. Fighter Selection List
	var roster_card: PanelContainer = drawer._card(drawer, Look.EDGE)
	var roster_vb := VBoxContainer.new()
	roster_vb.add_theme_constant_override("separation", 6)
	roster_card.add_child(roster_vb)

	var f_hdr_txt: String = (
		"Chieftain & Optional Guards (%d/%d selected)" % [drawer._arena_fighter_ids.size(), guard_limit]
		if drawer._arena_mode == ArenaRules.MODE_CHIEFTAIN
		else "Eligible Warriors & Trainees (%d/%d selected)" % [drawer._arena_fighter_ids.size(), exh_limit]
	)
	roster_vb.add_child(Look.label(f_hdr_txt, &"SectionTitle", 17))

	if drawer._arena_mode == ArenaRules.MODE_CHIEFTAIN:
		var leader: Node = GameState.get_faction_leader(0)
		drawer._arena_leader_lbl = Label.new()
		drawer._arena_leader_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_instance_valid(leader) and leader.get("is_dead") != true:
			drawer._arena_leader_lbl.text = _format_arena_fighter_line(leader, true)
			if _is_unit_ooc(leader):
				drawer._arena_leader_lbl.add_theme_color_override("font_color", Look.ink(Look.DANGER))
			else:
				drawer._arena_leader_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		else:
			drawer._arena_leader_lbl.text = "No living Chieftain available."
			drawer._arena_leader_lbl.add_theme_color_override("font_color", Look.ink(Look.DANGER))
		roster_vb.add_child(drawer._arena_leader_lbl)

	var eligible: Array = _get_eligible_arena_fighters()
	if eligible.is_empty():
		var empty_lbl := Look.label("No eligible adult Warriors or Trainees available. Assign Warriors or Trainees in Roster or Workforce.", &"QuietLabel", 13)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		roster_vb.add_child(empty_lbl)
	else:
		for u in eligible:
			var uid: int = int(u.get("unit_id"))
			var f_row := HBoxContainer.new()
			f_row.add_theme_constant_override("separation", 10)
			roster_vb.add_child(f_row)

			var info_lbl := Label.new()
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_lbl.text = _format_arena_fighter_line(u, false)
			f_row.add_child(info_lbl)

			var is_ooc: bool = _is_unit_ooc(u)
			var rec_rem: float = _get_unit_recovery(u)
			var is_sel: bool = (not is_ooc) and drawer._arena_fighter_ids.has(uid)
			var f_btn := Button.new()
			f_btn.toggle_mode = true
			f_btn.theme_type_variation = &"ChipButton"
			f_btn.button_pressed = is_sel
			if is_ooc:
				f_btn.text = "Out of Commission (%ds)" % maxi(1, int(ceilf(rec_rem))) if rec_rem > 0.0 else "Out of Commission"
				f_btn.disabled = true
			else:
				f_btn.text = "Selected" if is_sel else "Select"
				f_btn.disabled = (not is_sel) and (drawer._arena_fighter_ids.size() >= max_allowed)
				f_btn.pressed.connect(func():
					f_btn.release_focus()
					if drawer._arena_fighter_ids.has(uid):
						drawer._arena_fighter_ids.erase(uid)
					elif drawer._arena_fighter_ids.size() < max_allowed:
						drawer._arena_fighter_ids.append(uid)
					drawer.refresh()
				)
			drawer.tag(f_btn, "arena-fighter:%d" % uid)
			f_row.add_child(f_btn)
			drawer._arena_fighter_rows[uid] = {"label": info_lbl, "button": f_btn, "unit": u, "max_allowed": max_allowed}

	_update_arena_live_labels(drawer, status, check)


static func _get_eligible_arena_fighters() -> Array:
	var out: Array = []
	for u in GameState.get_faction_units(0, true):
		if not is_instance_valid(u) or u.is_queued_for_deletion():
			continue
		if int(u.get("faction_id")) != 0 or u.get("is_leader") == true:
			continue
		if u.get("is_child") == true or u.get("is_dead") == true or u.get("is_wounded") == true or u.get("is_revolting") == true:
			continue
		var ur: int = int(u.get("role"))
		if ur != GameData.Role.WARRIOR and ur != GameData.Role.TRAINEE:
			continue
		out.append(u)
	return out


static func _prune_arena_fighters(drawer: VBoxContainer) -> void:
	var tier_data: Dictionary = ArenaRules.BOUT_TIERS.get(drawer._arena_tier, ArenaRules.BOUT_TIERS[1])
	var max_tier_fighters: int = int(tier_data.get("max_fighters", 4))
	var max_allowed: int = mini(2, max_tier_fighters - 1) if drawer._arena_mode == ArenaRules.MODE_CHIEFTAIN else mini(4, max_tier_fighters)
	var valid_by_id := {}
	for u in _get_eligible_arena_fighters():
		if not _is_unit_ooc(u):
			valid_by_id[int(u.get("unit_id"))] = true
	var kept: Array[int] = []
	for uid in drawer._arena_fighter_ids:
		if valid_by_id.has(uid) and not kept.has(uid) and kept.size() < max_allowed:
			kept.append(uid)
	drawer._arena_fighter_ids = kept


static func _format_arena_fighter_line(u: Node, is_chieftain: bool) -> String:
	var uname: String = str(u.get("unit_name"))
	var ur: int = int(u.get("role"))
	var role_lbl: String = "Chieftain" if is_chieftain else (str(GameData.WARRIOR_CLASS_NAMES.get(int(u.get("warrior_class")), "Warrior")) if ur == GameData.Role.WARRIOR else "Trainee")
	var rank_val: int = maxi(int(u.get("melee_rank")), int(u.get("ranged_rank")))
	var raw_wid: String = str(u.get_equipped_weapon_id()) if u.has_method("get_equipped_weapon_id") else str(u.get("equipped_weapon_id"))
	var raw_aid: String = str(u.get_equipped_armor_id()) if u.has_method("get_equipped_armor_id") else str(u.get("equipped_armor_id"))
	var wdef: Dictionary = GameData.resolve_weapon_def(raw_wid, ur, int(u.get("warrior_class")), is_chieftain, false)
	var adef: Dictionary = GameData.resolve_armor_def(raw_aid, u.get("has_armor") == true, int(u.get("weapon_tier")))
	var w_name: String = str(wdef.get("name", "Unarmed")) if not wdef.is_empty() else "Unarmed"
	var a_name: String = str(adef.get("name", "Unarmored"))
	var badges := ""
	if u.get("is_arena_champion") == true:
		badges += " [Champion]"
	var rec_rem: float = _get_unit_recovery(u)
	if _is_unit_ooc(u):
		badges += " [Out of Commission · %ds]" % maxi(1, int(ceilf(rec_rem))) if rec_rem > 0.0 else " [Out of Commission]"
	var prefix: String = "Chieftain (Auto-Entered): " if is_chieftain else ""
	return "%s%s (%s · Rank %d)%s\n%s  |  %s  ·  %.0f/%.0f HP" % [prefix, uname, role_lbl, rank_val, badges, w_name, a_name, float(u.get("hp")), float(u.get("max_hp"))]


static func _format_arena_tier_preview(tier_data: Dictionary, mode: String) -> String:
	var min_f: int = int(tier_data.get("min_fighters", 1))
	var max_f: int = int(tier_data.get("max_fighters", 4))
	var fighter_cap_str: String = (
		"Chieftain + up to %d guard%s (max %d)" % [mini(2, max_f - 1), "" if mini(2, max_f - 1) == 1 else "s", max_f]
		if mode == ArenaRules.MODE_CHIEFTAIN
		else "%d–%d Warriors / Trainees" % [min_f, mini(4, max_f)]
	)
	var rewards: Dictionary = tier_data.get("rewards", {})
	var reward_parts := PackedStringArray()
	var res_dict: Dictionary = rewards.get("resources", {})
	for rk in res_dict.keys():
		if not (str(rk) in Data.active_resource_keys()):
			continue
		reward_parts.append("%d %s" % [int(res_dict[rk]), str(rk).capitalize()])
	var xp_amt: int = int(rewards.get("xp", 0))
	if xp_amt > 0:
		reward_parts.append("+%d Tribal XP" % xp_amt)
	var txp_amt: int = int(rewards.get("train_xp", 0))
	if txp_amt > 0:
		reward_parts.append("+%d Training XP" % txp_amt)
	var gear_list: Array = rewards.get("gear", [])
	for gk in gear_list:
		var g_key: String = str(gk)
		var g_name: String = str(GameData.CRAFT_RECIPES.get(g_key, {}).get("name", g_key.capitalize()))
		reward_parts.append("Gear: %s" % g_name)
	if rewards.get("champion", false) == true:
		reward_parts.append("[Arena Champion] (+15 HP, +10% DMG)")
	return "Opponents: %s\nAllowed Fighters: %s\nVictory Rewards: %s" % [
		str(tier_data.get("summary", "")),
		fighter_cap_str,
		", ".join(reward_parts),
	]


static func _update_arena_live_labels(drawer: VBoxContainer, status: Dictionary, check: Dictionary) -> void:
	var is_active: bool = status.get("active", false) == true
	var cd: float = float(status.get("cooldown", 0.0))
	var can_start: bool = check.get("ok", false) == true
	var reason: String = str(check.get("reason", ""))
	if is_instance_valid(drawer._arena_status_lbl):
		if is_active:
			drawer._arena_status_lbl.text = "Bout in progress."
			drawer._arena_status_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		elif cd > 0.0:
			drawer._arena_status_lbl.text = "Cooldown: %ds" % maxi(1, int(ceilf(cd)))
			drawer._arena_status_lbl.add_theme_color_override("font_color", Look.ink(Look.DANGER))
		elif can_start:
			drawer._arena_status_lbl.text = "Ready to fight."
			drawer._arena_status_lbl.add_theme_color_override("font_color", Look.ink(Look.MOSS))
		else:
			drawer._arena_status_lbl.text = reason
			drawer._arena_status_lbl.add_theme_color_override("font_color", Look.ink(Look.DANGER))
	if is_instance_valid(drawer._arena_start_btn):
		drawer._arena_start_btn.disabled = not can_start
	if is_instance_valid(drawer._arena_live_lbl):
		var opp_left: int = int(status.get("opponent_count", 0))
		var elapsed_s: int = int(floorf(float(status.get("elapsed", 0.0))))
		drawer._arena_live_lbl.text = "Bout Active · Opponents Left: %d · Elapsed: %ds" % [opp_left, elapsed_s]
	if is_instance_valid(drawer._arena_spectate_btn):
		var pc: Node = GameState.player_controller
		var spectating: bool = is_instance_valid(pc) and pc.get("is_spectating_arena") == true
		drawer._arena_spectate_btn.set_pressed_no_signal(spectating)
		drawer._arena_spectate_btn.text = "Stop Spectating" if spectating else "Spectate Ring"
	if is_instance_valid(drawer._arena_leader_lbl) and drawer._arena_mode == ArenaRules.MODE_CHIEFTAIN:
		var leader: Node = GameState.get_faction_leader(0)
		if is_instance_valid(leader) and leader.get("is_dead") != true:
			drawer._arena_leader_lbl.text = _format_arena_fighter_line(leader, true)
	for uid in drawer._arena_fighter_rows.keys():
		var entry: Dictionary = drawer._arena_fighter_rows[uid]
		var lbl: Label = entry["label"]
		var btn: Button = entry["button"]
		var u: Node = entry["unit"]
		if is_instance_valid(u) and u.get("is_dead") != true:
			if is_instance_valid(lbl):
				lbl.text = _format_arena_fighter_line(u, false)
			if is_instance_valid(btn) and _is_unit_ooc(u):
				var rec_rem: float = _get_unit_recovery(u)
				btn.text = "Out of Commission (%ds)" % maxi(1, int(ceilf(rec_rem))) if rec_rem > 0.0 else "Out of Commission"
				btn.disabled = true


static func _arena_signature() -> Array:
	var status: Dictionary = GameState.get_arena_status()
	var has_arena: bool = status.get("has_arena", false) == true
	var pc: Node = GameState.player_controller
	var spectating: bool = is_instance_valid(pc) and pc.get("is_spectating_arena") == true
	var leader: Node = GameState.get_faction_leader(0)
	var ldr_id: int = int(leader.get("unit_id")) if is_instance_valid(leader) else -1
	var ldr_ooc: bool = is_instance_valid(leader) and _is_unit_ooc(leader)
	var sig: Array = [
		has_arena,
		GameState.gauntlet_stage,
		ArenaRules.Grand.at_master(ArenaRules.get_arena_building(GameState), GameState.get_faction_leader(0)),
		GameState.get_building_lock_reason(0, "ARENA_PIT") if not has_arena else "",
		status.get("active", false) == true,
		float(status.get("cooldown", 0.0)) > 0.0,
		spectating,
		ldr_id,
		ldr_ooc,
	]
	if has_arena:
		for u in _get_eligible_arena_fighters():
			sig.append([
				int(u.get("unit_id")),
				int(u.get("role")),
				int(u.get("warrior_class")),
				u.get("is_arena_champion") == true,
				_is_unit_ooc(u),
			])
	return sig
