extends "res://scripts/ui/drawers/feature_drawer.gd"

const Arena = preload("res://scripts/ui/drawers/colony_drawer_arena.gd")
const Herds = preload("res://scripts/ui/drawers/colony_drawer_herds.gd")
const Households = preload("res://scripts/ui/drawers/colony_drawer_households.gd")
const Chronicle = preload("res://scripts/ui/drawers/colony_drawer_chronicle.gd")
const Options = preload("res://scripts/ui/hud_drawers.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")

const CROP_ACTIONS = Herds.CROP_ACTIONS
const CROP_APPROACHES = Herds.CROP_APPROACHES
const CROP_READY = Herds.CROP_READY
const CROP_WAITS = Herds.CROP_WAITS
const WORK_ACTIVITIES = Herds.WORK_ACTIVITIES
const GATHER_ACTIVITIES = Herds.GATHER_ACTIVITIES

var _section := "Roster"
var _weapon_bench: Node3D
var _selected_profile_unit_id: int = -1
var _queue_label: Label
var _farm_label: Label
var _mount_rows: VBoxContainer
var _mount_signature: Array = []
var _workforce_jobs_label: Label
var _roster_state: Array[Array] = []
var _craft_state: Array = []
var _hire_state: Array = []
var _arena_state: Array = []
var _outpost_state: Array = []
var _roster_rows: Dictionary = {}
var _tutorial_role_target: int = -1
var _highlighted_role_controls: int = 0
var _role_highlight_style: StyleBoxFlat = null
var _arena_mode: String = ArenaRules.MODE_CHIEFTAIN
var _arena_tier: int = 1
var _arena_fighter_ids: Array[int] = []
var _arena_status_lbl: Label = null
var _arena_live_lbl: Label = null
var _arena_start_btn: Button = null
var _arena_spectate_btn: Button = null
var _arena_forfeit_btn: Button = null
var _arena_leader_lbl: Label = null
var _arena_fighter_rows: Dictionary = {}


func has_tutorial_role_highlight() -> bool:
	return _tutorial_role_target >= 0 and _highlighted_role_controls > 0


func _get_role_highlight_style() -> StyleBoxFlat:
	if _role_highlight_style == null:
		_role_highlight_style = Look.panel(Color("3d3320"), Look.GOLD, 6, 4)
		_role_highlight_style.set_border_width_all(2)
		_role_highlight_style.content_margin_left = 11
		_role_highlight_style.content_margin_right = 11
	return _role_highlight_style


func _init() -> void:
	title = "Colony"


func reset_campaign_state() -> void:
	_section = "Roster"
	_weapon_bench = null
	_selected_profile_unit_id = -1
	_arena_mode = ArenaRules.MODE_CHIEFTAIN
	_arena_tier = 1
	_arena_fighter_ids.clear()


func select_section(sec: String, weapon_bench: Node3D = null) -> void:
	_section = sec
	_weapon_bench = weapon_bench
	refresh()


func clear_weapon_bench_focus() -> void:
	_weapon_bench = null


func build_content() -> void:
	_roster_rows.clear()
	_arena_fighter_rows.clear()
	_queue_label = null
	_farm_label = null
	_mount_rows = null
	_mount_signature.clear()
	_workforce_jobs_label = null
	_arena_status_lbl = null
	_arena_live_lbl = null
	_arena_start_btn = null
	_arena_spectate_btn = null
	_arena_forfeit_btn = null
	_arena_leader_lbl = null
	_highlighted_role_controls = 0
	var guide_target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	_tutorial_role_target = int(guide_target.get("highlight_colony_role", -1)) if bool(guide_target.get("active", false)) else -1
	var units := GameState.get_faction_units(0)
	_roster_state = _roster_signature(units)
	_craft_state = _craft_signature()
	_hire_state = _hire_signature()
	_arena_state = _arena_signature()
	_outpost_state = _outpost_signature()
	var tabs := HBoxContainer.new()
	self.add_child(tabs)
	for caption in ["Roster", "Households", "Workforce", "Crafting", "Fields & Herds", "Outposts", "Arena", "Chronicle"]:
		var sec_name: String = str(caption)
		var select := Button.new()
		select.text = sec_name
		select.toggle_mode = true
		select.button_pressed = _section == sec_name
		select.pressed.connect(func():
			select.release_focus()
			select_section(sec_name)
		)
		tag(select, "section:" + sec_name)
		tabs.add_child(select)

	if _tutorial_role_target >= 0 and not is_instance_valid(_weapon_bench):
		var guide_lbl := Look.label("Guide: Assign a villager to Builder / Crafter (Roster dropdown or Workforce [+]) to construct buildings.", &"QuietLabel", 13)
		guide_lbl.add_theme_color_override("font_color", Look.GOLD)
		guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		self.add_child(guide_lbl)

	match _section:
		"Roster": _populate_colony_roster(units)
		"Households": Households.populate(self, units)
		"Workforce": _populate_colony_alloc_card(units)
		"Crafting": _populate_colony_craft_card(GameState.factions[0])
		"Fields & Herds": _populate_farms()
		"Outposts": _populate_outposts_card()
		"Arena": _populate_arena_card(GameState.factions.get(0, {}))
		"Chronicle": Chronicle.populate(self)


