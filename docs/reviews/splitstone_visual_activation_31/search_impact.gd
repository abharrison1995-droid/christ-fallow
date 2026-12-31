extends "res://docs/reviews/splitstone_visual_activation_31/verify.gd"
## Diagnostic only. Probe translations on disposable, actually mounted rigs
## using real arrows and the impact observer. The full verifier remains the gate.

func parts_for(key: String) -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--probe="):
			var entry := arg.trim_prefix("--probe=").split(":", false, 1)
			if entry.size() == 2 and entry[0] == key.get_file(): return Array(entry[1].split(",", false))
	return []

func visual_trial(key: String, enabled: bool) -> void:
	if not enabled: return
	for part: String in parts_for(key):
		var h: float = profiles[key].body_height_ref
		var offsets: Array[Vector3] = [Vector3.ZERO]
		for size in [0.03, 0.06, 0.10]:
			for direction in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
				offsets.append(direction * size * h)
		if "--diagonal" in OS.get_cmdline_user_args():
			for size in [0.03, 0.06]:
				for x in [-1, 0, 1]:
					for y in [-1, 0, 1]:
						for z in [-1, 0, 1]:
							var d := Vector3(x, y, z)
							if int(x != 0) + int(y != 0) + int(z != 0) >= 2:
								offsets.append(d.normalized() * size * h)
		var ranked: Array = []
		for offset: Vector3 in offsets:
			var score := 0
			var details: Array = []
			for pose in ["idle", "walk", "stop"]:
				var result: Dictionary = await measure_impact(key, part, pose, offset)
				if result.good: score += 1
				details.append(result)
			ranked.append({"offset": [offset.x, offset.y, offset.z], "score": score, "distance": offset.length(), "details": details})
		ranked.sort_custom(func(a, b): return a.distance < b.distance if a.score == b.score else a.score > b.score)
		print("IMPACT SEARCH ", key, " ", part, " ", JSON.stringify(ranked.slice(0, 7)))
		_check(ranked[0].score == 3, key + " " + part + " three-pose impact calibration")

func measure_impact(key: String, part: String, pose: String, offset: Vector3) -> Dictionary:
	_place(hero, nav.ground(station + Vector3.BACK * 45))
	var a = spawn(key, station)
	var marker: MeshInstance3D = marker_mesh(a._animal_pivot, part)
	if marker == null:
		a.queue_free()
		return {"good": false}
	marker.position += offset
	await _frames(18)
	if pose != "idle":
		a._roam_target = station + Vector3.FORWARD * 8
		await _frames(19)
	if pose == "stop":
		a._roam_target = a.global_position
		await _frames(10)
	var sign_x := -1.0 if part in ["Legs_FR", "Legs_HR"] or (part not in ["Legs_FL", "Legs_HL"] and pose == "stop") else 1.0
	var degrees := 0.0 if pose == "idle" else (-18.0 if pose == "walk" else 24.0)
	var side: Vector3 = (a.global_basis.x * sign_x).rotated(Vector3.UP, deg_to_rad(degrees)) * 1.75
	var target := marker.to_global(marker.get_aabb().get_center())
	var launch_skin: bool = skin_ray(a._animal_pivot, target + side, target - side).hits > 0
	var query: Dictionary = a.projectile_contact(target + side, target - side)
	var zone := 0 if part == "Head" else (1 if part == "Body" else 2)
	var predicted: bool = query.get("zone", -1) == zone and query.get("marker", null) == marker
	var hp: float = a.hp
	var aim: Vector3 = target + a.velocity * 0.05
	var probe := ActualImpactProbe.new()
	probe.animal = a
	probe.skin = Callable(self, "skin_ray")
	probe.reach = clampf(float(profiles[key].body_height_ref) * 0.5, 0.45, 1.25)
	game.projectiles_container.add_child(probe)
	var shot = Shot.spawn(hero, 0, aim + side, aim, 9, 35, "ARROW")
	probe.shot = shot
	for tick in 40:
		await physics_frame
		if not probe.contact.is_empty(): break
	var impact: Dictionary = probe.contact
	var good: bool = launch_skin and predicted and not impact.is_empty() and impact.get("zone", -1) == zone and impact.get("marker", null) == marker and impact.get("ahead", 0) > 0 and a.hp < hp
	var result := {"good": good, "launch_skin": launch_skin, "predicted": predicted, "ahead": impact.get("ahead", -1)}
	probe.queue_free()
	if is_instance_valid(shot): shot.queue_free()
	a.queue_free()
	await _frames(3)
	return result
