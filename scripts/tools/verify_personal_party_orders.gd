extends "res://scripts/tools/verify_personal_party_review.gd"
const Orders=preload("res://scripts/core/personal_party_orders.gd")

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
		push_error("Incomplete P3 verifier: only %d checks"%_checks)
		_failures+=1
	print("P3 PERSONAL PARTY ORDERS ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise() -> void:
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
	var home: Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0))
	var fc:Node=_state.faction_controllers[0]
	fc.spawn_building("CAMPFIRE",home)
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=home
	_place(_leader,home+Vector3.BACK*8)
	_pc.set_first_person(false)
	var a:Node=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*10+Vector3.LEFT*2),Data.Lineage.CRAG_BORN,Data.Gender.MALE,Data.Role.WARRIOR,false,false,false,"Neri")
	var b:Node=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*10+Vector3.RIGHT*2),Data.Lineage.CRAG_BORN,Data.Gender.FEMALE,Data.Role.WARRIOR,false,false,false,"Rhea")
	a.equip_loadout("UNARMED","NONE",{"equipped_offhand_id":"NONE"})
	b.equip_loadout("UNARMED","NONE",{"equipped_offhand_id":"NONE"})
	_check(Party.invite(_state,a) and Party.invite(_state,b),"Two ordinary native companions join")
	var ids: Array=[a.unit_id,b.unit_id]
	_state.set_diplomatic_state(0,1,Data.DiplomaticState.AT_WAR)
	var target:Node=_state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(a.global_position+Vector3.FORWARD*2),Data.Lineage.CRAG_BORN,Data.Gender.MALE,Data.Role.WARRIOR)
	target.set_physics_process(false)
	target.equip_loadout("UNARMED","NONE",{"equipped_offhand_id":"NONE"})
	var target2:Node=_state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(b.global_position+Vector3.FORWARD*3),Data.Lineage.CRAG_BORN,Data.Gender.MALE,Data.Role.WARRIOR)
	target2.set_physics_process(false)
	for unit in _state.spatial_index.query_units_in_radius(home,28.0):
		if unit not in [a,b,target,target2,_leader]:
			unit.set_physics_process(false)
	for animal in _state.spatial_index.query_wildlife_in_radius(home,40.0):
		animal.set_physics_process(false)
	await _steps(15)
	_check(Orders.enabled() and a.party_combat_mode=="PACIFIST" and b.party_combat_mode=="PACIFIST","Default migration mode is Pacifist")
	var hp:float=target.hp
	var other_hp:float=target2.hp
	_leader.take_damage(2.0,target,1)
	_check(not Orders.command(_state,[a,b],"ATTACK",Vector3.INF,target),"Pacifist refuses explicit attack")
	await _steps(120)
	_check(target.hp==hp and target2.hp==other_hp and a._npc_melee_swing==null and b._npc_melee_swing==null,"Pacifist neither attacks nor retaliates under native threat")
	_check(Orders.set_mode(_state,[a],"DEFEND") and b.party_combat_mode=="PACIFIST","Individual stance changes without changing other members")
	_check(not Orders.command(_state,[a,b],"ATTACK",Vector3.INF,target),"Mixed Pacifist group attack refuses atomically")
	_state.hud_controller.inspect_unit(a)
	await _steps(8)
	var inspector:Node=_state.hud_controller._inspector_panel
	_check(inspector._tactic_panel.visible and not inspector._tactic_attack.disabled,"Live inspector shows Defend and tactical controls")
	await _shot("p3-inspector")
	_click(inspector._tactic_attack)
	await _steps(5)
	_check(inspector._tactic_targets.visible and inspector._tactic_confirm.disabled,"Explicit choice required before attack")
	await _shot("p3-target-choice")
	_click(inspector._tactic_cancel)
	await _steps(5)
	_check(not inspector._tactic_targets.visible and a.party_tactical_order=="FOLLOW","Cancel target selection does not issue attack")
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		_check(inspector._tactic_attack.has_focus(),"Cancel restores Choose hostile focus")
	_state.hud_controller._close_inspector()
	# Refresh accepted threat using the actual native damage handler; no simulation damage authored here.
	_leader.take_damage(2.0,target,1)
	var swing_seen:=false
	for i in 360:
		await physics_frame
		swing_seen=swing_seen or a._npc_melee_swing!=null
		if target.hp<hp:
			break
	_check(swing_seen and target.hp<hp and target2.hp==other_hp and b._npc_melee_swing==null,"Defend commits actual native contact only to genuine attacker")
	for i in 300:
		await physics_frame
		if Orders.ready(_state,a):
			break
	_check(Orders.command(_state,[a],"HOLD") and a.party_tactical_order=="HOLD","Individual Hold issued after committed action")
	var hold:Vector3=a.global_position
	await _steps(75)
	_check(_flat(a.global_position,hold)<2.0,"Native Hold maintains the selected location")
	# One explicit attack via actual inspector confirmation, then genuine native miss.
	_place(target2,home+Vector3.RIGHT*16)
	_place(a,target.global_position+Vector3.BACK*2)
	_leader.clear_combat_target()
	a.clear_combat_target()
	_state.hud_controller.inspect_unit(a)
	await _steps(4)
	_click(inspector._tactic_attack)
	await _steps(4)
	var choice: int=inspector._tactic_candidates.find(target)+1
	_check(choice>0 and a.party_tactical_order=="HOLD","Hostile appears in chooser, no order before confirmation")
	if choice>0 and "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		_check(inspector._tactic_hold.is_visible_in_tree() and inspector._tactic_follow.is_visible_in_tree(),"Hold and Regroup remain reachable during target selection")
		inspector._tactic_targets.select(choice)
		inspector._tactic_targets.item_selected.emit(choice)
		var original_target_pos:Vector3=target.global_position
		_place(target,_leader.global_position+Vector3.BACK*55)
		# HUD refreshes inspector at 0.35 s; wait a full interval.
		await _steps(30)
		_check(inspector._tactic_confirm.disabled and inspector._tactic_hint.text.contains("range") and a.party_tactical_order=="HOLD","Target leaving range disables confirmation without issuing order")
		await _shot("q2-target-left-range")
		_place(target,original_target_pos)
		await _steps(30)
	if choice>0:
		inspector._tactic_targets.select(choice)
		inspector._tactic_targets.item_selected.emit(choice)
		await _steps(4)
		_click(inspector._tactic_confirm)
		await _steps(4)
	_check(a.party_tactical_order=="ATTACK" and a.party_order_target==target,"Actual Confirm attack button binds exactly selected actor")
	_state.hud_controller._close_inspector()
	var missed_hp:float=target.hp
	var began:=false
	for i in 360:
		await physics_frame
		if a._npc_melee_swing!=null:
			began=true
			break
	_check(began,"Native deliberate-miss swing commits")
	if began:
		_check(not Orders.set_mode(_state,[a],"PACIFIST"),"Mode switch refused during committed native swing")
		_place(target,home+Vector3.BACK*55)
	for i in 360:
		await physics_frame
		if a._npc_melee_swing==null and a.party_tactical_order=="HOLD":
			break
	_check(target.hp==missed_hp and target2.hp==other_hp and a.party_tactical_order=="HOLD" and a.party_order_target==null,"Deliberate miss stays harmless and lost target holds without retarget")
	_place(target,home+Vector3.BACK*10+Vector3.LEFT*2)
	for i in 300:
		await physics_frame
		if Orders.ready(_state,a) and Orders.ready(_state,b):
			break
	_check(not Orders.command(_state,[a],"ATTACK",Vector3.INF,_leader),"Cannot select friendly Chieftain")
	_check(Orders.set_mode(_state,[a,b],"PACIFIST"),"Group Pacifist applies atomically")
	var move:Vector3=_state.ground_for_overhaul(home+Vector3.BACK*17)
	_state.hud_controller._world_map.set_waypoint(move)
	_state.hud_controller.inspect_unit(a)
	await _steps(4)
	inspector._tactic_scope.select(1)
	inspector._tactic_scope.item_selected.emit(1)
	await _steps(5)
	_check(not inspector._tactic_move.disabled,"Map pin available to the whole party")
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		_check(inspector._tactic_hint.text.is_empty(),"Changing scope clears stale prior order feedback")
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		var far_pin:Vector3=_state.ground_for_overhaul(_leader.global_position+Vector3.BACK*40)
		_state.hud_controller._world_map.set_waypoint(far_pin)
		await _steps(30)
		_check(inspector._tactic_move.disabled and inspector._tactic_move_reason.visible and inspector._tactic_move_reason.text.contains("30 m"),"Far strategic pin explains local order range")
		_check(not Orders.command(_state,[a,b],"MOVE",far_pin) and _state.hud_controller.get_world_waypoint().distance_to(far_pin)<0.1,"Rejected local order retains strategic waypoint")
		await _shot("q2-move-too-far")
		_state.hud_controller._world_map.set_waypoint(move)
		await _steps(30)
		_check(not inspector._tactic_move.disabled,"Changing to valid local pin restores command")
	_click(inspector._tactic_move)
	await _steps(4)
	_check(a.party_tactical_order=="MOVE" and b.party_tactical_order=="MOVE","Actual Move to map pin applies group order")
	_state.hud_controller._close_inspector()
	for i in 700:
		await physics_frame
		if a.party_tactical_order=="HOLD" and b.party_tactical_order=="HOLD":
			break
	_check(_flat(a.global_position,move)<3 and _flat(b.global_position,move)<3,"Both reach local marker via native locomotion")
	_check(Orders.command(_state,[a,b],"FOLLOW") and a.party_tactical_order=="REGROUP" and b.party_tactical_order=="REGROUP","Regroup orders both to return to native Follow before re-engagement")
	_check(Orders.set_mode(_state,[a,b],"DEFEND"),"Group Defend makes explicit target available")
	_place(a,target.global_position+Vector3.BACK*2)
	_place(b,target.global_position+Vector3.RIGHT*3)
	_check(Orders.command(_state,[a,b],"ATTACK",Vector3.INF,target),"Group Attack uses exactly confirmed native hostile")
	var before:float=target.hp
	for i in 360:
		await physics_frame
		if target.hp<before:
			break
	_check(target.hp<before and target2.hp==other_hp,"Actual selected target receives native damage; other hostile untouched")
	var swing_a:Variant=a._npc_melee_swing
	var swing_b:Variant=b._npc_melee_swing
	_check((swing_a!=null or swing_b!=null) and Orders.command(_state,[a,b],"HOLD") and a._npc_melee_swing==swing_a and b._npc_melee_swing==swing_b,"Group Hold queues without erasing the committed native strike")
	for i in 300:
		await physics_frame
		if Orders.ready(_state,a) and Orders.ready(_state,b):
			break
	_check(a.party_tactical_order=="HOLD" and b.party_tactical_order=="HOLD" and a.party_order_target==null and b.party_order_target==null,"After recovery both hold and no attack target remains")
	var hp_after:float=target.hp
	await _steps(100)
	_check(target.hp==hp_after and a._npc_melee_swing==null and b._npc_melee_swing==null,"Queued Hold prevents any new attack")
	# Defend retreats to the Chieftain rather than chasing outside the leash.
	_check(Orders.command(_state,[a],"FOLLOW"),"Companion regroups before retreat check")
	_place(_leader,home+Vector3.BACK*44)
	_place(a,target.global_position+Vector3.BACK*2)
	var at:Vector3=a.global_position
	a.take_damage(2.0,target,1)
	await _steps(220)
	_check(target.hp==hp_after and a._npc_melee_swing==null and _flat(a.global_position,at)>3.0,"Defend obeys leash and retreats without further attack")
	_place(_leader,home+Vector3.BACK*8)
	_place(a,home+Vector3.BACK*12)
	for i in 240:
		await physics_frame
		if Orders.ready(_state,a):
			break
	Orders.command(_state,[a],"HOLD")
	# Inspect compact controls at reduced resolution and large UI scale.
	_state.hud_controller.inspect_unit(a)
	var old_size:=root.size
	var prefs:Node=root.get_node("Preferences")
	var scale:float=prefs.get_value("ui_scale")
	root.size=Vector2i(1280,720)
	prefs.set_value("ui_scale",1.1)
	await _steps(15)
	inspector._scroll.ensure_control_visible(inspector._tactic_attack)
	await _steps(6)
	_click(inspector._tactic_attack)
	await _steps(8)
	_check(root.get_visible_rect().encloses(inspector._tactic_confirm_row.get_global_rect()) and inspector._tactic_cancel.is_visible_in_tree(),"Confirm and Cancel reachable at 1280x720 large UI")
	await _shot("p3-target-large")
	_click(inspector._tactic_cancel)
	await _steps(4)
	_check(not inspector._tactic_targets.visible,"Large UI cancel clears chooser")
	root.size=old_size
	prefs.set_value("ui_scale",scale)
	_state.hud_controller._close_inspector()
	# Separate native wildlife fixture: one aggro predator and a passive animal.
	_place(target,home+Vector3.RIGHT*46)
	_place(target2,home+Vector3.LEFT*46)
	_place(_leader,home+Vector3.BACK*12)
	_place(a,home+Vector3.BACK*14)
	var predator:Node=_state.world_node._spawn_animal("WOLF",_state.ground_for_overhaul(a.global_position+Vector3.FORWARD*2))
	var deer:Node=_state.world_node._spawn_animal("DEER",_state.ground_for_overhaul(a.global_position+Vector3.RIGHT*5))
	if _check(is_instance_valid(predator) and is_instance_valid(deer),"Native wildlife fixture imports real wolf and deer"):
		predator.set_physics_process(false)
		deer.set_physics_process(false)
		predator._set_aggro_target(_leader)
		_check(Orders.valid_hostile(_state,a,predator) and not Orders.valid_hostile(_state,a,deer),"Active predator is valid; passive deer is not a target")
		_check(not Orders.command(_state,[a],"ATTACK",Vector3.INF,deer),"Passive animal cannot receive explicit Attack order")
		var pred_hp:float=predator.hp
		var deer_hp:float=deer.hp
		_check(Orders.command(_state,[a],"FOLLOW"),"Defend regroups on native predator threat")
		for i in 600:
			await physics_frame
			if predator.hp<pred_hp:
				break
		_check(predator.hp<pred_hp and deer.hp==deer_hp,"Defend damages native active wildlife and leaves passive wildlife alone")
		Orders.command(_state,[a],"HOLD")
		for i in 300:
			await physics_frame
			if Orders.ready(_state,a):
				break
		predator._set_aggro_target(null)
	_pc.set_first_person(true)
	_state.hud_controller.inspect_unit(a)
	await _steps(8)
	_check(inspector._tactic_panel.is_visible_in_tree() and inspector._tactic_scope.is_visible_in_tree(),"First-person inspection retains party controls")
	await _shot("p3-first-person")
	_state.hud_controller._close_inspector()
	_pc.set_first_person(false)
	_check(_state.save_game(),"Save native members and modes")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(_state.CAMPAIGN_SAVE_PATH))
	var bad:Dictionary=raw.duplicate(true)
	for row in bad.units:
		if int(row.unit_id) in ids:
			row.party_combat_mode="INVALID"
			row.party_tactical_order="ATTACK"
	var parsed:=Save.unpack(bad)
	_check(not parsed.is_empty() and parsed.units.filter(func(row):return int(row.unit_id) in ids and row.get("party_combat_mode","PACIFIST")=="DEFEND").is_empty(),"Malformed saved combat mode safely defaults to Pacifist")
	var legacy:Dictionary=raw.duplicate(true)
	for row in legacy.units:
		row.erase("party_combat_mode")
	_check(not Save.unpack(legacy).is_empty(),"Legacy party snapshot without modes still validates")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(),"Native cold Continue")
	a=_by_id(ids[0])
	b=_by_id(ids[1])
	_check(is_instance_valid(a) and is_instance_valid(b) and a.party_combat_mode=="DEFEND" and b.party_combat_mode=="DEFEND" and a.party_tactical_order=="FOLLOW" and b.party_tactical_order=="FOLLOW","Modes persist and transient orders safely clear on cold Continue")
