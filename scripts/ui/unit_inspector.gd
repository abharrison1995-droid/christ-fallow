extends PanelContainer

signal party_return_requested(unit_id:int)
var _party_return_id:int=0
var _header_close:Button

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const HUDDrawers = preload("res://scripts/ui/hud_drawers.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const GearControls = preload("res://scripts/ui/equipment_controls.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")
const Party = preload("res://scripts/core/personal_party_review.gd")
const PartyOrders = preload("res://scripts/core/personal_party_orders.gd")
const PartyGear = preload("res://scripts/core/party_gear_review.gd")

var _inspected_unit: Node = null
var _insp_portrait: TextureRect = null
var _insp_title: Label = null
var _insp_status: Label = null
var _insp_wound_readout: TextureRect
var _insp_hp_bar: ProgressBar = null
var _insp_hp_lbl: Label = null
var _insp_morale_bar: ProgressBar = null
var _insp_morale_lbl: Label = null
var _insp_stats_lbl: Label = null
var _insp_role_opt: OptionButton = null
var _party_button: Button
var _party_status: Label
var _tactic_panel: VBoxContainer
var _tactic_scope: OptionButton
var _tactic_mode: OptionButton
var _tactic_hint: Label
var _party_gear_status: Label
var _party_gear_panel: VBoxContainer
var _party_tabs: HBoxContainer
var _party_orders_tab: Button
var _party_gear_tab: Button
var _party_gear_open:=false
var _party_gear_top:=false
var _tactic_targets: OptionButton
var _tactic_confirm: Button
var _tactic_cancel: Button
var _tactic_hold: Button
var _tactic_follow: Button
var _tactic_move: Button
var _tactic_move_reason: Label
var _tactic_attack: Button
var _tactic_commands: HBoxContainer
var _tactic_confirm_row: HBoxContainer
var _tactic_candidates: Array=[]
var _tactic_owner: int=0
var _transfer: Button
var _insp_consecrate_btn: Button
var _insp_cls_opt: OptionButton = null
var _insp_weapon_row: HBoxContainer = null
var _insp_weapon_opt: OptionButton = null
var _insp_armor_row: HBoxContainer = null
var _insp_armor_opt: OptionButton = null
var _extra_selectors: Dictionary = {}
var _upgrade_control: VBoxContainer
var _insp_rescue_btn: Button = null
var _insp_feral_btn: Button = null
var _insp_release_btn: Button = null
var _scroll: ScrollContainer = null
var _body_vb: VBoxContainer = null
var _hdr: HBoxContainer = null
var _insp_syncing: bool = false
var _weapon_sig: Array = []
var _armor_sig: Array = []


func _ready() -> void:
	hide()
	# A narrow limestone slab with the in-game menu theme (Job 36).
	theme = Look.create_ochre()
	add_theme_stylebox_override("panel", BuildSkin.texture_style(BuildSkin.SLAB, BuildSkin.SLAB_MARGINS, [26, 22, 26, 20]))
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -356.0
	offset_top = 74.0
	offset_right = -20.0
	offset_bottom = 520.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	_hdr = HBoxContainer.new()
	_hdr.add_theme_constant_override("separation", 8)
	vb.add_child(_hdr)

	var portrait_frame := PanelContainer.new()
	portrait_frame.theme_type_variation = &"PortraitFrame"
	portrait_frame.custom_minimum_size = Vector2(56, 56)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hdr.add_child(portrait_frame)

	_insp_portrait = TextureRect.new()
	_insp_portrait.custom_minimum_size = Vector2(44, 44)
	_insp_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(_insp_portrait)

	_insp_title = Look.label("Tribesman", &"SectionTitle", 22)
	_insp_title.add_theme_color_override("font_color", Look.SLAB_INK)
	_insp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hdr.add_child(_insp_title)

	_header_close=Button.new()
	_header_close.text="Close"
	_header_close.pressed.connect(request_close)
	_hdr.add_child(_header_close)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_scroll)

	_body_vb = VBoxContainer.new()
	_body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 6)
	_scroll.add_child(_body_vb)

	_insp_status = Label.new()
	_insp_status.text = "Status: Loyal"
	_insp_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_insp_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var status_row := HBoxContainer.new()
	_body_vb.add_child(status_row)
	status_row.add_child(_insp_status)
	_insp_wound_readout = CombatMarks.add_wound_readout(status_row)

	_insp_hp_lbl = Label.new()
	_insp_hp_lbl.text = "HP: 100 / 100"
	_body_vb.add_child(_insp_hp_lbl)

	_insp_hp_bar = ProgressBar.new()
	_insp_hp_bar.custom_minimum_size = Vector2(0, 16)
	_insp_hp_bar.show_percentage = false
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color("#8C231E")
	hp_fill.border_color = Color("#574932")
	hp_fill.set_border_width_all(1)
	hp_fill.set_corner_radius_all(2)
	_insp_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	_body_vb.add_child(_insp_hp_bar)

	_insp_morale_lbl = Label.new()
	_insp_morale_lbl.text = "Morale: 78%"
	_body_vb.add_child(_insp_morale_lbl)

	_insp_morale_bar = ProgressBar.new()
	_insp_morale_bar.custom_minimum_size = Vector2(0, 16)
	_insp_morale_bar.max_value = 100.0
	_insp_morale_bar.show_percentage = false
	_body_vb.add_child(_insp_morale_bar)

	_insp_stats_lbl = Label.new()
	_insp_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body_vb.add_child(_insp_stats_lbl)

	_transfer = Look.button("", func():
		if is_instance_valid(_inspected_unit):
			GameState.transfer_warrior(_inspected_unit, 3 - _inspected_unit.commander_slot)
			update_live_values()
	)
	_transfer.name = "TransferWarrior"
	_body_vb.add_child(_transfer)

	_insp_consecrate_btn = Look.button("Consecrate as Shaman", func():
		_insp_consecrate_btn.release_focus()
		if GameState.consecrate_shaman(_inspected_unit):
			update_live_values()
	, &"PrimaryButton")
	_insp_consecrate_btn.name = "ConsecrateShaman"
	_insp_consecrate_btn.hide()
	_body_vb.add_child(_insp_consecrate_btn)

	_party_status = Look.label("", &"QuietLabel", 14)
	_party_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_party_status.hide()
	_body_vb.add_child(_party_status)
	_party_button = Look.button("Join personal party", func():
		if not is_instance_valid(_inspected_unit):
			return
		if Party.assigned(_inspected_unit):
			if Party.blocked_return(GameState,_inspected_unit):
				Party.recall(GameState,_inspected_unit)
			else:
				Party.send_home(GameState,_inspected_unit)
		else:
			Party.invite(GameState,_inspected_unit)
		update_live_values()
	)
	_party_button.name = "PersonalPartyDuty"
	_party_button.hide()
	_body_vb.add_child(_party_button)
	_body_vb.move_child(_party_status, 3)
	_body_vb.move_child(_party_button, 4)
	_party_tabs=HBoxContainer.new()
	_body_vb.add_child(_party_tabs)
	_body_vb.move_child(_party_tabs,5)
	_party_orders_tab=Look.button("Orders",func():
		_party_gear_open=false
		update_live_values())
	_party_gear_tab=Look.button("Equipment",func():open_party_equipment())
	for button in [_party_orders_tab,_party_gear_tab]:
		button.toggle_mode=true
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_party_tabs.add_child(button)
	_party_tabs.hide()
	_build_party_tactics()
	var role_row := HBoxContainer.new()
	role_row.add_theme_constant_override("separation", 6)
	_body_vb.add_child(role_row)

	_insp_role_opt = OptionButton.new()
	_insp_role_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_role_opt.fit_to_longest_item = false
	_insp_role_opt.clip_text = true
	HUDDrawers.fill_role_options(_insp_role_opt)
	_insp_role_opt.item_selected.connect(func(idx: int):
		_insp_role_opt.release_focus()
		if _insp_syncing or _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		var rid: int = _insp_role_opt.get_item_id(idx)
		GameState.assign_player_role(_inspected_unit, rid)
		_weapon_sig = []
		_armor_sig = []
		update_live_values()
	)
	role_row.add_child(_insp_role_opt)

	_insp_cls_opt = OptionButton.new()
	_insp_cls_opt.fit_to_longest_item = false
	_insp_cls_opt.clip_text = true
	HUDDrawers.fill_class_options(_insp_cls_opt)
	_insp_cls_opt.item_selected.connect(func(idx: int):
		_insp_cls_opt.release_focus()
		if _insp_syncing or _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		var cid: int = _insp_cls_opt.get_item_id(idx)
		GameState.assign_player_role(_inspected_unit, GameData.Role.WARRIOR, cid)
		_weapon_sig = []
		_armor_sig = []
		update_live_values()
	)
	role_row.add_child(_insp_cls_opt)

	_party_gear_panel=VBoxContainer.new()
	_party_gear_panel.add_theme_constant_override("separation",6)
	_body_vb.add_child(_party_gear_panel)
	_party_gear_status=Look.label("",&"QuietLabel",14)
	_party_gear_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_party_gear_status.hide()
	_party_gear_panel.add_child(_party_gear_status)
	_insp_weapon_row = HBoxContainer.new()
	_insp_weapon_row.add_theme_constant_override("separation", 6)
	_party_gear_panel.add_child(_insp_weapon_row)

	var w_lbl := Look.label("Weapon", &"QuietLabel", 14)
	w_lbl.custom_minimum_size = Vector2(92, 0)
	_insp_weapon_row.add_child(w_lbl)

	_insp_weapon_opt = OptionButton.new()
	_insp_weapon_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_weapon_opt.fit_to_longest_item = false
	_insp_weapon_opt.clip_text = true
	_insp_weapon_opt.get_popup().popup_hide.connect(_insp_weapon_opt.release_focus)
	_insp_weapon_opt.item_selected.connect(func(idx: int):
		_insp_weapon_opt.release_focus()
		if _insp_syncing or _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		var wid: String = str(_insp_weapon_opt.get_item_metadata(idx))
		if not wid.is_empty():
			GameState.equip_unit_weapon(_inspected_unit, wid)
		_weapon_sig = []
		update_live_values()
	)
	_insp_weapon_row.add_child(_insp_weapon_opt)

	_insp_armor_row = HBoxContainer.new()
	_insp_armor_row.add_theme_constant_override("separation", 6)
	_party_gear_panel.add_child(_insp_armor_row)

	var a_lbl := Look.label("Chest Armor", &"QuietLabel", 14)
	a_lbl.custom_minimum_size = Vector2(92, 0)
	_insp_armor_row.add_child(a_lbl)

	_insp_armor_opt = OptionButton.new()
	_insp_armor_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_armor_opt.fit_to_longest_item = false
	_insp_armor_opt.clip_text = true
	_insp_armor_opt.get_popup().popup_hide.connect(_insp_armor_opt.release_focus)
	_insp_armor_opt.item_selected.connect(func(idx: int):
		_insp_armor_opt.release_focus()
		if _insp_syncing or _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		var aid: String = str(_insp_armor_opt.get_item_metadata(idx))
		GameState.equip_unit_armor(_inspected_unit, aid)
		_armor_sig = []
		update_live_values()
	)
	_insp_armor_row.add_child(_insp_armor_opt)

	var choose := func(field: String, item_id: String):
		if is_instance_valid(_inspected_unit):
			GameState.equip_unit_item(_inspected_unit, field, item_id)
			update_live_values()
	for field: String in GameData.EXTRA_EQUIPMENT_SLOTS:
		_extra_selectors[field] = GearControls.add_selector(_party_gear_panel, field, choose)
	var helmet_option: OptionButton = _extra_selectors["equipped_head_id"]
	_party_gear_panel.move_child(_insp_armor_row, helmet_option.get_parent().get_index())
	_upgrade_control = GearControls.add_upgrade(_party_gear_panel, update_live_values)

	_insp_rescue_btn = Button.new()
	_insp_rescue_btn.text = "Send to Shaman Shack"
	_insp_rescue_btn.visible = false
	_insp_rescue_btn.pressed.connect(func():
		_insp_rescue_btn.release_focus()
		if _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		var shacks: Array = GameState.get_faction_buildings(0, "SHAMAN_SHACK", true)
		if shacks.is_empty():
			GameState.push_log("Build a Healing Shack ([B]) first!", "warning")
			return
		_inspected_unit.send_to_shaman_shack((shacks[0] as Node3D).global_position, true)
		update_live_values()
	)
	_body_vb.add_child(_insp_rescue_btn)

	_insp_feral_btn = Button.new()
	_insp_feral_btn.visible = false
	_insp_feral_btn.pressed.connect(func():
		_insp_feral_btn.release_focus()
		if _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		if FeralRecruitment.is_captive(_inspected_unit):
			FeralRecruitment.feed_captive(GameState, _inspected_unit)
		elif FeralRecruitment.is_subdued_feral(_inspected_unit):
			FeralRecruitment.deliver_to_shack(GameState, _inspected_unit)
		elif FeralRecruitment.is_wild_feral(_inspected_unit) and not FeralRecruitment.is_hostile_feral(_inspected_unit):
			FeralRecruitment.offer_food(GameState, _inspected_unit)
		update_live_values()
	)
	_body_vb.add_child(_insp_feral_btn)

	_insp_release_btn = Button.new()
	_insp_release_btn.text = "Release Captive"
	_insp_release_btn.visible = false
	_insp_release_btn.pressed.connect(func():
		_insp_release_btn.release_focus()
		if _inspected_unit == null or not is_instance_valid(_inspected_unit):
			return
		if FeralRecruitment.release_captive(GameState, _inspected_unit):
			update_live_values()
	)
	_body_vb.add_child(_insp_release_btn)


