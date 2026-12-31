extends "res://docs/reviews/reedwater_visual_activation_31/verify_reedwater.gd"
## Read-only calibration of the visible replacement's existing semantic markers.
## Do not change marker sizes, bone mapping, attack timings, or damage.
## Select semantic parts with --probe=species:Head,Body,Legs_FL.
## Scores measure the actual posed visible mesh and unchanged contact shapes.
func probe_parts(key: String) -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--probe="):
			var entry := arg.trim_prefix("--probe=").split(":", false, 1)
			if entry.size() == 2 and entry[0] == key.get_file():
				return Array(entry[1].split(",", false))
	return []

func visual_trial(key: String, enabled: bool) -> void:
	var parts := probe_parts(key)
	if not enabled or parts.is_empty():
		return
	var h: float=profiles[key].body_height_ref
	var scores: Dictionary={}
	for phase in [["idle", 0, 0], ["walk", 19, 0], ["stop", 19, 10], ["walk", 13, 0], ["stop", 13, 7], ["walk", 25, 0], ["stop", 25, 13]]:
		var pose: String = phase[0]
		var a=spawn(key,station)
		_place(hero,nav.ground(station+Vector3.BACK*45.0))
		eye(a,h)
		await _frames(18)
		if pose!="idle":
			a._roam_target=station+Vector3.FORWARD*8
			await _frames(phase[1])
		if pose=="stop":
			a._roam_target=a.global_position
			await _frames(phase[2])
		var surface: Node3D=a._animal_pivot
		if not _check(surface.get_child(0).scene_file_path==Art.PILOT[key],key+" actual reviewed visual"):
			a.queue_free()
			continue
		var meshes:Array=[]
		var top := -INF
		for mesh:MeshInstance3D in surface.find_children("*","MeshInstance3D",true,false):
			if mesh.skin!=null and mesh.is_visible_in_tree():
				var points := mesh.bake_mesh_from_current_skeleton_pose().get_faces()
				meshes.append({"mesh":mesh,"points":points})
				for pt in points:
					top = maxf(top,mesh.to_global(pt).y)
		for part: String in parts:
			var marker:MeshInstance3D=marker_mesh(surface,part)
			if not _check(marker!=null,key+" "+part+" marker"):
				continue
			var original:=marker.position
			var center:=marker.get_aabb().get_center()
			var size:=marker.get_aabb().size
			print("MARKER ",key," ",pose," ",part," name=",marker.name," local=",original," aabb_center=",center," size=",size)
			var sign_x:float=-1.0 if part in ["Legs_HR","Legs_FR"] or (part not in ["Legs_FL","Legs_HL"] and pose=="stop") else 1.0
			var degrees:=0.0 if pose=="idle" else (-18.0 if pose=="walk" else 24.0)
			var axis:Vector3=(a.global_basis.x*sign_x).rotated(Vector3.UP,deg_to_rad(degrees))
			var i:=0
			for dx in [-.04,0.,.04]:
				for dy in [-.18,-.12,-.06,0.,.06,.12,.18]:
					for dz in [-.12,-.06,0.,.06,.12]:
						var offset:=Vector3(dx,dy,dz)*h
						var pos_id:=str(i);i+=1
						marker.position=original+offset
						var target:=marker.to_global(center)
						var side:=axis*1.75
						var query:Dictionary=a.projectile_contact(target+side,target-side)
						var want := 0 if part=="Head" else (1 if part=="Body" else 2)
						var good:bool=query.get("zone",-1)==want and query.get("marker",null)==marker and has_skin(meshes,target+side,target-side)
						if part=="Head":
							var above:=Vector3(target.x,top+0.05,target.z)
							good = good and a.projectile_contact(above+side,above-side).is_empty()
						if not scores.has(part+":"+pos_id):
							scores[part+":"+pos_id]={"name":str(marker.name),"offset":[offset.x,offset.y,offset.z],"score":0,"distance":offset.length()}
						if good:scores[part+":"+pos_id].score+=1
			marker.position=original
		a.queue_free()
		await _frames(3)
	for part: String in parts:
		var ranked:Array=[]
		for k in scores:
			if k.begins_with(part+":"):ranked.append(scores[k])
		ranked.sort_custom(func(x,y): return x.distance<y.distance if x.score==y.score else x.score>y.score)
		print("SEARCH ",key," ",part," ",JSON.stringify(ranked.slice(0,5)))
		if part == "Body":
			var raised: Array = ranked.filter(func(entry): return entry.score == 7 and entry.offset[1] > 0)
			print("SEARCH_RAISED ",key," ",JSON.stringify(raised.slice(0,5)))
		_check(not ranked.is_empty() and ranked[0].score==7,key+" "+part+" seven-pose visible calibration")

func has_skin(meshes:Array,start:Vector3,end:Vector3)->bool:
	for rec in meshes:
		var m:MeshInstance3D=rec.mesh
		var points:PackedVector3Array=rec.points
		var u:=m.to_local(start)
		var v:=m.to_local(end)
		for i in range(0,points.size(),3):
			if Geometry3D.segment_intersects_triangle(u,v,points[i],points[i+1],points[i+2])!=null:return true
	return false
