extends RefCounted
## Pure native save gate for physical raid food receipts. Never spends or credits.
const FLAG="--earthroot-raid-loot-review"
const FIELDS=["id","group","home","victim","origin_site","target_site","origin_revision","target_revision","home_token","victim_token","home_pit","victim_pit","home_access","victim_access","origin_camp","members","carrier","escort","phase","amount","position","seized_day","delivered_day","purpose","observed_day"]

static func _integer(v:Variant,lo:int,hi:int=2147483647)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and float(v)>=lo and float(v)<=hi

static func _vec(v:Variant)->Vector3:
	if v is Vector3:return v if v.is_finite() else Vector3.INF
	if not v is Array or v.size()!=3:return Vector3.INF
	for n in v:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(n)):return Vector3.INF
	return Vector3(float(v[0]),float(v[1]),float(v[2]))

static func _binding(save:Dictionary,r:Dictionary,home_side:bool)->bool:
	var fid:int=int(r.home if home_side else r.victim)
	var sid:String=r.origin_site if home_side else r.target_site
	var rev:int=int(r.origin_revision if home_side else r.target_revision)
	var token:String=r.home_token if home_side else r.victim_token
	var p:Vector3=_vec(r.home_pit if home_side else r.victim_pit)
	var access:Vector3=_vec(r.home_access if home_side else r.victim_access)
	var sites:Dictionary=save.get("settlement_registry",{}).get("sites",{})
	var site:Dictionary=sites.get(sid,{})
	if site.is_empty() or int(site.get("owner_faction_id",-1))!=fid or site.get("status")!="ACTIVE" or int(site.get("review_raid_revision",-1))!=rev:return false
	if sites.values().filter(func(s):return int(s.get("owner_faction_id",-1))==fid and s.get("status")=="ACTIVE").size()!=1:return false
	var buildings:Array=save.buildings.filter(func(b):return int(b.faction_id)==fid and b.building_type=="STORAGE_PIT" and b.is_constructed and float(b.hp)>0 and not b.get("is_persistent_ruin",false))
	return buildings.size()==1 and buildings[0].get("review_raid_pit","")==token and _vec(buildings[0].pos).distance_to(p)<=.05 and access.distance_to(p)<=3.2

