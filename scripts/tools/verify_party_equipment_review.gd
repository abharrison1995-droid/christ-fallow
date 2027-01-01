extends "res://scripts/tools/verify_personal_party_review.gd"
const PartyGear=preload("res://scripts/core/party_gear_review.gd")
const Orders=preload("res://scripts/core/personal_party_orders.gd")
const Army=preload("res://scripts/core/army_upkeep_review.gd")

func _run() -> void:
	if not Stroke.isolated_user_data():
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out=arg.trim_prefix("--out-dir=")
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if await _start(false):
		await _exercise()
	_unmount()
	await process_frame
	if _checks<30:
		push_error("Incomplete P4 verifier")
		_failures+=1
	print("P4 PARTY EQUIPMENT ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _counts(stock:Dictionary)->Dictionary:
	var counts:Dictionary={}
	for key in stock:
		if int(stock[key])!=0:
			counts[key]=int(stock[key])
	return counts

func _select_item(option:OptionButton,id:String)->bool:
	for i in option.item_count:
		if str(option.get_item_metadata(i))==id:
			option.select(i)
			option.item_selected.emit(i)
			return true
	return false

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:
			_state.faction_controllers[key].set_process(false)
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	var fc:Node=_state.faction_controllers[0]
	var fire:Node3D=fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	var store:Node3D=fc.spawn_building("STORAGE_PIT",_state.ground_for_overhaul(center+Vector3.FORWARD*7))
	var hut:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(center+Vector3.BACK*10))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_place(_leader,bench.global_position+Vector3.FORWARD*3)
	_pc.set_first_person(false)
	var hud:Control=_state.hud_controller
	await _steps(30)
	_check(not hud._party_strip_btn.visible,"Empty party strip has no visual footprint")
	var a:Node=fc.spawn_colonist(_state.ground_for_overhaul(bench.global_position+Vector3.BACK*3),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR,false,false,false,"Neri","",{"warrior_class":Data.WarriorClass.SPEARMAN,"equipped_weapon_id":"UNARMED","equipped_armor_id":"NONE","equipped_offhand_id":"NONE"})
	var b:Node=fc.spawn_colonist(_state.ground_for_overhaul(bench.global_position+Vector3.RIGHT*3),Data.Lineage.CRAG_BORN,1,Data.Role.FORAGER,false,false,false,"Rhea","",{"equipped_weapon_id":"UNARMED","equipped_armor_id":"NONE","equipped_offhand_id":"NONE"})
	var ids:Array=[a.unit_id,b.unit_id]
	var first_look:Array=[a.appearance_seed,a.body_variant,a.face_preset,a.skin_tone]
	_check(Housing.assign_bed(_state,a) and Housing.assign_bed(_state,b),"Both actual residents have assigned sleeping hut places")
	_check(Party.invite(_state,a) and Party.invite(_state,b),"Both native residents join existing roster")
	_check(Orders.command(_state,[a,b],"HOLD"),"Both companions hold by real equipment bench")
	var stock:Dictionary=_state.factions[0].stockpile
	# Explicit stock fixture only. Native S2 test already establishes paid output delivery.
	stock.spears=1
	stock.hide_tunic=1
	stock.wood_shields=1
	stock.bows=0
	stock.hide_wraps=1
	stock.obsidian_plate=1
	var before:Dictionary=stock.duplicate(true)
	_place(_leader,center+Vector3.LEFT*25)
	_check(not _state.equip_unit_weapon(a,"STONE_SPEAR") and stock==before,"Remote initiated issue cannot debit or grant gear")
	_state.hud_controller.inspect_unit(a)
	var remote_inspector:Node=_state.hud_controller._inspector_panel
	remote_inspector.open_party_equipment()
	await _steps(6)
	_check(remote_inspector._insp_weapon_opt.disabled and remote_inspector._party_gear_status.text.contains("same owned"),"Remote gear panel explains disabled issue without hiding actual equipment")
	await _shot("p4-remote-disabled")
	_state.hud_controller._close_inspector()
	_place(_leader,bench.global_position+Vector3.FORWARD*3)
	_check(PartyGear.refusal(_state,a).is_empty(),"Safe constructed owned depot has both chief and member")
	_check(not _state.equip_unit_armor(a,"OBSIDIAN_PLATE") and stock==before,"Native tech tier gate stays intact")
	_check(not _state.equip_unit_weapon(a,"HUNTING_BOW") and stock==before,"Missing stock cannot issue a bow")
	_check(_state.chieftain_inventory._store("bows",1),"One bow in personal pack fixture")
	_check(not _state.equip_unit_weapon(a,"HUNTING_BOW") and stock.bows==0,"Undeposited pack item not available to follower")
	_place(_leader,store.global_position+Vector3.FORWARD*2)
	_check(_state.chieftain_inventory.deposit_all(_state) and stock.bows==1,"Actual native deposit transfers pack item to shared stock once")
	_place(_leader,bench.global_position+Vector3.FORWARD*3)
	var enemy:Node=_state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(bench.global_position+Vector3.LEFT*4),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	enemy.set_physics_process(false)
	_state.set_diplomatic_state(0,1,Data.DiplomaticState.AT_WAR)
	_check(not _state.equip_unit_weapon(a,"STONE_SPEAR") and stock.spears==1,"Unsafe depot rejects transfer while hostile nearby")
	_place(enemy,center+Vector3.LEFT*60)
	await _steps(30)
	_check(hud._party_strip_btn.visible and hud._party_strip_btn.text.contains("Party 2/4"),"Compact strip updates live roster count")
	await _shot("p4-compact-strip")
	_click(hud._party_strip_btn)
	await _steps(8)
	var drawer:Control=hud._drawer_views.get("PARTY")
	if not _check(hud._active_tab=="PARTY" and is_instance_valid(drawer) and drawer._ids==ids,"Actual compact button opens native Party drawer"):
		return
	var row:Dictionary=drawer._rows[a.unit_id]
	_check(row.info.text.contains("HP") and row.details.text.contains("Assigned sleeping hut") and row.details.text.contains("Gear:"),"Roster displays real role, HP, assigned home and gear")
	await _shot("p4-party-drawer")
	_click(row.action)
	await _steps(8)
	var inspector:Node=hud._inspector_panel
	_check(inspector._inspected_unit==a and inspector._party_gear_open and inspector._party_gear_status.is_visible_in_tree() and inspector._party_gear_status.text.contains("Local issue"),"Actual row opens stable member inspector and depot eligibility")
	_click(inspector._party_orders_tab)
	await _steps(4)
	_check(inspector._tactic_panel.is_visible_in_tree() and not inspector._party_gear_panel.is_visible_in_tree(),"Orders and Equipment tabs do not crowd each other")
	_click(inspector._party_gear_tab)
	await _steps(4)
	_check(inspector._party_gear_panel.is_visible_in_tree() and not inspector._tactic_panel.is_visible_in_tree(),"Equipment tab brings gear forward without changing orders")
	inspector._scroll.ensure_control_visible(inspector._insp_weapon_opt)
	await _steps(6)
	_check(_select_item(inspector._insp_weapon_opt,"STONE_SPEAR") and a.get_equipped_weapon_id()=="STONE_SPEAR" and stock.spears==0,"Existing weapon selector uses actual native issue and one stock debit")
	_check(_state.equip_unit_weapon(a,"STONE_SPEAR") and stock.spears==0,"Repeated identical issue is a native no-op")
	var off:OptionButton=inspector._extra_selectors["equipped_offhand_id"]
	inspector.update_live_values()
	_check(off.get_parent().visible and _select_item(off,"WOOD_SHIELD") and a.equipped_offhand_id=="WOOD_SHIELD" and stock.wood_shields==0,"Party offhand selector issues one real shield")
	_check(_state.equip_unit_weapon(a,"HUNTING_BOW") and a.get_equipped_weapon_id()=="HUNTING_BOW" and a.equipped_offhand_id=="NONE" and stock.bows==0 and stock.spears==1 and stock.wood_shields==1,"Two-handed weapon returns prior spear and shield exactly once")
	_check(not _state.equip_unit_item(a,"equipped_offhand_id","WOOD_SHIELD") and stock.wood_shields==1,"Paired hand cannot receive a separate shield")
	_check(not _state.equip_unit_item(a,"equipped_offhand_id","TORCH"),"Loaned cave torch not party equipment")
	_check(_state.equip_unit_armor(a,"HIDE_TUNIC") and stock.hide_tunic==0 and a.get_equipped_armor_id()=="HIDE_TUNIC","Armour issue debits native stock once")
	_check(_state.equip_unit_item(a,"equipped_feet_id","HIDE_WRAPS") and stock.hide_wraps==0 and a.equipped_feet_id=="HIDE_WRAPS","Additional native gear slot receives actual stock")
	_check(not _state.upgrade_tribesman_gear(a),"Tier kit shortcut held rather than bypass custody")
	var r:=Army.row(_state)
	_check(not r.is_empty() and r.worker==a.unit_id and r.condition==100,"Issued tracked armour uses existing S4 shadow condition")
	a.take_damage(5.0,enemy,1,Data.WEAPON_DEFS["UNARMED"],Vector3.ZERO,Data.HitZone.TORSO)
	_check(r.condition==99,"Actual accepted torso contact updates existing shadow ledger")
	# Fixture clears only recovery markers after actual accepted damage to isolate the worn-item gate.
	a._hit_flash_timer=0.0
	a._stagger_remaining=0.0
	a.battle_marker_until=0
	_leader._hit_flash_timer=0.0
	_leader.battle_marker_until=0
	_check(PartyGear.armor_refusal(_state,a)!="" and not _state.equip_unit_armor(a,"NONE") and stock.hide_tunic==0,"Worn tracked armour cannot be returned as fresh stock")
	var hide_before:float=_state.factions[0].resources.hide
	var fiber_before:float=_state.factions[0].resources.fiber
	_check(Army.repair_gear(_state,a) and r.condition==100 and _state.factions[0].resources.hide==hide_before-1 and _state.factions[0].resources.fiber==fiber_before-1,"Existing paid service restores condition before exchange")
	_check(_state.equip_unit_armor(a,"NONE") and stock.hide_tunic==1 and r.condition==100,"Serviced armour returned once without resetting ledger")
	_check(_state.equip_unit_armor(a,"HIDE_TUNIC") and stock.hide_tunic==0 and r.condition==100,"Reissue conserves one armour and preserves tracked ledger")
	inspector.update_live_values()
	inspector._scroll.ensure_control_visible(inspector._insp_weapon_opt)
	await _steps(6)
	await _shot("p4-local-equipment")
	_state.hud_controller._close_inspector()
	_check(_state.equip_unit_weapon(b,"STONE_SPEAR") and stock.spears==0,"Other original member issues returned spear")
	var after:Dictionary=stock.duplicate(true)
	print("P4 before save custody ",after," condition=",Army.row(_state).condition)
	# Urgent UI uses real member health, then fixture restores it before later tests.
	var old_hp:float=a.hp
	a.hp=a.max_hp*0.2
	await _steps(30)
	_check(hud._party_strip_btn.text.contains("Neri") and hud._party_strip_btn.text.contains("low HP"),"Compact strip names low-health companion")
	await _shot("p4-urgent")
	a.hp=old_hp
	_pc.set_first_person(true)
	await _steps(15)
	_check(hud._party_strip_btn.is_visible_in_tree(),"Party strip visible in first-person")
	_click(hud._party_strip_btn)
	await _steps(10)
	_check(hud._active_tab=="PARTY","Actual party drawer opens in first person without new key binding")
	await _shot("p4-first-person")
	hud.close_drawer()
	_pc.set_first_person(false)
	var old_size:=root.size
	var prefs:Node=root.get_node("Preferences")
	var scale:float=prefs.get_value("ui_scale")
	root.size=Vector2i(1280,720)
	prefs.set_value("ui_scale",1.1)
	await _steps(25)
	_check(root.get_visible_rect().encloses(hud._party_strip_btn.get_global_rect()),"Party strip fits 1280x720 large UI")
	_click(hud._party_strip_btn)
	await _steps(8)
	_check(hud._active_tab=="PARTY" and root.get_visible_rect().encloses(hud._drawer_panel.get_global_rect()),"Large UI Party drawer stays on-screen")
	await _shot("p4-large-drawer")
	hud.close_drawer()
	root.size=old_size
	prefs.set_value("ui_scale",scale)
	_check(_state.save_game(),"Native equipment and party save")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(),"Actual cold Continue")
	_leader=_state.get_faction_leader(0)
	a=_by_id(ids[0]); b=_by_id(ids[1])
	if not _check(is_instance_valid(a) and is_instance_valid(b),"Both original member IDs survive"):
		return
	_check([a.appearance_seed,a.body_variant,a.face_preset,a.skin_tone]==first_look and a.get_equipped_weapon_id()=="HUNTING_BOW" and a.equipped_feet_id=="HIDE_WRAPS" and a.get_equipped_armor_id()=="HIDE_TUNIC" and b.get_equipped_weapon_id()=="STONE_SPEAR","Native equipped slots and appearance persist on exact member IDs")
	var restored:Dictionary=_state.factions[0].stockpile.duplicate(true)
	print("P4 restored custody ",restored," condition=",Army.row(_state).condition)
	_check(_counts(restored)==_counts(after) and Army.row(_state).condition==100,"Cold Continue preserves every nonzero stock count and tracked condition (optional absent zero fields allowed)")
	b._die(null,-3)
	await _steps(8)
	print("P4 death custody ",_state.factions[0].stockpile," assigned=",Party.assigned(b))
	_check(_counts(_state.factions[0].stockpile)==_counts(restored) and not Party.assigned(b),"Ordinary native death does not credit duplicate equipment")
