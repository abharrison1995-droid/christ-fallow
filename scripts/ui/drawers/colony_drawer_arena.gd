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

		var hdr := Look.label("Grand Arena", &"SectionTitle", 20)
		vb.add_child(hdr)

		var lock_reason: String = GameState.get_building_lock_reason(0, "GRAND_ARENA")
		var desc := Look.label(
			"Unlock the Grand Arena at Tribal Level 8. Build it in Defences [B], then meet the Arena Master at the red gate.",
			&"QuietLabel",
			14
		)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(desc)

		var status_txt := lock_reason if not lock_reason.is_empty() else "Unlocked — Ready to construct in [B] Build (48 Wood · 60 Stone · 16 Bone · 4 Heartwood)."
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
		var title: String = GameState.arena_bout.card.name if active and not GameState.arena_bout.card.is_empty() else ArenaRules.Grand.gauntlet(GameState.gauntlet_stage).name
		box.add_child(Look.label("Grand Arena · " + title, &"SectionTitle", 19))
		var action := Button.new()
		box.add_child(action)
		if active:
			action.text = "Forfeit bout"
			drawer.tag(action, "arena-forfeit")
			action.pressed.connect(GameState.forfeit_arena_bout)
		else:
			action.text = "Talk to the Arena Master"
			drawer.tag(action, "arena-master")
			action.disabled = not ArenaRules.Grand.at_master(host, GameState.get_faction_leader(0))
			if action.disabled:
				box.add_child(Look.label("Meet the Arena Master at the tusked red gate.", &"QuietLabel", 14))
			action.pressed.connect(func():
				GameState.hud_controller.close_drawer()
				preload("res://scripts/ui/arena_master.gd").open(host)
			)
		return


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
		GameState.get_building_lock_reason(0, "GRAND_ARENA") if not has_arena else "",
		status.get("active", false) == true,
		float(status.get("cooldown", 0.0)) > 0.0,
		spectating,
		ldr_id,
		ldr_ooc,
	]
	return sig
