extends RefCounted
## O14F ColonyDrawer Households & Tribespeople Directory section.
## Displays all tribe members grouped into Households with small profile portraits, names, ages,
## life stages, and professions, plus a full individual Profile Card on click.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const Options = preload("res://scripts/ui/hud_drawers.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")


const GearControls = preload("res://scripts/ui/equipment_controls.gd")
const Housing = preload("res://scripts/core/housing_system.gd")


static func home_members(hut: Node3D) -> Array:
	if not is_instance_valid(hut) or hut.get("is_destroyed")==true:
		return []
	var members:=Housing.occupants_of_hut(GameState,0,hut)
	members.sort_custom(func(a,b): return int(a.bed_slot_index)<int(b.bed_slot_index))
	return members


static func home_signature(hut: Node3D) -> String:
	if not is_instance_valid(hut) or hut.get("is_destroyed")==true:
		return "unavailable"
	var parts: Array=[str(hut.get_instance_id()),str(Housing.beds_per_hut(GameState,0))]
	for u in home_members(hut):
		parts.append("%s:%d:%s:%d:%s"%[Portraits.live_portrait_key(u),u.unit_level,_profession_label(u),u.bed_slot_index,str(u.partner_id)])
	return "|".join(parts)


## Progressive disclosure: no unrelated roster actions or forced profile.
static func populate_home(drawer: Control,hut: Node3D,units: Array) -> void:
	drawer._home_signature=home_signature(hut)
	var back:=Button.new()
	back.text="All households"
	back.theme_type_variation=&"TabLink"
	back.alignment=HORIZONTAL_ALIGNMENT_LEFT
	back.custom_minimum_size=Vector2(150,36)
	back.pressed.connect(func():drawer.select_section("Households"))
	drawer.tag(back,"all_households")
	var nav:=HBoxContainer.new()
	drawer.add_child(nav)
	nav.add_child(back)
	if not is_instance_valid(hut) or hut.get("is_destroyed")==true:
		drawer.add_child(Look.label("This home is no longer available.",&"QuietLabel",16))
		return
	var members:=home_members(hut)
	var slots:=Housing.rest_slots(GameState,hut,0)
	var usable:=slots.filter(func(p):return p.is_finite()).size()
	var head:=HBoxContainer.new()
	drawer.add_child(head)
	var title:=Look.label("Household",&"SectionTitle",22)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Look.label("%d / %d resting places"%( [members.size(),usable]),&"QuietLabel",16))
	if members.is_empty():
		drawer.add_child(Look.label("Unoccupied. Residents can claim an available resting place.",&"QuietLabel",15))
		return
	var list:=GridContainer.new()
	list.columns=2
	list.add_theme_constant_override("h_separation",12)
	list.add_theme_constant_override("v_separation",12)
	drawer.add_child(list)
	for u in members:
		var row:=_build_member_tile(drawer,u,drawer._selected_profile_unit_id==int(u.unit_id))
		list.add_child(row)
		var pic:=row.find_child("ResidentPortrait",true,false) as TextureRect
		if pic!=null:
			refresh_individual_portrait(pic,u)
		var relation: Array[String]=[]
		for other in members:
			if other==u:
				continue
			if int(u.partner_id)==int(other.unit_id):
				relation.append("Partner: "+str(other.unit_name))
			elif int(other.unit_id) in u.parent_ids:
				relation.append("Parent: "+str(other.unit_name))
		if not relation.is_empty():
			var info:=row.find_child("ResidentInfo",true,false) as VBoxContainer
			if is_instance_valid(info):
				var rel:=Look.label(" / ".join(relation),&"QuietLabel",14)
				rel.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				info.add_child(rel)
	var selected:=_find_unit(members,drawer._selected_profile_unit_id)
	if is_instance_valid(selected):
		_build_profile_card(drawer,selected,units)


