extends "res://scripts/tools/verify_q5a.gd"
const Army=preload("res://scripts/core/army_upkeep_review.gd")

func _run()->void:
	if not Stroke.isolated_user_data() or not Army.enabled():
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
	if _failures==0:
		print("S4 ARMY UPKEEP PILOT PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))

func _button(drawer:Node,key:String)->Button:
	for b in drawer.find_children("*","Button",true,false):
		if b.get_meta("drawer_focus","")==key and b.is_visible_in_tree():
			return b
	return null

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.valley_nav.is_ready(),"Native navigation ready"):
		return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:
			_state.faction_controllers[key].set_process(false)
	var fc:Node=_state.faction_controllers[0]
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	_shoo_ferals(center)
	fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	var hut:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(center+Vector3.BACK*10))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_place(_leader,bench.global_position+Vector3.FORWARD*3)
	_pc.set_first_person(false)
	var fighter:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(bench.global_position+Vector3.BACK*3),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR,false,false,false,"Trial fighter","",{"warrior_class":Data.WarriorClass.SPEARMAN,"equipped_weapon_id":"UNARMED","equipped_armor_id":"NONE"})
	fighter.set_physics_process(false)
	var control:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(bench.global_position+Vector3.RIGHT*5),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR,false,false,false,"Matched control","",{"warrior_class":Data.WarriorClass.SPEARMAN,"equipped_weapon_id":"UNARMED","equipped_armor_id":"NONE"})
	control.set_physics_process(false)
	# Seed an explicit stock fixture; S2/S3 already qualify actual paid crafting.
	var stock:Dictionary=_state.factions[0].stockpile
	stock.hide_tunic=2
	stock.spears=2
	_check(Army.warrior(fighter) and _state.equip_unit_weapon(fighter,"STONE_SPEAR") and _state.equip_unit_armor(fighter,"HIDE_TUNIC"),"Actual native gear issue to one warrior")
	_check(_state.equip_unit_weapon(control,"STONE_SPEAR") and _state.equip_unit_armor(control,"HIDE_TUNIC"),"Matched control uses same native gear")
	var r:=Army.row(_state)
	_check(stock.hide_tunic==0 and stock.spears==0 and int(r.worker)==int(fighter.unit_id) and int(r.condition)==100,"Exact native stock debit and one tracked armour")
	var ready:=Army.readiness(_state,fighter)
	_check(ready.armed and ready.armored and ready.weapon_spares==0 and ready.armor_spares==0,"Readiness reflects real issued gear and remaining stock")
	var enemy:Node3D=_state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(center+Vector3.LEFT*60),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	enemy.set_physics_process(false)
	_state.set_diplomatic_state(0,1,Data.DiplomaticState.AT_WAR)
	var hit:Dictionary=Data.WEAPON_DEFS["UNARMED"]
	var fhp:float=fighter.hp
	var chp:float=control.hp
	# Scripted calls to the real accepted native damage authority, not automatic combat claims.
	fighter.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.TORSO)
	control.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.TORSO)
	fighter.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.TORSO)
	control.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.TORSO)
	_check(fighter.hp<fhp and is_equal_approx(fhp-fighter.hp,chp-control.hp),"Shadow ledger leaves matched accepted native HP delta unchanged")
	_check(int(r.condition)==99 and int(r.contacts)==1,"Same source and physics step dedup only shadow wear")
	await _steps(2)
	fighter.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.HEAD)
	_check(int(r.condition)==99,"Uncovered hit zone does not wear tracked chest armour")
	await _steps(2)
	fighter.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.TORSO)
	_check(int(r.condition)==98 and int(r.contacts)==2,"Separate accepted torso event consumes one shadow use")
	_check(_state.equip_unit_armor(fighter,"NONE") and _state.equip_unit_armor(fighter,"HIDE_TUNIC") and int(r.condition)==98 and stock.hide_tunic==0,"Equipment exchange uses native stock without resetting tracked condition")
	fighter._hit_flash_timer=0.0
	fighter._stagger_remaining=0.0
	_place(_leader,center+Vector3.LEFT*10)
	_check(not Army.repair_gear(_state,fighter),"Remote gear service refused")
	_place(_leader,bench.global_position+Vector3.FORWARD*3)
	_place(fighter,bench.global_position+Vector3.BACK*3)
	var hide_before:=_stock("hide")
	var fiber_before:=_stock("fiber")
	_key(KEY_TAB)
	await _steps(5)
	var drawer:Control=_state.hud_controller._drawer_views.get("COLONY")
	var btn:=_button(drawer,"army:service:"+str(fighter.unit_id))
	if _check(btn!=null and not btn.disabled,"Actual roster exposes local paid armour service"):
		await _shot("01-army-readiness")
		btn.grab_focus()
		_key(KEY_ENTER)
		await _steps(3)
	_check(int(r.condition)==100 and int(r.services)==1 and _stock("hide")==hide_before-1 and _stock("fiber")==fiber_before-1,"Local paid service restores only shadow condition once")
	_check(not Army.repair_gear(_state,fighter),"Undamaged armour cannot charge again")
	_key(KEY_ESCAPE)
	await _steps(2)
	# Native real building damage and actual repair path, not a daily tax.
	var fullhp:float=hut.max_hp
	hut.take_damage(fullhp*0.40,1)
	_place(_leader,hut.global_position+Vector3.RIGHT*3)
	_check(hut.hp<fullhp and Army.building_quote(_state,hut,_leader).is_empty(),"Damage authority changes HP; active combat blocks repair")
	await _steps(330)
	var q:=Army.building_quote(_state,hut,_leader)
	if not _check(not q.is_empty() and q.can_pay,"Safe damaged building provides exact paid quote"):
		return
	var oldhp:float=hut.hp
	var resources:Dictionary=_state.factions[0].resources.duplicate(true)
	_key(KEY_B)
	await _steps(5)
	drawer=_state.hud_controller._drawer_views.get("BUILD")
	btn=_button(drawer,"army:repair")
	if _check(btn!=null and not btn.disabled,"Actual Build drawer offers paid local repair"):
		await _shot("02-building-repair")
		btn.grab_focus()
		_key(KEY_ENTER)
		await _steps(3)
	_check(is_equal_approx(hut.hp,oldhp+float(q.amount)),"Existing native repair changes actual HP by quoted amount")
	for key in q.costs:
		_check(is_equal_approx(_stock(key),float(resources[key])-float(q.costs[key])),"Repair consumes quoted game resource "+key)
	_key(KEY_ESCAPE)
	await _steps(2)
	_place(_leader,center+Vector3.LEFT*15)
	_check(not Army.repair_building(_state,hut),"Remote building repair refused")
	_place(_leader,hut.global_position+Vector3.RIGHT*3)
	var still_damaged:float=hut.hp
	var saved_wood:=_stock("wood")
	_state.factions[0].resources.wood=0.0
	_check(not Army.repair_building(_state,hut) and hut.hp==still_damaged and _stock("wood")==0.0,"Insufficient material cannot partially repair or debit")
	_state.factions[0].resources.wood=saved_wood
	_place(_leader,bench.global_position+Vector3.FORWARD*3)
	_check(not Army.repair_building(_state,bench),"Full health building cannot charge upkeep")
	var foreign:Node3D=_state.faction_controllers[1].spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(center+Vector3.LEFT*15))
	foreign.take_damage(float(foreign.max_hp)*0.35,0)
	_place(_leader,foreign.global_position+Vector3.RIGHT*3)
	_check(not Army.repair_building(_state,foreign),"Foreign building cannot access treasury")
	var ruined:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(center+Vector3.LEFT*30))
	ruined.take_damage(float(ruined.max_hp)+1.0,1)
	_place(_leader,ruined.global_position+Vector3.RIGHT*3)
	_check(ruined.is_destroyed and not Army.repair_building(_state,ruined),"Actual destroyed building cannot be repaired")
	var unfinished:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(center+Vector3.LEFT*42),0.0,false)
	_place(_leader,unfinished.global_position+Vector3.RIGHT*3)
	_check(not unfinished.is_constructed and not Army.repair_building(_state,unfinished),"Unfinished blueprint cannot be repaired")
	# A fresh accepted hit leaves non-full shadow condition for cold verification.
	fighter.take_damage(5.0,enemy,1,hit,Vector3.ZERO,Data.HitZone.TORSO)
	_check(int(r.condition)==99 and int(r.contacts)==3,"Non-full shadow condition ready for save")
	_check(_state.save_game("user://army_review.json"),"Actual shadow readiness and repaired building save")