static func validate(save:Dictionary)->bool:
	var marked:Array=save.buildings.filter(func(b):return b.has("review_raid_pit"))
	var groups:Dictionary=save.get("travelling_groups",{}).get("groups",{})
	var active_groups:Array=groups.values().filter(func(g):return g.has("review_loot_op"))
	var revised_sites:Array=save.get("settlement_registry",{}).get("sites",{}).values().filter(func(site):return site.has("review_raid_revision"))
	if not save.has("earthroot_raid_loot"):return marked.is_empty() and active_groups.is_empty() and revised_sites.is_empty()
	if FLAG not in OS.get_cmdline_user_args() or "--earthroot-empty-raid-review" not in OS.get_cmdline_user_args():return false
	var packet:Variant=save.earthroot_raid_loot
	if not packet is Dictionary or packet.size()!=3 or not _integer(packet.get("version"),1,1) or not _integer(packet.get("next_op"),1) or not packet.get("records") is Dictionary:return false
	var tokens:Dictionary={}
	for b in marked:
		var token:Variant=b.review_raid_pit
		if not token is String or not token.begins_with("raid_pit_") or token.length()>120 or b.building_type!="STORAGE_PIT" or tokens.has(token):return false
		tokens[token]=true
	var seen_groups:Dictionary={};var seen_ops:Dictionary={};var referenced_tokens:Dictionary={};var referenced_sites:Dictionary={}
	for key in packet.records:
		var r:Variant=packet.records[key]
		if not r is Dictionary or not r.has_all(FIELDS):return false
		if r.has("recovery"):
			if "--earthroot-raid-loot-recovery" not in OS.get_cmdline_user_args() or r.size()!=FIELDS.size()+1:return false
		elif r.size()!=FIELDS.size():return false
		if not _integer(r.id,1,int(packet.next_op)-1) or str(int(r.id))!=str(key) or seen_ops.has(int(r.id)):return false
		seen_ops[int(r.id)]=true
		if not _integer(r.group,1) or seen_groups.has(int(r.group)) or not _integer(r.home,7) or not _integer(r.victim,7) or int(r.home)==int(r.victim):return false
		seen_groups[int(r.group)]=true
		if not save.factions.has(int(r.home)) or not save.factions.has(int(r.victim)):return false
		for k in ["origin_site","target_site","home_token","victim_token","phase","purpose"]:
			if not r[k] is String or str(r[k]).is_empty():return false
		if r.origin_site==r.target_site or r.home_token==r.victim_token or r.purpose!="food":return false
		referenced_tokens[r.home_token]=true;referenced_tokens[r.victim_token]=true;referenced_sites[r.origin_site]=true;referenced_sites[r.target_site]=true
		if not _integer(r.origin_revision,1) or not _integer(r.target_revision,1) or not _integer(r.observed_day,1):return false
		for k in ["home_pit","victim_pit","home_access","victim_access","origin_camp","position"]:
			if not _vec(r[k]).is_finite():return false
		if _vec(r.home_pit).distance_to(_vec(r.home_access))>3.2 or _vec(r.victim_pit).distance_to(_vec(r.victim_access))>3.2:return false
		if not r.members is Array or r.members.size()<2 or r.members.size()>5:return false
		var ids:Array=[]
		for uid in r.members:
			if not _integer(uid,1) or int(uid) in ids:return false
			ids.append(int(uid))
		r.members=ids
		if not _integer(r.carrier,0) or not _integer(r.escort,0) or not _integer(r.seized_day,0) or not _integer(r.delivered_day,0):return false
		if r.phase not in ["planned","approach","carried","delivered","empty","held"]:return false
		var picked:bool=r.phase in ["carried","delivered","held"]
		if typeof(r.amount) not in [TYPE_FLOAT,TYPE_INT] or float(r.amount)!=(5.0 if picked else 0.0):return false
		if r.phase in ["approach","carried","delivered","held"]:
			if int(r.carrier) not in ids or int(r.escort) not in ids or int(r.carrier)==int(r.escort):return false
		if r.has("recovery"):
			var rec:Variant=r.recovery
			var fields:Array=["version","drops","recoveries","last_carrier","last_escort","candidate","candidate_escort","status","elapsed","cause","position","actor","hp","wounded"]
			if not rec is Dictionary or rec.size()!=fields.size() or not rec.has_all(fields):return false
			if not _integer(rec.version,1,1) or not _integer(rec.drops,1) or not _integer(rec.recoveries,0,int(rec.drops)) or not picked:return false
			if int(rec.last_carrier) not in ids or int(rec.last_escort) not in ids or int(rec.last_carrier)==int(rec.last_escort):return false
			if not _integer(rec.candidate,0) or not _integer(rec.candidate_escort,0) or not _integer(rec.actor,0):return false
			if (int(rec.candidate)==0)!=(int(rec.candidate_escort)==0):return false
			if int(rec.candidate)!=0 and (int(rec.candidate) not in ids or int(rec.candidate_escort) not in ids or int(rec.candidate)==int(rec.candidate_escort)):return false
			if int(rec.actor)!=0 and int(rec.actor) not in ids:return false
			if typeof(rec.elapsed) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(rec.elapsed)) or float(rec.elapsed)<0.0 or float(rec.elapsed)>36.0:return false
			if rec.cause not in ["prior_native_wounded_escort","prior_native_held","carrier_low_health","carrier_unavailable","escort_unavailable","authority_or_treaty","group_ended"] or not _vec(rec.position).is_finite() or typeof(rec.hp) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(rec.hp)) or not rec.wounded is bool:return false
			if r.phase=="held":
				if rec.status not in ["seeking","stranded"] or int(rec.recoveries)>=int(rec.drops) or _vec(rec.position).distance_to(_vec(r.position))>.05:return false
			elif r.phase in ["carried","delivered"]:
				if rec.status not in ["recovered","terminal"] or int(rec.recoveries)!=int(rec.drops) or int(rec.candidate)!=int(r.carrier) or int(rec.candidate_escort)!=int(r.escort):return false
				if r.phase=="delivered" and rec.status!="terminal":return false
		if picked:
			if int(r.seized_day)<int(r.observed_day) or int(r.seized_day)>int(save.day_count):return false
		elif int(r.seized_day)!=0:return false
		if r.phase=="delivered":
			if int(r.delivered_day)<int(r.seized_day) or int(r.delivered_day)>int(save.day_count):return false
		elif int(r.delivered_day)!=0:return false
		if r.phase in ["planned","approach","carried"]:
			if not _binding(save,r,true) or not _binding(save,r,false):return false
			var matches:Array=active_groups.filter(func(g):return int(g.id)==int(r.group) and int(g.review_loot_op)==int(r.id) and int(g.home_fid)==int(r.home) and int(g.target_fid)==int(r.victim) and g.review_origin_site==r.origin_site and g.review_target_site==r.target_site)
			if matches.size()!=1:return false
			if r.phase=="carried":
				var g:Dictionary=matches[0]
				if g.leg!="back" or _vec(g.origin_pos).distance_to(_vec(r.home_access))>.05:return false
				var group_ids:Array=g.live_ids.map(func(uid):return int(uid))
				if int(r.carrier) not in group_ids or int(r.escort) not in group_ids:return false
	for token in tokens:
		if not referenced_tokens.has(token):return false
	for site in revised_sites:
		if not _integer(site.review_raid_revision,1) or not referenced_sites.has(str(site.id)):return false
	# Every native group marker must point at one actual receipt, including terminal/held.
	for g in active_groups:
		if not _integer(g.review_loot_op,1) or not packet.records.has(str(int(g.review_loot_op))):return false
		var row:Dictionary=packet.records[str(int(g.review_loot_op))]
		if int(row.group)!=int(g.id) or int(row.home)!=int(g.home_fid) or int(row.victim)!=int(g.target_fid):return false
	return true