## Only visible, explicitly inspected residents request an individual live rig.
## While it renders, the ordinary style-matched stock portrait remains visible.
static func refresh_individual_portrait(rect: TextureRect,unit: Node) -> void:
	if not is_instance_valid(rect) or not is_instance_valid(unit):
		return
	var key:=Portraits.live_portrait_key(unit)
	for i in 20:
		if not is_instance_valid(rect) or not is_instance_valid(unit) or Portraits.live_portrait_key(unit)!=key:
			return
		var live:=Portraits.live_portrait(unit)
		if live!=null:
			rect.texture=live
			return
		await rect.get_tree().create_timer(0.25,true).timeout


static func populate(drawer: Control, units: Array) -> void:
	var groups: Array[Dictionary] = Generations.build_household_groups(GameState, 0)
	var total_people: int = units.size()
	var elders := 0
	var kids := 0
	for u in units:
		if not is_instance_valid(u):
			continue
		if int(u.get("life_stage")) == Generations.LifeStage.ELDER:
			elders += 1
		elif u.get("is_child") == true:
			kids += 1

	var summary := Look.label(
		"%d Tribespeople · %d Household%s · %d Child%s · %d Elder%s (Season %s · 4 days/yr)" % [
			total_people, groups.size(), "" if groups.size() == 1 else "s",
			kids, "" if kids == 1 else "ren",
			elders, "" if elders == 1 else "s",
			GameState.get_season_name(),
		],
		&"QuietLabel", 14
	)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drawer.add_child(summary)
	drawer.add_gear_batch(drawer, units)

	# Selected individual profile card at top when a villager is picked
	var selected_unit := _find_unit(units, int(drawer._selected_profile_unit_id))
	if selected_unit == null and not units.is_empty():
		selected_unit = units[0]
		drawer._selected_profile_unit_id = int(selected_unit.get("unit_id"))
	if is_instance_valid(selected_unit):
		_build_profile_card(drawer, selected_unit, units)

	if groups.is_empty():
		drawer.add_child(Look.label("No tribespeople yet.", &"QuietLabel", 15))
		return

	# Household-grouped member directory
	for g in groups:
		var hid: int = int(g["household_id"])
		var h_title: String = str(g["title"])
		var members: Array = g["members"]
		var is_hut: bool = g["is_hut"] == true
		var bed_info := " · %d/%d Beds" % [int(g["beds_used"]), int(g["beds_max"])] if is_hut else " · %d Member%s" % [members.size(), "" if members.size() == 1 else "s"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Look.card_style(false, 10))
		drawer.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 8)
		cvb.add_child(hdr)

		var title_lbl := Look.label(h_title, &"SectionTitle", 16)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(title_lbl)

		var cap_lbl := Look.label(bed_info.trim_prefix(" · "), &"QuietLabel", 13)
		hdr.add_child(cap_lbl)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		cvb.add_child(grid)

		for m in members:
			if not is_instance_valid(m):
				continue
			grid.add_child(_build_member_tile(drawer, m, int(m.get("unit_id")) == int(drawer._selected_profile_unit_id)))


static func _build_member_tile(drawer: Control, unit: Node, is_selected: bool) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", Look.card_style(is_selected, 7))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	tile.add_child(hb)

	var pic := TextureRect.new()
	pic.name="ResidentPortrait"
	Portraits.set_portrait(pic, unit)
	pic.custom_minimum_size = Vector2(64,64) if drawer._home_focus_active else Vector2(48,48)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(pic)

	var info := VBoxContainer.new()
	info.name="ResidentInfo"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hb.add_child(info)

	var uid: int = int(unit.get("unit_id"))
	var age: int = int(unit.get("age_years"))
	var stage: int = int(unit.get("life_stage"))
	var stage_lbl := Generations.life_stage_name(stage)
	var badge := " [Chieftain]" if unit.get("is_leader") == true else (" [Elder]" if stage == Generations.LifeStage.ELDER else "")
	var name_btn := Button.new()
	name_btn.text = "%s%s" % [str(unit.get("unit_name")), badge]
	name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_btn.flat = true
	name_btn.add_theme_font_size_override("font_size", 18 if drawer._home_focus_active else 14)
	var name_color: Color = Look.GOLD if is_selected or unit.get("is_leader") == true else Look.BONE
	name_btn.add_theme_color_override("font_color", Look.ink(name_color))
	name_btn.add_theme_color_override("font_hover_color", Look.ink(Look.GOLD))
	name_btn.add_theme_color_override("font_focus_color", Look.ink(Look.GOLD))
	name_btn.pressed.connect(func():
		name_btn.release_focus()
		drawer._selected_profile_unit_id = uid
		drawer.refresh()
	)
	drawer.tag(name_btn, "profile_member:%d" % uid)
	info.add_child(name_btn)

	var prof: String = _profession_label(unit)
	var lv: int = int(unit.get("unit_level"))
	var sub := Look.label("Age %d (%s) · %s · Lv.%d" % [age, stage_lbl, prof, lv], &"QuietLabel", 15 if drawer._home_focus_active else 12)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(sub)

	return tile


