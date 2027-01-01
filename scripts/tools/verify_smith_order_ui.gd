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
		print("S2 SMITH UI PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))

func _button(drawer:Node,key:String)->Button:
	for widget in drawer.find_children("*","Button",true,false):
		if widget.get_meta("drawer_focus","")==key and widget.is_visible_in_tree():
			return widget
	return null

func _press(drawer:Node,key:String)->bool:
	var b:=_button(drawer,key)
	if not _check(b!=null and not b.disabled,"Actual bench button "+key):
		return false
	b.grab_focus()
	_key(KEY_ENTER)
	await _steps(2)
	return true

func _close_shot(camera:Camera3D,smith:Node3D,bench:Node3D,tag:String)->void:
	var center:Vector3=(smith.global_position+bench.global_position)*0.5+Vector3.UP*0.9
	camera.global_position=center+Vector3(-2.0,1.7,4.1)
	camera.look_at(center)
	await _shot(tag)

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.valley_nav.is_ready(),"Native navigation ready"):
		return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:
			_state.faction_controllers[key].set_process(false)
	var fc:Node=_state.faction_controllers[0]
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	_shoo_ferals(center)
	fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	_pc.set_first_person(false)
	var smith:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.BUILDER_CRAFTER)
	await _steps(4)
	_key(KEY_E)
	await _steps(3)
	var drawer:Control=_state.hud_controller._drawer_views.get("COLONY")
	if not _check(is_instance_valid(drawer) and drawer._section=="Crafting" and drawer._weapon_bench==bench,"E opens actual weapon bench"):
		return
	if not await _press(drawer,"family:Gear"):
		return
	if not await _press(drawer,"recipe:hide_wraps"):
		return
	var craft:=_button(drawer,"craft:hide_wraps")
	if not _check(craft!=null and craft.text=="COMMISSION SMITH" and not craft.disabled,"Commission action replaces manual craft in settled camp"):
		return
	var starting:int=int(_state.factions[0].stockpile.get("hide_wraps",0))
	var before:float=_stock("hide")
	await _shot("01-smith-commission")
	if not await _press(drawer,"craft:hide_wraps"):
		return
	var row:=Smith.order(_state)
	if not _check(not row.is_empty() and _stock("hide")==before-2 and int(_state.factions[0].stockpile.get("hide_wraps",0))==starting,"Native UI pays one order without instant stock"):
		return
	craft=_button(drawer,"craft:hide_wraps")
	_check(craft!=null and craft.disabled and craft.text=="ORDER RESERVED","Pending action cannot submit a duplicate")
	await _shot("02-smith-reserved")
	# Leave the drawer while the real NPC works. A camera only changes the view.
	_key(KEY_ESCAPE)
	await _steps(2)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var saw_work:=false
	var saw_carry:=false
	for i in 1800:
		await physics_frame
		if row.phase=="working" and not saw_work and row.work>0.6:
			saw_work=true
			_check(_state.world_node.has_node(Smith.WORK_SURFACE),"Low work surface is present while smith works")
			await _close_shot(camera,smith,bench,"03-smith-working-close")
		if row.phase=="carrying" and not saw_carry and smith.has_node("CarryLoad"):
			saw_carry=true
			camera.global_position=smith.global_position+Vector3(3,2.2,4)
			camera.look_at(smith.global_position+Vector3.UP)
			await _shot("04-smith-carrying-close")
		if row.phase=="delivered":
			break
	_check(saw_work and saw_carry,"Actual rendered work and bundle delivery captured")
	root.remove_child(camera)
	camera.queue_free()
	_check(row.phase=="delivered" and int(_state.factions[0].stockpile.get("hide_wraps",0))==starting+1,"Commission via UI delivers one item")
	await _steps(15)
	_check(not _state.world_node.has_node(Smith.WORK_SURFACE),"Work surface removed after delivery")
