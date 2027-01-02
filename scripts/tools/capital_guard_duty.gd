extends RefCounted
## Debug-only duty lease. Native walking and attack entry points, authored tower
## markers for vertical travel. No default faction, balance or AI modification.
const Data = preload("res://scripts/core/game_data.gd")
const Eligibility=preload("res://scripts/tools/capital_civic_eligibility.gd")
enum Phase {APPROACH,ACCESS,CLIMB,LANDING,POST,RETREAT,DOWN,EXIT_PAD,FALL,RELEASED}
var phase:=Phase.APPROACH
var unit:Node3D
var tower:Node3D
var state:Node
var elapsed:=0.0
var climb_started:=false
var fired:=0
var exits:=0
var impact_count:=0
var fall_damage:=0.0
var start:Vector3
var finish:Vector3
var falling_speed:=0.0
var last_stage:=0
var release_requested:=false
var access_pad:Vector3
var trace:Array=[]
var active:bool=true
var stowed_bow:Node3D
var rung_samples:=0
var close_rung_samples:=0
var max_hand_rung_error:=0.0
var max_foot_rung_error:=0.0
var pose_warning:bool=false

func assign(game:Node,u:Node3D,t:Node3D)->bool:
	if not is_instance_valid(u) or not is_instance_valid(t) or u.is_out_of_commission() or u.is_leader or u.is_child or not u.is_ranged_weapon:
		return false
	if t.building_type!="WATCHTOWER" or t.is_destroyed or not t.is_constructed or t.faction_id!=u.faction_id or not t.has_meta("capital_review_tier"):
		return false
	if t.has_meta("capital_guard_duty") or u.has_meta("capital_guard_duty"):
		return false
	if not Eligibility.refusal(game,u,"GUARD").is_empty():return false
	if game.activity_registry.reserve(u.unit_id,"GUARD_POST",t,3.0,1)<0:return false
	state=game
	unit=u
	tower=t
	tower.set_meta("capital_guard_duty",self)
	unit.set_meta("capital_guard_duty",self)
	if state.has_meta("capital_review_labels"):
		var label:=Label3D.new()
		label.name="CapitalReviewRanger"
		label.text="RANGER | APPROACH"
		label.position=Vector3(0,2.35,0)
		label.font_size=34
		label.outline_size=7
		label.pixel_size=.007
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color(1.0,.9,.65)
		unit.add_child(label)
	last_stage=t.damage_stage
	# Navigation deliberately clears the whole tower footprint. Use a legal
	# waiting pad beyond that exclusion, then a local ground walk to the ladder.
	access_pad=state.ground_for_overhaul(tower.to_global(Vector3(0,0,4.25)))
	if unit._overhaul_route!=null:unit._overhaul_route.cancel()
	_record("assigned")
	return true

func _record(event:String)->void:
	var label:Label3D=unit.get_node_or_null("CapitalReviewRanger")
	if is_instance_valid(label):label.text="RANGER | "+str(Phase.keys()[phase])
	trace.append({"event":event,"phase":Phase.keys()[phase],"position":unit.global_position,"physics_frame":Engine.get_physics_frames(),"hp":unit.hp})

func _marker(name:String)->Vector3:
	if not is_instance_valid(tower):return Vector3.INF
	var stage:Node3D=tower._get_active_stage_node()
	if is_instance_valid(stage):
		var marker:Node3D=stage.find_child(name+"*",true,false)
		if marker!=null:return marker.global_position
	return Vector3.INF

func request_retreat()->void:
	release_requested=true

func release()->void:
	if not active:return
	active=false
	_restore_bow()
	phase=Phase.RELEASED
	if is_instance_valid(unit):
		_record("lease released")
		unit.remove_meta("capital_guard_duty")
		var label:Node=unit.get_node_or_null("CapitalReviewRanger")
		if is_instance_valid(label):label.queue_free()
		state.activity_registry.release_unit(unit.unit_id)
	if is_instance_valid(tower):tower.remove_meta("capital_guard_duty")

func _begin(next:int,a:Vector3,b:Vector3)->void:
	phase=next
	elapsed=0.0
	start=a
	finish=b
	_record("transition "+str(Phase.keys()[next]))

