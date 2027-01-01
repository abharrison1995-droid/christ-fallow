extends "res://scripts/tools/verify_q5a.gd"
const Party = preload("res://scripts/core/personal_party_review.gd")
const Smith = preload("res://scripts/core/smith_order_review.gd")
const Housing = preload("res://scripts/core/housing_system.gd")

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
	print("P1 PERSONAL PARTY ", _checks, " checks, ", _failures, " failures")
	quit(int(_failures != 0))

func _by_id(id: int) -> Node:
	for u in _state.units_container.get_children():
		if u.unit_id == id and not u.is_dead:
			return u
	return null

func _ids() -> Array:
	return Party.members(_state).map(func(u): return int(u.unit_id))

func _identity(u) -> Array:
	return [u.unit_id,u.unit_name,u.lineage,u.gender,u.appearance_seed,u.role,u.equipped_weapon_id,u.equipped_armor_id,u.home_hut_pos,u.bed_slot_index,u.unit_level,u.melee_rank,u.ranged_rank]

func _click(btn: Button) -> void:
	var at:=btn.get_global_rect().get_center()
	var move:=InputEventMouseMotion.new()
	move.position=at
	move.global_position=at
	root.push_input(move,true)
	for down: bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=at
		e.global_position=at
		e.pressed=down
		root.push_input(e,true)