func inspect_unit(u: Node) -> void:
	if u == null or not is_instance_valid(u):
		return
	_inspected_unit = u
	_party_return_id=0
	_header_close.text="Close"
	_party_gear_open=false
	if is_instance_valid(_tactic_targets):
		_cancel_tactical_selection()
	_weapon_sig = []
	_armor_sig = []
	if _scroll != null:
		_scroll.scroll_vertical = 0
	show()
	update_live_values()


func update_live_values() -> void:
	if _inspected_unit == null or not is_instance_valid(_inspected_unit) or _inspected_unit.get("is_dead"):
		var return_id:int=_party_return_id if visible and is_instance_valid(_inspected_unit) and _inspected_unit.get("is_dead") else 0
		close()
		if return_id>0:party_return_requested.emit.call_deferred(return_id)
		return
	var u: Node = _inspected_unit
	_transfer.visible = GameState.can_transfer_warrior(u)
	if _transfer.visible:
		_transfer.text = "P%d · Transfer to P%d" % [u.commander_slot, 3 - u.commander_slot]
		_transfer.disabled = GameState.commander(3 - u.commander_slot) == null
	var g_str := "M" if int(u.get("gender")) == GameData.Gender.MALE else "F"
	var eff_lin := GameData.resolve_effective_lineage(int(u.get("lineage")), bool(u.get("is_caveman")))
	var l_str: String = GameData.LINEAGE_DATA[eff_lin]["short_name"]
	var ckey := GameData.resolve_class_key(int(u.get("role")), int(u.get("warrior_class")), bool(u.get("is_leader")), bool(u.get("is_caveman")), false)
	var c_str: String = GameData.CLASS_DEFINITIONS.get(ckey, {}).get("name", "Tribesman")
	if _insp_portrait != null:
		Portraits.set_portrait(_insp_portrait, u)
	_insp_title.text = "%s (%s %s · %s)" % [str(u.get("unit_name")), g_str, l_str, c_str]

	var chief := GameState.get_faction_leader(0)
	var enemy := int(u.get("faction_id")) != 0 and int(u.get("faction_id")) != -3
	if enemy:
		_insp_title.text = "Lv. %d  ·  %s" % [int(u.unit_level), str(u.unit_name)]
	var threat := enemy and is_instance_valid(chief) and int(u.unit_level) > int(chief.unit_level)
	_insp_title.add_theme_color_override("font_color", Color("#f6ad83") if threat else Look.SLAB_INK)

	var status_txt := "Loyal (%s)" % GameData.ROLE_NAMES.get(int(u.get("role")), "Worker")
	var status_col := Color(0.70, 0.92, 0.70)
	if enemy:
		status_txt = "%s · %s %s" % [c_str, g_str, l_str]
		status_col = GameState.faction_color(int(u.faction_id)).lightened(0.4)
	var rec_v: Variant = u.get("arena_recovery_remaining")
	var rec_rem: float = maxf(0.0, float(rec_v)) if rec_v != null else 0.0
	var is_ooc: bool = (u.has_method("is_out_of_commission") and bool(u.is_out_of_commission())) or rec_rem > 0.0
	var is_champ: bool = (u.get("is_arena_champion") == true)
	if u.get("is_leader"):
		status_txt = "Tribal Leader"
		status_col = Color(1.0, 0.86, 0.35)
	elif FeralRecruitment.is_captive(u):
		var heal_lbl := "Healing" if u.get("is_wounded") == true else "Healed"
		var res_pct := int(roundf(float(u.get("captive_resistance"))))
		var missed := int(u.get("captive_missed_rations"))
		status_txt = "Captive (%s · Resistance %d%%%s)" % [heal_lbl, res_pct, " · Hungry!" if missed > 0 else ""]
		status_col = Color(0.55, 0.88, 1.0)
	elif FeralRecruitment.is_subdued_feral(u):
		var wt: float = float(u.get("wounded_timer"))
		status_txt = "SUBDUED FERAL (%.0fs — Carry to Healing Shack)" % wt
		status_col = Color(0.98, 0.78, 0.28)
	elif FeralRecruitment.is_hostile_feral(u):
		status_txt = "Hostile Feral Tribesman (Subdue to capture)"
		status_col = Color(1.0, 0.36, 0.26)
	elif FeralRecruitment.is_wild_feral(u):
		var ch := int(roundf(FeralRecruitment.peaceful_join_chance(int(u.get("food_offer_count"))) * 100.0))
		status_txt = "Roaming Feral (Wary · %d%% join chance)" % ch
		status_col = Color(0.96, 0.84, 0.44)
	elif u.get("is_wounded"):
		if u.get("is_healing_in_shack"):
			status_txt = "Healing in Shaman Shack"
			status_col = Color(0.45, 0.95, 0.55)
		else:
			var wt: float = float(u.get("wounded_timer"))
			var expiry := "defection" if u.downed_by_faction == -3 else "bleedout"
			status_txt = "WOUNDED! (%.0fs until %s)" % [wt, expiry]
			status_col = Color(1.0, 0.65, 0.22)
	elif u.get("is_revolting"):
		status_txt = "REVOLTING!"
		status_col = Color(1.0, 0.30, 0.22)
	elif is_ooc:
		status_txt = "[Out of Commission · Recovering (%ds)]" % maxi(1, int(ceilf(rec_rem))) if rec_rem > 0.0 else "[Out of Commission · Recovering]"
		status_col = Color(0.95, 0.72, 0.35)
	elif Party.assigned(u):
		status_txt = "Returning to settlement" if u.personal_party_returning else "Following Chieftain"
		if Party.blocked_return(GameState,u):
			status_txt="No home available - rebuild or recall"
		if PartyOrders.enabled() and not u.personal_party_returning and not u.has_meta("story_party_locked"):
			match u.party_tactical_order:
				"HOLD": status_txt = "Holding position"
				"MOVE": status_txt = "Moving to map pin"
				"REGROUP": status_txt = "Regrouping with Chieftain"
				"ATTACK": status_txt = "Attacking "+PartyOrders.target_name(u.party_order_target)
		status_col = Color(0.76, 0.90, 0.68)
	elif int(u.get("role")) == GameData.Role.TRAINEE:
		status_txt = "Drilling at the Training Hall"
		status_col = Color(0.65, 0.88, 1.0)
	if is_ooc and (u.get("is_leader") or u.get("is_wounded") or u.get("is_revolting")):
		status_txt += "  [Out of Commission · Recovering (%ds)]" % maxi(1, int(ceilf(rec_rem))) if rec_rem > 0.0 else "  [Out of Commission · Recovering]"
	if is_champ:
		status_txt += "  [Arena Champion (+15 HP, +10% DMG)]"
	var injuries: String = u.wound_status()
	if not injuries.is_empty():
		status_txt += " · " + injuries
	_insp_status.text = "Status: %s" % status_txt
	_insp_status.add_theme_color_override("font_color", Look.ink(status_col))
	CombatMarks.update_wound_readout(_insp_wound_readout, u)

	var cur_hp: float = float(u.get("hp"))
	var m_hp: float = float(u.get("max_hp"))
	_insp_hp_lbl.text = "HP: %.0f / %.0f (Base %.0f)" % [cur_hp, m_hp, float(u.get("base_hp_stat"))]
	_insp_hp_bar.max_value = maxf(m_hp, 1.0)
	_insp_hp_bar.value = cur_hp

	var mor: float = float(u.get("morale"))
	_insp_morale_lbl.text = "Morale: %.0f%% (Revolt < 15%%)" % mor
	_insp_morale_bar.value = mor
	var morale_fill := StyleBoxFlat.new()
	morale_fill.bg_color = Look.OCHRE_RED if mor < 25.0 else (Color("c8984a") if mor < 50.0 else Color("6f8f4a"))
	morale_fill.border_color = Color("#574932")
	morale_fill.set_border_width_all(1)
	morale_fill.set_corner_radius_all(3)
	_insp_morale_bar.add_theme_stylebox_override("fill", morale_fill)

	var raw_wid: String = str(u.get_equipped_weapon_id()) if u.has_method("get_equipped_weapon_id") else str(u.get("equipped_weapon_id"))
	var raw_aid: String = str(u.get_equipped_armor_id()) if u.has_method("get_equipped_armor_id") else str(u.get("equipped_armor_id"))
	var wdef: Dictionary = GameData.resolve_weapon_def(raw_wid, int(u.get("role")), int(u.get("warrior_class")), bool(u.get("is_leader")), bool(u.get("is_caveman")))
	var adef: Dictionary = GameData.resolve_armor_def(raw_aid, bool(u.get("has_armor")), int(u.get("weapon_tier")))
	var cur_wid: String = str(wdef.get("id", ""))
	var cur_aid: String = str(adef.get("id", "NONE"))
	var w_tier: int = int(u.get("weapon_tier"))
	var w_line: String = "%s%s" % [str(wdef.get("name", "Unarmed / Tool")), _format_weapon_bonus(wdef)] if not wdef.is_empty() else "Unarmed / Tool"
	var a_line: String = "%s%s" % [str(adef.get("name", "Unarmored")), _format_armor_bonus(adef, w_tier)]

	var cq_dmg: float = float(u.get("close_quarters_damage"))
	var rng_dmg: float = float(u.get("ranged_attack_damage"))
	var b_cq: float = float(u.get("base_melee_stat"))
	var b_rng: float = float(u.get("base_ranged_stat"))
	var m_rk: int = int(u.get("melee_rank"))
	var r_rk: int = int(u.get("ranged_rank"))
	var xp: float = float(u.get("training_xp"))
	var trains_ranged: bool = u.is_ranged_weapon if u.role == GameData.Role.WARRIOR else PerkSystem.trains_ranged(u.warrior_class)
	var active_rank := r_rk if trains_ranged else m_rk
	var rank_limit := PerkSystem.get_training_max_rank(GameState.factions.get(u.faction_id, {}))
	var training_text := "Training XP %.1f / %.0f" % [xp, PerkSystem.training_xp_to_next(active_rank)]
	if active_rank >= rank_limit:
		training_text = "Training rank cap %d" % rank_limit
	var arm: float = float(u.get("armor"))
	var spd: float = float(u.get("move_speed"))
	var arena_extra := ""
	if is_champ:
		arena_extra += "\n[Arena Champion (+15 HP, +10% DMG)]"
	if is_ooc:
		arena_extra += "\n[Out of Commission · Recovering (%ds)]" % maxi(1, int(ceilf(rec_rem))) if rec_rem > 0.0 else "\n[Out of Commission · Recovering]"
	var living_extra := ""
	var age_yrs: int = int(u.get("age_years"))
	var stg_name: String = Generations.life_stage_name(int(u.get("life_stage")))
	var u_lv: int = clampi(int(u.get("unit_level")), 1, Generations.MAX_UNIT_LEVEL)
	var u_xp: float = float(u.get("unit_xp"))
	var xp_need: float = Generations.xp_for_next_level(u_lv)
	var elder_tag := " · Consecrated Shaman" if u.get("is_shaman") == true else ""
	_insp_consecrate_btn.visible = int(u.get("faction_id")) == 0 and Generations.can_become_shaman(u)
	if _insp_consecrate_btn.visible:
		_insp_consecrate_btn.tooltip_text = GameState.consecration_reason(u)
		_insp_consecrate_btn.disabled = not _insp_consecrate_btn.tooltip_text.is_empty()
	living_extra += "\nProfile: Age %d (%s)%s" % [age_yrs, stg_name, elder_tag]
	if enemy:
		living_extra += " · %s %s · %s" % [g_str, l_str, c_str]
	else:
		living_extra += " · Level %d (XP %.0f/%.0f)" % [u_lv, u_xp, xp_need]
	var fam: Dictionary = Generations.family_summary(GameState, u)
	var fam_parts: PackedStringArray = PackedStringArray()
	var partner_u: Node = fam.get("partner", null)
	if is_instance_valid(partner_u):
		fam_parts.append("Partner: %s" % str(partner_u.get("unit_name")))
	var p_names: PackedStringArray = PackedStringArray()
	for par in (fam.get("parents", []) as Array):
		if is_instance_valid(par):
			p_names.append(str(par.get("unit_name")))
	if not p_names.is_empty():
		fam_parts.append("Parents: %s" % ", ".join(p_names))
	var k_names: PackedStringArray = PackedStringArray()
	for kid in (fam.get("children", []) as Array):
		if is_instance_valid(kid):
			k_names.append(str(kid.get("unit_name")))
	if not k_names.is_empty():
		fam_parts.append("Kids: %s" % ", ".join(k_names))
	if not fam_parts.is_empty():
		living_extra += "\nFamily: %s" % " | ".join(fam_parts)
	var traits_v: Variant = u.get("personality_traits")
	if traits_v is Array and not (traits_v as Array).is_empty():
		living_extra += "\nTraits: %s" % ", ".join(PackedStringArray(traits_v))
	if int(u.get("faction_id")) >= 0:
		living_extra += "\nNeeds: Food %.0f%% · Energy %.0f%% · Social %.0f%%" % [
			float(u.get("hunger")), float(u.get("energy")), float(u.get("social")),
		]
	if GameState.social_system != null:
		var rels: Array[Dictionary] = GameState.social_system.top_relationships_for(int(u.get("unit_id")), 2)
		if not rels.is_empty():
			var rel_parts: PackedStringArray = PackedStringArray()
			for r in rels:
				var oid: int = int(r["other_id"])
				var oname := "#%d" % oid
				if GameState.units_container != null:
					for other_u in GameState.units_container.get_children():
						if is_instance_valid(other_u) and int(other_u.get("unit_id")) == oid:
							oname = str(other_u.get("unit_name"))
							break
				rel_parts.append("%s (%s)" % [oname, str(r["tier"]).capitalize()])
			living_extra += "\nBonds: %s" % ", ".join(rel_parts)
	var hist_v: Variant = u.get("personal_history")
	if hist_v is Array and not (hist_v as Array).is_empty():
		living_extra += "\nHistory: %s" % str((hist_v as Array)[-1])
	_insp_stats_lbl.text = "Weapon: %s\nArmor Gear: %s\nClose-Quarters Dmg: %.1f (Base %.1f, Rank %d/5)\nRanged Dmg: %.1f (Base %.1f, Rank %d/5)\n%s\nArmor: %.0f | Speed: %.1f | Gear Tier %d%s%s" % [
		w_line, a_line, cq_dmg, b_cq, m_rk, rng_dmg, b_rng, r_rk, training_text, arm, spd, w_tier, arena_extra, living_extra
	]

	_party_button.visible = Party.enabled() and (int(u.get("faction_id")) == 0 and not u.is_leader and not u.is_child or Party.assigned(u))
	_party_status.visible = _party_button.visible
	if _party_button.visible:
		var party_members := Party.members(GameState)
		var labels: PackedStringArray = []
		for member in party_members:
			labels.append(str(member.unit_name))
		_party_status.text = "Personal party %d/4: %s" % [party_members.size(), ", ".join(labels) if not labels.is_empty() else "No companions"]
		if Party.assigned(u):
			_party_button.text = "Returning home" if u.personal_party_returning else ("Recovering" if u.is_wounded else "Return to settlement")
			_party_button.disabled = u.personal_party_returning or u.is_wounded or not is_instance_valid(Party.home(GameState,u))
			_party_button.tooltip_text = "Normal work and role assignment resume after arrival."
			if Party.blocked_return(GameState,u):
				var recall_reason:=Party.recall_refusal(GameState,u)
				_party_button.text="Recall to party" if not u.is_wounded else "Recovering"
				_party_button.disabled=not recall_reason.is_empty()
				_party_button.tooltip_text=recall_reason if not recall_reason.is_empty() else "Resume following without replacing this resident."
		else:
			var reason := Party.refusal(GameState,u)
			_party_button.text = "Join personal party"
			_party_button.disabled = not reason.is_empty()
			_party_button.tooltip_text = reason if not reason.is_empty() else "Follow the Chieftain; keep current role, possessions and home."
	var party_gear:=PartyGear.applies(u)
	_party_tabs.visible=party_gear
	if not party_gear:
		_party_gear_open=false
	_party_orders_tab.set_pressed_no_signal(not _party_gear_open)
	_party_gear_tab.set_pressed_no_signal(_party_gear_open)
	if _party_gear_top!=_party_gear_open:
		_party_gear_top=_party_gear_open
		_body_vb.move_child(_party_gear_panel,6 if _party_gear_top else _insp_rescue_btn.get_index()-1)
	_party_gear_panel.visible=not party_gear or _party_gear_open
	_refresh_party_tactics(u)
	var editable := GameState.can_assign_player_role(u)
	_insp_syncing = true
	_insp_role_opt.visible = editable
	if editable:
		_insp_role_opt.selected = _insp_role_opt.get_item_index(int(u.get("role")))
		_insp_cls_opt.visible = (int(u.get("role")) == GameData.Role.WARRIOR)
		if _insp_cls_opt.visible:
			_insp_cls_opt.selected = _insp_cls_opt.get_item_index(int(u.get("warrior_class")))
	else:
		_insp_cls_opt.visible = false

	var gear_editable: bool = _is_gear_editable(u) and (u.is_leader or u.gear_upgrade_tier == 0)
	var depot_reason:=PartyGear.refusal(GameState,u) if party_gear else ""
	_party_gear_status.visible=party_gear
	if party_gear:
		_party_gear_status.text=PartyGear.status(GameState,u)
	for field: String in _extra_selectors:
		var option: OptionButton = _extra_selectors[field]
		option.get_parent().visible = gear_editable and (u.is_leader or party_gear)
		if option.get_parent().visible:
			GearControls.sync_selector(option, u, field, GameState.factions[0])
			if party_gear and not depot_reason.is_empty():
				option.disabled=true
				option.tooltip_text=depot_reason
			elif party_gear:
				option.disabled=option.item_count<=1
				if option.item_count<=1 and option.tooltip_text.is_empty():
					option.tooltip_text="No compatible spare in shared stock."
	GearControls.sync_upgrade(_upgrade_control, u)
	_insp_weapon_row.visible = gear_editable
	_insp_armor_row.visible = gear_editable
	if gear_editable:
		_sync_gear_selectors(u, cur_wid, cur_aid)
		if party_gear:
			var armour_reason:=PartyGear.armor_refusal(GameState,u)
			_insp_weapon_opt.disabled=_insp_weapon_opt.item_count<=1 or not depot_reason.is_empty()
			_insp_armor_opt.disabled=_insp_armor_opt.item_count<=1 or not depot_reason.is_empty() or not armour_reason.is_empty()
			_insp_weapon_opt.tooltip_text=depot_reason if not depot_reason.is_empty() else (_insp_weapon_opt.get_item_text(0) if _insp_weapon_opt.item_count>1 else "No compatible spare in shared stock.")
			_insp_armor_opt.tooltip_text=depot_reason if not depot_reason.is_empty() else (armour_reason if not armour_reason.is_empty() else (_insp_armor_opt.get_item_text(0) if _insp_armor_opt.item_count>1 else "No compatible spare in shared stock."))
			if not armour_reason.is_empty():
				_party_gear_status.text+="\n"+armour_reason
	_insp_syncing = false
	_insp_rescue_btn.visible = u.is_wounded and not u.is_healing_in_shack and u.original_faction_id == 0
	if FeralRecruitment.is_captive(u):
		var cd_f := float(u.get("food_offer_cd"))
		_insp_feral_btn.visible = true
		_insp_feral_btn.text = "Feed Captive (%.0f Food%s)" % [FeralRecruitment.CAPTIVE_FEED_COST, " · %.0fs" % ceilf(cd_f) if cd_f > 0.0 else ""]
		_insp_feral_btn.disabled = cd_f > 0.0
		_insp_release_btn.visible = true
	elif FeralRecruitment.is_subdued_feral(u):
		_insp_feral_btn.visible = true
		_insp_feral_btn.text = "Carry to Shaman Shack"
		_insp_feral_btn.disabled = false
		_insp_release_btn.visible = false
	elif FeralRecruitment.is_wild_feral(u) and not FeralRecruitment.is_hostile_feral(u):
		var cost := FeralRecruitment.peaceful_food_cost(GameState)
		var cd_w := float(u.get("food_offer_cd"))
		_insp_feral_btn.visible = true
		_insp_feral_btn.text = "Offer Food (%.0f Food%s)" % [cost, " · %.0fs" % ceilf(cd_w) if cd_w > 0.0 else ""]
		_insp_feral_btn.disabled = cd_w > 0.0 or not FeralRecruitment.can_peaceful_recruit(GameState)
		_insp_release_btn.visible = false
	else:
		_insp_feral_btn.visible = false
		_insp_release_btn.visible = false
	_fit_panel_bounds()


