extends "res://scripts/tools/verify_earthroot_mixed_herd.gd"
## F5 safe cancel of unspent native approach. True release remains gated.
var cancellation_data:Array=[]
var cold_food:float=-1.0
func _loaded_mixed()->void:
	cold_food=float(state.factions[0].resources.food)
	super._loaded_mixed()
func _fresh_mixed()->void:
	if not _check("--earthroot-safe-capture-review" in OS.get_cmdline_user_args(),"Independent capture safety flag"):return
	var camp:Vector3=state.factions[0].camp_position
	var slot:=_dry_slot(camp,4.6,[20.0,25.0,30.0])
	if not _check(slot.is_finite(),"Dry real safety test pen location"):return
	pen=state.faction_controllers[0].spawn_building("ANIMAL_PEN",slot,0.0,true)
	if not _check(is_instance_valid(pen) and pen.is_constructed,"Actual native empty pen"):return
	herd=HerdReview.new();herd.setup(state,hunt,pen);herd.species="DEER";state.set_meta("earthroot_husbandry_review",herd)
	state.set_manual_pause(true)
	var spawn:=_dry_slot(pen.global_position,1.1,[12.0,15.0,18.0])
	var candidate:Node=state.world_node._spawn_animal("DEER",spawn) if spawn.is_finite() else null
	if not _check(is_instance_valid(candidate) and candidate.owner_faction<0 and herd.can_fund_tame(),"Actual healthy wild native candidate and funded reserve"):state.set_manual_pause(false);return
	herd.capture_enabled=true;herd._try_select()
	if not _check(is_instance_valid(herd.target),"Actual native capture selected, no offer yet"):state.set_manual_pause(false);return
	var chosen:Node=herd.target
	var handler_id:int=herd.handler_id
	var handlers:Array=state.get_faction_units(0,true).filter(func(u):return int(u.unit_id)==handler_id)
	if not _check(handlers.size()==1,"Real native selected handler"):state.set_manual_pause(false);return
	var handler:Node3D=handlers[0]
	var enemy_at:=Vector3.INF
	for rad in [3.0,4.5,6.0]:
		for i in 24:
			var at:Vector3=state.ground_for_overhaul(handler.global_position+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24.0)*rad)
			if at.is_finite() and state.world_node.footprint_obstruction(at,.75).is_empty():enemy_at=at;break
		if enemy_at.is_finite():break
	if not _check(enemy_at.is_finite(),"Actual clear hostile approach position"):state.set_manual_pause(false);return
	var enemy:Node3D=state.faction_controllers[5].spawn_colonist(enemy_at,GameData.Lineage.CAVEMAN,GameData.Gender.MALE,GameData.Role.WARRIOR,false,false,true,"Capture safety aggressor")
	if not _check(is_instance_valid(enemy) and state.is_hostile(0,5),"Genuine native hostile actor, no forced damage"):state.set_manual_pause(false);return
	var before:float=state.factions[0].resources.food
	var first:int=herd.events.size()
	state.set_manual_pause(false)
	var danger:Array=[]
	for i in 1200:
		await physics_frame
		danger=herd.events.slice(first).filter(func(e):return e.kind=="capture_cancelled_danger")
		if not danger.is_empty() or herd.events.slice(first).any(func(e):return e.kind=="native_tame"):break
	_check(danger.size()==1 and not herd.events.slice(first).any(func(e):return e.kind=="native_tame"),"Native danger branch cancels before any paid offer")
	_check(not is_instance_valid(herd.target) and (not is_instance_valid(chosen) or not chosen.has_meta("review_capture_target")),"Original wild reservation and handler released")
	if not danger.is_empty():_check(float(danger[0].food)>=before,"Cancellation event has no debit or refund")
	herd.capture_enabled=false
	await _capture_hunt(handler.global_position,"CAPTURE SAFE | Actual danger cancelled unspent approach","danger-cancel")
	_check(state.save_game(out.path_join("danger-cancel.save")),"Native actual danger cancellation save")
	cancellation_data.append({"danger":danger,"stock_before":before})
	# Staged aggressor withdrawal, not claimed combat victory.
	if is_instance_valid(enemy):enemy.queue_free()
	for i in 180:await physics_frame
	state.set_manual_pause(true)
	var other_at:=_dry_slot(pen.global_position,1.1,[9.0,11.0,14.0])
	var other:Node=state.world_node._spawn_animal("DEER",other_at) if other_at.is_finite() else null
	if not _check(is_instance_valid(other),"Actual second distinct wild fixture"):state.set_manual_pause(false);return
	herd.capture_enabled=true;herd._try_select()
	if not _check(is_instance_valid(herd.target),"Actual native approach selected prior to pen loss"):state.set_manual_pause(false);return
	var pending:Node=herd.target
	first=herd.events.size()
	# Explicit native destruction callback in isolated QA; not a fabricated combat hit.
	pen._destroy(5)
	state.set_manual_pause(false)
	for i in 120:
		await physics_frame
		if herd.events.slice(first).any(func(e):return e.kind=="capture_cancelled_pen"):break
	_check(herd.events.slice(first).any(func(e):return e.kind=="capture_cancelled_pen") and not herd.events.slice(first).any(func(e):return e.kind=="native_tame"),"Native destroyed pen cancels before offer")
	_check(not herd.capture_enabled and not is_instance_valid(herd.target) and (not is_instance_valid(pending) or not pending.has_meta("review_capture_target")),"Destroyed pen disables stale handler and reservation")
	_check(state.get_faction_buildings(0,"ANIMAL_PEN",true).is_empty(),"Native pen actually removed from constructed owner list")
	_check(state.save_game(),"Native cancellation terminal save")
	cancellation_data.append({"pen_loss":herd.events.slice(first)})
	observed.append(cancellation_data)
	await _capture_hunt(slot,"CAPTURE SAFE | Native destroyed pen, no stale reservation","pen-loss")

func _cold_mixed(raw:Dictionary)->void:
	if "--safe-release-preview" in OS.get_cmdline_user_args():
		var pens:Array=state.get_faction_buildings(0,"ANIMAL_PEN",true)
		if not _check(pens.size()==1,"Actual approved native mixed terminal pen for release-readiness preview"):return
		pen=pens[0];herd=HerdReview.new();herd.setup(state,hunt,pen)
		state.set_manual_pause(true)
		var before:Array=herd.herd_snapshot()
		var preview:Array=herd.release_review_preview()
		_check(preview.size()==before.size() and not preview.is_empty() and preview.all(func(item):return not item.can_release),"Actual native stock listed, unsupported release held for each ID")
		_check(preview.any(func(item):return item.eligible_before_identity_gate),"Some actual mature unbonded candidates identified without mutating")
		_check(herd.herd_snapshot()==before and is_equal_approx(cold_food,float(state.factions[0].resources.food)),"Read-only release preview preserves native herd and credited Food")
		observed.append({"release_preview":preview,"native_identity_gate":"wild save validation rejects owned livestock ID; no native release transition"})
		state.set_manual_pause(false)
		return
	_check(is_equal_approx(cold_food,float(raw.factions["0"].resources.food)),"Exact saved credited Food restored after cancellation")
	_check(not state.has_meta("earthroot_husbandry_review") and not state.wildlife_container.get_children().any(func(a):return a.has_meta("review_capture_target")),"No stale native capture coordinator or reservation on Continue")
	await _steps(120)
	_check(not state.has_meta("earthroot_husbandry_review"),"No replay of unpaid offer/double cost")
	observed.append({"native_food":cold_food,"actual_after":state.factions[0].resources.food})