func _exercise() -> void:
	for i in 1800:
		await process_frame
		if _state.valley_nav != null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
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
	var fc: Node=_state.faction_controllers[0]
	var fire: Node3D=fc.spawn_building("CAMPFIRE",home)
	var hut: Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(home+Vector3.LEFT*10.0))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=home
	_place(_leader,home+Vector3.BACK*5.0)
	_pc.set_first_person(false)
	var units: Array=[]
	for i in 5:
		var at: Vector3=_state.ground_for_overhaul(home+Vector3.BACK*7.0+Vector3.RIGHT*float(i-2)*2.0)
		var role: int=Data.Role.WARRIOR if i==1 else Data.Role.TRAINEE
		units.append(fc.spawn_colonist(at,Data.Lineage.CRAG_BORN,i%2,role,false,false,false,"Party QA %d"%i))
	var a: Node=units[0]
	var b: Node=units[1]
	_check(Housing.assign_bed(_state,a) and Housing.assign_bed(_state,b) and a.home_hut_pos==hut.global_position and b.home_hut_pos==hut.global_position and a.bed_slot_index!=b.bed_slot_index,"Two actual residents own distinct home slots")
	var a_id: int=a.unit_id
	var b_id: int=b.unit_id
	var smith_id: int=units[4].unit_id
	var return_home: Vector3=a.home_hut_pos
	var initial_a:=_identity(a)
	var initial_b:=_identity(b)
	var stock: Dictionary=_state.factions[0].resources.duplicate(true)
	var population: int=_state.get_faction_units(0,true).size()
	var hud: Control=_state.hud_controller
	hud.inspect_unit(a)
	await _steps(6)
	var inspector: Control=hud._inspector_panel
	if not Party.enabled():
		_check(not inspector._party_button.visible and not Party.invite(_state,a) and _ids().is_empty(),"Unflagged roster and inspector remain legacy")
		return
	_check(inspector._party_button.visible and not inspector._party_button.disabled,"Native inspector offers Join for eligible resident")
	_click(inspector._party_button)
	await _steps(8)
	_check(_ids()==[a_id] and Party.assigned(a),"Actual inspector button joins the same resident")
	_check(Party.invite(_state,b) and _ids()==[a_id,b_id],"Second native resident joins in order")
	_check(not Party.invite(_state,a) and not Party.invite(_state,_leader),"Duplicate and chief rejected")
	_check(_identity(a)==initial_a and _identity(b)==initial_b and _state.get_faction_units(0,true).size()==population,"No identity, job, gear, or population change")
	_check(not _state.assign_player_role(a,Data.Role.HUNTER),"Party member cannot also receive a job")
	_check(_state.combat_command_system._command_class(b)==-1,"Party warrior excluded from army selection")
	_state.warhorn_active=true
	_check(not a._is_warhorn_militia() and _state.combat_command_system._command_class(a)==-1,"Warhorn cannot turn a personal follower into army militia")
	_state.warhorn_active=false
	# Native cargo guard: fixture state, no credit or role change from refusal.
	var cargo: Node=units[2]
	cargo._carry_type="wood"
	cargo._carry_amount=3.0
	_check(not Party.invite(_state,cargo) and cargo._carry_amount==3.0,"Existing load is not discarded or transferred")
	cargo._carry_amount=0.0
	cargo._carry_type=""
	_check(Party.invite(_state,cargo) and Party.invite(_state,units[3]),"Four ordinary companions fill the pilot")
	_check(not Party.invite(_state,units[4]) and _ids().size()==4,"Fifth companion refused")
	_check(_state.factions[0].resources==stock,"Joining does not spend or grant faction stock")
	inspector.update_live_values()
	await _steps(10)
	_check(inspector._party_status.text.begins_with("Personal party 4/4") and inspector._insp_status.text.contains("Following Chieftain"),"Live inspector shows correct duty and four companions")
	await _shot("p1-inspector-party")
	var size:=root.size
	var prefs: Node=root.get_node("Preferences")
	var scale: float=prefs.get_value("ui_scale")
	root.size=Vector2i(1280,720)
	prefs.set_value("ui_scale",1.1)
	await _steps(15)
	_check(root.get_visible_rect().encloses(inspector._party_button.get_global_rect()),"Party control fits 1280x720 large UI")
	await _shot("p1-inspector-large")
	root.size=size
	prefs.set_value("ui_scale",scale)
	await _steps(10)
	hud._close_inspector()
	# Place only the chief into a nearby QA route, then observe actual member physics and navigation.
	var before: Vector3=a.global_position
	_place(_leader,home+Vector3.BACK*24.0)
	for i in 480:
		await physics_frame
		if _flat(a.global_position,_leader.global_position)<7.0:
			break
	_check(_flat(a.global_position,before)>6.0 and _flat(a.global_position,_leader.global_position)<8.0,"Member walks with native navigation towards chief")
	await _shot("p1-follow")
	_check(Party.send_home(_state,a) and a.personal_party_returning and Party.assigned(a),"Return starts but keeps work blocked")
	_check(not _state.assign_player_role(a,Data.Role.FORAGER),"No role handoff while travelling home")
	_check(_state.save_game(),"Save ordered members and return state")
	var raw: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(_state.CAMPAIGN_SAVE_PATH))
	var parsed:=Save.unpack(raw.duplicate(true))
	_check(not parsed.is_empty(),"Native v5 party snapshot validates")
	var a_raw: Dictionary={}
	var b_raw: Dictionary={}
	for row in raw.units:
		if int(row.unit_id)==a_id:a_raw=row
		if int(row.unit_id)==b_id:b_raw=row
	_check(int(a_raw.get("personal_party_order",0))>0 and a_raw.get("personal_party_returning")==true,"Return duty persisted on exactly the native record")
	var bad: Dictionary=raw.duplicate(true)
	for row in bad.units:
		if int(row.unit_id) in [a_id,b_id]:row.personal_party_order=1
	var fixed:=Save.unpack(bad)
	_check(not fixed.is_empty() and fixed.units.filter(func(row):return int(row.unit_id) in [a_id,b_id] and row.has("personal_party_order")).is_empty(),"Ambiguous order cleared rather than assigning another resident")
	var legacy: Dictionary=raw.duplicate(true)
	for row in legacy.units:
		row.erase("personal_party_order")
		row.erase("personal_party_returning")
	_check(not Save.unpack(legacy).is_empty(),"Legacy snapshot remains valid")
	var ids:=_ids()
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(),"Fresh mount loads campaign slot through native Continue loader")
	_leader=_state.get_faction_leader(0)
	a=_by_id(a_id)
	b=_by_id(b_id)
	if not _check(is_instance_valid(a) and is_instance_valid(b) and _ids()==ids and a.personal_party_returning,"Cold restore preserves native ids, order and return"):
		return
	_check(_identity(a)==initial_a and _identity(b)==initial_b,"Native identity and possessions persist")
	for i in 900:
		await physics_frame
		if not Party.assigned(a):
			break
	_check(not Party.assigned(a) and _flat(a.global_position,return_home)<5.0 and _state.can_assign_player_role(a),"Actual return reaches the assigned home before work resumes")
	_check(_state.assign_player_role(a,Data.Role.FORAGER) and a.role==Data.Role.FORAGER,"Returned member takes an ordinary settlement job")
	_place(_leader,a.global_position+Vector3.RIGHT*2.0)
	_check(Party.invite(_state,a) and a.role==Data.Role.FORAGER and _ids().back()==a_id,"Same resident rejoins at end of ordered roster")
	# Exercise native injury state separately; no change to combat implementation.
	b.enter_wounded_state(-3)
	await _steps(10)
	_check(Party.assigned(b) and b.is_wounded and b_id in _ids() and not Party.send_home(_state,b),"Native wound suspends orders while identity remains")
	b._die(null,-3)
	await _steps(10)
	_check(not Party.assigned(b) and not b_id in _ids(),"Native death removes member once")
	_check(_state.save_game(),"Post-death roster saves")
	var after: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(_state.CAMPAIGN_SAVE_PATH))
	_check(after.units.filter(func(row):return int(row.unit_id)==b_id).is_empty(),"Dead member not serialized as a second living identity")
	if not Smith.enabled():
		return
	fc=_state.faction_controllers[0]
	var smith: Node=_by_id(smith_id)
	_check(is_instance_valid(smith) and _state.assign_player_role(smith,Data.Role.BUILDER_CRAFTER),"Free resident becomes native smith normally")
	var bench: Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(home+Vector3.RIGHT*9.0))
	_place(_leader,smith.global_position+Vector3.RIGHT*2.0)
	_check(Party.invite(_state,smith) and not Smith.eligible(smith),"Party duty makes smith unavailable for new orders")
	_check(Party.send_home(_state,smith),"Smith must physically return before taking work")
	for i in 900:
		await physics_frame
		if not Party.assigned(smith):
			break
	if not _check(not Party.assigned(smith) and Smith.eligible(smith),"Return restores smith availability without changing role"):
		return
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	await _steps(6)
	var item: String="hide_wraps"
	var initial_stock: int=int(_state.factions[0].stockpile.get(item,0))
	_check(fc.queue_craft(item,bench),"Native paid order commissioned after duty ends")
	var order: Dictionary=Smith.order(_state)
	var paid: Dictionary=_state.factions[0].resources.duplicate(true)
	_check(Smith.pending(_state) and int(order.get("worker",0))==smith_id and not Party.invite(_state,smith) and _state.factions[0].resources==paid,"Pending paid smith cannot be recruited or refunded")
	for i in 1800:
		await physics_frame
		if order.get("phase")=="delivered":
			break
	_check(order.get("phase")=="delivered" and int(_state.factions[0].stockpile.get(item,0))==initial_stock+1,"Physical paid equipment delivery completes exactly once")
	_place(_leader,smith.global_position+Vector3.RIGHT*2.0)
	await _steps(6)
	_check(Party.invite(_state,smith) and int(_state.factions[0].stockpile.get(item,0))==initial_stock+1,"Smith can rejoin after native delivery without duplicate gear")