func _populate_outposts_card() -> void:
	Herds._populate_outposts_card(self)


func _populate_farms() -> void:
	Herds._populate_farms(self)


func _update_farm_status() -> void:
	Herds._update_farm_status(self)


func _crop_action(field: Node, worker: Node) -> String:
	return Herds._crop_action(field, worker)


func _update_workforce_jobs(units: Array) -> void:
	Herds._update_workforce_jobs(self, units)


func _worker_job(unit: Node, fields: Array) -> String:
	return Herds._worker_job(unit, fields)


func _harvest_livestock() -> void:
	Herds._harvest_livestock(self)


func _populate_colony_craft_card(f0: Dictionary) -> void:
	var stock: Dictionary = f0.get("stockpile", {})
	var cur_tier: int = int(f0.get("tech_tier", 1))

	# 1. Leader Armory & Tribe Gear card at top of Crafting tab
	var armory_panel: PanelContainer = _card(self, Look.GOLD)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 8)
	armory_panel.add_child(avb)

	var armory_hdr := Look.label("Leader Armory & Tribe Gear", &"SectionTitle", 19)
	avb.add_child(armory_hdr)

	var leader: Node = GameState.get_faction_leader(0)
	if is_instance_valid(leader) and not bool(leader.get("is_dead")):
		var raw_wid: String = str(leader.get_equipped_weapon_id()) if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
		var raw_aid: String = str(leader.get_equipped_armor_id()) if leader.has_method("get_equipped_armor_id") else str(leader.get("equipped_armor_id"))
		var wdef: Dictionary = GameData.resolve_weapon_def(raw_wid, int(leader.get("role")), int(leader.get("warrior_class")), true, false)
		var adef: Dictionary = GameData.resolve_armor_def(raw_aid, bool(leader.get("has_armor")), int(leader.get("weapon_tier")))
		var cur_wid: String = str(wdef.get("id", ""))
		var cur_aid: String = str(adef.get("id", "NONE"))
		var w_name: String = str(wdef.get("name", "Unarmed / Tool")) if not wdef.is_empty() else "Unarmed / Tool"
		var a_name: String = str(adef.get("name", "Unarmored"))

		var summary_lbl := Label.new()
		summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary_lbl.text = "%s  ·  DMG %.0f  ·  Reach %.1fm  ·  ARM %.0f\nEquipped: %s  ·  %s  |  %s" % [
			str(leader.get("unit_name")),
			float(leader.get("attack_damage")),
			float(leader.get("attack_range")),
			float(leader.get("armor")),
			w_name,
			Options.format_weapon_knockback(wdef),
			a_name,
		]
		avb.add_child(summary_lbl)

		var gear_row := HBoxContainer.new()
		gear_row.add_theme_constant_override("separation", 12)
		avb.add_child(gear_row)

		var w_box := HBoxContainer.new()
		w_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_box.add_theme_constant_override("separation", 6)
		gear_row.add_child(w_box)
		w_box.add_child(Look.label("Weapon:", &"QuietLabel", 14))

		var lw_opt := OptionButton.new()
		lw_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lw_opt.fit_to_longest_item = false
		lw_opt.clip_text = true
		if not wdef.is_empty():
			lw_opt.add_item("%s [Equipped]" % w_name)
			lw_opt.set_item_metadata(0, cur_wid)
		else:
			lw_opt.add_item("Unarmed / Tool [Equipped]")
			lw_opt.set_item_metadata(0, "")
		for wid in GameData.WEAPON_DEFS.keys():
			var w_key: String = str(wid)
			if w_key == cur_wid:
				continue
			var cand_w: Dictionary = GameData.WEAPON_DEFS[w_key]
			var s_key: String = str(cand_w.get("stock_key", ""))
			var cnt: int = int(stock.get(s_key, 0))
			var min_t: int = int(cand_w.get("min_tier", 1))
			if w_key == "UNARMED" or (cnt > 0 and cur_tier >= min_t):
				var idx: int = lw_opt.item_count
				lw_opt.add_item(str(cand_w["name"]) if s_key.is_empty() else "%s (%d)" % [str(cand_w["name"]), cnt])
				lw_opt.set_item_metadata(idx, w_key)
		lw_opt.selected = 0
		lw_opt.disabled = (lw_opt.item_count <= 1)
		lw_opt.item_selected.connect(func(idx: int):
			lw_opt.release_focus()
			var picked_wid: String = str(lw_opt.get_item_metadata(idx))
			if not picked_wid.is_empty() and is_instance_valid(leader):
				GameState.equip_unit_weapon(leader, picked_wid)
			refresh()
		)
		tag(lw_opt, "leader-weapon")
		w_box.add_child(lw_opt)

		var a_box := HBoxContainer.new()
		a_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a_box.add_theme_constant_override("separation", 6)
		gear_row.add_child(a_box)
		a_box.add_child(Look.label("Armor:", &"QuietLabel", 14))

		var la_opt := OptionButton.new()
		la_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		la_opt.fit_to_longest_item = false
		la_opt.clip_text = true
		la_opt.add_item("%s [Equipped]" % a_name)
		la_opt.set_item_metadata(0, cur_aid)
		if cur_aid != "NONE":
			var none_idx: int = la_opt.item_count
			la_opt.add_item(str(GameData.ARMOR_DEFS["NONE"]["name"]))
			la_opt.set_item_metadata(none_idx, "NONE")
		for aid in GameData.ARMOR_DEFS.keys():
			var a_key: String = str(aid)
			if a_key == "NONE" or a_key == cur_aid:
				continue
			var cand_a: Dictionary = GameData.ARMOR_DEFS[a_key]
			var s_key: String = str(cand_a.get("stock_key", ""))
			var cnt: int = int(stock.get(s_key, 0))
			var min_t: int = int(cand_a.get("min_tier", 1))
			if not s_key.is_empty() and cnt > 0 and cur_tier >= min_t:
				var idx: int = la_opt.item_count
				la_opt.add_item("%s (%d)" % [str(cand_a.get("name", a_key)), cnt])
				la_opt.set_item_metadata(idx, a_key)
		la_opt.selected = 0
		la_opt.disabled = (la_opt.item_count <= 1)
		la_opt.item_selected.connect(func(idx: int):
			la_opt.release_focus()
			var picked_aid: String = str(la_opt.get_item_metadata(idx))
			if is_instance_valid(leader):
				GameState.equip_unit_armor(leader, picked_aid)
			refresh()
		)
		tag(la_opt, "leader-armor")
		a_box.add_child(la_opt)
	else:
		var no_ldr := Look.label("No active Tribal Leader.", &"QuietLabel", 14)
		avb.add_child(no_ldr)

	# 2. Gear Quality, Recipes (Weapons & Armor), Crafting Queue & Enlighten Captive
	var craft_panel: PanelContainer = _card(self)
	var at_bench := is_instance_valid(_weapon_bench)
	var has_pit := GameState.has_building(0, "CRAFTING_PIT", true)
	if at_bench:
		move_child(craft_panel, armory_panel.get_index())
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 8)
	craft_panel.add_child(cvb)

	if at_bench:
		cvb.add_child(Look.label("Weapon Crafting Station", &"SectionTitle", 19))

	var tier_row := HBoxContainer.new()
	tier_row.visible = not at_bench
	tier_row.add_theme_constant_override("separation", 12)
	cvb.add_child(tier_row)

	var tier_lbl := Label.new()
	tier_lbl.text = "Gear Quality: %s" % GameData.TECH_TIER_NAMES[cur_tier]
	tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_row.add_child(tier_lbl)

	if cur_tier < 3 and not at_bench:
		var next_t := cur_tier + 1
		var upg_costs: Dictionary = GameData.TIER_UPGRADE_COSTS[next_t]
		var cp := []
		for k in upg_costs.keys():
			cp.append("%d %s" % [int(upg_costs[k]), GameData.resource_label(k)])
		var upg_btn := Button.new()
		var need_level: int = GameData.TIER_UNLOCK_LEVELS[next_t]
		var gear_cost := ", ".join(cp)
		upg_btn.text = "Advance to Tier %d" % next_t
		upg_btn.tooltip_text = gear_cost
		upg_btn.disabled = not has_pit or PerkSystem.get_level(f0) < need_level
		if PerkSystem.get_level(f0) < need_level:
			upg_btn.text = "Tier %d requires Tribal Level %d" % [next_t, need_level]
		upg_btn.pressed.connect(func():
			upg_btn.release_focus()
			var fc = GameState.faction_controllers.get(0)
			if fc != null:
				fc.upgrade_stone_age_tier()
				refresh()
		)
		tag(upg_btn, "upgrade")
		tier_row.add_child(upg_btn)
		var costs_label := Look.label("Upgrade cost  ·  " + gear_cost, &"QuietLabel", 13)
		costs_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(costs_label)

	var regional_stocks := PackedStringArray()
	var resources: Dictionary = f0["resources"]
	for key: String in GameData.SIGNATURE_RESOURCES:
		var amount := int(resources.get(key, 0.0))
		if amount > 0:
			regional_stocks.append("%d %s" % [amount, GameData.resource_label(key)])
	if not at_bench and not regional_stocks.is_empty():
		var regional_label := Look.label("Regional stock  ·  " + "  ·  ".join(regional_stocks), &"QuietLabel", 14)
		regional_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(regional_label)

	if not at_bench and not has_pit:
		var pit_lbl := Look.label("Use [%s] at a Weapon Crafting Station for basic weapons. Build a Crafting Pit to queue gear and advance tiers." % Preferences.keybind_text("interact"), &"QuietLabel", 14)
		pit_lbl.modulate = Look.GOLD
		pit_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(pit_lbl)

	var weapon_keys: Array[String] = []
	var armor_keys: Array[String] = []
	for item_k in GameData.CRAFT_RECIPES.keys():
		var ik_str: String = str(item_k)
		var rec: Dictionary = GameData.CRAFT_RECIPES[ik_str]
		if at_bench and rec.get("weapon_bench") != true:
			continue
		if rec.has("armor_id"):
			armor_keys.append(ik_str)
		else:
			weapon_keys.append(ik_str)

	for group in [["Weapons", weapon_keys], ["Armor", armor_keys]]:
		var group_name: String = str(group[0])
		var group_keys: Array = group[1]
		if group_keys.is_empty():
			continue
		var grp_lbl := Look.label(group_name, &"SectionTitle", 16)
		cvb.add_child(grp_lbl)

		var craft_grid := GridContainer.new()
		craft_grid.columns = 2
		craft_grid.add_theme_constant_override("h_separation", 12)
		craft_grid.add_theme_constant_override("v_separation", 6)
		cvb.add_child(craft_grid)

		for ik in group_keys:
			var item_key: String = str(ik)
			var rec: Dictionary = GameData.CRAFT_RECIPES[item_key]
			var min_tier: int = int(rec.get("min_tier", 1))
			var stock_cnt: int = int(stock.get(item_key, 0))
			var bonus_txt: String = _format_recipe_bonus(rec)

			var r_parts := []
			var recipe_cost := PackedStringArray()
			var costs: Dictionary = rec.get("costs", {})
			for ck in costs.keys():
				r_parts.append("%d%s" % [int(costs[ck]), str(ck).substr(0, 1).to_upper()])
				recipe_cost.append("%d %s" % [int(costs[ck]), GameData.resource_label(ck)])

			var row_box := HBoxContainer.new()
			row_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_box.add_theme_constant_override("separation", 8)
			craft_grid.add_child(row_box)

			var info_lbl := Label.new()
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_lbl.text = "%s (T%d · Stock: %d)\n%s" % [str(rec["name"]), min_tier, stock_cnt, bonus_txt]
			if cur_tier < min_tier:
				info_lbl.add_theme_color_override("font_color", Look.MUTED)
			row_box.add_child(info_lbl)

			var cbtn := Button.new()
			cbtn.text = "Craft · %s" % " ".join(r_parts)
			cbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cbtn.disabled = cur_tier < min_tier or (not at_bench and not has_pit)
			cbtn.tooltip_text = ", ".join(recipe_cost)
			if cur_tier < min_tier:
				cbtn.tooltip_text += "\nRequires Stone Age Gear Tier %d" % min_tier
			cbtn.pressed.connect(func():
				cbtn.release_focus()
				var fc = GameState.faction_controllers.get(0)
				if fc != null:
					if not at_bench or is_instance_valid(_weapon_bench):
						fc.queue_craft(item_key, _weapon_bench)
					refresh()
			)
			tag(cbtn, "craft:" + item_key)
			row_box.add_child(cbtn)

	if at_bench:
		return
	_queue_label = Label.new()
	var q_arr: Array = f0.get("craft_queue", [])
	_queue_label.text = _format_queue_text(q_arr)
	_queue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_queue_label.add_theme_color_override("font_color", Color(0.75, 0.88, 0.95))
	cvb.add_child(_queue_label)

	var cap_count: int = int(f0.get("captured_cavemen", 0))
	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 12)
	cvb.add_child(cap_row)

	var cap_lbl := Label.new()
	cap_lbl.text = "Captured Nomadic Cavemen: %d (Enlighten for 8 Food + 5 Faith)" % cap_count
	cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_row.add_child(cap_lbl)

	var enl_btn := Button.new()
	enl_btn.text = "Enlighten Captive"
	enl_btn.disabled = cap_count <= 0
	enl_btn.pressed.connect(func():
		enl_btn.release_focus()
		if GameState.combat_command_system != null:
			GameState.combat_command_system.enlighten_captured_caveman()
			refresh()
	)
	tag(enl_btn, "enlighten")
	cap_row.add_child(enl_btn)


