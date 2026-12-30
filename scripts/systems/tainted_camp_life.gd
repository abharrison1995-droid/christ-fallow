extends RefCounted
## The seven pre-raid residents belong to this site only. The phase clock is
## sufficient to reconstruct each route, load and delivery after streaming.
const Rig = preload("res://scripts/entities/crag_born_trial.gd")
const Carry = preload("res://scripts/entities/carry_load.gd")
const Props = preload("res://scripts/systems/settlement_props.gd")
const Data = preload("res://scripts/core/game_data.gd")
const JOBS := [
	["cropped", "LUMBERJACK", "fuel_bay", "WORK_CHOP", "wood"],
	["braided", "FORAGER", "seed_hampers", "WORK_FORAGE_SQUAT", "food"],
	["broad", "STONEKNAPPER", "pounding_block", "WORK_MINE", "stone"],
	["twin_knots", "FORAGER", "fish_drying_rack", "WORK_FORAGE", "food"],
	["cropped", "BUILDER_CRAFTER", "coil_bench", "WORK_BUILD", "wood"],
	["braided", "FORAGER", "grinding_quern", "WORK_CRAFT", "bundle"],
]
const PERIOD := 18.0
const CYCLE := 72.0
const RANGE := 64.0
var clock := 0.0
var group: Node3D
var workers: Array[Node3D] = []
var chief: Node3D
var axes: Array[Vector3] = []
var stocks: Array[Node3D] = []


func _actor(index: int, variant: String, role: String) -> Node3D:
	var body := Rig.new()
	body.name = "PossessedChief" if index == JOBS.size() else "Worker%d" % (index + 1)
	group.add_child(body)
	var tint := Color("641e1a") if role == "LEADER" else Color("9e513a")
	body.setup_kit(MeshFactory, tint, variant, role, Data.Lineage.CRAG_BORN, "", false, "", "", "ochre_mask", "",
			"possessed_chief" if role == "LEADER" else "possessed")
	return body


func mount(camp, nav) -> void:
	group = Node3D.new()
	group.name = "Residents"
	camp.model.add_child(group)
	# Each lane has its own hearth-side drop and an outer task station.
	for i in JOBS.size():
		var job: Array = JOBS[i]
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / JOBS.size())
		axes.append(axis)
		var station: Vector3 = nav.ground(camp.point + axis * 7.1) - camp.point
		var prop := Props._instantiate_prop(group, job[2], station, 0.9)
		if is_instance_valid(prop):
			prop.rotation.y = atan2(-axis.x, -axis.z)
		if camp.sheltered or not (camp.living & (1 << i)):
			workers.append(null)
			stocks.append(null)
			continue
		workers.append(_actor(i, job[0], job[1]))
		var stack := Carry.build(job[4])
		group.add_child(stack)
		stack.position = nav.ground(camp.point + axis * 1.6) - camp.point + Vector3.UP * 0.22
		stocks.append(stack)
	chief = _actor(JOBS.size(), "broad", "LEADER")
	chief.scale = Vector3.ONE * 1.08
	var title := Label3D.new()
	title.name = "ChiefTitle"
	title.text = "Possessed chieftain"
	title.modulate = Color("ff986d")
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.position.y = 2.2
	title.visibility_range_end = 24
	title.outline_size = 10
	title.pixel_size = 0.004
	chief.add_child(title)
	_pose(camp, nav, 0.0)


func clear() -> void:
	if is_instance_valid(group):
		group.get_parent().remove_child(group)
		group.queue_free()
	group = null
	chief = null
	workers.clear()
	stocks.clear()
	axes.clear()


func tick(state, camp, delta: float) -> void:
	if state.shrines.active.get("id") == camp.ID:
		return
	clock = fposmod(clock + delta, CYCLE)
	var leader: Node3D = state.get_faction_leader(0)
	if not is_instance_valid(leader):
		return
	var distance := leader.global_position.distance_to(camp.point)
	if not is_instance_valid(group):
		if distance <= RANGE:
			mount(camp, state.valley_nav)
	elif distance > RANGE + 12.0:
		clear()
	else:
		_pose(camp, state.valley_nav, delta)


func preview(camp, nav, delta: float) -> void:
	# Only the cutaway's cast animates during the story pause.
	clock = fposmod(clock + delta, CYCLE)
	_pose(camp, nav, delta)


func _pose(camp, nav, delta: float) -> void:
	for i in workers.size():
		var worker := workers[i]
		if worker == null:
			continue
		var job: Array = JOBS[i]
		var t := fposmod(clock + i * 7.0, PERIOD)
		var outward := t < 2.4
		var working := t >= 2.4 and t < 8.0
		var loaded := t >= 8.0 and t < 11.0
		var action: String = "RELAX_TALK" if t < 14.0 else "IDLE"
		var radius := 2.65
		var speed := 0.0
		if outward:
			radius = lerpf(radius, 6.05, t / 2.4)
			action = "WALK"
			speed = 1.42
		elif working:
			radius = 6.05
			action = job[3]
		elif loaded:
			radius = lerpf(6.05, radius, (t - 8.0) / 3.0)
			action = "CARRY_HEAVY"
			speed = 1.13
		var axis := axes[i]
		worker.global_position = nav.ground(camp.point + axis * radius)
		var facing := axis if outward or working else -axis
		var yaw := atan2(-facing.x, -facing.z)
		worker.rotation.y = rotate_toward(worker.rotation.y, yaw, 6.0 * delta) if delta > 0 else yaw
		worker.update_action(action, speed, delta, false)
		Carry.sync(worker, job[4], 1.0, loaded, false)
		var tool := worker._skeleton.get_node_or_null("Weapon") as Node3D
		if tool != null:
			tool.visible = not loaded
		stocks[i].visible = t >= 11.0 or t < 2.4
	# The chief makes inspection rounds outside the stations, pausing to face in.
	var leg := clock / 6.0
	var walking := fmod(leg, 1.0) < 0.65
	var angle := (floorf(leg) + minf(fmod(leg, 1.0) / 0.65, 1.0)) * TAU / 12.0
	var radial := Vector3.RIGHT.rotated(Vector3.UP, angle)
	var toward := Vector3.UP.cross(radial) if walking else -radial
	chief.global_position = nav.ground(camp.point + radial * 8.6)
	var target := atan2(-toward.x, -toward.z)
	chief.rotation.y = rotate_toward(chief.rotation.y, target, 5.0 * delta) if delta > 0 else target
	chief.update_action("WALK" if walking else "IDLE", 1.15 if walking else 0.0, delta, false)
