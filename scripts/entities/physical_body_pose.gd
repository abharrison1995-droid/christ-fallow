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