func _format_recipe_bonus(rec: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if rec.has("weapon_id"):
		var wid: String = str(rec.get("weapon_id", ""))
		var wdef: Dictionary = GameData.WEAPON_DEFS.get(wid, {})
		if not wdef.is_empty():
			parts.append("Ranged" if bool(wdef.get("is_ranged", false)) else "Melee")
			parts.append("Dmg x%.2f" % float(wdef.get("dmg_mult", 1.0)))
			var rng: float = float(wdef.get("range_override", 0.0))
			if rng > 0.0:
				parts.append("%s %.1fm" % ["Range" if bool(wdef.get("is_ranged", false)) else "Reach", rng])
			var arm_b: float = float(wdef.get("armor_bonus", 0.0))
			if arm_b > 0.0:
				parts.append("+%.0f ARM" % arm_b)
			var cdm: float = float(wdef.get("cooldown_mult", 1.0))
			if not is_equal_approx(cdm, 1.0):
				parts.append("CD x%.2f" % cdm)
			parts.append(Options.format_weapon_knockback(wdef))
	elif rec.has("armor_id"):
		var aid: String = str(rec.get("armor_id", ""))
		var adef: Dictionary = GameData.ARMOR_DEFS.get(aid, {})
		if not adef.is_empty():
			var arm_b: float = float(adef.get("armor_bonus", 0.0))
			if arm_b > 0.0:
				parts.append("+%.0f ARM" % arm_b)
			var hp_b: float = float(adef.get("hp_bonus", 0.0))
			if hp_b > 0.0:
				parts.append("+%.0f HP" % hp_b)
			var mm: float = float(adef.get("move_mult", 1.0))
			if not is_equal_approx(mm, 1.0):
				parts.append("Spd x%.2f" % mm)
	return ", ".join(parts) if not parts.is_empty() else "Tribal Gear"


func _format_queue_text(q_arr: Array) -> String:
	if q_arr.is_empty():
		return "Crafting Queue: 0 item(s) pending"
	var names: PackedStringArray = PackedStringArray()
	for i in range(mini(q_arr.size(), 4)):
		var k: String = str(q_arr[i])
		var rec: Dictionary = GameData.CRAFT_RECIPES.get(k, {})
		names.append(str(rec.get("name", k)))
	var suffix: String = ", ..." if q_arr.size() > 4 else ""
	return "Crafting Queue: %d item(s) pending (%s%s)" % [q_arr.size(), ", ".join(names), suffix]


func _populate_colony_alloc_card(units: Array) -> void:
	var role_counts := {}
	var w_counts := {}
	for r_id in GameData.ROLE_NAMES.keys():
		role_counts[r_id] = 0
	for w_id in GameData.WARRIOR_CLASS_NAMES.keys():
		w_counts[w_id] = 0
	for u in units:
		if u.get("is_leader") or u.get("is_child"):
			continue
		var ur: int = int(u.get("role"))
		role_counts[ur] = int(role_counts.get(ur, 0)) + 1
		if ur == GameData.Role.WARRIOR:
			var uc: int = int(u.get("warrior_class"))
			w_counts[uc] = int(w_counts.get(uc, 0)) + 1

	var alloc_panel: PanelContainer = _card(self)
	var alloc_vb := VBoxContainer.new()
	alloc_panel.add_child(alloc_vb)
	var alloc_hdr := Label.new()
	alloc_hdr.text = "Adult workers and warriors"
	alloc_hdr.theme_type_variation = &"SectionTitle"
	alloc_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	alloc_vb.add_child(alloc_hdr)

	var alloc_grid := GridContainer.new()
	alloc_grid.columns = 2
	alloc_grid.add_theme_constant_override("h_separation", 18)
	alloc_grid.add_theme_constant_override("v_separation", 6)
	alloc_vb.add_child(alloc_grid)

	var alloc_specs: Array = []
	for r_id in [
		GameData.Role.FORAGER, GameData.Role.HUNTER, GameData.Role.LUMBERJACK,
		GameData.Role.STONEKNAPPER, GameData.Role.BUILDER_CRAFTER, GameData.Role.SHAMAN, GameData.Role.TRAINEE, GameData.Role.FARMER,
	]:
		alloc_specs.append({"name": GameData.ROLE_NAMES[r_id], "r": r_id, "wc": -1, "cnt": int(role_counts.get(r_id, 0))})
	for c_id in [
		GameData.WarriorClass.SPEARMAN, GameData.WarriorClass.KNIFE_RAIDER,
		GameData.WarriorClass.ARCHER, GameData.WarriorClass.BRUTE, GameData.WarriorClass.JAVELINEER,
	]:
		alloc_specs.append({"name": GameData.WARRIOR_CLASS_NAMES[c_id], "r": GameData.Role.WARRIOR, "wc": c_id, "cnt": int(w_counts.get(c_id, 0))})

	for spec in alloc_specs:
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 6)
		alloc_grid.add_child(cell)

		var lbl := Label.new()
		lbl.text = "%s: %d" % [spec["name"], spec["cnt"]]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r_val: int = int(spec["r"])
		var wc_val: int = int(spec["wc"])
		var is_guided_role: bool = (_tutorial_role_target >= 0 and r_val == _tutorial_role_target and wc_val == -1)
		if is_guided_role:
			lbl.add_theme_color_override("font_color", Look.GOLD)
		cell.add_child(lbl)

		for step in [[-1, "-"], [1, "+"]]:
			var delta_v: int = int(step[0])
			var b := Button.new()
			b.text = str(step[1])
			b.custom_minimum_size = Vector2(28, 0)
			if is_guided_role and delta_v == 1:
				b.add_theme_stylebox_override("normal", _get_role_highlight_style())
				b.add_theme_color_override("font_color", Look.GOLD)
				b.add_theme_color_override("font_focus_color", Look.GOLD)
				_highlighted_role_controls += 1
			b.pressed.connect(func():
				b.release_focus()
				if GameState.combat_command_system != null:
					GameState.combat_command_system.adjust_role_count(r_val, wc_val, delta_v)
					refresh()
			)
			tag(b, "allocate:%d:%d:%d" % [r_val, wc_val, delta_v])
			cell.add_child(b)

	var jobs_panel := _card(self)
	var jobs := VBoxContainer.new()
	jobs_panel.add_child(jobs)
	jobs.add_child(Look.label("Current jobs", &"SectionTitle", 16))
	_workforce_jobs_label = Look.label("")
	_workforce_jobs_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	jobs.add_child(_workforce_jobs_label)
	_update_workforce_jobs(units)


