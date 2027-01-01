extends "res://scripts/tools/verify_personal_party_review.gd"
## Review-only camera. Existing mounted QA snapshot, native character movement and saddle.
func _run()->void:
	if not Stroke.isolated_user_data():
		quit(1)
		return
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):path=arg.trim_prefix("--source-save=")
		if arg.begins_with("--out-dir="):_out=arg.trim_prefix("--out-dir=")
	if not path.contains("m2boar-pilot-") or not FileAccess.file_exists(path):
		quit(1)
		return
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if _check(_state.load_game(path),"Native mounted snapshot loaded"):
		await _exercise()
	_unmount()
	await process_frame
	if _checks<5:_failures+=1
	print("M2 CAPTURE ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise()->void:
	var boar:Node3D
	for a in _state.wildlife_container.get_children():
		if a.boar_saddle_fitted:
			boar=a
			break
	if not _check(is_instance_valid(boar) and is_instance_valid(boar._bonded_rider) and boar._bonded_rider._mounted,"Native fitted and mounted actors present"):return
	var rider:Node3D=boar._bonded_rider
	_leader=_state.commander(1)
	var cam:=Camera3D.new()
	_scene.add_child(cam)
	cam.fov=49.0
	cam.make_current()
	_state.hud_controller.hide()
	var start_at:Vector3=boar.global_position
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	for i in 3:
		await physics_frame
		_aim(cam,boar,Vector3(4.0,2.6,4.8))
	for i in 4:
		var offset:=Vector3(4.8,2.7,3.4).rotated(Vector3.UP,float(i)*PI/2.0)
		_aim(cam,boar,offset)
		await _shot("m2-rider-angle-%d"%i)
	# Native follow; move only the QA chief as a fixture to set an actual route.
	_place(_leader,start_at+Vector3.BACK*20.0)
	rider.squad_order=Data.SquadOrder.FOLLOW
	for i in 90:
		for j in 5:await physics_frame
		_aim(cam,boar,Vector3(5.0,2.6,4.3))
		await process_frame
		await RenderingServer.frame_post_draw
		var result:=root.get_texture().get_image().save_png(_out.path_join("rider-%04d.png"%i))
		if result!=OK:
			_check(false,"Frame capture failed")
			return
	_check(boar.global_position.distance_to(start_at)>2.0 and boar.rider_unit_id==rider.unit_id,"Native mounted movement during review capture")
	cam.queue_free()

func _aim(cam:Camera3D,boar:Node3D,offset:Vector3)->void:
	var at:Vector3=boar.global_position+Vector3.UP*1.45
	cam.global_position=at+offset
	cam.look_at(at)