func _is_gear_editable(u: Node) -> bool:
	return (
		is_instance_valid(u)
		and not u.is_queued_for_deletion()
		and int(u.get("faction_id")) == 0
		and not (bool(u.get("is_child")) or bool(u.get("is_dead")) or bool(u.get("is_wounded")) or bool(u.get("is_revolting")))
	)


func _sync_gear_selectors(u: Node, cur_wid: String, cur_aid: String) -> void:
	var f0: Dictionary = GameState.factions.get(0, {})
	var stock: Dictionary = f0.get("stockpile", {})
	var tech_tier: int = int(f0.get("tech_tier", 1))
	var uid: int = int(u.get("unit_id"))

	var w_popup: PopupMenu = _insp_weapon_opt.get_popup()
	if w_popup == null or not w_popup.visible:
		var next_wsig: Array = [uid, cur_wid, tech_tier]
		for wid in GameData.WEAPON_DEFS.keys():
			var wdef: Dictionary = GameData.WEAPON_DEFS[wid]
			next_wsig.append(int(stock.get(str(wdef.get("stock_key", "")), 0)))
		if next_wsig != _weapon_sig:
			_weapon_sig = next_wsig
			_insp_weapon_opt.clear()
			if cur_wid != "" and GameData.WEAPON_DEFS.has(cur_wid):
				var cur_wdef: Dictionary = GameData.WEAPON_DEFS[cur_wid]
				_insp_weapon_opt.add_item("%s [Equipped]" % str(cur_wdef.get("name", cur_wid)))
				_insp_weapon_opt.set_item_metadata(0, cur_wid)
			else:
				_insp_weapon_opt.add_item("Unarmed / Tool [Equipped]")
				_insp_weapon_opt.set_item_metadata(0, "")
			for wid in GameData.WEAPON_DEFS.keys():
				var w_key: String = str(wid)
				if w_key == cur_wid:
					continue
				var wdef: Dictionary = GameData.WEAPON_DEFS[w_key]
				var s_key: String = str(wdef.get("stock_key", ""))
				var cnt: int = int(stock.get(s_key, 0))
				var min_tier: int = int(wdef.get("min_tier", 1))
				if w_key == "UNARMED" or (cnt > 0 and tech_tier >= min_tier):
					var idx: int = _insp_weapon_opt.item_count
					_insp_weapon_opt.add_item(str(wdef["name"]) if s_key.is_empty() else "%s (%d)" % [str(wdef["name"]), cnt])
					_insp_weapon_opt.set_item_metadata(idx, w_key)
			_insp_weapon_opt.selected = 0
			_insp_weapon_opt.disabled = (_insp_weapon_opt.item_count <= 1)

	var a_popup: PopupMenu = _insp_armor_opt.get_popup()
	if a_popup == null or not a_popup.visible:
		var next_asig: Array = [uid, cur_aid, tech_tier]
		for aid in GameData.ARMOR_DEFS.keys():
			var adef: Dictionary = GameData.ARMOR_DEFS[aid]
			var s_key: String = str(adef.get("stock_key", ""))
			if not s_key.is_empty():
				next_asig.append(int(stock.get(s_key, 0)))
		if next_asig != _armor_sig:
			_armor_sig = next_asig
			_insp_armor_opt.clear()
			var cur_adef: Dictionary = GameData.ARMOR_DEFS.get(cur_aid, GameData.ARMOR_DEFS["NONE"])
			var eff_aid: String = str(cur_adef.get("id", "NONE"))
			_insp_armor_opt.add_item("%s [Equipped]" % str(cur_adef.get("name", "Unarmored")))
			_insp_armor_opt.set_item_metadata(0, eff_aid)
			if eff_aid != "NONE":
				var none_idx: int = _insp_armor_opt.item_count
				_insp_armor_opt.add_item(str(GameData.ARMOR_DEFS["NONE"]["name"]))
				_insp_armor_opt.set_item_metadata(none_idx, "NONE")
			for aid in GameData.ARMOR_DEFS.keys():
				var a_key: String = str(aid)
				if a_key == "NONE" or a_key == eff_aid:
					continue
				var adef: Dictionary = GameData.ARMOR_DEFS[a_key]
				var s_key: String = str(adef.get("stock_key", ""))
				var cnt: int = int(stock.get(s_key, 0))
				var min_tier: int = int(adef.get("min_tier", 1))
				if not s_key.is_empty() and cnt > 0 and tech_tier >= min_tier:
					var idx: int = _insp_armor_opt.item_count
					_insp_armor_opt.add_item("%s (%d)" % [str(adef.get("name", a_key)), cnt])
					_insp_armor_opt.set_item_metadata(idx, a_key)
			_insp_armor_opt.selected = 0
			_insp_armor_opt.disabled = (_insp_armor_opt.item_count <= 1)


