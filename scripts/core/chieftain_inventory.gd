extends RefCounted
## Personal campaign stock. Resources keep fractional yields, equipment uses whole stockpile units.
const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const SLOTS := 24
const MAX_DROPS := 24
const STACK := 99.0
const REACH := 3.0
const HEAL := 8.0
const FIELD_CAP := 20.0
const DEPOT_TYPES := ["CAMPFIRE", "STORAGE_PIT", "FORAGER_LODGE"]

## The review flag is command-line only: legacy saves and unflagged play retain native behavior.
static func physical_review() -> bool:
	return "--physical-inventory-review" in OS.get_cmdline_user_args()


func field_mode(state, actor: Node) -> bool:
	return physical_review() and is_instance_valid(actor) and actor == state.commander(1) \
		and not state.is_custom_battle() and not state.is_world_held() and state.interior_at(actor.global_position) == null


## Real, finished, owned local depot; a bare camp coordinate is never a depot.
func nearby_depot(state) -> Node3D:
	var actor: Node3D = state.commander(1)
	if not is_instance_valid(actor) or state.is_world_held() or state.interior_at(actor.global_position) != null:
		return null
	var best: Node3D = null
	var nearest_distance := INF
	for kind: String in DEPOT_TYPES:
		for depot in state.get_faction_buildings(0, kind, true):
			if not is_instance_valid(depot) or depot.is_queued_for_deletion() or depot.is_destroyed or depot.hp <= 0.0:
				continue
			var distance: float = actor.global_position.distance_to(depot.global_position)
			if distance <= float(Data.BUILDINGS[kind].radius) + 1.5 and distance < nearest_distance:
				best = depot
				nearest_distance = distance
	return best


func can_transfer(state) -> bool:
	return available(state) and (not physical_review() or nearby_depot(state) != null)


func material_load() -> float:
	var total := 0.0
	for item: Dictionary in stacks:
		if material(item.key):
			total += float(item.amount)
	return total


func field_refusal(state, actor: Node, key: String, amount: float) -> String:
	if not field_mode(state, actor):
		return ""
	if not material(key) or not _valid_item({"key": key, "amount": amount}):
		return "Cannot carry this material."
	if material_load() + amount > FIELD_CAP + 0.00001:
		return "Material limit reached (%s/%d). Deposit at a tribal depot." % [str(snappedf(material_load(), 0.1)), FIELD_CAP]
	for item: Dictionary in stacks:
		if item.key == key and item.get("uncredited", false) and item.amount + amount <= STACK:
			return ""
	return "" if stacks.size() < SLOTS else "All %d pack slots occupied. Deposit or free a slot." % SLOTS


func can_receive_field(state, actor: Node, key: String, amount: float) -> bool:
	return field_refusal(state, actor, key, amount).is_empty()


func field_refusal_message(state, actor: Node, key: String, amount: float, legacy: String) -> String:
	return field_refusal(state, actor, key, amount) if "--whole-day-interaction-review" in OS.get_cmdline_user_args() else legacy


## Only native ordinary harvest claims call this; authored rewards retain their existing authority.
func receive_field(state, actor: Node, key: String, amount: float) -> bool:
	if not field_mode(state, actor):
		receive(state, actor, key, amount)
		return true
	if not can_receive_field(state, actor, key, amount):
		state.push_log(field_refusal_message(state, actor, key, amount, "Pack full. Deposit supplies at a campfire, mound or lodge."), "warning")
		return false
	return _store(key, amount, true)
static var _gear := {}
var stacks: Array = []
var drops: Array = []
var keep_finds := false
var revision := 0
var last_stored := -1


static func gear() -> Dictionary:
	if _gear.is_empty():
		for field: String in Data.EQUIPMENT_SLOTS:
			var defs: Dictionary = Data.EQUIPMENT_SLOTS[field].defs
			for id: String in defs:
				var key: String = defs[id].get("stock_key", "")
				if key.is_empty() or not Data.CRAFT_RECIPES.has(key) or _gear.has(key):
					continue
				_gear[key] = {"field": field, "id": id, "name": defs[id].name}
	return _gear


static func material(key: String) -> bool:
	return key != "faith" and key in Data.ALL_RESOURCE_KEYS


static func label(key: String) -> String:
	return Data.resource_label(key) if material(key) else str(gear()[key].name)


