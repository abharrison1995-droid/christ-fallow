extends "res://scripts/ui/drawers/feature_drawer.gd"

const Bench = preload("res://scripts/ui/drawers/weapon_bench.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Arena = preload("res://scripts/ui/drawers/colony_drawer_arena.gd")
const Herds = preload("res://scripts/ui/drawers/colony_drawer_herds.gd")
const Households = preload("res://scripts/ui/drawers/colony_drawer_households.gd")
const Chronicle = preload("res://scripts/ui/drawers/colony_drawer_chronicle.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const Options = preload("res://scripts/ui/hud_drawers.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const GearControls = preload("res://scripts/ui/equipment_controls.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")

const CROP_ACTIONS = Herds.CROP_ACTIONS
const CROP_APPROACHES = Herds.CROP_APPROACHES
const CROP_READY = Herds.CROP_READY
const CROP_WAITS = Herds.CROP_WAITS
const WORK_ACTIVITIES = Herds.WORK_ACTIVITIES
const GATHER_ACTIVITIES = Herds.GATHER_ACTIVITIES

var _section := "Roster"
var _weapon_bench: Node3D
var _bench_recipe := "crude_spears"
var _selected_profile_unit_id: int = -1
var _focused_home: Node3D
var _home_focus_active := false
var _home_signature := ""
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


func has_tutorial_role_highlight() -> bool:
	return _tutorial_role_target >= 0 and _highlighted_role_controls > 0


func _get_role_highlight_style() -> StyleBoxFlat:
	if _role_highlight_style == null:
		_role_highlight_style = Look.panel(Look.OCHRE_RED, Look.SOOT, 6, 4)
		_role_highlight_style.set_border_width_all(2)
		_role_highlight_style.content_margin_left = 11
		_role_highlight_style.content_margin_right = 11
	return _role_highlight_style


func _init() -> void:
	title = "Colony"


func reset_campaign_state() -> void:
	_section = "Roster"
	_weapon_bench = null
	_bench_recipe = "crude_spears"
	_selected_profile_unit_id = -1
	_focused_home=null
	_home_focus_active=false


func select_section(sec: String, weapon_bench: Node3D = null, home: Node3D = null) -> void:
	_home_focus_active=is_instance_valid(home)
	_focused_home=home
	_home_signature=""
	if _home_focus_active:
		_selected_profile_unit_id=-1
	_section = sec
	_weapon_bench = weapon_bench
	refresh()


func clear_weapon_bench_focus() -> void:
	_weapon_bench = null
	_focused_home = null
	_home_focus_active = false


func build_content() -> void:
	_roster_rows.clear()
	_queue_label = null
	_farm_label = null
	_mount_rows = null
	_mount_signature.clear()
	_workforce_jobs_label = null
	_highlighted_role_controls = 0
	var guide_target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	_tutorial_role_target = int(guide_target.get("highlight_colony_role", -1)) if bool(guide_target.get("active", false)) else -1
	var units := GameState.get_faction_units(0)
	_roster_state = _roster_signature(units)
	_craft_state = _craft_signature()
	_hire_state = _hire_signature()
	_arena_state = _arena_signature()
	_outpost_state = _outpost_signature()
	var bench_mode: bool = _section == "Crafting" and is_instance_valid(_weapon_bench)
	set_meta("iron_oxblood", bench_mode)
	if not bench_mode:
		preload("res://scripts/ui/iron_oxblood_theme.gd").skin_drawer_host(GameState.hud_controller, false)
		var tabs := HBoxContainer.new()
		self.add_child(tabs)
		for caption in ["Roster", "Households", "Workforce", "Crafting", "Fields & Herds", "Outposts", "Arena", "Chronicle"]:
			var sec_name: String = str(caption)
			var select := Button.new()
			select.text = sec_name
			select.toggle_mode = true
			select.theme_type_variation = &"TabLink"
			select.button_pressed = _section == sec_name
			select.pressed.connect(func():
				select.release_focus()
				select_section(sec_name)
			)
			tag(select, "section:" + sec_name)
			tabs.add_child(select)

	if _tutorial_role_target >= 0 and not is_instance_valid(_weapon_bench):
		var guide_lbl := Look.label("Guide: Assign a villager to Builder / Crafter (Roster dropdown or Workforce [+]) to construct buildings.", &"QuietLabel", 13)
		guide_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		self.add_child(guide_lbl)

	match _section:
		"Roster": _populate_colony_roster(units)
		"Households":
			if _home_focus_active:
				Households.populate_home(self,_focused_home,units)
			else:
				Households.populate(self, units)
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

	if is_instance_valid(_weapon_bench):
		Bench.populate(self, f0)
		return

	# Chieftain Armory remains available below the bench.
	var armory_panel: PanelContainer = _card(self, Look.GOLD)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 8)
	armory_panel.add_child(avb)

	var armory_hdr := Look.label("Chieftain Armory", &"SectionTitle", 19)
	avb.add_child(armory_hdr)

	var leader: Node = GameState.get_faction_leader(0)
	if is_instance_valid(leader) and not bool(leader.get("is_dead")):
		var weapon: Dictionary = GameData.WEAPON_DEFS.get(leader.get_equipped_weapon_id(), {})
		var summary := Look.label("%s  ·  DMG %.0f  ·  Reach %.1fm  ·  ARM %.0f  ·  %s" % [
			leader.unit_name, leader.attack_damage, leader.attack_range, leader.armor, Options.format_weapon_knockback(weapon),
		], &"QuietLabel", 14)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		avb.add_child(summary)
		var zones := Look.label(GearControls.zone_summary(leader), &"QuietLabel", 14)
		zones.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		avb.add_child(zones)
		var select := func(field: String, item_id: String):
			if is_instance_valid(leader):
				GameState.equip_unit_item(leader, field, item_id)
			refresh()
		var slots := GridContainer.new()
		slots.columns = 2
		slots.add_theme_constant_override("h_separation", 16)
		slots.add_theme_constant_override("v_separation", 6)
		avb.add_child(slots)
		for field: String in GameData.EQUIPMENT_SLOTS:
			var option := GearControls.add_selector(slots, field, select)
			GearControls.sync_selector(option, leader, field, f0)
			var label: String = GameData.EQUIPMENT_SLOTS[field]["label"]
			tag(option, "leader-" + ("armor" if field == "equipped_armor_id" else label.to_lower().replace(" ", "-")))
	else:
		var no_ldr := Look.label("No active Tribal Leader.", &"QuietLabel", 14)
		avb.add_child(no_ldr)

	if is_instance_valid(_weapon_bench):
		return

	# Crafting Pit
	var craft_panel: PanelContainer = _card(self)
	var has_pit := GameState.has_building(0, "CRAFTING_PIT", true)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 8)
	craft_panel.add_child(cvb)


	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 12)
	cvb.add_child(tier_row)

	var tier_lbl := Label.new()
	tier_lbl.text = "Gear Quality: %s" % GameData.TECH_TIER_NAMES[cur_tier]
	tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_row.add_child(tier_lbl)

	if cur_tier < 3:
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
	if not regional_stocks.is_empty():
		var regional_label := Look.label("Regional stock  ·  " + "  ·  ".join(regional_stocks), &"QuietLabel", 14)
		regional_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(regional_label)

	if not has_pit:
		var pit_lbl := Look.label("Use [%s] at a Weapon Bench for starter gear. Build a Crafting Pit to queue gear and advance tiers." % Preferences.keybind_text("interact"), &"QuietLabel", 14)
		pit_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		pit_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(pit_lbl)

	var weapon_keys: Array[String] = []
	var armor_keys: Array[String] = []
	for item_k in GameData.CRAFT_RECIPES.keys():
		var ik_str: String = str(item_k)
		var rec: Dictionary = GameData.CRAFT_RECIPES[ik_str]
		if rec.has("weapon_id"):
			weapon_keys.append(ik_str)
		else:
			armor_keys.append(ik_str)

	for group in [["Weapons", weapon_keys], ["Armor & Off-hand", armor_keys]]:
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
				info_lbl.add_theme_color_override("font_color", Look.ink(Look.MUTED))
			row_box.add_child(info_lbl)

			var cbtn := Button.new()
			cbtn.text = "Craft · %s" % " ".join(r_parts)
			var quote_fc:Node=GameState.faction_controllers.get(0)
			var quote_route:String=""
			if is_instance_valid(quote_fc) and quote_fc.craft_quote_review_enabled():
				quote_route=quote_fc.craft_delivery_route(item_key)
				cbtn.text="Queue at pit - %s"%(" ".join(r_parts))
			cbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cbtn.disabled = cur_tier < min_tier or not has_pit or quote_route=="unavailable"
			cbtn.tooltip_text = ", ".join(recipe_cost)
			var wid: String = rec.get("weapon_id", "")
			if WeaponGeometry.PARTS.has(wid):
				var spec := WeaponGeometry.spec_for(wid)
				cbtn.tooltip_text += "\n%s\n%.2f m · %.2f kg · %s" % [GameData.WEAPON_DEFS[wid].desc,
					spec.length_m, spec.mass_kg, "Two-hand grip" if spec.requires_two_hand else "One-hand grip"]
			if cur_tier < min_tier:
				cbtn.tooltip_text += "\nRequires Stone Age Gear Tier %d" % min_tier
			cbtn.pressed.connect(func():
				cbtn.release_focus()
				var fc = GameState.faction_controllers.get(0)
				if fc != null:
					fc.queue_craft(item_key,null,quote_route)
					refresh()
			)
			tag(cbtn, "craft:" + item_key)
			row_box.add_child(cbtn)

	_queue_label = Label.new()
	var q_arr: Array = f0.get("craft_queue", [])
	_queue_label.text = _format_queue_text(q_arr)
	_queue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_queue_label.add_theme_color_override("font_color", Look.ink(Color(0.75, 0.88, 0.95)))
	cvb.add_child(_queue_label)

	var cap_count: int = int(f0.get("captured_cavemen", 0))
	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 12)
	cvb.add_child(cap_row)

	var cap_lbl := Label.new()
	cap_lbl.text = ("Captured Nomadic Cavemen: %d (Enlighten for 8 Food + 5 Faith)" if Data.FAITH_ENABLED else "Captured Nomadic Cavemen: %d (Enlighten for 8 Food)") % cap_count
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
	else:
		var field: String = rec.get("gear_field", "equipped_armor_id")
		var catalog: Dictionary = GameData.EQUIPMENT_SLOTS[field]["defs"]
		var id: String = rec.get("gear_id", rec.get("armor_id", ""))
		var adef: Dictionary = catalog.get(id, {})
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
			lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		cell.add_child(lbl)

		for step in [[-1, "-"], [1, "+"]]:
			var delta_v: int = int(step[0])
			var b := Button.new()
			b.text = str(step[1])
			b.custom_minimum_size = Vector2(28, 0)
			if is_guided_role and delta_v == 1:
				b.add_theme_stylebox_override("normal", _get_role_highlight_style())
				b.add_theme_color_override("font_color", Look.BONE_INK)
				b.add_theme_color_override("font_focus_color", Look.BONE_INK)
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
	if preload("res://scripts/core/food_forecast_review.gd").enabled():
		cap_lbl.text=cap_lbl.text.replace("Food/day","Food at midnight (est.)")
		cap_lbl.tooltip_text=preload("res://scripts/core/food_forecast_review.gd").summary(GameState,0)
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
	add_gear_batch(self, units)

	for u in units:
		var u_row := HBoxContainer.new()
		u_row.add_theme_constant_override("separation", 10)
		var card_body := VBoxContainer.new()
		_card(self).add_child(card_body)
		card_body.add_child(u_row)

		var info_lbl := Label.new()
		info_lbl.text = format_colonist_line(u)
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		u_row.add_child(info_lbl)
		var wound_icon := CombatMarks.add_wound_readout(u_row)
		CombatMarks.update_wound_readout(wound_icon, u)
		var upgrade: VBoxContainer
		if not u.is_leader and not u.is_child:
			upgrade = GearControls.add_upgrade(card_body, refresh)
			GearControls.sync_upgrade(upgrade, u)
			tag(upgrade.get_node("UpgradeGear"), "upgrade-gear:%d" % u.unit_id)
		_roster_rows[u.unit_id] = {"label": info_lbl, "unit": u, "wounds": wound_icon, "upgrade": upgrade}

		var upkeep=preload("res://scripts/core/army_upkeep_review.gd")
		if upkeep.applies(GameState,u):
			var service_btn:=Look.button("Service armour (1 Hide, 1 Fiber)",func():
				upkeep.repair_gear(GameState,u)
				refresh())
			tag(service_btn,"army:service:"+str(u.unit_id))
			var quote:Dictionary=upkeep.gear_quote(GameState,u)
			service_btn.disabled=quote.is_empty() or not quote.get("can_pay",false)
			card_body.add_child(service_btn)
		var unit_ref: Node = u
		var insp_btn := Button.new()
		insp_btn.text = "Inspect"
		insp_btn.pressed.connect(func():
			insp_btn.release_focus()
			inspect_requested.emit(unit_ref)
		)
		tag(insp_btn, "inspect:%d" % unit_ref.unit_id)
		u_row.add_child(insp_btn)
		if GameState.can_transfer_warrior(u):
			var destination: int = 3 - u.commander_slot
			var transfer := Look.button("P%d · Transfer to P%d" % [u.commander_slot, destination],
				GameState.transfer_warrior.bind(unit_ref, destination))
			transfer.disabled = GameState.commander(destination) == null
			tag(transfer, "transfer:%d" % u.unit_id)
			card_body.add_child(transfer)

		if GameState.can_assign_player_role(u):
			var role_opt := OptionButton.new()
			Options.fill_role_options(role_opt)
			role_opt.selected = role_opt.get_item_index(u.role)
			if _tutorial_role_target >= 0:
				role_opt.add_theme_stylebox_override("normal", _get_role_highlight_style())
				role_opt.add_theme_color_override("font_color", Look.ink(Look.GOLD))
				role_opt.add_theme_color_override("font_focus_color", Look.ink(Look.GOLD))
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


