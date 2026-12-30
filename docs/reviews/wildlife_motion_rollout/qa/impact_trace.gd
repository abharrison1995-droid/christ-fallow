extends "res://docs/reviews/wildlife_motion_rollout/qa/fit_boneframe.gd"
## Focused saiga stopped/turning arrow audit. Observe projectile's next
## segment from a preceding sibling in the projectile container; preserve
## game collision and damage authority. Record actual selected bone and
## independent skin ray on impact-time pose.
class ImpactProbe extends Node:
	var shot
	var animal
	var get_skin:Callable
	var found := {}
	func _physics_process(dt:float)->void:
		if not is_instance_valid(shot) or shot.is_queued_for_deletion() or not is_instance_valid(animal) or animal.is_dead or not found.is_empty():return
		var start:Vector3=shot.global_position
		var end:Vector3=start+(shot.velocity-Vector3.UP*shot.gravity*dt)*dt
		var hit:Dictionary=animal.projectile_contact(start,end)
		if hit.is_empty():return
		var surface:Node3D=animal._contact.model if animal._contact!=null and animal._contact.active else animal._animal_pivot
		var ray:Dictionary=get_skin.call(surface,start,end)
		var extended:Dictionary=get_skin.call(surface,start,end+(end-start).normalized()*0.45)
		found={"marker":str(hit.marker.name),"zone":hit.zone,"exact_segment_triangles":ray.hits,"extended_segment_triangles":extended.hits,"point":hit.point,"frame":Engine.get_physics_frames()}

func trial(key:String)->void:
	if not key.ends_with("saiga"):return
	for standoff in [1.75,0.85,0.65]:
		var a=spawn(key,station)
		var h:float=profiles[key].body_height_ref
		eye(a,h);await _frames(18)
		a._roam_target=station+Vector3.FORWARD*8;await _frames(19)
		a._roam_target=a.global_position;await _frames(10)
		var surface:Node3D=a._contact.model if flag else a._animal_pivot
		var marker:MeshInstance3D=surface.find_children("HitZone_Legs_FR*","MeshInstance3D",true,false)[0]
		var axis:Vector3=(-a.global_basis.x).rotated(Vector3.UP,deg_to_rad(24.0))
		var target:=marker.to_global(marker.get_aabb().get_center())
		if standoff<0.7:
			# Explicit visual-side probe. The original actor-space oblique
			# rays are retained above as observed crossing/occlusion cases.
			var body:Vector3=a.projectile_hit_center()
			axis=surface.global_basis.x.normalized()
			if axis.dot(target-body)<0:axis=-axis
		var side:Vector3=axis*float(standoff)
		var aim:Vector3=target+a.velocity*.05
		var launch_query:Dictionary=a.projectile_contact(target+side,target-side)
		var path:=skin_ray(surface,target+side,target-side)
		var hp:float=a.hp
		var probe:=ImpactProbe.new();probe.animal=a;probe.get_skin=Callable(self,"skin_ray");game.projectiles_container.add_child(probe)
		probe.shot=Shot.spawn(hero,0,aim+side,aim,9,35,"ARROW")
		var attached_marker: String=""
		for i in 40:
			await physics_frame
			eye(a,h)
			if a.hp<hp and a._embedded_projectiles!=null and not a._embedded_projectiles._visuals.is_empty():
				attached_marker=str(a._embedded_projectiles._visuals[0].get_parent().name)
				break
		print("IMPACT_AUDIT ",key," standoff=",standoff," aim=",launch_query.get("marker").name if not launch_query.is_empty() else "none"," launch_triangles=",path.hits," impact=",probe.found," attached=",attached_marker," HP=",hp-a.hp)
		_check(path.hits>0 and is_equal_approx(hp-a.hp,7.2),key+" actual aimed leg shot")
		_check(not probe.found.is_empty() and probe.found.marker==attached_marker and probe.found.zone==2,key+" shaft matches actual impact query")
		_check(not probe.found.is_empty() and probe.found.extended_segment_triangles>0,key+" impact-time visible skin on same forward ray")
		if standoff<0.7:_check(attached_marker=="HitZone_Legs_FR",key+" visible-side intended right fore attachment")
		else:print("OBLIQUE ",key," intended FR vs actual ",attached_marker," (held direction-specific aim, verified actual selection)")
		probe.queue_free();a.queue_free()
		await _frames(3)
