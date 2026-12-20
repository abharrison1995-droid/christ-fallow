extends RefCounted
## First-person spears, clubs, cleavers and knives. Track one rigid transform per
## weapon, then derive every attached palm from the same transform.
const Arms = preload("res://scripts/entities/first_person_arms.gd")
const Frames := ["STONE_SPEAR", "GREAT_SPEAR", "WOODEN_CLUB", "GLOOM_CLUB", "WAR_CLUB", "OBSIDIAN_CLEAVER", "FLINT_DIRK", "DEEP_SHIV"]
const TAKE_UP := 0.15
const RETURN := 0.28
const WALL_RETURN_RATE := 0.52

var spear := false
var long_spear := false
var slide := 0.0
var start_slide := 0.0
var spear_driver := 1
var wall_stop := false
var return_rate := 1.0
var heavy := false
var pair := false
var knife := false
var size := 1.0
var offset := 0.0
var spacing := 0.0
var model_point := Vector3.ZERO
var point := Vector3.ZERO
var ready: Array[Transform3D] = []
var palm: Array[Basis] = []
var current: Array[Transform3D] = []
var start: Array[Transform3D] = []
var active := [false, false]
var elapsed := [RETURN, RETURN]
var free_fist: ArrayMesh
var live_mounts: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var live_spacing := 0.0
var weights: Array[float] = [0.0, 0.0]


func _init(vm, spec: Dictionary) -> void:
	var frame: String = spec.frame
	var cleaver := frame == "OBSIDIAN_CLEAVER"
	heavy = frame == "WAR_CLUB" or cleaver
	pair = frame == "FLINT_DIRK"
	knife = pair or frame == "DEEP_SHIV"
	var right := Vector3(0.224, -0.157, -0.50)
	var axis := Vector3(0.015, 0.96, -0.26).normalized()
	size = spec.model_scale
	long_spear = frame == "GREAT_SPEAR"
	spear = long_spear or frame == "STONE_SPEAR"
	if spear:
		right = vm.SPEAR_READY if long_spear else Vector3(0.236, -0.164, -0.478)
		axis = Vector3(-0.55, 0.20, -0.81).normalized() if long_spear else Vector3(-0.46, 0.41, -0.82).normalized()
		spacing = 0.29 if long_spear else 0.176
		size *= 0.81 if long_spear else 0.73
		offset = -0.08 if long_spear else 0.074
		model_point = vm.GREAT_POINT if long_spear else vm.STONE_POINT
	elif heavy:
		right = Vector3(0.114, -0.113, -0.56)
		axis = Vector3(0.31, 0.79, -0.53).normalized() if cleaver else Vector3(0.30, 0.72, -0.62).normalized()
		size *= 0.74
		spacing = -minf(0.19, size * 0.27)
		offset = 0.076 - spacing - size * 0.32
		model_point = Vector3(-0.04, 0.96, 0.0)
	elif knife:
		right += Vector3(0.0, -0.028, -0.035)
		axis = Vector3(-0.055, 0.91, -0.41).normalized()
		size *= 0.75 if pair else 0.90
		offset = -0.035 if pair else -0.009
		model_point = Vector3(0.056, 0.59, 0) if pair else Vector3(0, 0.358, 0)
	else:
		size *= 0.86
		offset = -0.018
		model_point = Vector3(0.019, 0.61, 0) if frame == "WOODEN_CLUB" else Vector3(0, 0.639, 0)
	# The GLB grip is not always at the origin. The heavy rear palm sits
	# 76 mm from the butt, including on the shortest tier.
	point = model_point * size - Vector3.UP * offset
	for side in 2:
		var sign_x := 1.0 if side == 1 else -1.0
		var mirror := Vector3(sign_x if pair else 1.0, 1.0, 1.0)
		var y := axis * mirror
		var edge := Vector3.FORWARD.slide(y).normalized()
		var rest := Basis(edge, y, edge.cross(y))
		var pos := right * mirror
		if (heavy or spear) and side == 0:
			pos += y * spacing
		ready.append(Transform3D(rest, pos))
		var aim := Vector3(sign_x * 0.17, -0.24, 1.0)
		if heavy:
			aim = Vector3(0.345, -0.343, -0.235) - right if side == 1 else Vector3(-1, -0.79, 0.50)
		if spear:
			aim = Vector3(1.0, -0.55, 0.3) if side == 1 else Vector3(-1.0, -0.42, 0.38)
		var heel := aim.slide(y).normalized()
		# The thumb sits at -X in the right hand, +X in the left.
		var across := (y if spear else -y) * sign_x
		palm.append(rest.inverse() * Basis(across, heel.cross(across), heel))
		if side == 1 or pair:
			var gear: Node3D = vm._spear_mount if side == 1 else vm._offhand_mount
			var radius := float(vm.HANDLE_RADIUS.get(frame, 0.022))
			_fit_handle(gear, frame, minf(1.0, 0.0215 * vm._girth / (size * radius)))
	if not pair and not heavy and not long_spear and vm._built_offhand_id == "NONE":
		free_fist = Arms.hand(-1, false)
	current = ready.duplicate()
	start = ready.duplicate()