func _populate_colony_roster(units: Array) -> void:
	var f0: Dictionary = GameState.factions.get(0, {})
	var housing_cap: int = GameState.get_housing_capacity(0)
	var max_cap: int = GameState.get_max_population_cap(0)
	var level: int = PerkSystem.get_level(f0)
	var has_camp: bool = GameState.has_building(0, "CAMPFIRE", true)
	var hire_cost: int = PerkSystem.get_hire_nomad_cost(f0)
	var hires_left: int = GameState.get_nomad_hires_remaining()
	var has_food: bool = float(f0.get("resources", {}).get("food", 0.0)) >= float(hire_cost)

	var recruit_row := HBoxContainer.new()
	recruit_row.add_theme_constant_override("separation", 12)
	_card(self).add_child(recruit_row)
	var cap_lbl := Look.label("%d tribesfolk  ·  Housing %d/%d  ·  %.1f Food/day" % [
		units.size(), units.size(), mini(housing_cap, max_cap), GameState.get_daily_food_cost(0),
	], &"SectionTitle", 18)
	cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recruit_row.add_child(cap_lbl)

	var hire_btn := Button.new()
	hire_btn.pressed.connect(func():
		hire_btn.release_focus()
		if GameState.hire_nomad_villager(0) != null:
			refresh()
	)
	if level < PerkSystem.NOMAD_HIRE_LEVEL:
		hire_btn.text = "Hire Nomad (Tribal Level %d)" % PerkSystem.NOMAD_HIRE_LEVEL
		hire_btn.disabled = true
	elif not has_camp:
		hire_btn.text = "Hire Nomad (Requires Campfire)"
		hire_btn.disabled = true
	elif hires_left == 0:
		hire_btn.text = "Hire Nomad (Available at Midnight)"
		hire_btn.disabled = true
	elif units.size() >= mini(housing_cap, max_cap):
		hire_btn.text = "Hire Nomad (Housing Full)"
		hire_btn.disabled = true
	else:
		hire_btn.text = "Hire Nomad (%d Food · %d left today)" % [hire_cost, hires_left]
		hire_btn.disabled = not has_food
	tag(hire_btn, "hire-nomad")
	recruit_row.add_child(hire_btn)

	for u in units:
		var u_row := HBoxContainer.new()
		u_row.add_theme_constant_override("separation", 10)
		_card(self).add_child(u_row)

		var info_lbl := Label.new()
		info_lbl.text = format_colonist_line(u)
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		u_row.add_child(info_lbl)
		var wound_icon := CombatMarks.add_wound_readout(u_row)
		CombatMarks.update_wound_readout(wound_icon, u)
		_roster_rows[u.unit_id] = {"label": info_lbl, "unit": u, "wounds": wound_icon}

		var unit_ref: Node = u
		var insp_btn := Button.new()
		insp_btn.text = "Inspect"
		insp_btn.pressed.connect(func():
			insp_btn.release_focus()
			inspect_requested.emit(unit_ref)
		)
		tag(insp_btn, "inspect:%d" % unit_ref.unit_id)
		u_row.add_child(insp_btn)

		if GameState.can_assign_player_role(u):
			var role_opt := OptionButton.new()
			Options.fill_role_options(role_opt)
			role_opt.selected = role_opt.get_item_index(u.role)
			if _tutorial_role_target >= 0:
				role_opt.add_theme_stylebox_override("normal", _get_role_highlight_style())
				role_opt.add_theme_color_override("font_color", Look.GOLD)
				role_opt.add_theme_color_override("font_focus_color", Look.GOLD)
				role_opt.tooltip_text = "Guide: Select Builder / Crafter"
				_highlighted_role_controls += 1
			role_opt.item_selected.connect(func(idx: int):
				role_opt.release_focus()
				var rid: int = role_opt.get_item_id(idx)
				GameState.assign_player_role(unit_ref, rid)
				refresh()
			)
			tag(role_opt, "unit-role:%d" % unit_ref.unit_id)
			u_row.add_child(role_opt)

			if u.role == GameData.Role.WARRIOR:
				var cls_opt := OptionButton.new()
				Options.fill_class_options(cls_opt)
				cls_opt.selected = cls_opt.get_item_index(u.warrior_class)
				cls_opt.item_selected.connect(func(idx: int):
					cls_opt.release_focus()
					var cid: int = cls_opt.get_item_id(idx)
					GameState.assign_player_role(unit_ref, GameData.Role.WARRIOR, cid)
					refresh()
				)
				tag(cls_opt, "unit-class:%d" % unit_ref.unit_id)
				u_row.add_child(cls_opt)

	var captives: Array = FeralRecruitment.get_captives(GameState)
	if not captives.is_empty():
		var cap_hdr := Look.label("Healing Shack Captives (%d)" % captives.size(), &"SectionTitle", 17)
		_card(self).add_child(cap_hdr)
		for cap in captives:
			var c_row := HBoxContainer.new()
			c_row.add_theme_constant_override("separation", 10)
			_card(self).add_child(c_row)
			var lin_short: String = str(GameData.LINEAGE_DATA[int(cap.lineage)]["short_name"])
			var heal_tag := "Healing" if cap.is_wounded else "Healed"
			var c_lbl := Label.new()
			c_lbl.text = "%s (%s · %s · Resistance %d%%)" % [str(cap.unit_name), lin_short, heal_tag, int(roundf(float(cap.captive_resistance)))]
			c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_row.add_child(c_lbl)

			var cap_ref: Node = cap
			var feed_btn := Button.new()
			var cd_c := float(cap.food_offer_cd)
			feed_btn.text = "Feed (%.0f Food)" % FeralRecruitment.CAPTIVE_FEED_COST if cd_c <= 0.0 else "Fed (%.0fs)" % ceilf(cd_c)
			feed_btn.disabled = cd_c > 0.0
			feed_btn.pressed.connect(func():
				feed_btn.release_focus()
				FeralRecruitment.feed_captive(GameState, cap_ref)
				refresh()
			)
			tag(feed_btn, "captive-feed:%d" % cap_ref.unit_id)
			c_row.add_child(feed_btn)

			var rel_btn := Button.new()
			rel_btn.text = "Release"
			rel_btn.pressed.connect(func():
				rel_btn.release_focus()
				FeralRecruitment.release_captive(GameState, cap_ref)
				refresh()
			)
			tag(rel_btn, "captive-release:%d" % cap_ref.unit_id)
			c_row.add_child(rel_btn)


