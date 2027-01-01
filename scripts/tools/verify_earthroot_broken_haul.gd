extends "res://scripts/tools/verify_earthroot_recoverable_hunt.gd"
## F3 raw interruption during actual native boar hunt; no artificial HP/damage.
var reserve_worker:Node3D
var captured_raw:=false
var staged_enemies:Array=[]
var f3_data:Dictionary={}

func _slot(camp:Vector3,kind:String,ids:Array,required:int,clear:bool)->Vector3:
	if kind=="BOAR" and clear:
		for radius in [50.0,44.0,38.0,30.0]:
			for i in 32:
				var at:Vector3=state.ground_for_overhaul(camp+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.0)*radius)
				if not at.is_finite() or not state.world_node.footprint_obstruction(at,1.6).is_empty():continue
				var plan:Dictionary=hunt._hunt_plan_at(0,kind,at,ids,required)
				if str(plan.why).is_empty():return at
	return super._slot(camp,kind,ids,required,clear)

func _hunt_case(kind:String,group:Array,required:int)->void:
	if kind=="BOAR" and "--earthroot-broken-haul-review" in OS.get_cmdline_user_args():
		var all:Array=state.get_faction_units(0,true).map(func(u):return int(u.unit_id))
		var extras:Array=hunt._units(0,all).filter(func(u):return int(u.unit_id) not in group)
		if not _check(not extras.is_empty(),"Actual reserve hunter for controlled no-replacement phase"):return
		reserve_worker=extras[0]
		for u in extras:_check(state.assign_colony_role(u,GameData.Role.FORAGER),"Native role assignment holds replacement in reserve")
	await super._hunt_case(kind,group,required)
	if kind=="BOAR" and "--earthroot-broken-haul-review" in OS.get_cmdline_user_args():
		_check(captured_raw and bool(f3_data.get("interrupted",false)),"Native raw haul interruption exercised, not merely a successful hunt")
		var f:=FileAccess.open(out.path_join("broken-haul-results.json"),FileAccess.WRITE)
		if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observations":f3_data,"events":hunt.events},"\t"))

func _capture_hunt(at:Vector3,label:String,name:String)->void:
	await super._capture_hunt(at,label,name)
	if name=="BOAR-carried" and not captured_raw and "--earthroot-broken-haul-review" in OS.get_cmdline_user_args():
		captured_raw=true
		await _test_raw_interruption()