## Narrow only the wrapped handle on this local instance. Keep blade and
## head widths, surface order, materials and the shared imported mesh intact.
static func _fit_handle(gear: Node3D, frame: String, width: float) -> void:
	if width >= 1.0:
		return
	for child in gear.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if not mi.mesh is ArrayMesh:
			continue
		var mesh := ArrayMesh.new()
		var changed := false
		for i in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(i)
			var mat := mi.mesh.surface_get_material(i)
			var label := mat.resource_name.to_lower() if mat else ""
			if "wood" in label or "leather" in label or "straw" in label or (frame == "WOODEN_CLUB" and mi.name != "CarvedHead"):
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for k in vertices.size():
					vertices[k].x *= width
					vertices[k].z *= width
				arrays[Mesh.ARRAY_VERTEX] = vertices
				changed = true
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(i, mat)
		if changed:
			mi.mesh = mesh


func reset() -> void:
	weights.fill(0.0)
	wall_stop = false
	return_rate = 1.0
	slide = 0.0
	for side in 2:
		current[side] = ready[side]
		active[side] = false
		elapsed[side] = RETURN


func returning() -> bool:
	return (not active[0] and elapsed[0] < RETURN) or (not active[1] and elapsed[1] < RETURN)


func update(vm, solid, delta: float, right_idle: Vector3, left_idle: Vector3) -> void:
	var is_live: bool = solid != null and solid.any_active()
	if not pair and is_live and solid.haft != null and is_instance_valid(solid.haft.weapon) and solid.world_ready[solid.primary_side()]:
		_live_haft(vm, solid, solid.primary_side())
		return
	for side in 2:
		weights[side] = maxf(0.0, weights[side] - delta / RETURN)
	if spear:
		_update_spear(vm, solid, delta, right_idle, left_idle)
		return
	var support: bool = heavy and vm._built_offhand_id == "NONE"
	for side in 2:
		if side == 0 and not pair:
			continue
		if pair and is_live and solid.is_arm_active(side) and solid.world_ready[side] and solid.drive_for(side) != null:
			_live_haft(vm, solid, side)
			continue
		var driver := side
		if support and is_live:
			driver = solid.primary_side()
		var held: bool = is_live and solid.is_arm_active(driver)
		var goal := ready[side]
		goal.origin += right_idle if side == 1 else left_idle
		if held != active[side]:
			start[side] = current[side]
			elapsed[side] = 0.0
			active[side] = held
			if heavy:
				return_rate = WALL_RETURN_RATE if wall_stop and not held else 1.0
				wall_stop = false
		if heavy and held and solid.stroke_closed_rock[driver]:
			wall_stop = true
		var duration := TAKE_UP if held else RETURN
		elapsed[side] = minf(duration, elapsed[side] + delta * return_rate)
		if held and solid.world_ready[driver]:
			var tip: Vector3 = solid.fp_tip_local[driver]
			var shaft: Vector3 = tip - solid.fp_grip_local[driver]
			if shaft.length_squared() > 0.0001:
				var y := shaft.normalized()
				# The dominant forehand cuts inward. Mirror its edge on the
				# left. The physical landing test uses the same transverse axis.
				var edge := (Vector3.LEFT if side == 1 else Vector3.RIGHT).slide(y).normalized()
				goal.basis = Basis(edge, y, edge.cross(y))
				if heavy:
					# Keep the wrists on opposite sides of the haft as it
					# comes forward, with the cutting edge angled down.
					var heel := Vector3.RIGHT.slide(y).normalized()
					var rest_heel := palm[side].z
					goal.basis = Basis(heel.cross(y), y, heel) * Basis(rest_heel.cross(Vector3.UP), Vector3.UP, rest_heel).transposed()
				# Fold the wrist around the stopped head at very close range.
				# Reserve space for the second palm behind the leading hand.
				var span := goal.basis * point
				var limit := tip.z + 0.28 - spacing
				if span.z < limit:
					var across := Vector3(span.x, maxf(span.y, 0.07), 0).normalized()
					var z := minf(limit, span.length())
					var bent := across * sqrt(maxf(0.0, span.length_squared() - z * z)) + Vector3.BACK * z
					goal.basis = Basis(Quaternion(span.normalized(), bent.normalized())) * goal.basis
				goal.origin = tip - goal.basis * point
		var next := start[side].interpolate_with(goal, smoothstep(0.0, duration, elapsed[side]))
		if held:
			# A body stop can move the physical tip from full extension to
			# the near side of a shoulder in a single step. Limit travel at
			# both sockets, preserving the rigid handle between them.
			var previous := current[side]
			var travel := previous.origin.distance_to(next.origin)
			if support:
				var rear := Vector3.UP * spacing
				travel = maxf(travel, (previous * rear).distance_to(next * rear))
			if travel > 6.0 * delta:
				next = previous.interpolate_with(next, 6.0 * delta / travel)
		current[side] = next
		var pivot: Node3D = vm._right_pivot if side == 1 else vm._left_pivot
		var gear: Node3D = vm._spear_mount if side == 1 else vm._offhand_mount
		if gear.get_parent() != pivot:
			gear.reparent(pivot, false)
		pivot.transform = current[side]
		gear.transform = _mount(offset, side)
		_seat(pivot, side, vm._girth)
	if support:
		vm._left_pivot.transform = current[1].translated_local(Vector3.UP * lerpf(spacing, live_spacing, weights[1]))
		_seat(vm._left_pivot, 0, vm._girth)
	elif free_fist != null:
		var fist: MeshInstance3D = vm._left_pivot.get_meta("hand")
		fist.mesh = free_fist
		fist.rotation_degrees = Vector3(10, 0, -21)
		if not is_live or not solid.is_arm_active(0):
			vm._left_pivot.position = Vector3(-0.275, -0.222, -0.444) + left_idle
			vm._left_pivot.rotation_degrees = Vector3(24, -16, 12)