static func _build_profile_card(drawer: Control, unit: Node, all_units: Array) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Look.card_style(true, 12))
	drawer.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)

	var pic := TextureRect.new()
	Portraits.set_portrait(pic, unit)
	pic.custom_minimum_size = Vector2(72, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(pic)
	if drawer._home_focus_active:
		refresh_individual_portrait(pic,unit)

	var head_vb := VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 3)
	top.add_child(head_vb)

	var g_str := "Man" if int(unit.get("gender")) == GameData.Gender.MALE else "Woman"
	if unit.get("is_child") == true:
		g_str = "Boy" if int(unit.get("gender")) == GameData.Gender.MALE else "Girl"
	var eff_lin := GameData.resolve_effective_lineage(int(unit.get("lineage")), unit.get("is_caveman") == true)
	var lin_name: String = str(GameData.LINEAGE_DATA[eff_lin]["name"])
	var stage: int = int(unit.get("life_stage"))
	var stage_name := Generations.life_stage_name(stage)
	var age: int = int(unit.get("age_years"))

	var title_lbl := Look.label("%s — %s (%s)" % [str(unit.get("unit_name")), _profession_label(unit), g_str], &"SectionTitle", 18)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(title_lbl)

	var elder_note := " · Consecrated Shaman" if unit.get("is_shaman") == true else (" · Mentors nearby kin" if Generations.can_become_shaman(unit) else "")
	var meta_lbl := Look.label("Age: %d yrs (%s) · Lineage: %s%s" % [age, stage_name, lin_name, elder_note], &"QuietLabel", 13)
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(meta_lbl)

	# Level & XP readout + bar
	var lv: int = clampi(int(unit.get("unit_level")), 1, Generations.MAX_UNIT_LEVEL)
	var xp: float = float(unit.get("unit_xp"))
	var xp_need: float = Generations.xp_for_next_level(lv)
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 8)
	head_vb.add_child(xp_row)

	var lv_text := "Level %d / %d (MAX)" % [lv, Generations.MAX_UNIT_LEVEL] if lv >= Generations.MAX_UNIT_LEVEL else "Level %d · XP %.0f / %.0f" % [lv, xp, xp_need]
	xp_row.add_child(Look.label(lv_text, &"QuietLabel", 13))

	var xp_bar := ProgressBar.new()
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.custom_minimum_size = Vector2(0, 14)
	xp_bar.max_value = maxf(1.0, xp_need)
	xp_bar.value = xp_need if lv >= Generations.MAX_UNIT_LEVEL else xp
	xp_bar.show_percentage = false
	xp_row.add_child(xp_bar)

	# Family section (Partner, Parents, Children with clickable jump links)
	var fam: Dictionary = Generations.family_summary(GameState, unit)
	var fam_row := HBoxContainer.new()
	fam_row.add_theme_constant_override("separation", 6)
	vb.add_child(fam_row)
	fam_row.add_child(Look.label("Family:", &"QuietLabel", 13))

	var any_fam := false
	var partner: Node = fam.get("partner", null)
	if is_instance_valid(partner):
		any_fam = true
		_add_family_link(drawer, fam_row, "Partner: %s" % str(partner.get("unit_name")), int(partner.get("unit_id")))
	for par in (fam.get("parents", []) as Array):
		if is_instance_valid(par):
			any_fam = true
			_add_family_link(drawer, fam_row, "Parent: %s" % str(par.get("unit_name")), int(par.get("unit_id")))
	for kid in (fam.get("children", []) as Array):
		if is_instance_valid(kid):
			any_fam = true
			_add_family_link(drawer, fam_row, "Child: %s" % str(kid.get("unit_name")), int(kid.get("unit_id")))
	if not any_fam:
		fam_row.add_child(Look.label("No partner or children yet", &"QuietLabel", 13))

	# Traits & History
	var traits_v: Variant = unit.get("personality_traits")
	var trait_str: String = ", ".join(PackedStringArray(traits_v)) if (traits_v is Array and not (traits_v as Array).is_empty()) else "Balanced"
	var outfit_id: String = unit.get("curated_outfit_id")
	if outfit_id.is_empty():
		outfit_id = unit.get("outfit_kit")
	var outfit_str := outfit_id.replace("_", " ").capitalize()
	var attire := GameState.tribal_attire_for(unit)
	if not attire.is_empty():
		outfit_str = str(GameData.TRIBAL_ATTIRES[attire]["name"])
	var detail_lbl := Look.label("Traits: %s · Attire: %s" % [trait_str, outfit_str], &"QuietLabel", 13)
	detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(detail_lbl)

	# Quick actions: Profession selector + Inspect / Focus
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	vb.add_child(actions)

	if GameState.can_assign_player_role(unit):
		var role_opt := OptionButton.new()
		Options.fill_role_options(role_opt)
		role_opt.selected = role_opt.get_item_index(int(unit.get("role")))
		role_opt.item_selected.connect(func(idx: int):
			role_opt.release_focus()
			if is_instance_valid(unit):
				GameState.assign_player_role(unit, role_opt.get_item_id(idx))
				drawer.refresh()
		)
		actions.add_child(role_opt)

	if Generations.can_become_shaman(unit):
		var consecrate := Look.button("Consecrate as Shaman", func():
			if GameState.consecrate_shaman(unit):
				drawer.refresh()
		, &"PrimaryButton")
		consecrate.name = "ConsecrateShaman"
		consecrate.set_meta("elder", unit)
		consecrate.tooltip_text = GameState.consecration_reason(unit)
		consecrate.disabled = not consecrate.tooltip_text.is_empty()
		drawer.tag(consecrate, "consecrate_shaman")
		vb.add_child(consecrate)

	if not unit.is_leader and not unit.is_child:
		var upgrade := GearControls.add_upgrade(vb, drawer.refresh)
		GearControls.sync_upgrade(upgrade, unit)
		drawer.tag(upgrade.get_node("UpgradeGear"), "upgrade-gear:%d" % unit.unit_id)

	var inspect_btn := Button.new()
	inspect_btn.text = "Inspect & Gear"
	inspect_btn.pressed.connect(func():
		inspect_btn.release_focus()
		if is_instance_valid(unit) and is_instance_valid(GameState.hud_controller) and GameState.hud_controller.has_method("inspect_unit"):
			GameState.hud_controller.inspect_unit(unit)
	)
	actions.add_child(inspect_btn)


static func _add_family_link(drawer: Control, row: HBoxContainer, label: String, target_uid: int) -> void:
	var btn := Button.new()
	btn.text = label
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(func():
		btn.release_focus()
		drawer._selected_profile_unit_id = target_uid
		drawer.refresh()
	)
	row.add_child(btn)


static func _find_unit(units: Array, uid: int) -> Node:
	if uid <= 0:
		return null
	for u in units:
		if is_instance_valid(u) and int(u.get("unit_id")) == uid:
			return u
	return null


static func _profession_label(unit: Node) -> String:
	if unit.get("is_leader") == true:
		return "Chieftain"
	if unit.get("is_child") == true:
		return "Child"
	var r: int = int(unit.get("role"))
	if r == GameData.Role.WARRIOR:
		var ckey := GameData.resolve_class_key(r, int(unit.get("warrior_class")), false, unit.get("is_caveman") == true, false)
		return str(GameData.CLASS_DEFINITIONS.get(ckey, {}).get("name", "Warrior"))
	return str(GameData.ROLE_NAMES.get(r, "Villager"))
