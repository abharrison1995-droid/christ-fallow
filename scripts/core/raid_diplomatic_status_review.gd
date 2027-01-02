extends RefCounted
## Participant-scoped review labels. Not a new intelligence feed or economy authority.
const Loot=preload("res://scripts/core/raid_loot_review.gd")
const Polity=preload("res://scripts/core/earthroot_polity_review.gd")
const Raid=preload("res://scripts/core/raid_review_rules.gd")
const Data=preload("res://scripts/core/game_data.gd")

static func loot(state,r:Dictionary,viewer:int)->String:
	if r.is_empty() or not Loot.enabled() or viewer not in [int(r.home),int(r.victim)]:return ""
	var amount:float=float(r.amount)
	if viewer==int(r.victim):
		return "Raid stores: %.0f Food removed. Recovery and destination unconfirmed."%amount if amount>0 else ""
	var header:="Raid operation #%d · "%int(r.id)
	match str(r.phase):
		"planned","approach":return header+"Approaching stores. Nothing credited."
		"empty":return header+"Returned without cargo."
		"delivered":return header+"%.0f Food delivered to original stores."%amount
	var status:="Carried" if r.phase=="carried" else "Held; recovery unconfirmed"
	var rec:Dictionary=r.get("recovery",{})
	if r.phase=="held" and rec.get("status")=="seeking":status="Seeking original cargo"
	if r.phase=="held" and rec.get("status")=="stranded":status="Stranded; no recovery authorised"
	var pos:Vector3=Loot.vec(r.position)
	var cause:=" "
	if not rec.is_empty() and r.phase=="held":
		cause=" Last recorded cause: "+str(rec.get("cause","unknown")).replace("_"," ")+"."
	return header+"%s: %.0f Food, not in stores. Last receipt position %.0f E / %.0f S.%s"%[status,amount,pos.x,pos.z,cause]

static func office(state,viewer:int)->String:
	var r:Dictionary=Polity.packet(state)
	if r.is_empty() or not Polity.enabled() or viewer not in [int(r.home),int(r.subject)]:return ""
	var status:String=Polity.office_status(state)
	var decision:String=str(r.decision).replace("_"," ")
	if status=="vacant":return "Native treaty active. Advisory office vacant."
	if status=="retained_advisory":return "Native treaty active. Local chief retained as advisory office; no territorial command."
	if status=="awaiting_jurisdiction":return "Native treaty active. Nomination awaits local jurisdiction, housing and ration payer."
	var reason:="Candidate or identity no longer eligible."
	var a:int=int(r.home);var b:int=int(r.subject)
	if Raid.unique_site(state,a)!=str(r.home_site) or Raid.unique_site(state,b)!=str(r.subject_site):reason="Original site authority changed."
	elif not state.vassalage.is_vassal(b,a) or state.get_diplomatic_state(a,b)!=Data.DiplomaticState.TRIBUTARY:reason="Original native treaty is no longer active."
	elif not Polity.active_contract(state,r):reason="Original chiefs or allegiance no longer qualify."
	return "Advisory office suspended (%s). %s Revalidation or retirement requires an explicit lawful decision."%[decision,reason]
