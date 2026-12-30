extends RefCounted

const EquipmentArt = preload("res://scripts/entities/equipment_art.gd")
## A bundle belongs to one session. Arena bouts borrow a fresh bundle.
const Data = preload("res://scripts/core/game_data.gd")
const CAPACITY := 4
const STONES := 12
const MAX_DROPS := 16
const REACH := 2.25

var spears := CAPACITY
var stones := STONES
var drops: Array[Node3D] = []
var rack: Node3D
var rack_id := ""
var _skeleton: Skeleton3D
var _cosmetic: Node3D


static func valid(raw: Variant) -> bool:
	if not raw is Dictionary:
		return false
	for key in ["spears", "stones"]:
		var n: Variant = raw.get(key)
		if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(n) or n != floor(n) or n < 0 or n > (CAPACITY if key == "spears" else STONES):
			return false
	var points: Variant = raw.get("fallen")
	if not points is Array or points.size() > MAX_DROPS:
		return false
	for point in points:
		if not point is Array or point.size() != 3:
			return false
		for value in point:
			if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value) or absf(value) > 100000.0:
				return false
	return true


func snapshot(projectiles: Node = null) -> Dictionary:
	var points := []
	for drop in drops:
		if is_instance_valid(drop):
			var p := drop.global_position
			points.append([p.x, p.y, p.z])
	# Flights do not resume after loading. A paid shaft remains at its launch site.
	if is_instance_valid(projectiles):
		for shot in projectiles.get_children():
			if shot.get("recovery") == self:
				var start: Vector3 = shot.launch_site
				points.append([start.x, start.y, start.z])
	# Restore in landing order so the next landing still evicts the oldest.
	if points.size() > MAX_DROPS:
		points = points.slice(-MAX_DROPS)
	return {"spears": spears, "stones": stones, "fallen": points}


func restore(state, raw: Dictionary) -> void:
	spears = int(raw.get("spears", CAPACITY))
	stones = int(raw.get("stones", STONES))
	for point in raw.get("fallen", []):
		_place(state, Vector3(point[0], point[1], point[2]))


func _remove(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()


func clear() -> void:
	for drop in drops:
		_remove(drop)
	drops.clear()
	_remove(rack)
	if is_instance_valid(_cosmetic):
		_cosmetic.show()


func suspend(hidden: bool) -> void:
	_remove(rack)
	rack = null
	_skeleton = null
	_cosmetic = null
	for drop in drops:
		if is_instance_valid(drop):
			drop.visible = not hidden


func sync_rack(leader, first_person: bool) -> void:
	var id: String = leader.get_equipped_weapon_id()
	var count := spears - 1 if id in Data.JAVELIN_THROW_WEAPONS else 0
	var rig = leader._skinned_trial
	if not is_instance_valid(rig) or not is_instance_valid(rig._skeleton):
		return
	if not is_instance_valid(_skeleton) or _skeleton != rig._skeleton:
		if is_instance_valid(_cosmetic):
			_cosmetic.show()
		_skeleton = rig._skeleton
		_cosmetic = null
		# The stock leader and javelineer kits carry a fixed bundle even at zero.
		if rig._class_key in ["LEADER", "JAVELINEER"]:
			_cosmetic = _skeleton.get_node_or_null("Back")
			if is_instance_valid(_cosmetic):
				_cosmetic.hide()
	if is_instance_valid(rack) and (id != rack_id or rack.get_parent() != _skeleton):
		_remove(rack)
		rack = null
	if count <= 0 or first_person:
		if is_instance_valid(rack):
			rack.hide()
		return
	if not is_instance_valid(rack):
		var bundle := Node3D.new()
		if not rig._mount_item(_skeleton, "Chest", "SpearReserve", bundle, Vector3(0.03, -0.10, 0.29), Basis(Vector3.BACK, -0.32)):
			bundle.free()
			return
		rack = bundle.get_parent()
		rack_id = id
		var model := EquipmentArt.scene(Data.javelin_model(id))
		for i in CAPACITY - 1:
			var shaft := model.instantiate() as Node3D
			shaft.position.x = (i - 1) * 0.06
			shaft.rotation.z = (1 - i) * 0.075
			bundle.add_child(shaft)
	rack.show()
	for i in CAPACITY - 1:
		rack.get_child(0).get_child(i).visible = i < count


func spend(leader, shot: Node3D, spear: bool) -> void:
	if spear:
		spears -= 1
		shot.recovery = self
		shot.launch_site = leader.global_position
		if spears == 0:
			leader.recalculate_stats(false, true)
	else:
		stones -= 1


func gather(leader, kind: String) -> void:
	if kind == "LOOSE_STONES":
		stones = mini(STONES, stones + 4)
	elif kind == "LOOSE_STICKS" and spears < CAPACITY:
		_add_spear(leader)


func _add_spear(leader) -> void:
	spears += 1
	if spears == 1:
		leader.recalculate_stats(false, true)


func land(state, pos: Vector3, direction: Vector3) -> void:
	if state.ammo != self or not is_instance_valid(state.world_node):
		return
	var cave: Node = state.interior_at(pos)
	if cave != null:
		pos -= direction.normalized() * 0.25
		var floor_hit: Dictionary = cave.rock_hit(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 24.0)
		pos = floor_hit.get("position", pos)
	else:
		var nav = state.get_overhaul_navigation()
		if nav != null:
			pos = nav.ground(pos)
	_place(state, pos)


func _place(state, pos: Vector3) -> void:
	if drops.size() >= MAX_DROPS:
		_remove(drops.pop_front())
	var drop := Node3D.new()
	drop.name = "FallenSpear"
	state.world_node.add_child(drop)
	drop.global_position = pos
	var model := EquipmentArt.scene(Data.javelin_model("STONE_SPEAR"))
	var shaft := model.instantiate() as Node3D
	drop.add_child(shaft)
	shaft.rotation.z = 2.72
	shaft.position.y = 0.78
	# A gold binding distinguishes a usable shaft from spent projectile scenery.
	var wrap := MeshInstance3D.new()
	var binding := CylinderMesh.new()
	binding.top_radius = 0.028
	binding.bottom_radius = 0.028
	binding.height = 0.17
	binding.radial_segments = 6
	binding.rings = 0
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color("#f6be54")
	hide.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	binding.material = hide
	wrap.mesh = binding
	shaft.add_child(wrap)
	wrap.position.y = -0.32
	drops.append(drop)


func nearest(state, leader, reach: float = REACH) -> Node3D:
	if spears >= CAPACITY or state.is_paused or state.campaign_finished or leader.is_out_of_commission():
		return null
	var best: Node3D
	var limit := reach * reach
	var here: Vector3 = leader.global_position
	for drop in drops:
		if not is_instance_valid(drop):
			continue
		var point := drop.global_position
		var distance := here.distance_squared_to(point)
		if distance > limit:
			continue
		var cave: Node = state.interior_at(here)
		if cave != null:
			if not cave.rock_hit(here + Vector3.UP, point + Vector3.UP * 0.45).is_empty():
				continue
		else:
			var nav = state.get_overhaul_navigation()
			if nav != null and not nav.can_traverse(here, point):
				continue
		best = drop
		limit = distance
	return best


func recover(leader, drop: Node3D) -> void:
	if spears < CAPACITY and drops.has(drop):
		drops.erase(drop)
		_remove(drop)
		_add_spear(leader)
