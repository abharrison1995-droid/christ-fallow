extends "res://docs/reviews/wildlife_motion_rollout/qa/inspect.gd"
## QA only. Launch physical arrows, measure HP and follow the actual lodged shaft.
const QA_FARMING = preload("res://scripts/core/farming_rules.gd")
const DAMAGE := {"Head":11.25, "Body":9.0, "Legs_FL":7.2, "Legs_FR":7.2, "Legs_HL":7.2, "Legs_HR":7.2, "Miss":0.0}
var serial := 0
var impact_proof := "--impact-proof" in OS.get_cmdline_user_args()
# Optional QA-only observer, ordered before the actual shot as a sibling in
# the projectiles container. It reads the actual next segment at the
# current rendered pose; never changes projectile state or applies damage.
class ActualImpactProbe extends Node:
	var shot
	var animal
	var skin:Callable
	var reach:float
	var contact:Dictionary={}
	func _physics_process(dt:float)->void:
		if not is_instance_valid(shot) or shot.is_queued_for_deletion() or not is_instance_valid(animal) or animal.is_dead or not contact.is_empty():return
		var a:Vector3=shot.global_position
		var b:Vector3=a+(shot.velocity-Vector3.UP*shot.gravity*dt)*dt
		var q:Dictionary=animal.projectile_contact(a,b)
		if q.is_empty():return
		var surface:Node3D=animal._contact.model if animal._contact!=null and animal._contact.active else animal._animal_pivot
		var exact:Dictionary=skin.call(surface,a,b)
		var ahead:Dictionary=skin.call(surface,a,b+(b-a).normalized()*reach)
		contact={"marker":q.marker,"zone":q.zone,"exact":exact.hits,"ahead":ahead.hits,"frame":Engine.get_physics_frames()}



# Independent source-data expectation, not a call to the damage routine.
# Preserve the rig's actual marker names; canonical QA labels map only when
# the exact expected marker is absent. No runtime asset rename or alias.
func marker_mesh(surface:Node3D,part:String)->MeshInstance3D:
	var matches:=surface.find_children("HitZone_"+part+"*","MeshInstance3D",true,false)
	if matches.is_empty():
		var aliases:Dictionary={"Legs_FL":"Legs_Fore_L","Legs_FR":"Legs_Fore_R","Legs_HL":"Legs_Hind_L","Legs_HR":"Legs_Hind_R"}
		if aliases.has(part):matches=surface.find_children("HitZone_"+str(aliases[part])+"*","MeshInstance3D",true,false)
	return matches[0] as MeshInstance3D if not matches.is_empty() else null

func expected_arrow_damage(a,raw:float,part:String)->float:
	var amount:=raw
	if part=="Head":amount*=QA_FARMING.FRILL_HEAD_MULT if a.animal_type=="TRICERATOPS" else 1.25
	elif part.begins_with("Legs"):amount*=.8
	else:amount*=1.0-float(a._body_resistance.get(int(GameData.DamageType.STAB),0.0))
	# The QA hero is standing, not crouching; no ambush multiplier.
	if a.armor>0.0:amount=maxf(2.0,amount-a.armor*.45)
	return amount

func trial(key: String) -> void:
	# Keep incidental actor aggression separate from deliberate projectile trials.
	_place(hero,nav.ground(station+Vector3.BACK*45.0))
	for pose in ["idle", "walk", "stop"]:
		for part in DAMAGE:
			await fire(key, pose, part)