func _format_weapon_bonus(wdef: Dictionary) -> String:
	if wdef.is_empty():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	parts.append("Ranged" if bool(wdef.get("is_ranged", false)) else "Melee")
	var dm: float = float(wdef.get("dmg_mult", 1.0))
	if not is_equal_approx(dm, 1.0):
		parts.append("Dmg x%.2f" % dm)
	var rng: float = float(wdef.get("range_override", 0.0))
	if rng > 0.0:
		parts.append("%s %.1fm" % ["Range" if bool(wdef.get("is_ranged", false)) else "Reach", rng])
	var arm_b: float = float(wdef.get("armor_bonus", 0.0))
	if arm_b > 0.0:
		parts.append("+%.0f ARM" % arm_b)
	var cdm: float = float(wdef.get("cooldown_mult", 1.0))
	if not is_equal_approx(cdm, 1.0):
		parts.append("CD x%.2f" % cdm)
	parts.append(HUDDrawers.format_weapon_knockback(wdef))
	return " (" + ", ".join(parts) + ")"


func _format_armor_bonus(adef: Dictionary, weapon_tier: int) -> String:
	if adef.is_empty() or str(adef.get("id", "NONE")) == "NONE":
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var arm_b: float = float(adef.get("armor_bonus", 0.0))
	if str(adef.get("id", "")) == "BONE_GUARD":
		arm_b += float(maxi(0, weapon_tier - 1)) * 4.0
	if arm_b > 0.0:
		parts.append("+%.0f ARM" % arm_b)
	var hp_b: float = float(adef.get("hp_bonus", 0.0))
	if hp_b > 0.0:
		parts.append("+%.0f HP" % hp_b)
	var mm: float = float(adef.get("move_mult", 1.0))
	if not is_equal_approx(mm, 1.0):
		parts.append("Spd x%.2f" % mm)
	return " (" + ", ".join(parts) + ")" if not parts.is_empty() else ""


