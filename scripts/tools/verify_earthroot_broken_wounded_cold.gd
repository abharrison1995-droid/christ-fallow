extends "res://scripts/tools/verify_earthroot_broken_haul.gd"
var loaded_patient_hp:float=-1.0
var loaded_patient_id:int=0
func _run()->void:
	state=root.get_node("GameState")
	state.campaign_loaded.connect(_record_patient,CONNECT_ONE_SHOT)
	await super._run()
func _record_patient()->void:
	var id:int=int(_arg("--broken-haul-patient","218"))
	for u in state.get_faction_units(0,true):
		if int(u.unit_id)==id:
			loaded_patient_id=id;loaded_patient_hp=float(u.hp)
func _cold_pre(raw:Dictionary)->void:
	var id:int=int(_arg("--broken-haul-patient","218"))
	var found:Array=raw.units.filter(func(u):return int(u.unit_id)==id and int(u.faction_id)==0)
	_check(found.size()==1 and loaded_patient_id==id and loaded_patient_hp>0.0 and absf(loaded_patient_hp-float(found[0].hp))<.1,"Actual native injured resident HP/ID retained at cold load")
	if "--broken-haul-patient-only" in OS.get_cmdline_user_args():
		if not _check(state.has_meta("earthroot_hunt_review") and raw.has("earthroot_hunt_review"),"Native injured raw cargo restored"):return
		hunt=state.get_meta("earthroot_hunt_review");hunt.auto_mode=false
		var packet:Dictionary=raw.earthroot_hunt_review
		var claims:Array=JSON.parse_string(packet.ledger).claims
		if not _check(claims.size()==1 and hunt.rows.size()==1,"One exact injured original raw claim"):return
		var original:Dictionary=claims[0];var row:Dictionary=hunt.rows.values()[0]
		var restored:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
		var at:Vector3=row.position
		_check(restored.source==original.source and restored.input==original.input and restored.state=="acquired" and restored.carriers.is_empty(),"Original raw claim retained and uncredited")
		for i in 180:await physics_frame
		_check(row.phase=="pickup" and row.carriers.is_empty() and row.position.distance_to(at)<.15 and not hunt.events.any(func(e):return e.kind=="deposited"),"Injured cold load stays grounded until replacement")
		_check(hunt.events.any(func(e):return e.kind=="retreat" and int(e.unit)==id),"Native low-HP retreat restored under live work ticks")
		var f:=FileAccess.open(out.path_join("wounded-cold-results.json"),FileAccess.WRITE)
		if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"patient":loaded_patient_id,"loaded_hp":loaded_patient_hp,"events":hunt.events,"claim":restored},"\t"))
		print("EARTHROOT BROKEN HAUL WOUNDED COLD checks=",checks," failures=",failures)
		return
	await super._cold_pre(raw)