## Called inside the existing NPC AI decision; real native steering/mover does the
## approach. No ground teleport. Return false and resume native AI on release.
func think(u:Node,dt:float)->bool:
	if not active or u!=unit:return false
	if unit.is_out_of_commission() or unit.is_dead or unit.is_wounded:
		release()
		return false
	if phase!=Phase.APPROACH:return false
	if release_requested or not is_instance_valid(tower) or tower.is_destroyed:
		release()
		return false
	if state.activity_registry.reserve(unit.unit_id,"GUARD_POST",tower,3.0,1)<0:
		release()
		return false
	var foot:=_marker("ClimbFoot")
	if not foot.is_finite():
		release()
		return false
	var target:Vector3=access_pad
	if CapitalDistance(unit.global_position,target)<.55:
		unit.velocity=Vector3.ZERO
		unit._face_point(tower.global_position)
		_begin(Phase.ACCESS,unit.global_position,state.ground_for_overhaul(_ladder_marker("ClimbFoot")))
	else:
		unit._steer_toward(target,unit.move_speed*.72,true)
	return true

static func CapitalDistance(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _stow_bow()->void:
	var rig:Node=unit.get("_skinned_trial")
	if not is_instance_valid(rig) or not rig.has_method("_pose_arm"):return
	var bow:Node3D=rig.get("_held_bow")
	var arrow:Node3D=rig.get("_held_arrow")
	if is_instance_valid(bow):
		if not is_instance_valid(stowed_bow):
			stowed_bow=bow.duplicate() as Node3D
			stowed_bow.name="CapitalReviewStowedBow"
			unit.add_child(stowed_bow)
		stowed_bow.visible=true
		stowed_bow.global_transform=Transform3D(unit.global_basis.orthonormalized()*Basis(Vector3.BACK,deg_to_rad(28.0)),unit.to_global(Vector3(.08,1.05,.27)))
		bow.hide()
	if is_instance_valid(arrow):arrow.hide()

func _restore_bow()->void:
	if is_instance_valid(stowed_bow):
		stowed_bow.queue_free()
		stowed_bow=null
	if not is_instance_valid(unit):return
	var rig:Node=unit.get("_skinned_trial")
	if not is_instance_valid(rig) or not rig.has_method("_pose_arm"):return
	var bow:Node3D=rig.get("_held_bow")
	var arrow:Node3D=rig.get("_held_arrow")
	if is_instance_valid(bow):bow.show()
	if is_instance_valid(arrow):arrow.show()

func _rung(local_y:float,x:float,offset:float,deck_y:float)->Vector3:
	# Approved intact tier meshes' rung centers were measured from their
	# Tower_SplitLog components: 9 / 11 / 13 rungs; each step approximately 0.266-0.279m.
	var count:=maxi(1,roundi(deck_y/.277)-1)
	var step:=deck_y/float(count+1)
	var q:=clampf(local_y/step,1.0,float(count))
	var f:=floorf(q)
	var at:=lerpf(f,minf(f+1.0,count),smoothstep(.58,1.0,q-f))*step
	return tower.to_global(Vector3(x,at,2.308-.55*(at/deck_y)+offset))

func _pose_leg(rig:Node,skel:Skeleton3D,side:String,target:Vector3,pole:Vector3)->int:
	var hip:=skel.find_bone("UpperLeg."+side)
	var knee:=skel.find_bone("LowerLeg."+side)
	var foot:=skel.find_bone("Foot."+side)
	if mini(hip,mini(knee,foot))<0:return -1
	var origin:=skel.get_bone_global_pose(hip).origin
	var upper:=skel.get_bone_pose_position(knee)
	var lower:=skel.get_bone_pose_position(foot)
	var a:=upper.length()
	var b:=lower.length()
	var axis:Vector3=(target-origin).normalized()
	var reach:=clampf(origin.distance_to(target),absf(a-b)+.002,a+b-.002)
	var bend:Vector3=pole.slide(axis).normalized()
	var along:float=(a*a-b*b+reach*reach)/(2.0*reach)
	var joint:Vector3=origin+axis*along+bend*sqrt(maxf(0.0,a*a-along*along))
	rig._point_carry_bone(hip,upper,joint-origin)
	skel.force_update_all_bone_transforms()
	rig._point_carry_bone(knee,lower,origin+axis*reach-joint)
	skel.force_update_all_bone_transforms()
	return foot

func _set_climb_pose(t:float)->void:
	var rig:Node=unit.get("_skinned_trial")
	if not is_instance_valid(rig):return
	rig._ensure_living_bones()
	if not rig.has_method("_pose_arm"):
		pose_warning=true
		return
	var skel:Skeleton3D=rig.get("_skeleton")
	if not is_instance_valid(skel):return
	_stow_bow()
	var deck_y:float=tower.to_local(_marker("ClimbTop")).y
	var feet_y:float=tower.to_local(unit.global_position).y
	var up:Vector3=(skel.global_basis.inverse()*Vector3.UP).normalized()
	var out:Vector3=(skel.global_basis.inverse()*tower.global_basis.z).normalized()
	var right:Vector3=(skel.global_basis.inverse()*tower.global_basis.x).normalized()
	rig._pose_bone("Chest",Vector3.RIGHT,10.0)
	skel.force_update_all_bone_transforms()
	for side in ["L","R"]:
		var sign_value:float=-1.0 if side=="L" else 1.0
		var shoulder:=skel.find_bone("UpperArm."+side)
		if shoulder<0:continue
		var shoulder_world:=skel.to_global(skel.get_bone_global_pose(shoulder).origin)
		var shoulder_h:float=tower.to_local(shoulder_world).y
		var hand_target:=_rung(shoulder_h+.10+sign_value*.14,.25*sign_value,.07,deck_y)
		# At the final dismount, hands release the highest rung and the body
		# follows the authored landing marker; avoid dragging arms downward.
		if shoulder_h<deck_y+.20:
			var wrist:int=rig._pose_arm(side,skel.to_local(hand_target),right*sign_value*.4-up)
			skel.force_update_all_bone_transforms()
			if wrist>=0:
				var error:=skel.to_global(skel.get_bone_global_pose(wrist).origin).distance_to(hand_target)
				max_hand_rung_error=maxf(max_hand_rung_error,error)
				rung_samples+=1
				if error<.13:close_rung_samples+=1
		else:
			rig._pose_bone("UpperArm."+side,Vector3.RIGHT,55.0)
			rig._pose_bone("LowerArm."+side,Vector3.RIGHT,38.0)
		var foot_target:=_rung(feet_y+.10-sign_value*.14,.14*sign_value,.16,deck_y)+Vector3.UP*.07
		if feet_y<deck_y-.12:
			var foot:int=_pose_leg(rig,skel,side,skel.to_local(foot_target),-out)
			if foot>=0:
				max_foot_rung_error=maxf(max_foot_rung_error,skel.to_global(skel.get_bone_global_pose(foot).origin).distance_to(foot_target))

func _set_fall_pose(dt:float)->void:
	var rig:Node=unit.get("_skinned_trial")
	if not is_instance_valid(rig):return
	rig._ensure_living_bones()
	_stow_bow()
	var brace:=smoothstep(0.0,.7,elapsed)
	rig._pose_bone("Chest",Vector3.RIGHT,-12.0+28.0*brace)
	rig._pose_bone("Spine",Vector3.RIGHT,18.0*brace)
	for side in ["L","R"]:
		var sign_value:float=-1.0 if side=="L" else 1.0
		rig._pose_bone("UpperArm."+side,Vector3.RIGHT,35.0,Vector3.FORWARD,45.0*sign_value)
		rig._pose_bone("LowerArm."+side,Vector3.RIGHT,52.0)
		rig._pose_bone("UpperLeg."+side,Vector3.RIGHT,32.0*brace)
		rig._pose_bone("LowerLeg."+side,Vector3.RIGHT,-45.0*brace)

func _ladder_marker(name:String)->Vector3:
	# The root stays outside the rungs so knees and wrists fit the ladder.
	return _marker(name)+tower.global_basis.z.normalized()*.28

## Called before any ground-mover step, after ordinary health/interruption and
## cooldown updates. Elevated motion is owned only by this opted-in review duty.
func elevated(u:Node,dt:float)->bool:
	if not active or u!=unit or phase==Phase.APPROACH:return false
	if unit.is_out_of_commission() or unit.is_dead or unit.is_wounded:
		release()
		return false
	if phase!=Phase.FALL and (not is_instance_valid(tower) or tower.is_destroyed):
		falling_speed=0.0
		start=unit.global_position
		var ground:Vector3=state.ground_for_overhaul(unit.global_position)
		var target:Vector3=ground
		if is_instance_valid(tower):
			target=state.ground_for_overhaul(tower.to_global(Vector3(0,0,2.8)))
		_begin(Phase.FALL,start,target)
		_record("occupied tower destroyed")
	elif phase in [Phase.ACCESS,Phase.CLIMB,Phase.LANDING,Phase.POST,Phase.RETREAT,Phase.DOWN,Phase.EXIT_PAD]:
		# Destruction invalidates the deck; a lesser stage change triggers
		# evacuation explicitly rather than snapping occupants to a lower deck.
		if tower.damage_stage!=last_stage:
			release_requested=true
			last_stage=tower.damage_stage
		if release_requested and phase==Phase.POST:
			_begin(Phase.RETREAT,unit.global_position,_ladder_marker("ClimbTop"))
	unit.velocity=Vector3.ZERO
	elapsed+=dt
	if phase in [Phase.ACCESS,Phase.CLIMB,Phase.LANDING,Phase.RETREAT,Phase.DOWN,Phase.EXIT_PAD]:
		var duration:=maxf(.12,start.distance_to(finish)/(1.15 if phase in [Phase.CLIMB,Phase.DOWN] else 1.8))
		var t:=clampf(elapsed/duration,0.0,1.0)
		unit.global_position=start.lerp(finish,t)
		if phase in [Phase.ACCESS,Phase.EXIT_PAD]:
			unit.global_position=state.ground_for_overhaul(unit.global_position)
			var toward:=finish-start
			toward.y=0.0
			unit.velocity=toward.normalized()*1.8
		unit._update_procedural_animation(dt)
		if phase in [Phase.CLIMB,Phase.DOWN]:_set_climb_pose(elapsed)
		elif phase in [Phase.ACCESS,Phase.LANDING,Phase.RETREAT,Phase.EXIT_PAD]:_stow_bow()
		if t>=1.0:
			match phase:
				Phase.ACCESS:
					climb_started=true
					_begin(Phase.CLIMB,unit.global_position,_ladder_marker("ClimbTop"))
				Phase.CLIMB:_begin(Phase.LANDING,unit.global_position,_marker("DeckCentre"))
				Phase.LANDING:
					phase=Phase.POST
					_restore_bow()
					_record("ranger at deck")
				Phase.RETREAT:_begin(Phase.DOWN,unit.global_position,state.ground_for_overhaul(_ladder_marker("ClimbFoot")))
				Phase.DOWN:_begin(Phase.EXIT_PAD,unit.global_position,access_pad)
				Phase.EXIT_PAD:
					exits+=1
					_record("evacuated via ladder")
					release()
	elif phase==Phase.POST:
		var target:Node=unit._find_nearest_enemy_unit(unit.attack_range)
		if is_instance_valid(target) and unit.is_ranged_weapon and not unit.is_staggered() and unit._attack_cd<=0.0 and state.is_hostile(unit.faction_id,target.faction_id):
			unit._face_point(target.global_position)
			# Use the same existing native ranged attack as any NPC; do not
			# spawn a second autonomous arrow from the structure.
			var combat:Script=load("res://scripts/entities/unit_combat_ai.gd")
			combat.execute_attack_on(unit,target)
			fired+=1
			_record("native ranged attack")
		unit._update_procedural_animation(dt)
	elif phase==Phase.FALL:
		falling_speed+=9.81*dt
		var pos:=unit.global_position
		pos.y-=falling_speed*dt
		pos.x=move_toward(pos.x,finish.x,dt*3.0)
		pos.z=move_toward(pos.z,finish.z,dt*3.0)
		if pos.y<=finish.y:
			unit.global_position=state.ground_for_overhaul(finish)
			var hp:float=unit.hp
			# Review-only hypothesis, existing unit damage authority/armor.
			unit.take_damage(maxf(3.0,(start.y-finish.y)*7.0),null,int(tower.get_meta("capital_collapse_attacker",-9)) if is_instance_valid(tower) else -9)
			fall_damage=hp-unit.hp
			impact_count+=1
			_record("collapse landing damage")
			release()
		else:
			unit.global_position=pos
			unit._update_procedural_animation(dt)
			_set_fall_pose(dt)
	if active and phase!=Phase.FALL and is_instance_valid(tower):
		state.activity_registry.reserve(unit.unit_id,"GUARD_POST",tower,3.0,1)
	state.spatial_index.update_unit(unit)
	return true