func _fit_panel_bounds() -> void:
	if _hdr == null or _body_vb == null:
		return
	var vp_rect: Rect2 = get_viewport_rect()
	var vp_h: float = vp_rect.size.y if vp_rect.size.y > 0.0 else 900.0
	var top_y: float = 72.0
	var max_bottom: float = vp_h - 170.0
	var hud: Control = GameState.hud_controller
	if is_instance_valid(hud):
		var top_bar: Control = hud.get("_top_bar") as Control
		if is_instance_valid(top_bar) and top_bar.size.y > 0.0:
			top_y = maxf(top_y, top_bar.get_rect().end.y + 10.0)
		var squad_bar: Control = hud.get("_squad_bar") as Control
		if is_instance_valid(squad_bar) and squad_bar.size.y > 0.0:
			max_bottom = squad_bar.position.y - 18.0
	max_bottom = maxf(top_y + 140.0, max_bottom)
	var desired_h: float = _hdr.get_combined_minimum_size().y + _body_vb.get_combined_minimum_size().y + 36.0
	var next_bottom: float = minf(top_y + desired_h, max_bottom)
	offset_top = top_y
	if absf(offset_bottom - next_bottom) > 1.0:
		offset_bottom = next_bottom


func set_party_return(uid:int)->void:
	_party_return_id=uid
	_header_close.text="Back"
	_header_close.tooltip_text="Back to personal party [Esc]"
	_header_close.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_header_close.grab_focus()

