extends "res://scripts/tools/verify_opening_story.gd"
## Disposable real-opening fixture, actual swept arrows, not injected damage.
## Hold actor physics only to isolate aim; use actual scene hit markers and
## original actor damage/embedded-projectile ownership.
func _story() -> void:
	for i in 3:
		_press(KEY_ESCAPE)
		await _steps(6)
	var cavern: Node = state.opening_cavern()
	var hero := state.get_faction_leader(0) as CharacterBody3D
	if not _check(cavern.is_active() and not state.is_paused and hero != null, "Real opening campaign available for controlled shots"):
		return
	var Shot = load("res://scripts/entities/projectile_3d.gd")
	for key: String in ["waking_whelp","waking_gallery_a","waking_gallery_b"]:
		var actor := _foe(cavern,key)
		if not _check(actor!=null, key+" live actor"):
			continue
		actor.set_physics_process(false)
		var ap := actor.get("_bite_player") as AnimationPlayer
		ap.play(&"Idle");ap.advance(0.0)
		var rig := actor.get("cave_skeleton") as Skeleton3D
		rig.force_update_all_bone_transforms()
		for suffix in ["HindL","HindR"]:
			var marker: MeshInstance3D
			for m: MeshInstance3D in actor.get("_hit_zones")._markers:
				if str(m.name).ends_with(suffix):marker=m
			if not _check(marker!=null,key+" "+suffix+" actual marker"):
				continue
			(marker.get_parent() as BoneAttachment3D).on_skeleton_update()
			var aim := marker.to_global(marker.get_aabb().get_center())
			var dx := (aim-actor.global_position).dot(actor.global_basis.x)
			var axis := actor.global_basis.x*signf(dx)*1.15
			var hit: Dictionary = actor.projectile_contact(aim+axis,aim-axis)
			_check(hit.get("zone",-1)==2,key+" "+suffix+" selected leg hit region")
			var hp: float = actor.get("hp")
			var embedded: Variant=actor.get("_embedded_projectiles")
			var before: int = embedded._visuals.size() if embedded!=null else 0
			_check(Shot.spawn(hero,0,aim+axis,aim,1.0,35.0,"ARROW")!=null,key+" "+suffix+" actual arrow launched")
			for t in 18:
				await physics_frame
				if float(actor.get("hp"))<hp:break
			var delta: float = hp-float(actor.get("hp"))
			embedded=actor.get("_embedded_projectiles")
			_check(delta>0.0 and embedded!=null and embedded._visuals.size()==before+1,key+" "+suffix+" actual hit and attached shaft")
			print("HIND_PROJECTILE ",key," ",suffix," damage=",delta," zone=",hit.get("zone",-1))