static func valid(raw: Variant) -> bool:
	if not raw is Dictionary or not raw.get("stacks") is Array or raw.stacks.size() > SLOTS:
		return false
	if not raw.get("keep_finds", false) is bool or not raw.get("drops", []) is Array or raw.get("drops", []).size() > MAX_DROPS:
		return false
	for item in raw.stacks:
		if not _valid_item(item):
			return false
	for item in raw.get("drops", []):
		if not _valid_item(item) or not item.get("pos") is Array or item.pos.size() != 3:
			return false
		for v in item.pos:
			if typeof(v) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(v):
				return false
		if absf(item.pos[0]) > World.WORLD_SIZE / 2 or absf(item.pos[2]) > World.WORLD_SIZE / 2 or item.pos[1] < 0 or item.pos[1] > World.HEIGHTMAP_MAX_M:
			return false
	return true


static func _valid_item(item: Variant) -> bool:
	if not item is Dictionary or not item.get("key") is String or typeof(item.get("amount")) not in [TYPE_FLOAT, TYPE_INT]:
		return false
	var n := float(item.amount)
	if not item.get("uncredited", false) is bool or (item.get("uncredited", false) and not material(item.key)):
		return false
	return is_finite(n) and n > 0 and n <= STACK and (material(item.key) or (gear().has(item.key) and n == floorf(n)))


func snapshot() -> Dictionary:
	var ground := []
	for drop in drops:
		var p: Vector3 = drop.node.global_position
		ground.append({"key": drop.key, "amount": drop.amount, "pos": [p.x, p.y, p.z], "uncredited": drop.get("uncredited", false)})
	return {"stacks": stacks.duplicate(true), "drops": ground, "keep_finds": keep_finds}


func clear() -> void:
	for drop in drops:
		_remove(drop)
	drops.clear()
	stacks.clear()
	keep_finds = false
	revision += 1


func restore(state, raw: Dictionary) -> void:
	clear()
	keep_finds = raw.get("keep_finds", false)
	for item in raw.get("stacks", []):
		stacks.append({"key": item.key, "amount": float(item.amount), "uncredited": item.get("uncredited", false)})
	for item in raw.get("drops", []):
		_spawn(state, item, Vector3(item.pos[0], item.pos[1], item.pos[2]))


func _store(key: String, amount: float, uncredited := false) -> bool:
	if not _valid_item({"key": key, "amount": amount}):
		return false
	for i in stacks.size():
		var item: Dictionary = stacks[i]
		if item.key == key and item.get("uncredited", false) == uncredited and item.amount + amount <= STACK:
			last_stored = i
			item.amount += amount
			revision += 1
			return true
	if stacks.size() >= SLOTS:
		return false
	last_stored = stacks.size()
	stacks.append({"key": key, "amount": amount, "uncredited": uncredited})
	revision += 1
	return true


func receive(state, actor: Node, key: String, amount: float, source := "PRODUCTION") -> void:
	if keep_finds and is_instance_valid(actor) and actor == state.commander(1) and material(key) and not state.is_custom_battle():
		if _store(key, amount):
			state.push_log("%s × %s stored in your pack." % [label(key), amount], "info")
			return
		state.push_log("Pack full. Sent to tribe.", "warning")
	state.add_resource(0, key, amount, source)


func available(state) -> bool:
	var actor: Node = state.commander(1)
	return state.action_allowed(actor) and not state.is_custom_battle() and not state.is_testing_combat() and not actor.is_arena_combatant


func withdraw(state, key: String, amount: float) -> bool:
	if not can_transfer(state) or (physical_review() and material(key) and material_load() + amount > FIELD_CAP + 0.00001):
		return false
	var stock: Dictionary = state.factions[0].resources if material(key) else state.factions[0].stockpile
	if float(stock.get(key, 0)) < amount or not _store(key, amount):
		return false
	stock[key] = float(stock[key]) - amount if material(key) else int(stock[key]) - int(amount)
	state.resources_changed.emit(0)
	return true