func request_close()->void:
	if _party_return_id>0:
		party_return_requested.emit(_party_return_id)
	else:close()

func close() -> void:
	_party_return_id=0
	if is_instance_valid(_header_close):
		_header_close.text="Close"
		_header_close.tooltip_text=""
		_header_close.size_flags_vertical=Control.SIZE_FILL
	var vp := get_viewport()
	if vp != null:
		var focused := vp.gui_get_focus_owner()
		if focused != null and (focused == self or is_ancestor_of(focused)):
			focused.release_focus()
	if is_instance_valid(_tactic_targets):
		_cancel_tactical_selection()
	hide()
	_inspected_unit = null
	_weapon_sig = []
	_armor_sig = []


func _tactical_scope() -> Array:
	if not is_instance_valid(_inspected_unit):
		return []
	return Party.members(GameState) if _tactic_scope.selected==1 else [_inspected_unit]


func _interaction_review() -> bool:
	return "--whole-day-interaction-review" in OS.get_cmdline_user_args()


func _selected_tactical_target():
	var idx:=_tactic_targets.selected-1
	if idx<0 or idx>=_tactic_candidates.size() or not is_instance_valid(_tactic_candidates[idx]):
		return null
	return _tactic_candidates[idx]


func _tactical_order(order:String, point:Vector3=Vector3.INF, target:Node3D=null) -> void:
	if not PartyOrders.command(GameState,_tactical_scope(),order,point,target):
		_tactic_hint.text="Order unavailable. Check the selected members."
		if _interaction_review():
			if order=="MOVE":
				_tactic_hint.text=PartyOrders.move_refusal(GameState,_tactical_scope(),point)
			elif order=="ATTACK":
				_tactic_hint.text=PartyOrders.attack_refusal(GameState,_tactical_scope(),target)
	else:
		_tactic_hint.text="Order issued: "+order.capitalize()
	var report_text:=_tactic_hint.text
	_cancel_tactical_selection()
	if _interaction_review():
		_tactic_hint.text=report_text
	update_live_values()


