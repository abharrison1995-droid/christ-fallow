extends RefCounted
## Independent settlement. Each surviving lane owns one civilian and one trip.
## Only the site record saves these buildings, never the player's colony.
const Life = preload("res://scripts/systems/tainted_camp_life.gd")
const Progression = preload("res://scripts/core/progression_rules.gd")
const Perks = preload("res://scripts/core/perk_system.gd")
const PLAN := ["CAMPFIRE", "STORAGE_PIT", "FORAGER_LODGE"]
const SITES := [Vector3.ZERO, Vector3(-6, 0, -3), Vector3(6, 0, -3)]
const TRIP := 11.0
const NEUTRAL := -1
var pending := true
var completed := 0
var cycle := 0.0
var progress := 0.0
var stock := {"wood": 0, "stone": 0, "fiber": 0}
var residents := {}
var buildings: Array[Node3D] = []
var xp := 0.0
# Presentation-only review; not a second ration/food system.
var supper_arrivals: Dictionary = {}
var supper_targets: Dictionary = {}


static func count(mask: int) -> int:
	var total := 0
	for i in 6:
		total += (mask >> i) & 1
	return total


static func first_lane(mask: int) -> int:
	for i in 6:
		if mask & (1 << i):
			return i
	return -1


static func resident(parent: Node3D, lane: int) -> Node3D:
	var actor := Life.Rig.new()
	actor.name = "Resident%d" % (lane + 1)
	actor.set_meta("liberated_resident", true)
	actor.set_meta("resident_id", "first_liberation:%d" % lane)
	parent.add_child(actor)
	actor.setup_kit(MeshFactory, Color("7a9872"), Life.JOBS[lane][0], Life.JOBS[lane][1], GameData.Lineage.CRAG_BORN)
	return actor


func pack() -> Dictionary:
	return {"pending": pending, "completed": completed, "cycle": cycle, "progress": progress, "stock": stock.duplicate()}


func restore(data: Dictionary) -> void:
	pending = data.pending
	completed = data.completed
	cycle = data.cycle
	progress = data.progress
	stock = data.stock.duplicate()
	for i in completed:
		xp += float(Progression.FIRST_BUILDING_XP.get(PLAN[i], 18.0))


func _mount_people(camp) -> void:
	for lane in 6:
		if camp.living & (1 << lane):
			var actor := resident(camp.model, lane)
			residents[lane] = actor
			actor.global_position = GameState.valley_nav.ground(camp.point + Vector3.BACK.rotated(Vector3.UP, residents.size() - 1) * 2.7)
			actor.rotation.y = PI
			var tool := actor._skeleton.get_node_or_null("Weapon") as Node3D
			if tool != null:
				tool.hide()
			actor.update_action("RELAX_SIT", 0.0, 0.2, false)


func _build(camp, index: int, ready: bool) -> void:
	var building: Node3D = load("res://scripts/entities/building_entity.gd").new()
	building.set_meta("liberated_site", true)
	camp.model.add_child(building)
	building.setup(PLAN[index], NEUTRAL, camp.point + SITES[index], 0.0, ready)
	buildings.append(building)
	if not ready and progress > 0.0:
		building.advance_construction(progress)


func _needs() -> String:
	if completed < PLAN.size():
		var costs: Dictionary = GameData.BUILDINGS[PLAN[completed]].costs
		for key in costs:
			if stock[key] < costs[key]:
				return str(key)
	return ""


func _pay() -> void:
	var costs: Dictionary = GameData.BUILDINGS[PLAN[completed]].costs
	for key in costs:
		stock[key] -= int(costs[key])


func tick(camp, state, delta: float) -> void:
	var player: Node3D = state.get_faction_leader(0)
	var nearby := is_instance_valid(player) and player.global_position.distance_to(camp.point) <= Life.RANGE
	if residents.is_empty() and nearby:
		_mount_people(camp)
	if pending:
		if nearby and state.shrines._eligible_leader(state, player) and not state.is_pipeline_warmup_pending() \
				and not state.hud_controller.blocks_world_input() and not state.player_controller.is_build_mode:
			var story = state.opening_cavern().story
			if is_instance_valid(story):
				story.play_survivor(self, residents[first_lane(camp.living)], camp.marker)
		return
	while buildings.size() < completed:
		_build(camp, buildings.size(), true)
		camp.dress_home(state.valley_nav, buildings.size() - 1)
	var builders := count(camp.living)
	if completed < PLAN.size():
		var need := _needs()
		if progress > 0.0 or need.is_empty():
			if buildings.size() == completed:
				_build(camp, completed, false)
			var bp := buildings[completed]
			# Same 3.2 m work reach and lineage modifier as the colony builder.
			# Away from the site use the surviving headcount as an abstract crew.
			var at_work := builders
			if nearby:
				at_work = 0
				for civilian in residents.values():
					if civilian.global_position.distance_to(bp.global_position) <= 3.2:
						at_work += 1
			if at_work > 0:
				if progress == 0.0:
					_pay()
				var rate := float(GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN].gather_mult) * Perks.get_build_speed_mult({})
				bp.advance_construction(delta * at_work * rate)
				progress = bp.build_progress
			if bp.is_constructed:
				xp += float(Progression.FIRST_BUILDING_XP.get(PLAN[completed], 18.0))
				camp.dress_home(state.valley_nav, completed)
				completed += 1
				progress = 0.0
		else:
			cycle += delta
			if cycle >= TRIP:
				cycle = fmod(cycle, TRIP)
				for i in builders:
					need = _needs()
					if need.is_empty():
						cycle = 0.0
						break
					stock[need] += state.colony_simulation.gather_load(need)
	camp.marker.text = "Camp liberated · %d survived\n%s" % [builders, _status()]
	if nearby:
		if "--liberated-supper-review" in OS.get_cmdline_user_args() and completed == PLAN.size() and state.current_phase == GameData.SchedulePhase.DUSK_HEARTH:
			_supper(camp, state, delta)
		else:
			supper_arrivals.clear()
			supper_targets.clear()
			_work(camp, delta)
	elif not residents.is_empty():
		for actor in residents.values():
			camp.model.remove_child(actor)
			actor.queue_free()
		residents.clear()
		supper_arrivals.clear()
		supper_targets.clear()