func act(state, index: int, action: String) -> bool:
	if not available(state) or index < 0 or index >= stacks.size():
		return false
	var actor: Node3D = state.commander(1)
	var item: Dictionary = stacks[index]
	var key: String = item.key
	var amount: float = item.amount
	var stock: Dictionary = state.factions[0].stockpile
	match action:
		"split":
			if amount <= 1 or stacks.size() >= SLOTS:
				return false
			var part := ceilf(amount / 2)
			stacks.append({"key": key, "amount": part, "uncredited": item.get("uncredited", false)})
			item.amount -= part
		"eat":
			if key != "food" or amount < 1 or actor.hp >= actor.max_hp or state.is_arena_bout_active():
				return false
			item.amount -= 1
			actor.heal(HEAL)
		"equip":
			if not gear().has(key):
				return false
			var spec: Dictionary = gear()[key]
			if actor.get_equipment_id(spec.field) == spec.id:
				return false
			# Lend exactly one item to the existing tier, torch and two-hand exchange.
			var before := int(stock.get(key, 0))
			stock[key] = before + 1
			item.amount -= 1
			if not state.equip_unit_item(actor, spec.field, spec.id):
				item.amount += 1
				stock[key] = before
				return false
		"drop":
			if drops.size() >= MAX_DROPS or state.interior_at(actor.global_position) != null or state.is_world_held():
				return false
			var point: Vector3 = state.ground_for_overhaul(actor.global_position - actor.global_basis.z * 0.85)
			if point.distance_to(actor.global_position) >= REACH or maxf(absf(point.x), absf(point.z)) > World.WORLD_SIZE * 0.5:
				return false
			if point.y < 0 or point.y > World.HEIGHTMAP_MAX_M:
				return false
			_spawn(state, item, point)
			item.amount = 0
		"deposit":
			if not can_transfer(state):
				return false
			_deposit(state, stacks.pop_at(index))
			revision += 1
			state.resources_changed.emit(0)
			return true
		_:
			return false
	if item.amount <= 0:
		stacks.remove_at(index)
	revision += 1
	state.resources_changed.emit(0)
	return true


# Internal transfers never count as new production or consumption.
func _deposit(state, item: Dictionary) -> void:
	var faction: Dictionary = state.factions[0]
	if material(item.key):
		faction.resources[item.key] = float(faction.resources.get(item.key, 0)) + item.amount
		state.daily_report.record_gain(0, item.key, item.amount, "PRODUCTION" if item.get("uncredited", false) else "TRANSFER")
	else:
		faction.stockpile[item.key] = int(faction.stockpile.get(item.key, 0)) + int(item.amount)


func deposit_all(state) -> bool:
	if not can_transfer(state) or stacks.is_empty():
		return false
	while not stacks.is_empty():
		_deposit(state, stacks.pop_back())
	revision += 1
	state.resources_changed.emit(0)
	return true


func _spawn(state, item: Dictionary, point: Vector3) -> void:
	var sack := Node3D.new()
	sack.name = "DroppedBundle"
	for i in 3:
		var part := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 8
		mesh.height = [0.27, 0.06, 0.1][i]
		mesh.bottom_radius = [0.24, 0.13, 0.09][i]
		mesh.top_radius = [0.13, 0.11, 0.17][i]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("e4bd72") if i == 1 else Color("935035")
		mesh.material = mat
		part.mesh = mesh
		part.position.y = [0.13, 0.29, 0.37][i]
		sack.add_child(part)
	state.world_node.add_child(sack)
	sack.global_position = point
	drops.append({"key": item.key, "amount": item.amount, "node": sack, "uncredited": item.get("uncredited", false)})


func _remove(item: Dictionary) -> void:
	if is_instance_valid(item.node):
		var node: Node = item.node
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()


func nearest(actor: Node3D) -> Dictionary:
	var best := {}
	var distance := REACH
	for item in drops:
		var d := actor.global_position.distance_to(item.node.global_position)
		if d < distance:
			best = item
			distance = d
	return best


func recover(state, actor: Node3D) -> bool:
	if not available(state) or actor != state.commander(1):
		return false
	var item := nearest(actor)
	if item.is_empty():
		return false
	if (not physical_review() or not material(item.key) or material_load() + item.amount <= FIELD_CAP + 0.00001) and _store(item.key, item.amount, item.get("uncredited", false)):
		drops.erase(item)
		_remove(item)
		state.push_log("Recovered %s." % label(item.key), "success")
	else:
		state.push_log("Make space in your pack first.", "warning")
	return true