func _mount(depth: float, side := 1) -> Transform3D:
	var rest := Transform3D(Basis.IDENTITY * size, Vector3.DOWN * depth)
	return rest.interpolate_with(live_mounts[side], weights[side]) if weights[side] > 0.0 else rest


# Use the final camera transform, including head movement since the physics
# tick. Keep the wrap width while fitting the model point to the swept tip.
func _live_haft(vm, solid, side: int) -> void:
	var drive: RefCounted = solid.drive_for(side)
	var palm_side := side if pair else 1
	var grip: Vector3 = vm.to_local(solid.world_grip[side])
	var span: Vector3 = vm.to_local(solid.world_tip[side]) - grip
	var stance := ready[palm_side].basis
	var rotation := Basis(Quaternion(stance.y, span.normalized())) * stance
	if drive.blade:
		rotation = vm.global_basis.inverse() * drive.edge_basis
	current[palm_side] = Transform3D(rotation, grip)
	live_spacing = drive.spacing
	weights[palm_side] = 1.0
	# Some club heads sit off the handle axis. Turn about the palm so
	# aligning the head never translates the handle out of the fingers.
	var lateral := model_point.slide(Vector3.UP) * size
	var along := sqrt(maxf(0.0, span.length_squared() - lateral.length_squared())) + float(drive.slide)
	var model := Basis.from_scale(Vector3(size, (along + offset) / model_point.y, size))
	var turn := Basis(Quaternion((lateral + Vector3.UP * along).normalized(), Vector3.UP))
	live_mounts[palm_side] = Transform3D(turn * model, turn * Vector3.DOWN * (offset + float(drive.slide)))
	active[palm_side] = true
	if pair:
		var pivot: Node3D = vm._right_pivot if side == 1 else vm._left_pivot
		var gear: Node3D = vm._spear_mount if side == 1 else vm._offhand_mount
		pivot.transform = current[side]
		gear.transform = live_mounts[side]
		_seat(pivot, side, vm._girth)
		return
	spear_driver = side
	slide = 0.0
	wall_stop = wall_stop or solid.stroke_closed_rock[side]
	vm._paired_spear = spear and vm._built_offhand_id == "NONE" and (long_spear or solid.two_handed)
	_place_spear(vm)
	if not vm._paired_spear and vm._built_offhand_id == "NONE":
		if heavy or solid.two_handed:
			vm._left_pivot.transform = current[1].translated_local(Vector3.UP * live_spacing)
			_seat(vm._left_pivot, 0, vm._girth)
		elif free_fist != null:
			Arms.restore(vm._left_pivot)
			var fist: MeshInstance3D = vm._left_pivot.get_meta("hand")
			fist.mesh = free_fist
			fist.rotation_degrees = Vector3(10, 0, -21)


