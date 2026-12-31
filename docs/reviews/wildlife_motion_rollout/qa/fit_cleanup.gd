extends "res://docs/reviews/wildlife_motion_rollout/qa/fit_boneframe.gd"
## Isolated cleanup and capacity check: weak actual projectiles prevent early
## death while exercising the existing eight-visual cap on the two pilot rigs.
func trial(key: String) -> void:
	_place(hero,nav.ground(station+Vector3.BACK*45.0))
	var a=spawn(key,station)
	var h: float=profiles[key].body_height_ref
	eye(a,h)
	await _frames(18)
	for i in range(9):
		if not await _ready_to_shoot(a,h, key):
			a.queue_free()
			return
		var before:float=a.hp
		var aim:Vector3=a.projectile_hit_center()
		var side:Vector3=a.global_basis.x*1.75
		_check(a.projectile_contact(aim+side,aim-side).get("zone",-1)==1,key+" repeated body zone")
		var probe: ActualImpactProbe
		if "--cleanup-impact-proof" in OS.get_cmdline_user_args():
			probe=ActualImpactProbe.new()
			probe.animal=a
			probe.skin=Callable(self,"skin_ray")
			probe.reach=clampf(h*.5,.45,1.25)
			game.projectiles_container.add_child(probe)
		var shot = Shot.spawn(hero,0,aim+side,aim,1.0,35,"ARROW")
		if probe!=null:probe.shot=shot
		_check(shot!=null,key+" real weak shot "+str(i+1))
		var reacted:=false
		var attached:=true
		var observed:=0
		for tick in range(300):
			await physics_frame
			eye(a,h)
			if a.hp<before:
				reacted=reacted or a._hit_flash_timer>0.
				var e=a._embedded_projectiles
				var pilot:bool=flag and a._contact.active
				var rig:Skeleton3D=a._contact.rig if pilot else a._hit_zones._skeleton
				if e==null or e._visuals.size()!=mini(i+1,8):
					attached=false
				else:
					observed+=1
					for shaft in e._visuals:
						var parent:=shaft.get_parent() as BoneAttachment3D
						attached=attached and shaft.is_visible_in_tree() and parent!=null and parent.get_parent()==rig
				if tick>=39 and (not flag or pilot) and a._hit_flash_timer<=0.:
					break
		if probe!=null:
			var q:Dictionary=probe.contact
			print("CLEANUP_IMPACT ",key," shot=",i+1," HP=",before-a.hp," expected=",expected_arrow_damage(a,1.0,"Body")," actual=",str(q.marker.name) if not q.is_empty() else "none"," exact=",q.get("exact",0)," ahead=",q.get("ahead",0)," reacted=",reacted)
			probe.queue_free()
		_check(is_equal_approx(before-a.hp,expected_arrow_damage(a,1.0,"Body")) and reacted,key+" real weak damage")
		_check(attached and observed>=24 and (not flag or a._contact.active),key+" cap and all shafts on visible rig "+str(i+1))
		if a.is_dead:
			_check(false,key+" died before cap")
			return
	if not await _ready_to_shoot(a,h,key):return
	var kept: Array = a._embedded_projectiles._visuals.duplicate()
	var final_aim:Vector3=a.projectile_hit_center()
	var final_side:Vector3=a.global_basis.x*1.75
	var final_probe:ActualImpactProbe
	var final_hp:float=a.hp
	if "--cleanup-impact-proof" in OS.get_cmdline_user_args():
		final_probe=ActualImpactProbe.new()
		final_probe.animal=a
		final_probe.skin=Callable(self,"skin_ray")
		final_probe.reach=clampf(h*.5,.45,1.25)
		game.projectiles_container.add_child(final_probe)
	var final_shot = Shot.spawn(hero,0,final_aim+final_side,final_aim,a.hp*3.+50.,35,"ARROW")
	if final_probe!=null:final_probe.shot=final_shot
	_check(final_shot!=null,key+" real final shot")
	for j in 45:
		await physics_frame
		if not is_instance_valid(a) or a.is_dead:break
	if final_probe!=null:
		var q:Dictionary=final_probe.contact
		print("CLEANUP_IMPACT ",key," final HP_before=",final_hp," HP_after=",a.hp if is_instance_valid(a) else 0.0," actual=",str(q.marker.name) if not q.is_empty() and is_instance_valid(q.marker) else "none"," exact=",q.get("exact",0)," ahead=",q.get("ahead",0))
		final_probe.queue_free()
	_check(not is_instance_valid(a) or a.is_dead,key+" death")
	await _frames(3)
	var all_removed:=true
	for v in kept:
		if is_instance_valid(v) and v.is_inside_tree():all_removed=false
	_check(all_removed,key+" death removes all previous shafts")
	if is_instance_valid(a):
		_check(a._embedded_projectiles==null or a._embedded_projectiles._visuals.is_empty(),key+" death clears shafts")
		a.queue_free()
	await _frames(3)

func _ready_to_shoot(a,h:float,key:String)->bool:
	# Set the QA roam target for the next independent shot, never force the
	# actor's actual hit reaction or modify the runtime contact gate.
	a._roam_target=a.global_position
	a._roam_wait=10.
	for tick in 660:
		await physics_frame
		eye(a,h)
		if a.flees_when_hit and a._flee_timer <= 0.0:
			# Allow the complete original flight timer, then stop the test
			# roam lane at its endpoint rather than send the actor back.
			if a.global_position.distance_to(station)>12.0 and a._knockback_vel.length_squared()<=0.04:
				# Re-stage after natural flight finishes, preserving HP and shafts.
				_place_wild(a,nav.ground(station))
				a._roam_target=a.global_position
			a._roam_wait=10.0
		if a._hit_flash_timer<=0. and a._knockback_vel.length_squared()<=0.04 and a.velocity.length()<0.3 and (not flag or (a._contact!=null and a._contact.active)):
			return true
	_check(false,key+" actor failed to settle naturally")
	return false
