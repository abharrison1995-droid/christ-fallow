extends RefCounted
## Pure save gate. Review provenance/office is never an ownership override.
const Flag="--earthroot-polity-review"
static func validate(save:Dictionary)->bool:
	if not save.has("earthroot_polity_review"):return true
	if Flag not in OS.get_cmdline_user_args() or "--earthroot-two-camps-review" not in OS.get_cmdline_user_args() or "--earthroot-settlement-network" not in OS.get_cmdline_user_args():return false
	var r:Variant=save.earthroot_polity_review
	if not r is Dictionary:return false
	for key in ["version","home","subject","home_chief","subject_chief","candidate","day"]:
		var n:Variant=r.get(key)
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floorf(float(n)):return false
	if int(r.version)!=1 or int(r.home)<7 or int(r.subject)<7 or int(r.home)==int(r.subject) or int(r.home_chief)<=0 or int(r.subject_chief)<=0 or int(r.home_chief)==int(r.subject_chief) or int(r.day)<0 or int(r.day)>int(save.get("day_count",0)):return false
	if r.get("decision") not in ["vacant","awaiting_jurisdiction","retained_advisory"]:return false
	if (int(r.candidate)==0)!=(r.decision=="vacant") or int(r.candidate)<0:return false
	if r.decision=="retained_advisory" and int(r.candidate)!=int(r.subject_chief):return false
	if r.decision=="awaiting_jurisdiction" and int(r.candidate) in [int(r.home_chief),int(r.subject_chief)]:return false
	var sites:Variant=save.get("settlement_registry",{}).get("sites",{})
	var factions:Variant=save.get("factions",{})
	if not sites is Dictionary or not factions is Dictionary:return false
	for side in ["home","subject"]:
		var sid:Variant=r.get(side+"_site")
		if not sid is String or sid.is_empty() or not sites.has(sid) or not factions.has(int(r[side])):return false
		var record:Variant=sites[sid]
		if not record is Dictionary:return false
		# An old office may be suspended after native abandonment or reclamation.
		# It must still identify the recorded original site, not a new authority.
		if str(record.get("id",""))!=sid:return false
	if str(r.home_site)==str(r.subject_site):return false
	var native:Variant=save.get("vassalage",{})
	if not native is Dictionary:return false
	var treaty:Variant=native.get(str(int(r.subject)),native.get(int(r.subject),{}))
	if not treaty is Dictionary:return false
	if int(treaty.get("overlord_id",-1))==int(r.home):
		# An active native pair must refer to the original active local title.
		for side in ["home","subject"]:
			var ss:Dictionary=sites[r[side+"_site"]]
			if int(ss.get("owner_faction_id",-1))!=int(r[side]) or ss.get("status")!="ACTIVE":return false
	# A live candidate must still have their original affiliation. An absent
	# historical candidate is permitted but derives only a suspended status.
	for u in save.get("units",[]):
		if int(u.get("unit_id",0))==int(r.candidate):
			var expected:int=int(r.home) if r.decision=="awaiting_jurisdiction" else int(r.subject)
			if int(u.get("original_faction_id",-1))!=expected:return false
	return true