# Keep the same roll relative to the approved stance while aiming. Both
# palms ride one shaft, including when only one button is still depressed.
func _update_spear(vm, solid, delta: float, idle: Vector3, left_idle: Vector3) -> void:
	var free: bool = vm._built_offhand_id == "NONE"
	var held: bool = solid != null and solid.any_active() and (solid.is_arm_active(1) or (long_spear and free))
	var driver: int = solid.primary_side() if held and long_spear else 1
	if free and (long_spear or (held and solid.two_handed)):
		vm._paired_spear = true
	elif not free or (held and not solid.separating_grip and not solid.two_handed):
		vm._paired_spear = false
	if held != active[1] or driver != spear_driver:
		# A staggered release can switch the physical driver to the
		# opposite shoulder. Ease from the last shared hand positions.
		spear_driver = driver
		active[1] = held
		start[1] = current[1]
		start_slide = slide
		# Returning around a rock face can require a much wider arc than
		# a free recovery. Keep the slower pace until the hands settle.
		return_rate = WALL_RETURN_RATE if wall_stop and not held else 1.0
		elapsed[1] = 0.0
		wall_stop = false
	# The tip may bounce clear before button-up. Remember the physical
	# stop through this hold, including frames without a camera correction.
	if held and solid.stroke_closed_rock[driver]:
		wall_stop = true
	var duration := TAKE_UP if held else RETURN
	elapsed[1] = minf(duration, elapsed[1] + delta * return_rate)
	var weight := smoothstep(0.0, duration, elapsed[1])
	if held and solid.world_ready[driver]:
		var tip: Vector3 = solid.fp_tip_local[driver]
		var grip: Vector3 = solid.fp_grip_local[driver]
		# Raise the rear wrist as it tucks toward the camera on a draw.
		# Pivot about the point so the rendered hit stays on the motor.
		var tuck := smoothstep(0.0, 0.23, -float(solid.cur_depth[driver]))
		var bias := Vector3(-0.06, 0.025, 0).lerp(Vector3(-0.015, -0.085, 0), tuck)
		var direction := (tip - grip + bias).normalized()
		var stance := ready[1].basis
		var roll := Basis(Quaternion(stance.y, direction)) * stance
		var reach := point.y - float(solid.grip_slide) * 0.78
		# A stopped point can be closer than the visible length of shaft.
		# Move the grip forward on the wood to keep the wrist in view.
		if wall_stop and direction.z < -0.001:
			reach = clampf((tip.z + 0.40) / direction.z, spacing + 0.28, reach)
		var target := Transform3D(roll, tip - direction * reach)
		current[1] = start[1].interpolate_with(target, weight)
		slide = lerpf(start_slide, point.y - reach, weight)
		if wall_stop and weight < 1.0:
			# The palms are still taking up the shaft when the point stops.
			_align_spear(tip - current[1].origin)
	else:
		var rest := ready[1]
		rest.origin += idle
		current[1] = start[1].interpolate_with(rest, weight)
		slide = lerpf(start_slide, 0.0, weight)
	_place_spear(vm)
	if not vm._paired_spear and free_fist != null and (solid == null or not solid.is_arm_active(0)):
		Arms.restore(vm._left_pivot)
		var fist: MeshInstance3D = vm._left_pivot.get_meta("hand")
		fist.mesh = free_fist
		fist.rotation_degrees = Vector3(10, 0, -21)
		vm._left_pivot.position = Vector3(-0.275, -0.222, -0.444) + left_idle
		vm._left_pivot.rotation_degrees = Vector3(24, -16, 12)