func _get_unit_recovery(u: Node) -> float:
	return Arena._get_unit_recovery(u)


func _is_unit_ooc(u: Node) -> bool:
	return Arena._is_unit_ooc(u)


func _unit_arena_badges(u: Node) -> String:
	return Arena._unit_arena_badges(u)


func _populate_arena_card(f0: Dictionary) -> void:
	Arena._populate_arena_card(self, f0)


func _get_eligible_arena_fighters() -> Array:
	return Arena._get_eligible_arena_fighters()


func _prune_arena_fighters() -> void:
	Arena._prune_arena_fighters(self)


func _format_arena_fighter_line(u: Node, is_chieftain: bool) -> String:
	return Arena._format_arena_fighter_line(u, is_chieftain)


func _format_arena_tier_preview(tier_data: Dictionary, mode: String) -> String:
	return Arena._format_arena_tier_preview(tier_data, mode)


func _update_arena_live_labels(status: Dictionary, check: Dictionary) -> void:
	Arena._update_arena_live_labels(self, status, check)


func format_colonist_line(u: Node) -> String:
	var g_str := "M" if int(u.get("gender")) == GameData.Gender.MALE else "F"
	var l_str: String = GameData.LINEAGE_DATA[int(u.get("lineage"))]["short_name"]
	var age_str := " [Child]" if bool(u.get("is_child")) else (" [LEADER]" if bool(u.get("is_leader")) else "")
	var arena_badges := _unit_arena_badges(u)
	var gear_str := "Melee %.0f   ·   Ranged %.0f   ·   Morale %.0f%%" % [float(u.get("close_quarters_damage")), float(u.get("ranged_attack_damage")), float(u.get("morale"))]
	return "%s  ·  %s, %s%s%s     |     %.0f/%.0f HP\n%s" % [str(u.get("unit_name")), g_str, l_str, age_str, arena_badges, float(u.get("hp")), float(u.get("max_hp")), gear_str]