func format_colonist_line(u: Node) -> String:
	var g_str := "M" if int(u.get("gender")) == GameData.Gender.MALE else "F"
	var l_str: String = GameData.LINEAGE_DATA[int(u.get("lineage"))]["short_name"]
	var age_str := " [Child]" if bool(u.get("is_child")) else (" [LEADER]" if bool(u.get("is_leader")) else "")
	var arena_badges := _unit_arena_badges(u)
	var gear_str := "Melee %.0f   ·   Ranged %.0f   ·   Morale %.0f%%" % [float(u.get("close_quarters_damage")), float(u.get("ranged_attack_damage")), float(u.get("morale"))]
	var line := "%s  ·  %s, %s%s%s     |     %.0f/%.0f HP\n%s" % [str(u.get("unit_name")), g_str, l_str, age_str, arena_badges, float(u.get("hp")), float(u.get("max_hp")), gear_str]
	var tool_status:String=preload("res://scripts/core/worker_tool_review.gd").summary(GameState,u)
	if not tool_status.is_empty():
		line+="\n"+tool_status
	var readiness:String=preload("res://scripts/core/army_upkeep_review.gd").summary(GameState,u)
	return line if readiness.is_empty() else line+"\n"+readiness


func _has_open_popup() -> bool:
	for ctrl in find_children("*", "OptionButton", true, false):
		var opt := ctrl as OptionButton
		if opt != null:
			var popup: PopupMenu = opt.get_popup()
			if popup != null and popup.visible:
				return true
	return false


