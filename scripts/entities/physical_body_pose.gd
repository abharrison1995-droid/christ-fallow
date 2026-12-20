extends SkeletonModifier3D
## K1c physical body pose tap: writes the simulated Jolt physical pose onto the skeleton for
## rendering and bone attachments. Animated muscle targets are captured directly after
## AnimationPlayer advances in HumanUnitVisuals so physical output never feeds back into targets.

var body: Object


func _process_modification_with_delta(_delta: float) -> void:
	if body == null or not is_instance_valid(body) or not body.built:
		return
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	body.write_pose(skeleton)
	# The animation targets were captured before this modifier. Seat the
	# rendered wrists on the live fists or haft after applying the simulated chest.
	if body.chief != null and body.recovery == null:
		var rig: Node = body.unit._skinned_trial
		var solid: RefCounted = body.chief.held_drive()
		if is_instance_valid(rig) and rig.has_method("has_knife") and rig.has_knife() and is_instance_valid(GameState.player_controller):
			rig.finish_knife_return()
			rig.pose_solid_melee(GameState.player_controller._chieftain_combat)
		elif solid != null and solid.haft != null:
			body.unit._skinned_trial.pose_solid_melee(GameState.player_controller._chieftain_combat)
		elif solid != null:
			var inv := skeleton.global_transform.affine_inverse()
			for side in 2:
				if solid.fists[side] != null and solid.world_ready[side]:
					var pole: Vector3 = inv.basis * body.unit.global_basis * Vector3(0.75 if side else -0.75, -1, 0.12)
					body.unit._skinned_trial._pose_arm("R" if side else "L", inv * solid.world_grip[side], pole)
