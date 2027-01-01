extends "res://scripts/tools/verify_q5a.gd"

const Smith = preload("res://scripts/core/smith_order_review.gd")

func _run() -> void:
	if not Stroke.isolated_user_data() or not Smith.enabled():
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
	if _failures==0:
		print("S2 SMITH ORDER PILOT PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))


func _exercise() -> void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.valley_nav.is_ready(),"Native navigation ready"):
		return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000.0
	for key in _state.faction_controllers:
		if int(key)!=0:
			_state.faction_controllers[key].set_process(false)
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000.0
	var fc:Node=_state.faction_controllers[0]
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	_shoo_ferals(center)
	var depot:Node3D=fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	_pc.set_first_person(false)
	var smith:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.BUILDER_CRAFTER)
	var other:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.LEFT*10),Data.Lineage.CRAG_BORN,1,Data.Role.BUILDER_CRAFTER)
	await _steps(10)
	_check(Smith.eligible(smith) and Smith.eligible(other),"Two actual eligible smith workers")
	var item:="hide_wraps"
	var starting:=int(_state.factions[0].stockpile.get(item,0))
	var before:Dictionary=_state.factions[0].resources.duplicate(true)
	_check(fc.queue_craft(item,bench),"Native commission accepts paid order")
	var row:=Smith.order(_state)
	if not _check(not row.is_empty() and int(row.worker)==int(smith.unit_id) and row.phase=="fetching","A single stable smith is reserved"):
		return
	_check(int(_state.factions[0].stockpile.get(item,0))==starting and _state.factions[0].craft_queue.is_empty(),"No instant gear or duplicate native pit queue")
	var paid:Dictionary=_state.factions[0].resources.duplicate(true)
	_check(not fc.queue_craft(item,bench) and _state.factions[0].resources==paid,"Second commission refused without debiting")
	_check(Smith.cancel(_state) and _state.factions[0].resources==before and not Smith.cancel(_state),"Pre-pickup cancellation returns payment once")
	_check(fc.queue_craft(item,bench) and int(Smith.order(_state).id)==2,"Replacement order has new stable identity")
	row=Smith.order(_state)
	var seen:={}
	var cargo_visible:=false
	var working_visible:=false
	var moved:=false
	var initial:Vector3=smith.global_position
	for i in 1800:
		await physics_frame
		if not seen.has(row.phase):
			seen[row.phase]=true
			print("SMITH PHASE ",row.phase," worker=",row.worker," at=",smith.global_position," work=",row.work)
		moved=moved or smith.global_position.distance_to(initial)>2.0
		if row.phase in ["to_bench","carrying"] and smith.has_node("CarryLoad"):
			cargo_visible=true
		if row.phase=="working" and smith._is_working_this_frame:
			if not working_visible:
				working_visible=true
				await _shot("01-smith-work")
		if row.phase=="delivered":
			break
	_check(moved and seen.has("to_bench") and seen.has("working") and seen.has("carrying"),"Native worker walks input-to-bench and output-to-depot")
	_check(cargo_visible and working_visible,"Native bundle prop and working animation state")
	_check(row.phase=="delivered" and int(_state.factions[0].stockpile.get(item,0))==starting+1,"Exact one finished item deposited")
	await _steps(30)
	_check(int(_state.factions[0].stockpile.get(item,0))==starting+1,"No duplicate stock after additional ticks")
	_check(_state.save_game(),"Native delivered order saves")
	# Next commission: save an actual in-transit result, then interrupt the carrier
	# by assigning a different job. No fixture increments stock or advances work.
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	await _steps(3)
	_check(fc.queue_craft(item,bench),"Second physical order commissioned after terminal completion")
	row=Smith.order(_state)
	var initial_carrier:Node3D=null
	for i in 1800:
		await physics_frame
		if row.phase=="carrying":
			initial_carrier=Smith._worker(_state,int(row.worker))
			break
	if not _check(initial_carrier!=null and row.phase=="carrying","Second actual result enters output transit"):
		return
	_check(int(_state.factions[0].stockpile.get(item,0))==starting+1,"In-transit item not available in stock")
	_check(_state.save_game("user://smith_in_transit.json"),"Save actual in-transit order receipt")
	var original_id:int=int(row.worker)
	initial_carrier.set_role_and_class(Data.Role.FORAGER)
	await _steps(15)
	_check(row.phase=="output_stranded" and int(row.worker)!=original_id and int(_state.factions[0].stockpile.get(item,0))==starting+1,"Role interruption strands original paid output without credit")
	_check(_state.world_node.has_node(Smith.PROP),"Recoverable output bundle exists in world")
	var recovered:=false
	for i in 1800:
		await physics_frame
		if row.phase=="carrying" and int(row.worker)!=original_id:
			recovered=true
		if row.phase=="delivered":
			break
	_check(recovered and row.phase=="delivered" and int(_state.factions[0].stockpile.get(item,0))==starting+2,"Replacement smith recovers and delivers the same result once")
	await _steps(15)
	_check(not _state.world_node.has_node(Smith.PROP) and int(_state.factions[0].stockpile.get(item,0))==starting+2,"Terminal cleanup removes stranded prop and cannot duplicate")
