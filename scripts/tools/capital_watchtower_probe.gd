extends RefCounted
## Actual native Ranger actor, actual hostile fixture, real stage and damage.
## Scene is an isolated debug city; no normal campaign calls this harness.
const Duty=preload("res://scripts/tools/capital_guard_duty.gd")
const Data=preload("res://scripts/core/game_data.gd")

static func _capture(scene:SceneTree,folder:String,i:int)->void:
	await RenderingServer.frame_post_draw
	scene.root.get_texture().get_image().save_jpg(folder.path_join("guard-%05d.jpg"%i),.86)

static func run(scene:SceneTree,state:Node,tower:Node3D,camera:Camera3D,folder:String)->Dictionary:
	var result:Dictionary={"checks":[],"events":[],"captures":0}
	var rangers:Array=state.get_faction_units(0,true).filter(func(u):return not u.is_leader and not u.is_child and u.role==Data.Role.WARRIOR)
	if rangers.is_empty():
		result.checks.append(["existing warrior",false])
		return result
	var unit:Node3D=rangers[0]
	unit.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.ARCHER)
	unit.equipped_weapon_id="HUNTING_BOW"
	unit.recalculate_stats(false)
	result.checks.append(["native ranger equipped",unit.is_ranged_weapon and unit.projectile_type=="ARROW"])
	var start:Vector3=state.ground_for_overhaul(tower.to_global(Vector3(0,0,6)))
	if not start.is_finite():
		result.checks.append(["dry initial fixture",false])
		return result
	unit.global_position=start
	state.spatial_index.update_unit(unit)
	if is_instance_valid(camera):
		camera.global_position=tower.to_global(Vector3(7,5,10))
		camera.look_at(tower.global_position+Vector3.UP*2.2)
	var d:=Duty.new()
	result.checks.append(["native guard lease",d.assign(state,unit,tower)])
	for i in 720:
		await scene.process_frame
		if i%3==0 and is_instance_valid(camera):
			await _capture(scene,folder,result.captures)
			result.captures+=1
		if d.phase==Duty.Phase.POST:break
	result.checks.append(["arrived via approach and climb not teleport",d.climb_started and d.phase==Duty.Phase.POST])
	if d.phase!=Duty.Phase.POST:
		d.release()
		result.events=d.trace
		return result
	var fid:=1
	state.set_diplomatic_state(0,fid,Data.DiplomaticState.AT_WAR)
	var hostile_pos:Vector3=state.ground_for_overhaul(tower.to_global(Vector3(-7,0,2.5)))
	var hostile:Node3D=state.faction_controllers[fid].spawn_colonist(hostile_pos,Data.Lineage.STALKER,0,Data.Role.WARRIOR)
	hostile.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.ARCHER)
	# Stationary hostile target for a repeatable impact demonstration. Test
	# actual incoming shot via native projectiles below; no live raid claim.
	hostile.set_physics_process(false)
	var hp_before:float=hostile.hp
	for i in 240:
		await scene.process_frame
		if i%3==0 and is_instance_valid(camera):
			await _capture(scene,folder,result.captures)
			result.captures+=1
		if d.fired>0 and hostile.hp<hp_before:break
	result.checks.append(["ranger native attack from occupied deck",d.fired>0])
	result.checks.append(["actual hostile hit from ranger",hostile.hp<hp_before])
	# Use native test projectile with exact matched trajectory to the lower
	# occupied deck body, then verify actual rendered structure intercept.
	var projectiles:Script=load("res://scripts/entities/projectile_3d.gd")
	var deck:Vector3=unit.global_position
	var lower:=deck+Vector3.UP*.45
	var side:Vector3=-tower.global_basis.x.normalized()
	# Ground-level aggressors can aim upwards into the substantial floor/rail
	# of each tier. Use actual terrain at the launch point, not a magically
	# deck-height origin; record this exact physical trajectory.
	var origin:Vector3=state.ground_for_overhaul(deck+side*5.0)+Vector3.UP*1.35
	result.cover_launch_origin=origin
	result.cover_target=lower
	var hits:int=int(tower.get_meta("capital_review_cover_hits",0))
	var unit_hp:float=unit.hp
	projectiles.spawn(hostile,fid,origin,lower,5.0,35.0,"ARROW",1,false)
	for i in 90:await scene.process_frame
	result.checks.append(["physical tower cover intercepted incoming arrow",int(tower.get_meta("capital_review_cover_hits",0))>hits and unit.hp>=unit_hp-.001])
	# A high trajectory must not grant blanket immunity; then a visibly
	# offset trajectory must not produce a phantom unit hit.
	hits=int(tower.get_meta("capital_review_cover_hits",0))
	unit_hp=unit.hp
	var exposed:=deck+Vector3.UP*1.30
	projectiles.spawn(hostile,fid,exposed+side*5.0+Vector3.UP*.20,exposed,5.0,35.0,"ARROW",1,false)
	for i in 90:await scene.process_frame
	result.checks.append(["uncovered upper body remains vulnerable",unit.hp<unit_hp-.001 and int(tower.get_meta("capital_review_cover_hits",0))==hits])
	unit_hp=unit.hp
	# After the exposed hit the native body can be displaced/ lifted by
	# knockback. Aim relative to its CURRENT aim point, not stale deck root.
	# 1.6m above is a clear miss even against the inherited 1.15m fallback sphere.
	var current_aim:Vector3=unit.projectile_aim_point()
	var miss:=current_aim+Vector3.UP*1.60
	result.miss_launch_height_above_current_aim=miss.y-current_aim.y
	projectiles.spawn(hostile,fid,miss+side*5.0+Vector3.UP*.20,miss,5.0,35.0,"ARROW",1,false)
	for i in 90:await scene.process_frame
	result.checks.append(["deliberate above-deck miss",unit.hp>=unit_hp-.001])
	# Retreat is a separate run. The same lease must be cleared only when
	# the occupant reaches ground after descending the marker path.
	d.request_retreat()
	for i in 600:
		await scene.process_frame
		if i%3==0 and is_instance_valid(camera):
			await _capture(scene,folder,result.captures)
			result.captures+=1
		if not d.active:break
	result.checks.append(["retreat via ladder and release",not d.active and d.exits==1 and not unit.has_meta("capital_guard_duty")])
	result.events.append_array(d.trace)
	result.rung_pose={"samples":d.rung_samples,"close_hand_samples":d.close_rung_samples,"max_hand_error":d.max_hand_rung_error,"max_foot_error":d.max_foot_rung_error,"unsupported_rig":d.pose_warning}
	if not d.active:
		d=Duty.new()
		result.checks.append(["second duty assignment",d.assign(state,unit,tower)])
		for i in 720:
			await scene.process_frame
			if d.phase==Duty.Phase.POST:break
		if d.phase==Duty.Phase.POST:
			tower.take_damage(tower.hp+1.0,fid)
			for i in 180:
				await scene.process_frame
				if i%2==0 and is_instance_valid(camera):
					await _capture(scene,folder,result.captures)
					result.captures+=1
				if not d.active:break
		result.checks.append(["occupied tower destruction and one damaging landing",tower.is_destroyed and not d.active and d.impact_count==1 and d.fall_damage>0.0])
		result.events.append_array(d.trace)
	if is_instance_valid(hostile):hostile.queue_free()
	result.cover_hits=int(tower.get_meta("capital_review_cover_hits",0))
	result.fall_damage=d.fall_damage
	if d.active:d.release()
	return result