func _status() -> String:
	if completed == PLAN.size():
		return "Rebuilt"
	var info: Dictionary = GameData.BUILDINGS[PLAN[completed]]
	if buildings.size() > completed:
		return "Building %s · %d%%" % [info.name, int(100.0 * progress / float(info.build_time))]
	return "Gathering for %s" % info.name


func _work(camp, delta: float) -> void:
	var index := 0
	for lane in residents:
		var actor: Node3D = residents[lane]
		var axis := Vector3.BACK.rotated(Vector3.UP, (index - (residents.size() - 1) * 0.5) * 0.48)
		index += 1
		var action := "RELAX_TALK"
		var target: Vector3 = camp.point + axis * 2.8
		var cargo := ""
		var building := buildings.size() > completed
		if building:
			target += SITES[completed]
			action = "WORK_BUILD"
		elif completed < PLAN.size():
			var key := _needs()
			var dist := 4.8 * minf(clampf(cycle / 3.0, 0, 1), clampf((TRIP - cycle) / 3.0, 0, 1))
			target += axis * dist
			if cycle >= TRIP - 3.0:
				cargo = "bundle" if key == "fiber" else key
				action = "CARRY_HEAVY"
			elif cycle < 3.0:
				action = "WALK"
			else:
				action = "WORK_CHOP" if key == "wood" else ("WORK_MINE" if key == "stone" else "WORK_FORAGE")
		var offset := (target - actor.global_position).slide(Vector3.UP)
		var walking := offset.length() > 0.18
		if walking and cargo.is_empty():
			action = "WALK"
		var facing := offset if walking else (-axis if building or completed == PLAN.size() else axis)
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-facing.x, -facing.z), 6.0 * delta)
		actor.global_position = GameState.valley_nav.ground(actor.global_position + offset.limit_length(2.8 * delta))
		actor.update_action(action, 1.6 if walking else 0.0, delta, false)
		var tool := actor._skeleton.get_node_or_null("Weapon") as Node3D
		if tool != null:
			tool.visible = cargo.is_empty() and action != "RELAX_TALK"
		Life.Carry.sync(actor, cargo, 1.0, not cargo.is_empty(), false)

# Use the actual rebuilt hearth, stable lanes and native animation kit.
# This is an ordinary visual dusk gathering in the neutral authored settlement;
# the native neutral record has no Food balance, so do not pay or credit anything.
func _supper(camp, state, delta:float)->void:
	if buildings.is_empty() or not is_instance_valid(buildings[0]) or not buildings[0].is_constructed:
		return
	var hearth:Vector3=buildings[0].global_position
	var sorted_lanes:Array=residents.keys()
	sorted_lanes.sort()
	var index:=0
	for lane in sorted_lanes:
		var actor:Node3D=residents[lane]
		var angle:=(index-(sorted_lanes.size()-1)*.5)*.74
		var target:Vector3=supper_targets.get(lane,Vector3.INF)
		index+=1
		if not target.is_finite():
			for radius in [3.2,3.5]:
				for shift in [0.0,.23,-.23,.46,-.46,.9,-.9]:
					var point:Vector3=state.valley_nav.ground(hearth+Vector3.BACK.rotated(Vector3.UP,angle+shift)*radius)
					if not point.is_finite() or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(point)):continue
					if supper_targets.values().any(func(p):return p.distance_to(point)<1.45):continue
					if not state.valley_nav.can_start_leg(actor.global_position,point):continue
					target=point;break
				if target.is_finite():break
			if target.is_finite():supper_targets[lane]=target
		if not target.is_finite():continue
		var offset:Vector3=(target-actor.global_position).slide(Vector3.UP)
		var walking:=offset.length()>.2
		var facing:Vector3=offset if walking else (hearth-actor.global_position).slide(Vector3.UP)
		actor.rotation.y=rotate_toward(actor.rotation.y,atan2(-facing.x,-facing.z),6.0*delta)
		if walking:
			var next:Vector3=state.valley_nav.ground(actor.global_position+offset.limit_length(2.2*delta))
			if next.is_finite() and state.valley_nav.can_start_leg(actor.global_position,target):actor.global_position=next
			else:supper_targets.erase(lane)
			actor.update_action("WALK",1.6,delta,false)
		else:
			var motion:="RELAX_EAT" if int(lane)%2==0 else "RELAX_TALK"
			actor.update_action(motion,0.0,delta,false)
			supper_arrivals[int(lane)]=motion
		var tool:=actor._skeleton.get_node_or_null("Weapon") as Node3D
		if tool!=null:tool.hide()
		Life.Carry.sync(actor,"",1.0,false,false)