## Remember the corrected grip so a change of driver or release starts
## from the visible pose. Both hands on a shared handle move together.
func shift_grip(vm, side: int, correction: Vector3) -> void:
	if spear:
		_align_spear(current[1].basis.y * (point.y - slide) + correction)
		wall_stop = true
		_place_spear(vm)
		return
	if heavy:
		wall_stop = true
	current[side].origin += correction
	var pivot: Node3D = vm._right_pivot if side == 1 else vm._left_pivot
	pivot.transform = current[side]
	_seat(pivot, side, vm._girth)
	if heavy and vm._built_offhand_id == "NONE":
		vm._left_pivot.transform = current[side].translated_local(Vector3.UP * spacing)
		_seat(vm._left_pivot, 0, vm._girth)


## Slide the shaft through the palms instead of pushing the rear wrist
## behind the camera. Keep space for the head beyond the front palm.
func _align_spear(span: Vector3) -> void:
	var length := span.length()
	var axis := current[1].basis.y
	var direction := span / length if length > 0.001 else axis
	current[1].basis = Basis(Quaternion(axis, direction)) * current[1].basis
	var reach := clampf(length, spacing + 0.28, point.y)
	slide = point.y - reach
	current[1].origin += span - direction * reach


func _place_spear(vm) -> void:
	var gear: Node3D = vm._spear_mount
	if gear.get_parent() != vm._right_pivot:
		gear.reparent(vm._right_pivot, false)
	vm._right_pivot.transform = current[1]
	gear.transform = _mount(offset + slide)
	_seat(vm._right_pivot, 1, vm._girth)
	if vm._paired_spear:
		var hand: MeshInstance3D = vm._left_pivot.get_meta("hand")
		hand.mesh = vm._fist_meshes[-2]
		vm._left_pivot.transform = current[1].translated_local(Vector3.UP * lerpf(spacing, live_spacing, weights[1]))
		_seat(vm._left_pivot, 0, vm._girth)


func _seat(pivot: Node3D, side: int, girth: float) -> void:
	var live_weight := weights[side if pair else 1]
	var rotation := pivot.basis * palm[side]
	var target := Vector3(0.31 if side == 1 else -0.31, -0.37, -0.20)
	if live_weight > 0.0:
		# A level club can sweep through the full field of view. Let
		# the wrist roll about the handle so the elbow stays below it.
		var heel := (target - pivot.position).slide(rotation.x)
		if heel.length_squared() > 0.0001:
			var roll := rotation.z.signed_angle_to(heel.normalized(), rotation.x)
			rotation = Basis(rotation.x, roll * live_weight) * rotation
	var wrist := pivot.position + rotation.z * (0.063 * girth)
	var toward := (target - wrist).normalized()
	var angle := rotation.z.angle_to(toward)
	var direction := rotation.z.slerp(toward, minf(1.0, deg_to_rad(48.0 if heavy else 24.0) / maxf(angle, 0.001)))
	if live_weight > 0.0:
		direction = direction.slerp(toward, live_weight)
	Arms.fit(pivot, pivot.position, rotation, direction, girth, true)
