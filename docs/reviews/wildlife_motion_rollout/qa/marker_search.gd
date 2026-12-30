extends "res://docs/reviews/wildlife_motion_rollout/qa/fit_boneframe.gd"
## Probe actual posed rendered triangles, not source rest vertices. For each
## selected marker grid point, count intended side rays that intersect skin and
## select same semantic volume. Run in disposable QA only; never edits assets.
func trial(key: String) -> void:
	var scores: Dictionary = {}
	var parts: Array[String] = ["Legs_HL","Legs_HR"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--marker-search="):
			parts.assign(arg.trim_prefix("--marker-search=").split(","))
		if arg.begins_with("--species=") and key != arg.trim_prefix("--species="):return
	var h:float=profiles[key].body_height_ref
	for pose in ["idle","walk","stop"]:
		var a=spawn(key,station)
		eye(a,h)
		await _frames(18)
		if pose!="idle":
			a._roam_target=station+Vector3.FORWARD*8
			await _frames(19)
		if pose=="stop":
			a._roam_target=a.global_position
			await _frames(10)
		if not _check(a._contact!=null and a._contact.active,key+" active calibration"):
			a.queue_free()
			continue
		var surface:Node3D=a._contact.model
		var meshes:Array=[]
		for mesh:MeshInstance3D in surface.find_children("*","MeshInstance3D",true,false):
			if mesh.skin!=null and mesh.is_visible_in_tree():
				meshes.append({"mesh":mesh,"points":mesh.bake_mesh_from_current_skeleton_pose().get_faces()})
		for part in parts:
			var marker: MeshInstance3D=surface.find_children("HitZone_"+part+"*","MeshInstance3D",true,false)[0]
			var original:=marker.position
			var center:=marker.get_aabb().get_center()
			print("MARKER ",key," ",pose," ",part," name=",marker.name," local=",original," aabb_center=",center," authored=",profiles[key].get("marker_centres",{}).get(str(marker.name),[]))
			var sign_x:float=-1.0 if part in ["Legs_HR","Legs_FR"] or (part not in ["Legs_FL","Legs_HL"] and pose=="stop") else 1.0
			var degrees:=0.0 if pose=="idle" else (-18.0 if pose=="walk" else 24.0)
			var axis:Vector3=(a.global_basis.x*sign_x).rotated(Vector3.UP,deg_to_rad(degrees))
			var values:Array=[]
			var i:=0
			# Keep near the measured weighted median; use physical scale to
			# search a tight set of local points on the visible thigh.
			for dx in [-.04,0.,.04]:
				for dy in [-.14,-.07,0.,.07,.14,.21]:
					for dz in [-.09,-.045,0.,.045,.09]:
						var pos:=original+Vector3(dx,dy,dz)*h
						var pos_id:=str(i);i+=1
						marker.position=pos
						var target:=marker.to_global(center)
						var side:=axis*1.75
						var query:Dictionary=a.projectile_contact(target+side,target-side)
						var target_zone := 0 if part=="Head" else (1 if part=="Body" else 2)
						var good:bool=query.get("zone",-1)==target_zone and query.get("marker",null)==marker and has_skin(meshes,target+side,target-side)
						if not scores.has(part+":"+pos_id):
							scores[part+":"+pos_id]={"position":[pos.x,pos.y,pos.z],"score":0,"distance":pos.distance_to(original)}
						if good:scores[part+":"+pos_id].score+=1
			marker.position=original
		a.queue_free()
		await _frames(3)
	for part in parts:
		var ranked:Array=[]
		for k in scores:
			if k.begins_with(part+":"):ranked.append(scores[k])
		ranked.sort_custom(func(x,y): return x.distance<y.distance if x.score==y.score else x.score>y.score)
		print("SEARCH ",key," ",part," ",JSON.stringify(ranked.slice(0,5)))
		_check(not ranked.is_empty() and ranked[0].score==3,key+" "+part+" three-pose visible calibration")

func has_skin(meshes:Array,start:Vector3,end:Vector3)->bool:
	for rec in meshes:
		var m:MeshInstance3D=rec.mesh
		var points:PackedVector3Array=rec.points
		var u:=m.to_local(start)
		var v:=m.to_local(end)
		for i in range(0,points.size(),3):
			if Geometry3D.segment_intersects_triangle(u,v,points[i],points[i+1],points[i+2])!=null:return true
	return false
