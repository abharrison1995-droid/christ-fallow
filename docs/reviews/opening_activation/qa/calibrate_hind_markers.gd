extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func median(xs: Array[float]) -> float:
	xs.sort()
	var n:=xs.size()
	return xs[n/2] if n % 2 else (xs[n/2-1]+xs[n/2])*0.5
func run() -> void:
	for animal in ["lion","hyena"]:
		var model := (load("res://assets/models/wildlife/review30/hollow_jaw_cave_%s.scn"%animal) as PackedScene).instantiate() as Node3D
		root.add_child(model)
		var rig := model.find_child("Skeleton3D",true,false) as Skeleton3D
		for side in ["L","R"]:
			var name: String = "Lower_Hind"+side
			var marker_bone := rig.find_bone("HitZone_Legs_Hind"+side)
			var xyz: Array=[[],[],[]]
			var pts: Array[Vector3]=[]
			for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				if mesh.skin==null:continue
				var bind := -1
				for i in mesh.skin.get_bind_count():
					if mesh.skin.get_bind_name(i)==name:bind=i
				if bind<0:continue
				var lower := rig.find_bone(name)
				var to_mark := rig.get_bone_global_rest(marker_bone).affine_inverse()*rig.get_bone_global_rest(lower)*mesh.skin.get_bind_pose(bind)
				for mi in mesh.mesh.get_surface_count():
					var arrays := mesh.mesh.surface_get_arrays(mi)
					var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
					var joints: PackedInt32Array=arrays[Mesh.ARRAY_BONES]
					var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
					var stride := joints.size()/vertices.size()
					for i in vertices.size():
						var w:=0.0
						for j in stride:
							if joints[i*stride+j]==bind:w+=weights[i*stride+j]
						if w>0.55:pts.append(to_mark*vertices[i])
			if pts.is_empty(): print("EMPTY ",animal," ",side);continue
			var xs: Array[float]=[];var ys: Array[float]=[];var zs: Array[float]=[]
			for pt in pts:xs.append(pt.x);ys.append(pt.y);zs.append(pt.z)
			var centre := Vector3(median(xs),median(ys),median(zs))
			print("CALIBRATE ",animal," ",side," n=",pts.size()," centre=",centre," boundsMin=",Vector3(xs.min(),ys.min(),zs.min())," boundsMax=",Vector3(xs.max(),ys.max(),zs.max()))
		model.queue_free();await process_frame
	quit()