func _build_party_tactics() -> void:
	_tactic_panel=VBoxContainer.new()
	_tactic_panel.name="PersonalPartyOrders"
	_tactic_panel.add_theme_constant_override("separation",5)
	_body_vb.add_child(_tactic_panel)
	_body_vb.move_child(_tactic_panel,6)
	_tactic_panel.hide()
	_tactic_scope=OptionButton.new()
	_tactic_scope.add_item("This companion")
	_tactic_scope.add_item("Entire party")
	_tactic_scope.item_selected.connect(func(_idx):
		_cancel_tactical_selection()
		if _interaction_review():
			_tactic_hint.text=""
		update_live_values())
	_tactic_panel.add_child(_tactic_scope)
	_tactic_mode=OptionButton.new()
	_tactic_mode.add_item("Pacifist - stay alongside")
	_tactic_mode.add_item("Defend - protect party")
	_tactic_mode.add_item("Mixed - choose behaviour")
	_tactic_mode.set_item_disabled(2,true)
	_tactic_mode.item_selected.connect(func(idx):
		if PartyOrders.set_mode(GameState,_tactical_scope(),"DEFEND" if idx==1 else "PACIFIST"):
			_tactic_hint.text="Behaviour updated."
		else:
			_tactic_hint.text="Wait until the selected members finish recovering."
		_cancel_tactical_selection()
		update_live_values())
	_tactic_panel.add_child(_tactic_mode)
	_tactic_commands=HBoxContainer.new()
	_tactic_panel.add_child(_tactic_commands)
	_tactic_hold=Look.button("Hold",func(): _tactical_order("HOLD"))
	_tactic_follow=Look.button("Regroup",func(): _tactical_order("FOLLOW"))
	_tactic_hold.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_tactic_follow.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_tactic_commands.add_child(_tactic_hold)
	_tactic_commands.add_child(_tactic_follow)
	_tactic_move=Look.button("Move to map pin",func():
		var pin:Variant=GameState.hud_controller.get_world_waypoint()
		if pin is Vector3:
			_tactical_order("MOVE",pin))
	_tactic_panel.add_child(_tactic_move)
	_tactic_move_reason=Look.label("",&"QuietLabel",14)
	_tactic_move_reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_tactic_panel.add_child(_tactic_move_reason)
	_tactic_move_reason.hide()
	_tactic_attack=Look.button("Choose hostile target",func():
		_tactic_candidates=PartyOrders.target_candidates(GameState,_inspected_unit)
		_tactic_targets.clear()
		_tactic_targets.add_item("Select a target")
		var chief=GameState.get_faction_leader(0)
		for target in _tactic_candidates:
			_tactic_targets.add_item("%s (%.0f m)"%[PartyOrders.target_name(target),target.global_position.distance_to(chief.global_position)])
		_tactic_targets.selected=0
		_tactic_hint.text="Select a hostile, then confirm." if not _tactic_candidates.is_empty() else "No suitable hostile targets nearby."
		if not _interaction_review():
			_tactic_commands.hide()
		_tactic_move.hide()
		_tactic_move_reason.hide()
		_tactic_attack.hide()
		_tactic_targets.show()
		_tactic_confirm_row.show()
		_tactic_confirm.disabled=true
		_tactic_targets.grab_focus()
		_scroll.ensure_control_visible.call_deferred(_tactic_confirm_row))
	_tactic_panel.add_child(_tactic_attack)
	_tactic_targets=OptionButton.new()
	_tactic_targets.fit_to_longest_item=false
	_tactic_targets.clip_text=true
	_tactic_targets.item_selected.connect(func(idx):
		_tactic_confirm.disabled=idx<=0 or (_interaction_review() and not PartyOrders.attack_refusal(GameState,_tactical_scope(),_selected_tactical_target()).is_empty()))
	_tactic_panel.add_child(_tactic_targets)
	_tactic_confirm_row=HBoxContainer.new()
	_tactic_panel.add_child(_tactic_confirm_row)
	_tactic_confirm=Look.button("Confirm attack",func():
		var target=_selected_tactical_target()
		if _interaction_review():
			var reason:=PartyOrders.attack_refusal(GameState,_tactical_scope(),target)
			if not reason.is_empty():
				_tactic_hint.text=reason
				_tactic_confirm.disabled=true
				return
		if is_instance_valid(target):
			_tactical_order("ATTACK",Vector3.INF,target))
	_tactic_confirm.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_tactic_confirm_row.add_child(_tactic_confirm)
	_tactic_cancel=Look.button("Cancel",func():
		_cancel_tactical_selection()
		if _interaction_review() and _tactic_attack.is_visible_in_tree() and not _tactic_attack.disabled:
			_tactic_attack.grab_focus()
			_scroll.ensure_control_visible(_tactic_attack))
	_tactic_cancel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_tactic_confirm_row.add_child(_tactic_cancel)
	_tactic_hint=Look.label("",&"QuietLabel",14)
	_tactic_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_tactic_panel.add_child(_tactic_hint)
	_cancel_tactical_selection()


