extends "res://docs/reviews/wildlife_motion_rollout/qa/marker_search.gd"
## Diagnostic only: grid candidates from live poses and preserved source
## projectile flight equation (35 m/s, gravity 16, fixed 60 Hz). No damage.
## Actual shot tests must separately confirm every selected fit.
const TARGETS := {"earthroot_highlands/plains_zebra":["Legs_HL","Legs_HR"],"splitstone_canyon/macrauchenia":["Head","Legs_FL"],"sunbough_forest/roe_deer":["Legs_FL"]}
const TARGETS_03 := {"splitstone_canyon/cave_hyena":["Legs_FL","Legs_FR","Legs_HL","Legs_HR"],"splitstone_canyon/golden_jackal":["Legs_HL","Legs_HR"],"sunbough_forest/amphicyon":["Legs_HL","Legs_HR"],"crown_peaks/cave_lion":["Legs_HL","Legs_HR"]}
const REFIT_03 := {"splitstone_canyon/cave_hyena":["Head"],"splitstone_canyon/golden_jackal":["Legs_FL"],"crown_peaks/cave_lion":["Legs_FR"]}
const DT:=1.0/60.0
func pose_meshes(surface:Node3D)->Array:
	var out:Array=[]
	for mesh:MeshInstance3D in surface.find_children("*","MeshInstance3D",true,false):
		if mesh.skin!=null and mesh.is_visible_in_tree():out.append({"mesh":mesh,"points":mesh.bake_mesh_from_current_skeleton_pose().get_faces()})
	return out

func trial(key:String)->void:
	var targets:Dictionary=(REFIT_03 if "--refit" in OS.get_cmdline_user_args() else TARGETS_03) if batch=="03" else TARGETS
	var requested:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--target="):
			var pair:=arg.trim_prefix("--target=").split(":",false,1)
			if pair.size()==2:requested[pair[0]]=pair[1].split(",",false)
	if not requested.is_empty():targets=requested
	if not targets.has(key):return
	var h:float=profiles[key].body_height_ref
	var rank:Dictionary={}
	for pose in ["idle","walk","stop"]:
		var a=spawn(key,station)
		eye(a,h);await _frames(18)
		if pose!="idle":
			a._roam_target=station+Vector3.FORWARD*8;await _frames(19)
		if pose=="stop":
			a._roam_target=a.global_position;await _frames(10)
		if not _check(a._contact!=null and a._contact.active,key+" active dynamic grid"):a.queue_free();continue
		var surface:Node3D=a._contact.model
		var meshes:=pose_meshes(surface)
		var candidates:Array=[]
		var originals:Dictionary={}
		for part in targets[key]:
			var marker:MeshInstance3D=marker_mesh(surface,str(part))
			if marker==null:continue
			var base:=marker.position;originals[marker]=base
			var center:=marker.get_aabb().get_center()
			var sign_x:float=-1.0 if part in ["Legs_HR","Legs_FR"] or (part not in ["Legs_FL","Legs_HL"] and pose=="stop") else 1.0
			var degrees:=0.0 if pose=="idle" else (-18.0 if pose=="walk" else 24.0)
			var axis:Vector3=(a.global_basis.x*sign_x).rotated(Vector3.UP,deg_to_rad(degrees))
			var side:Vector3=axis*1.75
			var top:float=skin_ray(surface,marker.global_position+side,marker.global_position-side).top
			var count:=0
			for dx in [-.04,0.,.04]:
				for dy in [-.18,-.12,-.06,0.,.06,.12,.18]:
					for dz in [-.09,-.045,0.,.045,.09]:
						var pos:=base+Vector3(dx,dy,dz)*h
						marker.position=pos
						var target:=marker.to_global(center)
						var uid:String=str(part)+":"+str(count);count+=1
						if not rank.has(uid):rank[uid]={"position":[pos.x,pos.y,pos.z],"score":0,"distance":pos.distance_to(base)}
						var expected_zone:=0 if part=="Head" else (1 if part=="Body" else 2)
						var hit:Dictionary=a.projectile_contact(target+side,target-side)
						if hit.get("marker",null)!=marker or not has_skin(meshes,target+side,target-side):continue
						var aim:Vector3=target+a.velocity*.05
						var miss:Vector3=aim;miss.y=top+.05+a.velocity.y*.05
						var diff:Vector3=-side
						var t:=maxf(Vector2(diff.x,diff.z).length()/35.,.05)
						var v:=diff/t+Vector3.UP*(.5*16.*t)
						var neg:Dictionary=a.projectile_contact(miss+side,miss-side) if part=="Head" else {}
						if not neg.is_empty():continue
						candidates.append({"id":uid,"marker":marker,"pos":pos,"start":aim+side,"v":v,"miss":miss+side,"mv":v,"head":part=="Head","zone":expected_zone,"done":false,"good":false,"miss_ok":true})
			marker.position=base
		# Snapshot after each actual game physics step. Each trial is a virtual
		# independent projectile; position/velocity mirror source code, no damage.
		for frame in 8:
			await physics_frame
			meshes=pose_meshes(surface)
			for row:Dictionary in candidates:
				var marker:MeshInstance3D=row.marker
				marker.position=row.pos
				if not row.done:
					var u:Vector3=row.start
					row.v-=Vector3.UP*16.*DT
					var v:Vector3=u+row.v*DT
					var hit:Dictionary=a.projectile_contact(u,v)
					if not hit.is_empty():
						row.done=true
						row.good=hit.get("marker",null)==marker and hit.zone==row.zone and has_skin(meshes,u,v+(v-u).normalized()*clampf(h*.5,.45,1.25))
					row.start=v
				if row.head and row.miss_ok:
					var u:Vector3=row.miss
					row.mv-=Vector3.UP*16.*DT
					var v:Vector3=u+row.mv*DT
					row.miss_ok=a.projectile_contact(u,v).is_empty()
					row.miss=v
				marker.position=originals[marker]
		for row:Dictionary in candidates:
			if row.done and row.good and row.miss_ok:rank[row.id].score+=1
		a.queue_free();await _frames(3)
	for part in targets[key]:
		var ranked:Array=[]
		for uid in rank:
			if uid.begins_with(part+":"):ranked.append(rank[uid])
		ranked.sort_custom(func(x,y):return x.distance<y.distance if x.score==y.score else x.score>y.score)
		print("SEARCH ",key," ",part," ",JSON.stringify(ranked.slice(0,5)))
		_check(not ranked.is_empty() and ranked[0].score==3,key+" "+part+" three-pose dynamic fit")