func _has_open_popup() -> bool:
	for ctrl in find_children("*", "OptionButton", true, false):
		var opt := ctrl as OptionButton
		if opt != null:
			var popup: PopupMenu = opt.get_popup()
			if popup != null and popup.visible:
				return true
	return false


func update_live_values() -> void:
	if _section == "Households":
		var action := find_child("ConsecrateShaman", true, false) as Button
		if action != null:
			var member: Node = action.get_meta("elder", null)
			action.tooltip_text = GameState.consecration_reason(member)
			action.disabled = not action.tooltip_text.is_empty()
	if is_instance_valid(_farm_label):
		_update_farm_status()
	if is_instance_valid(_workforce_jobs_label):
		_update_workforce_jobs(GameState.get_faction_units(0))
	if not _has_open_popup():
		var guide_target: Dictionary = AwakeningGuide.get_objective_target(GameState)
		var next_role_target: int = int(guide_target.get("highlight_colony_role", -1)) if bool(guide_target.get("active", false)) else -1
		if next_role_target != _tutorial_role_target:
			refresh()
			return
		if _roster_signature(GameState.get_faction_units(0)) != _roster_state:
			refresh()
			return
		if _section == "Roster" and _hire_signature() != _hire_state:
			refresh()
			return
		if _section == "Crafting" and _craft_signature() != _craft_state:
			refresh()
			return
		if _section == "Arena" and _arena_signature() != _arena_state:
			refresh()
			return
		if _section == "Outposts" and _outpost_signature() != _outpost_state:
			refresh()
			return
	if is_instance_valid(_queue_label) and GameState.factions.has(0):
		var q_arr: Array = GameState.factions[0].get("craft_queue", [])
		_queue_label.text = _format_queue_text(q_arr)
	for uid in _roster_rows.keys():
		var entry: Dictionary = _roster_rows[uid]
		var lbl: Label = entry["label"]
		var u: Node = entry["unit"]
		if is_instance_valid(lbl) and is_instance_valid(u) and not u.get("is_dead"):
			lbl.text = format_colonist_line(u)
			CombatMarks.update_wound_readout(entry["wounds"], u)
	if _section == "Arena" and bool(GameState.get_arena_status().get("has_arena", false)):
		var status: Dictionary = GameState.get_arena_status()
		var check: Dictionary = ArenaRules.can_start_bout(GameState, _arena_mode, _arena_tier, _arena_fighter_ids)
		_update_arena_live_labels(status, check)


