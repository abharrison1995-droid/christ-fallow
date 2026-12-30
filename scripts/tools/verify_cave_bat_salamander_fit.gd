extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func skin_hit(model: Node3D, start: Vector3, end: Vector3) -> bool:
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.skin == null:continue
		var baked := mesh.bake_mesh_from_current_skeleton_pose()
		if baked==null:continue
		var faces := baked.get_faces()
		var a := mesh.to_local(start)
		var b := mesh.to_local(end)
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2]) != null:return true
	return false
func run() -> void:
	var Foes = load("res://scripts/systems/opening_cavern_foes.gd")
	var failure_count := 0
	for animal in ["cave_salamander","giant_bat"]:
		var result := {}
		for mode in ["old","new"]:
			var path: String = ("res://assets/models/cave/wildlife/hollow_jaw_%s.glb" if mode=="old" else "res://assets/models/geometry62/hollow/hollow_jaw_%s.glb")%animal
			var model := (load(path) as PackedScene).instantiate() as Node3D
			root.add_child(model)
			Foes.fit_hind_markers(model)
			await process_frame
			await RenderingServer.frame_post_draw
			var player := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
			if player==null:player=model.find_child("BiteAnimation",true,false)
			var rig := model.find_child("Skeleton3D",true,false) as Skeleton3D
			var markers := model.find_children("HitZone_*","MeshInstance3D",true,false)
			var log := {}
			for clip in (["Idle","Crawl","Hit","Death"] if animal=="cave_salamander" else ["FlightLoop","Swoop","TorchRecoil","Hit"]):
				player.play(clip);player.advance(0)
				for fraction in [0.1,0.4,0.7]:
					player.seek(player.get_animation(clip).length*fraction,true);rig.force_update_all_bone_transforms()
					await RenderingServer.frame_post_draw
					for mark: MeshInstance3D in markers:
						(mark.get_parent() as BoneAttachment3D).on_skeleton_update()
						var at := mark.to_global(mark.get_aabb().get_center())
						for degree in [0.,25.,-25.]:
							var side := Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(degree))*2.0
							var key := "%s_%s_%s_%s"%[clip,fraction,(mark.get_parent() as BoneAttachment3D).bone_name,degree]
							log[key] = skin_hit(model,at+side,at-side)
			result[mode]=log
			model.queue_free();await process_frame
		var gained:=0
		var lost:=0
		var misses:=0
		for key in result.old:
			if result.old[key] and not result.new[key]:
				lost+=1;print("LOST ",animal," ",key)
			if not result.old[key] and result.new[key]:gained+=1
			if not result.new[key]:misses+=1
		print("SKIN_AUDIT ",animal," samples=",result.old.size()," newly_empty=",lost," newly_visible=",gained," total_new_misses=",misses)
		if result.old.is_empty() or result.old.size()!=result.new.size() or lost>0:failure_count+=1
	print("OPENING CAVE FIT ", "PASSED" if failure_count==0 else "FAILED", " (paired centreline samples)")
	quit(failure_count)
