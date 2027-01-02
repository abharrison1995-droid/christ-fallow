extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
const Polity=preload("res://scripts/core/earthroot_polity_review.gd")
const Status=preload("res://scripts/core/raid_diplomatic_status_review.gd")
const Save=preload("res://scripts/core/campaign_save.gd")
const Loot=preload("res://scripts/core/raid_loot_review.gd")
var saved_contract:Dictionary={}
var native_rec:Dictionary={}
var polity_report:Dictionary={}

func _run()->void:
	out=_arg("--out-dir","")
	var source:String=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and FileAccess.file_exists(source) and source.contains("earthrootraidcamps_"),"Generated isolated native fixture only"):quit(1);return
	state=root.get_node("GameState");housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var mode:String=_arg("--polity-case","terms")
	if mode=="gate" or mode=="off":
		_gate(raw,mode);quit(0 if failures==0 else 1);return
	if raw.has("earthroot_raid_loot"):
		var r:Dictionary=raw.earthroot_raid_loot.records.values()[0]
		state.set_meta("earthroot_raid_pair",{"attacker":int(r.home),"defender":int(r.victim),"origin_site":r.origin_site,"target_site":r.target_site})
		state.set_meta("earthroot_recovery_inspect",true)
	await _cold_two_camps(source)
	if failures:quit(1);return
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var a:int=owners[0];var b:int=owners[1]
	_check(a==7 and b==8,"Actual independent fixture owners, not player")
	var ca:Node=state.get_faction_leader(a);var cb:Node=state.get_faction_leader(b)
	if not _check(is_instance_valid(ca) and is_instance_valid(cb),"Actual native chiefs present"):quit(1);return
	var home_id:int=ca.unit_id;var local_id:int=cb.unit_id
	var identities:Dictionary=_identity(a,b)
	var balances:Dictionary=_balance(a,b)
	var player_rel:Array=[state.get_diplomatic_state(0,a),state.get_diplomatic_state(0,b)]
	if mode=="custody":
		var packet:Dictionary=Loot.packet(state)
		_check(not packet.is_empty() and packet.records.values()[0].phase=="held" and float(packet.records.values()[0].amount)==5.0,"Actual original recovered/stranded custody retained")
		_check(Polity.conquest_gate(state,a,b)=="unresolved_custody","Native held receipt blocks ownership decision")
		_check(Polity.negotiate(state,a,b,true,true)=="unresolved_custody","No treaty mutation while original property unresolved")
		_check(Polity.packet(state).is_empty() and not state.vassalage.is_vassal(b) and _balance(a,b)==balances,"No office, fiscal or title side effects")
		var prior:Array=raw.units.filter(func(u):return int(u.unit_id) in [223,225] and bool(u.is_wounded))
		var availability:Array=[]
		for row in prior:
			var uid:int=int(row.unit_id)
			var u:Node=state.travelling_groups._unit(state,uid)
			availability.append({"id":uid,"prior_hp":row.hp,"native_present":is_instance_valid(u),"native_wounded":bool(u.is_wounded) if is_instance_valid(u) else false,"eligible":Polity.eligible_unit(Polity.candidate(state,uid))})
		_check(prior.size()==2 and availability.all(func(x):return not x.eligible),"Both actual original wounded-source IDs unavailable for office")
		polity_report.prior_wound_availability=availability
		print("R5 WOUND AVAILABILITY ",availability)
	elif mode=="cold" or mode=="independent":
		_check(saved_contract==raw.earthroot_polity_review,"Exact native cold advisory record")
		_check(int(saved_contract.home_chief)==home_id and int(saved_contract.subject_chief)==local_id,"Original native chiefs remain")
		if mode=="cold":
			_check(int(native_rec.overlord_id)==a and is_equal_approx(float(native_rec.loyalty),float(raw.vassalage[str(b)].loyalty)),"Exact native vassal relationship and loyalty at load")
			_check(Polity.office_status(state)=="retained_advisory" and state.is_treaty_ally(a,b),"Original retained office and native treaty after Continue")
			_check("Local chief retained" in Status.office(state,b) and Status.office(state,0).is_empty(),"Actual retained advisory status, no unrelated player intel")
			_check(not state.vassalage.is_vassal(b,0),"No accidental player overlord")
			var response:Dictionary=state.vassalage.resolve_ultimatum(state,b,"GRANT_INDEPENDENCE")
			_check(response.get("ok",false) and response.outcome=="independent" and not state.vassalage.is_vassal(b) and state.has_truce(a,b),"Native independence transaction and actual truce")
			_check(Polity.office_status(state)=="suspended" and _identity(a,b)==identities,"Office suspended, same native chiefs, owners and homes")
			_check("native treaty is no longer active" in Status.office(state,a) and "suspended" in Status.office(state,a),"Native treaty ended, advisory office visibly suspended")
		else:
			_check(native_rec.is_empty() and not Polity.active_contract(state,saved_contract) and Polity.office_status(state)=="suspended","Cold independent native site and suspended old office")
			_check(Polity.revoke(state) and Polity.office_status(state)=="suspended","Advisory vacancy does not revive expired authority")
			_check("vacant" in Status.office(state,b) and "suspended" in Status.office(state,b),"Cold revoked nomination and inactive treaty explicitly distinguished")
			_check(Polity.terms_reason(state,a,b)=="existing_review_office","Explicit retirement/revalidation still required, no auto title")
			print("PARTICIPANT REVIEW: ",Status.office(state,b))
		_check(state.save_game() and state.read_campaign_save().has("data"),"Native cold re-save and parse")
	else:
		var relation:int=state.get_diplomatic_state(a,b)
		polity_report.before=Polity.influence(state,a,b)
		_check(Polity.conquest_gate(state,a,b)=="site_conquest_authority_unproven","Raid or influence never confers settlement title")
		_check(Polity.negotiate(state,a,b,true,false)=="terms_declined" and state.get_diplomatic_state(a,b)==relation and not state.vassalage.is_vassal(b),"Explicit refusal has no native mutation")
		_check(Polity.negotiate(state,0,b,true,true)=="scope" and Polity.negotiate(state,a,a,true,true)=="scope","Player and self blocked")
		_check(Polity.negotiate(state,a,b,true,true)=="native_treaty","Explicit controlled mutual selection establishes actual native treaty")
		_check(state.is_treaty_ally(a,b) and not state.is_hostile(a,b) and state.vassalage.is_vassal(b,a),"Native diplomacy and dynamic overlord")
		_check(not state.vassalage.is_vassal(b,0) and [state.get_diplomatic_state(0,a),state.get_diplomatic_state(0,b)]==player_rel,"No player allegiance change")
		_check(_identity(a,b)==identities and _balance(a,b)==balances,"No change to local faction, original identities, chief roles, residences or accounts")
		_check(state.world_history.entries.any(func(e):return e.kind=="vassal" and "Tribal Camp A" in e.summary and "Tribal Camp B" in e.summary),"Native actual history entry")
		_check(Polity.negotiate(state,a,b,true,true)=="existing_overlord" and Polity.negotiate(state,b,a,true,true)=="cycle_or_layered_overlord","Duplicate and cycle declined")
		_check(Polity.nominate(state,local_id,false)=="candidate_declined" and Polity.office_status(state)=="vacant","Explicit candidate decline, office stays vacant")
		_check(Polity.nominate(state,-999,true)=="candidate_unavailable","Nonexistent candidate rejected")
		var options:Array=state.get_faction_units(a,true).filter(func(u):return not u.is_leader and Polity.eligible_unit(u))
		if not _check(not options.is_empty(),"Actual resident deputy candidate"):quit(1);return
		var deputy:Node=options[0];var deputy_id:int=deputy.unit_id
		_check(Polity.nominate(state,deputy_id,true)=="awaiting_jurisdiction" and Polity.office_status(state)=="awaiting_jurisdiction","Actual external deputy nomination held: no local bed/payer/authority")
		_check(Polity.nominate(state,local_id,true)=="office_occupied" and _identity(a,b)==identities,"One advisory office, no reassignment")
		_check(Polity.revoke(state) and Polity.office_status(state)=="vacant","Explicit nomination revoked")
		_check(Polity.nominate(state,local_id,true)=="retained_advisory" and Polity.office_status(state)=="retained_advisory","Actual local chief retained on consent; no second leader")
		_check(_identity(a,b)==identities and ca.is_leader and cb.is_leader,"Unchanged native identities, beds, chiefs and roles")
		var record:Dictionary=state.vassalage.get_vassal_record(b)
		var loyalty:float=record.loyalty
		var day:int=state.day_count;var prior_cd:int=record.rebellion_cooldown_days
		var review:Variant=state.get_meta("earthroot_hunt_review",null)
		state.time_of_day=23.999;state.current_phase=state.get_schedule_phase(state.time_of_day);state.day_length_seconds=Data.DAY_LENGTH_SECONDS
		for i in 180:
			await physics_frame
			if state.day_count>day:break
		_check(state.day_count==day+1 and state.vassalage.is_vassal(b,a) and int(record.rebellion_cooldown_days)==prior_cd-1,"True native midnight, native vassal loyalty clock")
		_check(not is_equal_approx(float(record.loyalty),loyalty),"Native loyalty changed with actual daily conditions")
		var rations:Array=review.events.filter(func(e):return e.kind=="native_ration" and int(e.day)==day and int(e.owner) in [a,b]) if review!=null else []
		_check(rations.size()==2 and rations.all(func(e):return is_equal_approx(float(e.before)-float(e.after),float(e.paid))),"Two exact native ration events, distinct real accounts")
		var tribute:Array=state.travelling_groups.groups.values().filter(func(g):return g.get("kind","")=="tribute" and int(g.get("home_fid",-1)) in [a,b])
		_check(tribute.is_empty() and not state.vassalage.is_vassal(b,0) and is_equal_approx(float(record.tribute_carry.food),0.0),"No nonplayer-to-player tribute dispatch or carry")
		polity_report.rations=rations;polity_report.loyalty_before=loyalty;polity_report.loyalty_after=record.loyalty;polity_report.after=Polity.influence(state,a,b);polity_report.deputy=deputy_id
		state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
		_check(state.save_game() and state.read_campaign_save().has("data"),"Actual native treaty and advisory save parses")
		board=Node3D.new();board.name="PolityReview";root.add_child(board);centre=state.factions[a].camp_position;_setup_camera(board)
		await _capture_site({"fid":a,"centre":state.factions[a].camp_position,"tier":"Camp A / overlord"},"polity")
		await _capture_site({"fid":b,"centre":state.factions[b].camp_position,"tier":"Camp B / local chief retained"},"polity")
	polity_report.contract=Polity.snapshot(state);polity_report.status=Polity.office_status(state);polity_report.owners=owners;polity_report.before_identities=identities;polity_report.after_identities=_identity(a,b);polity_report.balances=_balance(a,b)
	var f:=FileAccess.open(out.path_join("polity-result.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify(polity_report,"  "))
	print("R5 RESULT ",mode," checks=",checks," failures=",failures," ",polity_report)
	quit(0 if failures==0 else 1)

func _capture_loaded_camps()->void:
	super._capture_loaded_camps()
	saved_contract=Polity.snapshot(state)
	if owners.size()==2:native_rec=state.vassalage.get_vassal_record(int(owners[1])).duplicate(true)

func _identity(a:int,b:int)->Dictionary:
	var d:Dictionary={}
	for fid in [a,b]:
		var units:Array=[]
		for u in state.get_faction_units(fid,true):
			units.append([int(u.unit_id),int(u.faction_id),int(u.original_faction_id),bool(u.is_leader),int(u.role),int(u.lineage),int(u.appearance_seed),str(u.unit_name),int(u.household_id),str(u.home_hut_pos),int(u.bed_slot_index)])
		units.sort_custom(func(x,y):return int(x[0])<int(y[0]))
		d[str(fid)]={"site":state.settlement_registry.site_for_faction(fid),"residents":units}
	return d

func _balance(a:int,b:int)->Dictionary:
	return {"a":state.factions[a].resources.duplicate(true),"b":state.factions[b].resources.duplicate(true),"player":state.factions[0].resources.duplicate(true)}

func _gate(raw:Dictionary,mode:String)->void:
	if mode=="off":
		_check(Save.unpack(raw.duplicate(true)).is_empty(),"Native campaign parser rejects opted-in office without flag")
		return
	_check(not Save.unpack(raw.duplicate(true)).is_empty(),"Actual recorded native snapshot accepted")
	for item in [["version",2],["home",0],["subject",7],["candidate",-1],["candidate",214],["home_site","missing"],["home_site","site_1"],["subject_site",raw.earthroot_polity_review.home_site],["decision","annexed"],["day",-1]]:
		var copy:Dictionary=raw.duplicate(true);copy.earthroot_polity_review[item[0]]=item[1]
		_check(Save.unpack(copy).is_empty(),"Reject malformed native office "+str(item))
