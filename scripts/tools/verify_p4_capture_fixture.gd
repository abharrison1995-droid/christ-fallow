extends "res://scripts/tools/verify_personal_party_review.gd"
const Harness=preload("res://scripts/tools/verify_harness.gd")
const Gear=preload("res://scripts/core/party_gear_review.gd")
const Orders=preload("res://scripts/core/personal_party_orders.gd")
var frame_index:=0
var labels:PackedStringArray=[]

func _run()->void:
	if not Harness.isolated_user_data():
		quit(1)
		return
	var source:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture-save="):
			source=arg.trim_prefix("--fixture-save=")
		elif arg.begins_with("--out-dir="):
			_out=arg.trim_prefix("--out-dir=")
	if source.is_empty() or not FileAccess.file_exists(source) or FileAccess.file_exists("user://christ_fallow_save.json") or _out.is_empty():
		quit(1)
		return
	var bytes:=FileAccess.get_file_as_bytes(source)
	var fp:=FileAccess.open("user://christ_fallow_save.json",FileAccess.WRITE)
	fp.store_buffer(bytes)
	fp.close()
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if not _check(_state.load_game(),"Actual isolated joint QA save loaded"):
		quit(1)
		return
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	_leader=_state.get_faction_leader(0)
	var room=_state.opening_cavern()
	var guide=room.story.companion
	var healer=room.follower_unit()
	if not _check(is_instance_valid(guide) and is_instance_valid(healer) and Party.members(_state).size()==2 and guide.get_equipped_weapon_id()=="STONE_SPEAR" and healer.get_equipped_armor_id()=="HIDE_TUNIC","Original equipped named party preserved"):
		quit(1)
		return
	_pc.set_first_person(false)
	_pc.target_cam_distance=8.0
	_pc.cam_pitch=40.0
	await _steps(24)
	var hud:Control=_state.hud_controller
	_check(hud._party_strip_btn.visible==Gear.enabled(),"Party strip follows P4 flag")
	await _record("P4 enabled - same equipped named save" if Gear.enabled() else "P4 disabled - same equipped named save",36)
	if Gear.enabled():
		_click(hud._party_strip_btn)
		await _steps(12)
		var drawer:Control=hud._drawer_views.get("PARTY")
		if not _check(is_instance_valid(drawer) and hud._active_tab=="PARTY","Actual party strip opens original named roster"):
			quit(1)
			return
		await _record("Live named roster - gear, profession, HP and home",48)
		_click(drawer._rows[healer.unit_id].action)
		await _steps(12)
		_check(hud._inspector_panel._inspected_unit==healer and hud._inspector_panel._party_gear_open,"Actual named Equipment tab / local depot permissions")
		await _record("Barrius - actual equipped slots, safe depot gate",48)
		hud._close_inspector()
		# QA starts both actors away from the hearth; subsequent return is normal pathing.
		var fire=_state.get_faction_buildings(0,"CAMPFIRE",true)[0]
		var home:Vector3=fire.global_position
		_place(_leader,home+Vector3.BACK*17)
		_place(guide,home+Vector3.BACK*14+Vector3.RIGHT*1.4)
		_place(healer,home+Vector3.BACK*15+Vector3.LEFT*1.4)
		_pc.cam_yaw=0.0
		await _steps(10)
		var start:Vector3=guide.global_position
		_check(Party.send_home(_state,guide),"Native Return to settlement issued")
		await _record("Kou-ugh returns to the actual hearth - native movement",60)
		_check(_flat(guide.global_position,start)>2.0,"Original guide physically moves after return order")
		for i in 800:
			await physics_frame
			if not Party.assigned(guide):
				break
		_check(not Party.assigned(guide),"Original guide arrives before duty ends")
		_place(_leader,guide.global_position+Vector3.RIGHT*2)
		_check(Party.invite(_state,guide),"Same equipped guide rejoins")
		await _record("Same native guide rejoins - no replacement",36)
	else:
		_check(not Gear.enabled() and guide.named_companion_key=="kou_ugh" and healer.named_companion_key=="barrius_of_ugh","P4-off rollback retains named equipment and identity")
	var csv:=FileAccess.open(_out.path_join("capture_labels.txt"),FileAccess.WRITE)
	csv.store_string("\n".join(labels))
	csv.close()
	_unmount()
	await process_frame
	print("P4 CAPTURE ",_checks," checks, ",_failures," failures, ",frame_index," frames")
	quit(int(_failures!=0 or frame_index<36))

func _record(label:String,count:int)->void:
	var start:=frame_index
	for i in count:
		for step in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		img.resize(1280,720,Image.INTERPOLATE_LANCZOS)
		if img.save_jpg(_out.path_join("frame_%06d.jpg"%frame_index),0.85)!=OK:
			_failures+=1
		frame_index+=1
	labels.append("%d\t%d\t%s"%[start,frame_index,label])