func _cancel_tactical_selection() -> void:
	if _tactic_targets.visible and is_instance_valid(_tactic_hint):
		_tactic_hint.text=""
	_tactic_targets.hide()
	_tactic_confirm_row.hide()
	_tactic_commands.show()
	_tactic_move.show()
	_tactic_attack.show()
	_tactic_candidates.clear()


func _refresh_party_tactics(u) -> void:
	if not is_instance_valid(_tactic_panel):
		return
	_tactic_panel.visible=PartyOrders.enabled() and Party.assigned(u) and not u.has_meta("story_party_locked") and not _party_gear_open
	if not _tactic_panel.visible:
		_cancel_tactical_selection()
		return
	if _tactic_owner!=u.unit_id:
		_tactic_scope.selected=0
		_tactic_owner=u.unit_id
		_cancel_tactical_selection()
		_tactic_hint.text=""
	var members:=_tactical_scope()
	var ready:=not members.is_empty() and members.all(func(m):return PartyOrders.ready(GameState,m))
	var defend:=not members.is_empty() and members.all(func(m):return m.party_combat_mode=="DEFEND")
	var mixed:=not defend and members.any(func(m):return m.party_combat_mode=="DEFEND")
	_tactic_mode.select(2 if mixed else (1 if defend else 0))
	_tactic_mode.disabled=not ready
	var can_exit:=not members.is_empty() and members.all(func(m):return PartyOrders.available(GameState,m))
	_tactic_hold.disabled=not can_exit
	_tactic_follow.disabled=not can_exit
	_tactic_hold.tooltip_text="Finish any committed action, then hold."
	_tactic_follow.tooltip_text="Finish any committed action, then regroup."
	_tactic_attack.disabled=not ready or not defend
	_tactic_confirm.disabled=not ready or not defend or _tactic_targets.selected<=0
	_tactic_attack.tooltip_text="Switch the selected members to Defend first." if not defend else "Choose and confirm one hostile target."
	var pin: Variant=GameState.hud_controller.get_world_waypoint()
	_tactic_move.disabled=not ready or not pin is Vector3
	_tactic_move.tooltip_text="Place a waypoint nearby on the world map."
	if _interaction_review():
		var reason:=PartyOrders.move_refusal(GameState,members,pin)
		_tactic_move.disabled=not reason.is_empty()
		_tactic_move_reason.text=reason
		_tactic_move_reason.visible=_tactic_move.visible and not reason.is_empty()
		_tactic_move.tooltip_text=reason if not reason.is_empty() else "Issue the local move order to the selected members."
		if _tactic_targets.visible and _tactic_targets.selected>0:
			var attack_reason:=PartyOrders.attack_refusal(GameState,members,_selected_tactical_target())
			_tactic_confirm.disabled=not attack_reason.is_empty()
			if not attack_reason.is_empty():
				_tactic_hint.text=attack_reason
			else:
				_tactic_hint.text="Select a hostile, then confirm."
	var status:String=str(u.party_tactical_order).capitalize()
	if u.party_tactical_order=="ATTACK":
		status+=": "+PartyOrders.target_name(u.party_order_target)
	_party_status.text+="
"+u.party_combat_mode.capitalize()+" / "+status


func open_party_equipment() -> void:
	if PartyGear.applies(_inspected_unit):
		_party_gear_open=true
		update_live_values()
		_scroll.scroll_vertical=0