func _test_raw_interruption()->void:
	var rows:Array=hunt.rows.values().filter(func(r):return r.type=="BOAR" and r.phase=="carried")
	if not _check(rows.size()==1,"Actual moving two-handler raw boar claim"):return
	var row:Dictionary=rows[0]
	var original:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	var party:Array=row.carriers.duplicate()
	var workers:Array=state.get_faction_units(0,true).filter(func(u):return int(u.unit_id) in party)
	if not _check(workers.size()==2 and original.state=="carried","Exact original two actual carriers"):return
	if "--broken-haul-role-control" in OS.get_cmdline_user_args():
		await _role_interruption(row,original,party,workers)
		return
	var target:Node3D=workers[0]
	var before:float=target.hp
	var hp_before:Dictionary={}
	for u in workers:hp_before[int(u.unit_id)]=float(u.hp)
	var home:Vector3=state.factions[0].camp_position
	var controlled:bool="--broken-haul-controlled-contact" in OS.get_cmdline_user_args()
	var stationary_melee:bool="--broken-haul-stationary-melee" in OS.get_cmdline_user_args()
	var where:=Vector3.INF
	for rad in ([4.0,5.5,7.0] if controlled else ([1.8,2.2,3.0] if stationary_melee else [2.2,3.0,4.0])):
		for i in 24:
			var candidate:Vector3=state.ground_for_overhaul(target.global_position+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24.0)*rad)
			if candidate.is_finite() and state.world_node.footprint_obstruction(candidate,.75).is_empty() and candidate.distance_to(workers[1].global_position)>1.4:
				where=candidate;break
		if where.is_finite():break
	if not _check(where.is_finite(),"Dry actual hostile approach position near selected carrier"):return
	var enemy:Node3D
	if controlled:
		enemy=state.faction_controllers[5].spawn_colonist(where,GameData.Lineage.CAVEMAN,GameData.Gender.MALE,GameData.Role.WARRIOR,false,false,false,"Raw haul review archer","",{"warrior_class":GameData.WarriorClass.ARCHER,"equipped_weapon_id":"HUNTING_BOW"})
		if is_instance_valid(enemy) and enemy.equipped_weapon_id!="HUNTING_BOW":enemy.equip_loadout("HUNTING_BOW")
	else:
		enemy=state.faction_controllers[5].spawn_colonist(where,GameData.Lineage.CAVEMAN,GameData.Gender.MALE,GameData.Role.WARRIOR,false,false,true,"Raw haul review aggressor")
	if not _check(is_instance_valid(enemy) and state.is_hostile(0,5),"Genuine hostile native warrior, no forced attack/damage"):return
	staged_enemies.append(enemy)
	var first:int=hunt.events.size()
	var did_interrupt:=false
	var real_damage:=false
	if controlled:
		_check(enemy.equipped_weapon_id=="HUNTING_BOW","Controlled fixture actual native archer equipped with real bow")
		# Isolate real projectile/contact from locomotion; no HP edits or injected damage.
		# Native GameState reconciliation and projectile physics remain live.
		var paused:Array=state.units_container.get_children().filter(func(u):return u.is_physics_processing())
		for u in paused:u.set_physics_process(false)
		var shots:Array=[]
		for attempt in 18:
			if not is_instance_valid(target) or row.phase!="carried" or target.is_dead or target.is_wounded:break
			var start_hp:float=target.hp
			var aim:Vector3=target.global_position+Vector3.UP*(1.1 if attempt%2==0 else .85)
			var original_shots:Array=state.projectiles_container.get_children()
			enemy._fire_arrow_at(aim,float(enemy.ranged_attack_damage))
			var new_shots:Array=state.projectiles_container.get_children().filter(func(proj):return not proj in original_shots)
			for frame in 120:
				await physics_frame
				if hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_grounded"):break
			var end_hp:float=float(target.hp) if is_instance_valid(target) else -1.0
			shots.append({"before":start_hp,"after":end_hp,"spawned":new_shots.size()})
			print("RAW CONTROLLED ARROW ",attempt," hp ",start_hp," -> ",end_hp)
			if end_hp<start_hp-.01:real_damage=true
			if hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_grounded"):
				did_interrupt=true;break
		for u in paused:
			if is_instance_valid(u):u.set_physics_process(true)
		f3_data["controlled_shots"]=shots
	elif stationary_melee:
		# Controlled true native enemy AI/melee against stationary party, not
		# injected health damage, not an emergent moving encounter.
		var paused:Array=state.units_container.get_children().filter(func(u):return u!=enemy and u.is_physics_processing())
		for u in paused:u.set_physics_process(false)
		for i in 1800:
			await physics_frame
			for u in workers:
				if is_instance_valid(u) and float(u.hp)<float(hp_before[int(u.unit_id)])-.01:real_damage=true
			if hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_grounded"):
				did_interrupt=true;break
			if row.phase!="carried" or not is_instance_valid(enemy) or enemy.is_dead:break
			if i%300==0:print("RAW STATIONARY native AI melee ",i," HP: ",workers.map(func(u):return float(u.hp) if is_instance_valid(u) else -1.0))
		for u in paused:
			if is_instance_valid(u):u.set_physics_process(true)
	else:
		for i in 3300:
			await physics_frame
			for u in workers:
				if is_instance_valid(u) and float(u.hp)<float(hp_before[int(u.unit_id)])-.01:real_damage=true
			if hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_grounded"):
				did_interrupt=true;break
			if row.phase!="carried":break
			if i==900 and is_instance_valid(enemy) and enemy.is_dead:
				break
	_check(real_damage,"Actual native contact inflicted injury on party carrier")
	_check(did_interrupt,"Actual incapacitation interrupted original raw cargo")
	f3_data.merge({"interrupted":did_interrupt,"actual_damage":real_damage,"before":before,"after":float(target.hp) if is_instance_valid(target) else -1.0,"party":party,"hp_before":hp_before,"controlled":controlled,"stationary_melee":stationary_melee},true)
	if not did_interrupt:
		# Only staged aggressor cleanup. Do not manufacture damage or interruption.
		for e in staged_enemies:
			if is_instance_valid(e):e.queue_free()
		return
	var pending:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	var held_position:Vector3=row.position
	_check(pending.state=="acquired" and pending.input==original.input and pending.carriers.is_empty(),"Actual interruption released exact original uncredited source")
	_check(row.phase=="pickup" and is_instance_valid(row.prop),"Raw ground carcass preserved")
	await super._capture_hunt(held_position,"RAW HAUL | Actual injury and dropped cargo","raw-dropped")
	for e in staged_enemies:
		if is_instance_valid(e):e.queue_free()
	# Staged aggressor withdrawal after contact, not a claimed natural victory.
	for i in 180:await physics_frame
	_check(row.phase=="pickup" and row.carriers.is_empty() and row.position.distance_to(held_position)<.15,"With no replacement no solo motion, no teleport or credit")
	_check(state.save_game(out.path_join("raw-interrupted.save")),"Actual native save of interrupted raw cargo")
	if _check(is_instance_valid(reserve_worker) and state.assign_colony_role(reserve_worker,GameData.Role.HUNTER),"Native reserve role restored after staged threat withdrawal"):
		var picked:=false
		for i in 3600:
			await physics_frame
			if row.phase=="carried" or row.phase=="station" or row.phase=="ready" or row.phase=="delivered":picked=true;break
		_check(picked and hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_replacement" and int(e.worker)==int(reserve_worker.unit_id)),"Actual local replacement recruited, paired pickup")
		await super._capture_hunt(row.position,"RAW HAUL | Local replacement, same carcass","raw-resumed")
	f3_data["claim"]=pending
	f3_data["drop_position"]=str(held_position)

func _role_interruption(row:Dictionary,original:Dictionary,party:Array,workers:Array)->void:
	# Controlled native role availability test, not a combat injury.
	var original_worker:Node3D=workers[0]
	var first:int=hunt.events.size()
	_check(state.assign_colony_role(original_worker,GameData.Role.FORAGER),"Actual native role change makes one moving handler unavailable")
	for i in 120:
		await physics_frame
		if hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_grounded"):break
	var did_interrupt:bool=hunt.events.slice(first).any(func(e):return e.kind=="raw_haul_grounded")
	f3_data={"interrupted":did_interrupt,"actual_damage":false,"role_control":true,"party":party,"unavailable":int(original_worker.unit_id),"replacement":int(reserve_worker.unit_id)}
	if not _check(did_interrupt,"Native raw haul drops when one carrier no longer eligible"):return
	var pending:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	var held:Vector3=row.position
	_check(pending.state=="acquired" and pending.input==original.input and pending.source==original.source and pending.carriers.is_empty(),"Exact original claim/source/quantity ground without credit")
	_check(row.phase=="pickup" and is_instance_valid(row.prop) and row.prop.global_position.distance_to(held)<.1,"Actual same carcass grounded at drop")
	await super._capture_hunt(held,"RAW HAUL | Native carrier unavailable, original cargo grounded","raw-role-drop")
	for i in 180:await physics_frame
	_check(row.phase=="pickup" and row.carriers.is_empty() and row.position.distance_to(held)<.15 and not hunt.events.slice(first).any(func(e):return e.kind=="deposited"),"No replacement: no solo move, no teleport, no credit")
	_check(state.save_game(out.path_join("raw-interrupted.save")),"Native interrupted raw claim saved before replacement")
	if not _check(state.assign_colony_role(reserve_worker,GameData.Role.HUNTER),"Real native replacement resumes Hunter role"):return
	for i in 3600:
		await physics_frame
		if row.phase in ["carried","station","ready","delivered"]:break
	var replaced:Array=hunt.events.slice(first).filter(func(e):return e.kind=="raw_haul_replacement")
	_check(replaced.size()>=1 and replaced.any(func(e):return int(e.worker)==int(reserve_worker.unit_id)),"Actual eligible local replacement attached to same claim")
	var picked:Array=hunt.events.slice(first).filter(func(e):return e.kind=="picked_up")
	_check(not picked.is_empty() and picked[0].group.size()==2 and int(reserve_worker.unit_id) in picked[0].group,"Actual physical paired pickup with replacement, no solo claim")
	if row.phase=="carried":await super._capture_hunt(row.position,"RAW HAUL | Native replacement, same carcass","raw-role-resumed")
	f3_data["source"]=pending.source
	f3_data["payload"]=pending.input
	f3_data["drop"]=str(held)
func _cold_pre(raw:Dictionary)->void:
	if "--broken-haul-cold" not in OS.get_cmdline_user_args():
		await super._cold_pre(raw);return
	if not _check(raw.has("earthroot_hunt_review") and state.has_meta("earthroot_hunt_review"),"Actual native interrupted cargo restored"):return
	hunt=state.get_meta("earthroot_hunt_review");hunt.auto_mode=false
	var packet:Dictionary=raw.earthroot_hunt_review
	var claims:Array=JSON.parse_string(packet.ledger).claims
	if not _check(claims.size()==1 and hunt.rows.size()==1,"Exact original one raw claim"):return
	var original:Dictionary=claims[0]
	var row:Dictionary=hunt.rows.values()[0]
	var restored:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	_check(original.state=="acquired" and restored.state=="acquired" and restored.source==original.source and restored.input==original.input and int(restored.required)==2 and restored.carriers.is_empty(),"Actual original raw claim source, quantities and pair requirement retained")
	var pos:Vector3=row.position
	var expected_pos:Vector3=Vector3(float(packet.rows[0].position[0]),float(packet.rows[0].position[1]),float(packet.rows[0].position[2]))
	_check(pos.distance_to(expected_pos)<.15 and is_instance_valid(row.prop),"Actual grounded position and original prop retained")
	for i in 120:await physics_frame
	_check(row.phase=="pickup" and row.carriers.is_empty() and row.position.distance_to(pos)<.15 and not hunt.events.any(func(e):return e.kind=="deposited"),"Cold no replacement leaves cargo grounded and uncredited")
	var worker_id:int=int(_arg("--broken-haul-replacement","0"))
	var options:Array=state.get_faction_units(0,true).filter(func(u):return int(u.unit_id)==worker_id)
	if not _check(options.size()==1 and state.assign_colony_role(options[0],GameData.Role.HUNTER),"Native same reserve resident can return to Hunter role"):return
	_setup_view()
	for i in 12000:
		await physics_frame
		if row.phase=="delivered":break
		if i%600==0:
			var who:Node=options[0]
			print("RAW COLD tick=",i," phase=",row.phase," row=",row.position," worker=",{"role":who.role,"hp":who.hp,"carry":who._carry_amount,"mounted":who._mounted,"wounded":who.is_wounded,"pos":str(who.global_position),"row_dist":who.global_position.distance_to(row.position),"camp_dist":who.global_position.distance_to(state.factions[0].camp_position),"eligible":hunt._eligible_ids(0,[worker_id]),"local":hunt._local_raw_replacement(row,who),"party":row.party})
	_check(hunt.events.any(func(e):return e.kind=="raw_haul_replacement" and int(e.worker)==worker_id),"Actual cold native local replacement selected")
	var pick:Array=hunt.events.filter(func(e):return e.kind=="picked_up")
	_check(not pick.is_empty() and pick[0].group.size()==2 and worker_id in pick[0].group,"Actual cold paired pickup requires both actual people")
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited")
	_check(row.phase=="delivered" and deposits.size()==1 and deposits[0].payload==original.input and deposits[0].credited==original.input,"Actual restored raw claim processed and credited once")
	_check(hunt.ledger.claim_deposit(row.id,row.site,row.owner).is_empty(),"Terminal duplicate rejected")
	_check(state.save_game(),"Actual native terminal after replacement")
	await super._capture_hunt(row.position,"RAW HAUL | Actual cold replacement and exact delivery","raw-cold-delivered")
	var f:=FileAccess.open(out.path_join("broken-cold-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"events":hunt.events,"ledger":hunt.ledger.to_json()},"\t"))
	print("EARTHROOT BROKEN HAUL COLD checks=",checks," failures=",failures)