func add_gear_batch(parent: Control, units: Array) -> void:
	var batch := Button.new()
	batch.name = "UpgradeAllEligible"
	batch.text = "Upgrade All Eligible"
	batch.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(batch)
	tag(batch, "upgrade-all-eligible")
	GearControls.sync_batch(batch, units)
	batch.pressed.connect(func():
		batch.release_focus()
		GameState.upgrade_all_eligible_tribesmen()
		refresh()
	)


func update_live_values() -> void:
	if _home_focus_active and _section=="Households":
		var sig:=Households.home_signature(_focused_home)
		if sig!=_home_signature:
			_home_signature=sig
			refresh()
	var batch := get_node_or_null("UpgradeAllEligible") as Button
	if batch != null:
		GearControls.sync_batch(batch, GameState.get_faction_units(0))
	if _section == "Households":
		var upgrade := find_child("TribesmanGearUpgrade", true, false) as VBoxContainer
		if upgrade != null:
			GearControls.sync_upgrade(upgrade, upgrade.get_meta("unit", null))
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
			if is_instance_valid(entry["upgrade"]):
				GearControls.sync_upgrade(entry["upgrade"], u)


func _roster_signature(units: Array) -> Array[Array]:
	var signature: Array[Array] = []
	for unit in units:
		signature.append([
			unit.unit_id,
			unit.role,
			unit.warrior_class,
			unit.commander_slot,
			GameState.can_transfer_warrior(unit),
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
		leader.extra_equipment() if is_instance_valid(leader) else {},
	]
	if is_instance_valid(_weapon_bench):
		sig.append(GameState.nearby_weapon_bench(leader) == _weapon_bench)
		var smith=preload("res://scripts/core/smith_order_review.gd")
		if smith.enabled():
			var order:Dictionary=smith.order(GameState)
			sig.append([order.get("id"),order.get("phase"),order.get("worker"),smith.can_commission(GameState,_weapon_bench)])
		# Only rebuild the preview when a visible price or shortage changes.
		var group := Bench.family(_bench_recipe)
		for key: String in GameData.CRAFT_RECIPES:
			var recipe: Dictionary = GameData.CRAFT_RECIPES[key]
			if recipe.get("weapon_bench") == true and Bench.family(key) == group:
				sig.append(GameState.can_afford(0, recipe.costs))
		var costs: Dictionary = GameData.CRAFT_RECIPES[_bench_recipe].costs
		for material: String in costs:
			sig.append(mini(int(costs[material]), int(f0.resources.get(material, 0))))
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
