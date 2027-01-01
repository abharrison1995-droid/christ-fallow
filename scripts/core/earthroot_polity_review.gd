extends RefCounted
## R5 isolated two-camp negotiated influence. No land transfer, fiscal
## collection, command rights, identity conversion or new leader authority.
const Data=preload("res://scripts/core/game_data.gd")
const Raid=preload("res://scripts/core/raid_review_rules.gd")
const Loot=preload("res://scripts/core/raid_loot_review.gd")
const Homes=preload("res://scripts/core/housing_system.gd")
const FLAG="--earthroot-polity-review"
const META="earthroot_polity_review"

static func enabled()->bool:
	return FLAG in OS.get_cmdline_user_args() and "--earthroot-two-camps-review" in OS.get_cmdline_user_args() and "--earthroot-settlement-network" in OS.get_cmdline_user_args()

static func packet(state:Node)->Dictionary:
	return state.get_meta(META,{})

static func eligible_unit(u:Node)->bool:
	return is_instance_valid(u) and not u.is_dead and not u.is_child and not u.is_wounded and int(u.travel_group_id)<0 and float(u.hp)>=float(u.max_hp)*.45

static func pair_reason(state:Node,a:int,b:int)->String:
	var owners:Array=state.get_meta("earthroot_review_owners",[])
	if not enabled() or a<7 or b<7 or a==b or owners.size()!=2 or a not in owners or b not in owners:return "scope"
	for fid in [a,b]:
		if not state.factions.has(fid) or not state.is_settled_rival(fid) or Raid.unique_site(state,fid).is_empty():return "site_authority"
		if not eligible_unit(state.get_faction_leader(fid)):return "chief_unavailable"
		if state.get_diplomatic_state(0,fid)==Data.DiplomaticState.TRIBUTARY:return "player_tribute_conflict"
	if Raid.unique_site(state,a)==Raid.unique_site(state,b):return "site_authority"
	for row in Loot.packet(state).get("records",{}).values():
		if row.phase in ["planned","approach","carried","held"] and (int(row.home) in [a,b] or int(row.victim) in [a,b]):return "unresolved_custody"
	return ""

static func terms_reason(state:Node,a:int,b:int)->String:
	var why:String=pair_reason(state,a,b)
	if not why.is_empty():return why
	if state.vassalage.is_vassal(b):return "existing_overlord"
	# This small prototype intentionally declines layered suzerainty too.
	if state.vassalage.is_vassal(a):return "cycle_or_layered_overlord"
	if not packet(state).is_empty():return "existing_review_office"
	return ""

static func influence(state:Node,a:int,b:int)->Dictionary:
	if not enabled() or a==b or a not in state.get_meta("earthroot_review_owners",[]) or b not in state.get_meta("earthroot_review_owners",[]):return {}
	return {"relation":state.get_diplomatic_state(a,b),"opinion":state.get_diplomatic_opinion(a,b),"opinion_breakdown":state.get_diplomatic_opinion_breakdown(a,b),"subject_of_home":state.vassalage.is_vassal(b,a),"fiscal_dispatch":false,"territorial_authority":false}

static func negotiate(state:Node,a:int,b:int,offered:bool,accepted:bool)->String:
	var why:String=terms_reason(state,a,b)
	if not why.is_empty():return why
	if not offered or not accepted:return "terms_declined"
	var ca:Node=state.get_faction_leader(a);var cb:Node=state.get_faction_leader(b)
	if not state.set_diplomatic_state(a,b,Data.DiplomaticState.TRIBUTARY):return "native_relation_rejected"
	state.vassalage.establish_vassal(state,b,a)
	state.set_meta(META,{"version":1,"home":a,"subject":b,"home_site":Raid.unique_site(state,a),"subject_site":Raid.unique_site(state,b),"home_chief":int(ca.unit_id),"subject_chief":int(cb.unit_id),"candidate":0,"decision":"vacant","day":int(state.day_count)})
	return "native_treaty"

static func candidate(state:Node,id:int)->Node:
	for fid in state.get_meta("earthroot_review_owners",[]):
		for u in state.get_faction_units(fid,true):
			if int(u.unit_id)==id:return u
	return null

static func active_contract(state:Node,r:Dictionary)->bool:
	if r.is_empty():return false
	var a:int=int(r.home);var b:int=int(r.subject)
	if Raid.unique_site(state,a)!=str(r.home_site) or Raid.unique_site(state,b)!=str(r.subject_site) or not state.vassalage.is_vassal(b,a) or state.get_diplomatic_state(a,b)!=Data.DiplomaticState.TRIBUTARY:return false
	var ca:Node=state.get_faction_leader(a);var cb:Node=state.get_faction_leader(b)
	return eligible_unit(ca) and eligible_unit(cb) and int(ca.unit_id)==int(r.home_chief) and int(cb.unit_id)==int(r.subject_chief) and state.get_diplomatic_state(0,b)!=Data.DiplomaticState.TRIBUTARY

static func office_status(state:Node)->String:
	var r:Dictionary=packet(state)
	if r.is_empty():return "none"
	if not active_contract(state,r):return "suspended"
	if r.decision=="vacant":return "vacant"
	var u:Node=candidate(state,int(r.candidate))
	if not eligible_unit(u):return "suspended"
	if r.decision=="awaiting_jurisdiction":
		return "awaiting_jurisdiction" if int(u.faction_id)==int(r.home) and not u.is_leader else "suspended"
	var local:Node=state.get_faction_leader(int(r.subject))
	if u!=local or int(u.faction_id)!=int(r.subject) or int(u.original_faction_id)!=int(r.subject) or not Homes._valid_claim(state,u):return "suspended"
	return "retained_advisory"

static func nominate(state:Node,id:int,consents:bool)->String:
	var r:Dictionary=packet(state)
	if not enabled() or not active_contract(state,r):return "contract_inactive"
	if not consents:return "candidate_declined"
	var u:Node=candidate(state,id)
	if not eligible_unit(u):return "candidate_unavailable"
	if r.decision!="vacant":return "office_occupied"
	if int(u.faction_id)==int(r.home) and int(u.original_faction_id)==int(r.home) and not u.is_leader:
		# Never change home, faction, payers or native roles to simulate appointment.
		r.candidate=id;r.decision="awaiting_jurisdiction"
		return r.decision
	if id!=int(r.subject_chief) or u!=state.get_faction_leader(int(r.subject)) or int(u.faction_id)!=int(r.subject) or int(u.original_faction_id)!=int(r.subject) or not Homes._valid_claim(state,u):return "not_local_chief"
	r.candidate=id;r.decision="retained_advisory"
	return r.decision

static func revoke(state:Node)->bool:
	var r:Dictionary=packet(state)
	if not enabled() or r.is_empty() or r.decision=="vacant":return false
	r.candidate=0;r.decision="vacant"
	return true

static func conquest_gate(state:Node,a:int,b:int)->String:
	var why:String=pair_reason(state,a,b)
	if not why.is_empty():return why
	# A loot receipt, hostility or even negotiated influence cannot create a
	# title. No validated site-level native defeat/claim transaction exists here.
	return "site_conquest_authority_unproven"

static func snapshot(state:Node)->Dictionary:
	return packet(state).duplicate(true)

static func restore(state:Node,r:Dictionary)->void:
	state.set_meta(META,r.duplicate(true))