func _roster_signature(units: Array) -> Array[Array]:
	var signature: Array[Array] = []
	for unit in units:
		signature.append([
			unit.unit_id,
			unit.role,
			unit.warrior_class,
			GameState.can_assign_player_role(unit),
			unit.get("is_arena_champion") == true,
			_is_unit_ooc(unit),
		])
	for cap in FeralRecruitment.get_captives(GameState):
		signature.append([
			-int(cap.unit_id),
			int(roundf(float(cap.captive_resistance))),
			1 if cap.is_wounded else 0,
			1 if float(cap.food_offer_cd) > 0.0 else 0,
		])
	return signature


func _arena_signature() -> Array:
	return Arena._arena_signature()


func _craft_signature() -> Array:
	if not GameState.factions.has(0):
		return []
	var f0: Dictionary = GameState.factions[0]
	var stock: Dictionary = f0.get("stockpile", {})
	var leader: Node = GameState.get_faction_leader(0)
	var ldr_id: int = int(leader.get("unit_id")) if is_instance_valid(leader) else -1
	var ldr_w: String = ""
	var ldr_a: String = ""
	if is_instance_valid(leader):
		ldr_w = str(leader.get_equipped_weapon_id()) if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
		ldr_a = str(leader.get_equipped_armor_id()) if leader.has_method("get_equipped_armor_id") else str(leader.get("equipped_armor_id"))
	var sig: Array = [
		int(f0.get("captured_cavemen", 0)),
		int(f0.get("tech_tier", 1)),
		PerkSystem.get_level(f0),
		GameState.has_building(0, "CRAFTING_PIT", true),
		ldr_id,
		ldr_w,
		ldr_a,
	]
	for item_k in GameData.CRAFT_RECIPES.keys():
		sig.append(int(stock.get(str(item_k), 0)))
	for key in GameData.SIGNATURE_RESOURCES:
		sig.append(int(f0["resources"].get(key, 0.0)))
	return sig


func _outpost_signature() -> Array:
	return Herds._outpost_signature()


func _hire_signature() -> Array:
	if not GameState.factions.has(0):
		return []
	var f0: Dictionary = GameState.factions[0]
	var cost: int = PerkSystem.get_hire_nomad_cost(f0)
	return [
		PerkSystem.get_level(f0) >= PerkSystem.NOMAD_HIRE_LEVEL,
		GameState.get_nomad_hires_remaining(),
		cost,
		GameState.get_housing_capacity(0),
		GameState.get_max_population_cap(0),
		GameState.has_building(0, "CAMPFIRE", true),
		float(f0.get("resources", {}).get("food", 0.0)) >= float(cost),
	]