func fire(key: String, pose: String, part: String) -> void:
	var a = spawn(key,station)
	var h: float = profiles[key].body_height_ref
	eye(a,h)
	await _frames(18)
	if pose != "idle":
		a._roam_target = station + Vector3.FORWARD*8
		await _frames(19)
	if pose == "stop":
		a._roam_target = a.global_position
		await _frames(10)
	var sign_x := -1.0 if part in ["Legs_FR","Legs_HR"] or (part not in ["Legs_FL","Legs_HL"] and pose == "stop") else 1.0
	var degrees := 0.0 if pose == "idle" else (-18.0 if pose == "walk" else 24.0)
	var axis: Vector3 = (a.global_basis.x*sign_x).rotated(Vector3.UP,deg_to_rad(degrees))
	if not _check((a._contact != null and a._contact.active) if flag else a._contact==null, key+" correct mode"):
		a.queue_free()
		return
	var surface: Node3D = a._contact.model if flag else a._animal_pivot
	var label := "%s %s %s" % [key.get_file(),pose,part]
	var miss := part == "Miss"
	var zone := "Head" if miss else part
	var marker:=marker_mesh(surface,zone)
	if not _check(marker != null and surface.is_visible_in_tree() and (not flag or a._contact.active),label+" rig"):
		a.queue_free()
		return
	var bone: StringName = marker.get_parent().bone_name
	var intended_bone := bone
	var target := marker.to_global(marker.get_aabb().get_center())
	var side := axis * 1.75
	if miss:
		# A grazing line 5 cm above the highest visible vertex.
		target.y = skin_ray(surface,target+side,target-side).top+0.05
	var path := skin_ray(surface,target+side,target-side)
	var query: Dictionary = a.projectile_contact(target+side,target-side)
	var hp: float = a.hp
	var lead: Vector3 = a.velocity*0.05
	var aim := target + lead
	var filming := movie and pose=="idle" and part in ["Head","Legs_FL"]
	var expected: float = 0.0 if miss else expected_arrow_damage(a,9.0,part)
	var expected_zone := -1 if miss else (0 if part=="Head" else (1 if part=="Body" else 2))
	_check(query.get("zone",-1)==expected_zone,label+" correct region")
	var shaft: Node3D
	var local := Transform3D.IDENTITY
	var attached := true
	var recovered := false
	var reaction := false
	var observed := 0
	var local_error := 0.0
	var travel := 0.0
	var initial := Vector3.ZERO
	var damage_tick := -1
	var launched := false
	var recovery_tick := -1
	var attached_bone := ""
	var fit_marker: MeshInstance3D = marker
	var observed_impact: ActualImpactProbe
	var max_ticks := 360 if pose == "walk" and not miss else 40
	# Independent follow-up for a fast fleeing animal. Original 40-tick receipt remains unchanged.
	if pose == "stop" and ("--extended-recovery="+key) in OS.get_cmdline_user_args() and not miss: max_ticks = 360
	for tick in range(-8 if filming else 0,max_ticks):
		if tick == 0:
			if impact_proof:
				observed_impact = ActualImpactProbe.new()
				observed_impact.animal=a
				observed_impact.skin=Callable(self,"skin_ray")
				observed_impact.reach=clampf(h*.5,.45,1.25)
				game.projectiles_container.add_child(observed_impact)
			var shot = Shot.spawn(hero,0,aim+side,aim,9,35,"ARROW")
			launched = shot != null
			if observed_impact!=null:observed_impact.shot=shot
		await physics_frame
		eye(a,h)
		if a.hp < hp:
			if damage_tick == -1:
				damage_tick = tick
				if observed_impact!=null and not observed_impact.contact.is_empty():
					fit_marker = observed_impact.contact.marker
					bone = fit_marker.get_parent().bone_name
			var embedded = a._embedded_projectiles
			if embedded == null or embedded._visuals.size()!=1:
				attached = false
			else:
				if shaft == null:
					shaft = embedded._visuals[0]
					local = shaft.transform
					initial = shaft.global_position
				var parent := shaft.get_parent() as BoneAttachment3D
				if parent != null: attached_bone = str(parent.bone_name)
				var pilot: bool = flag and a._contact.active
				var rig: Skeleton3D = a._contact.rig if pilot else a._hit_zones._skeleton
				attached = attached and shaft.is_visible_in_tree() and parent != null and parent.bone_name==bone and parent.get_parent()==rig and shaft.transform.is_equal_approx(local)
				var current_matches := rig.find_children(str(fit_marker.name)+"*","MeshInstance3D",true,false)
				var current_marker := current_matches[0] as MeshInstance3D if not current_matches.is_empty() else null
				if current_marker == null:
					attached = false
					continue
				# Same anatomical bone-local point on both rigs. The candidate's
				# fitted marker defines the impact envelope; the legacy marker
				# remains unchanged and does not define the arrow surface.
				var bounds := fit_marker.get_aabb()
				var point := fit_marker.transform.affine_inverse() * shaft.position
				local_error = maxf(local_error,point.distance_to(point.clamp(bounds.position,bounds.end)))
				travel = maxf(travel,shaft.global_position.distance_to(initial))
				observed += 1
				# A hit can retain the fitted rig; verify its visible authored Hit
				# clip actually advances, not merely that the original rig is hidden.
				var fitted_hit: bool = pilot and a._contact.recovering and a._contact.model.is_visible_in_tree() \
					and a._contact.player.current_animation == &"Hit" and a._contact.player.current_animation_position > 0.0
				reaction = reaction or (a._hit_flash_timer > 0 and (not pilot or fitted_hit))
				if a._hit_flash_timer<=0 and (not flag or pilot):
					if not recovered: recovery_tick = tick
					recovered = true
		if filming:
			var focus: Vector3 = a.global_position + Vector3.UP*h*0.52
			cam.global_position = focus + Vector3(1.9,0.55,-1.25)*h
			cam.look_at(focus)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out_dir.path_join("fit-%04d.jpg"%serial),0.96)
			serial += 1
		if tick >= 39 and recovered:
			break
	print("RECOVERY ",label," first_tick=",recovery_tick," last_flash=",a._hit_flash_timer," knockback=",a._knockback_vel.length()," last_clip=",a._bite_player.current_animation," active=",a._contact.active if a._contact!=null else false)
	var predicted_marker := "none" if query.is_empty() else str(query.marker.name)
	print("BONE ",label," intended=",intended_bone," query=",predicted_marker," attached=",attached_bone)
	print("FIT ",label," degrees=",degrees," triangles=",path.hits," predicted=",query.get("zone",-1)," HP=",hp-a.hp," impact=",damage_tick," bound=",observed," travel=",travel," local_error=",local_error," attached=",attached," recovery=",recovered," observed_hit_reaction=",reaction)
	_check(launched and is_equal_approx(hp-a.hp,expected) and (damage_tick<0 if miss else damage_tick>=0),label+" arrow damage")
	_check((path.hits==0 and query.is_empty()) if miss else (path.hits>0 and not query.is_empty()),label+" visible triangle line")
	if miss:
		_check(a._embedded_projectiles==null,label+" no shaft")
	else:
		_check(attached and local_error<0.002 and reaction and recovered and observed>=24 and travel>0.01,label+" shaft follows visible bone")
	if observed_impact!=null:
		var result:Dictionary=observed_impact.contact
		print("IMPACT ",label," intended=",marker.name," actual=",str(result.marker.name) if not result.is_empty() else "none"," exact_triangles=",result.get("exact",0)," ahead_triangles=",result.get("ahead",0)," attached=",attached_bone)
		_check(result.is_empty() if miss else (not result.is_empty() and result.zone==expected_zone and result.ahead>0),label+" impact-time actual zone and skin ray")
		observed_impact.queue_free()
	a.queue_free()
	await _frames(3)


# Independent of hit boxes. A ray to an authored marker must intersect the
# rendered, deformed animal as well. Count real triangle crossings at launch.
func skin_ray(surface: Node3D, start: Vector3, end: Vector3) -> Dictionary:
	var top := -INF
	var hits := 0
	for mesh: MeshInstance3D in surface.find_children("*","MeshInstance3D",true,false):
		if mesh.skin == null or not mesh.is_visible_in_tree(): continue
		var posed := mesh.bake_mesh_from_current_skeleton_pose()
		var points := posed.get_faces()
		var local_start := mesh.to_local(start)
		var local_end := mesh.to_local(end)
		for i in range(0,points.size(),3):
			if Geometry3D.segment_intersects_triangle(local_start,local_end,points[i],points[i+1],points[i+2]) != null:
				hits += 1
			for j in 3:
				top = maxf(top,mesh.to_global(points[i+j]).y)
	return {"top":top,"hits":hits}
