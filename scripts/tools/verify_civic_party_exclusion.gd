extends "res://scripts/tools/verify_personal_party_review.gd"
const Civic=preload("res://scripts/tools/capital_ground_duties.gd")
const Guard=preload("res://scripts/tools/capital_guard_duty.gd")
const Eligibility=preload("res://scripts/tools/capital_civic_eligibility.gd")

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	if not _check(Eligibility.enabled() and _state.valley_nav.is_ready(),"Preview civic eligibility enabled"):return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var home:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0))
	_shoo_ferals(home)
	var fc:Node=_state.faction_controllers[0]
	var fire:Node3D=fc.spawn_building("CAMPFIRE",home)
	var hut:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(home+Vector3.LEFT*10))
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(home+Vector3.RIGHT*9))
	var tower:Node3D=fc.spawn_building("WATCHTOWER",_state.ground_for_overhaul(home+Vector3.BACK*14))
	tower.set_meta("capital_review_tier",1) # Isolated duty lease fixture, not new tower art fit.
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=home
	_place(_leader,home+Vector3.BACK*5)
	var a:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*5+Vector3.RIGHT*2),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	a.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.ARCHER)
	a.equipped_weapon_id="HUNTING_BOW"
	a.recalculate_stats(false)
	var b:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.RIGHT*6),Data.Lineage.CRAG_BORN,1,Data.Role.BUILDER_CRAFTER)
	await _steps(5)
	_check(Housing.assign_bed(_state,a),"Native resident owns real bed")
	var bed:Vector3=a.home_hut_pos
	var slot:int=a.bed_slot_index
	var duty:=Civic.new()
	duty.init(_state)
	var guard:=Guard.new()
	_check(Party.invite(_state,a) and a.is_ranged_weapon,"Native party ranger available")
	var lease_before:int=_state.activity_registry.active_lease_count()
	_check(not duty.assign(a,"COURT",[home],fire) and not duty.assign(a,"SHELTER",[home],hut) and not guard.assign(_state,a,tower),"Party first: both civic and guard reject, shelter cannot steal")
	_check(_state.activity_registry.active_lease_count()==lease_before and Party.assigned(a) and a.bed_slot_index==slot,"No new lease, original party and bed remain")
	_check(Party.send_home(_state,a),"Native return starts")
	for i in 900:
		await physics_frame
		if not Party.assigned(a):break
	if not _check(not Party.assigned(a),"Native return frees same ranger"):return
	_place(_leader,a.global_position+Vector3.RIGHT*2)
	_check(duty.assign(a,"COURT",[home],fire),"Ground duty succeeds after physical return")
	_check(not Party.invite(_state,a) and not guard.assign(_state,a,tower) and _state.activity_registry.holder_count("CAPITAL_REVIEW_COURT",fire)==1 and a.bed_slot_index==slot,"Reverse ground assignment blocks party and tower without stealing lease")
	duty.release(a)
	_check(guard.assign(_state,a,tower),"Tower preview can reserve released ranger")
	_check(not Party.invite(_state,a) and not duty.assign(a,"PATROL",[home],fire) and _state.activity_registry.holder_count("GUARD_POST",tower)==1,"Reverse guard lease blocks party and civic")
	guard.release()
	_check(not a.has_meta("capital_guard_duty") and not a.has_meta("capital_ground_duty") and a.bed_slot_index==slot and a.home_hut_pos==bed,"Release preserves household")
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	if not _check(fc.queue_craft("hide_wraps",bench) and int(Smith.order(_state).worker)==int(b.unit_id),"Native paid smith order reserved"):return
	var row:=Smith.order(_state)
	var before:Dictionary=_state.factions[0].resources.duplicate(true)
	_check(not duty.assign(b,"COOK",[home],fire) and not duty.assign(b,"SHELTER",[home],hut) and not Party.invite(_state,b),"Paid smith can't be double-booked during civic preview")
	_check(not b.has_meta("capital_ground_duty") and int(row.worker)==b.unit_id and _state.factions[0].resources==before,"Paid order and stock unchanged")
	_check(Smith.cancel(_state),"Native pre-pickup cancellation ends lease")
	b._carry_type="wood";b._carry_amount=2.0 # Explicit ordinary carry fixture, no credit invented.
	_check(not duty.assign(b,"COOK",[home],fire) and duty.assign(b,"SHELTER",[home],hut),"Ordinary load still permits emergency shelter but not new work")
	_check(b._carry_amount==2.0 and _state.activity_registry.holder_count("CAPITAL_REVIEW_SHELTER",hut)==1,"Emergency shelter retains ordinary load")
	duty.release(b)
	b._carry_amount=0.0;b._carry_type=""
	_check(_state.activity_registry.holder_count("CAPITAL_REVIEW_SHELTER",hut)==0,"Shelter release cleans its preview lease")
	_check(_state.save_game(),"Native resident/household save after release")
