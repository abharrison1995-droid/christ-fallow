extends RefCounted
## Custom Battles random fill (B2, Job 19). Pure and static.
##
## Spends as much of a side's points cap as the legal roster allows, never more, then breaks ties
## with a seeded random pick. The roster is the warrior presets of battle_points.gd (any number of
## each, at most max_units in all) plus exactly one Chieftain preset (T0, the free basic Chieftain,
## or a paid upgrade).
##
## Method: a bounded knapsack with a unit-count bound, solved by dynamic programming over item
## layers. Costs are whole multiples of the point step, so the table is indexed in steps.
## layer[i][n][c] counts (saturated at 2) the armies that use only the Chieftain and presets 0..i,
## field exactly n warriors and spend exactly c steps. The best spend is the largest c with any
## count. Walking back from it, every step either takes one more of preset i or moves to preset i-1,
## so each walk spells out exactly one army and each army has exactly one walk. The seeded RNG picks
## between the valid moves at each branch, which makes every optimal army reachable.
##
## A reroll changes the seed and also steers away from the previous army: it follows the previous
## army's walk to a random branch point and takes the other move there, so a reroll returns a
## different army whenever another optimal army exists.

const BattlePoints = preload("res://scripts/core/battle_points.gd")
const SATURATE := 2


## The fill problem for a cap. options: "roster" (Array of {"id", "cost"}; defaults to every
## warrior preset), "pool" (preset ids to allow), "chieftains" (Array of {"id", "tier", "cost"};
## defaults to the four Chieftain presets), "chieftain_tiers" (tiers to allow), "max_units" and "step".
static func _problem(cap: int, options: Dictionary) -> Dictionary:
	var step := maxi(1, int(options.get("step", BattlePoints.POINT_STEP)))
	var units: Array[Dictionary] = []
	var pool: Array = options.get("pool", [])
	var roster: Array = options.get("roster", BattlePoints.roster())
	for entry_v: Variant in roster:
		var entry: Dictionary = entry_v
		var cost := int(entry.get("cost", -1))
		if cost <= 0 or cost % step != 0:
			continue
		if not pool.is_empty() and not pool.has(entry["id"]):
			continue
		units.append({"id": str(entry["id"]), "cost": cost})
	var chiefs: Array[Dictionary] = []
	var tiers: Array = options.get("chieftain_tiers", [])
	var chieftains: Array = options.get("chieftains", BattlePoints.chieftain_presets())
	for entry_v: Variant in chieftains:
		var entry: Dictionary = entry_v
		var cost := int(entry.get("cost", -1))
		if cost < 0 or cost % step != 0:
			continue
		if not tiers.is_empty() and not tiers.has(int(entry.get("tier", 0))):
			continue
		chiefs.append({"id": str(entry["id"]), "tier": int(entry.get("tier", 0)), "cost": cost})
	return {
		"cap": maxi(0, cap),
		"step": step,
		"steps": maxi(0, cap) / step,
		"max_units": maxi(0, int(options.get("max_units", BattlePoints.MAX_ARMY_UNITS))),
		"units": units,
		"chiefs": chiefs,
	}


## Builds the base layer (the Chieftain alone) and one layer per warrior preset.
static func _solve(problem: Dictionary) -> Dictionary:
	var width: int = int(problem["steps"]) + 1
	var rows: int = int(problem["max_units"]) + 1
	var base := PackedInt32Array()
	base.resize(rows * width)
	base.fill(0)
	for chief: Dictionary in problem["chiefs"]:
		var w: int = int(chief["cost"]) / int(problem["step"])
		if w < width:
			base[w] = mini(SATURATE, base[w] + 1)
	var layers: Array[PackedInt32Array] = []
	var weights := PackedInt32Array()
	var prev := base
	for unit: Dictionary in problem["units"]:
		var w: int = int(unit["cost"]) / int(problem["step"])
		weights.append(w)
		var cur := prev.duplicate()
		if w < width:
			for n in range(1, rows):
				var row := n * width
				var below := row - width - w
				for c in range(w, width):
					var v: int = cur[below + c]
					if v > 0:
						cur[row + c] = mini(SATURATE, cur[row + c] + v)
		layers.append(cur)
		prev = cur
	var final_layer := prev
	var best := -1
	var ways := 0
	for c in range(width - 1, -1, -1):
		for n in range(rows):
			ways = mini(SATURATE, ways + final_layer[n * width + c])
		if ways > 0:
			best = c
			break
	return {"base": base, "layers": layers, "weights": weights, "width": width, "rows": rows, "best": best, "ways": ways}


## Walks one army back from the best spend. chooser(k, kind, options, item, taken) picks at the k-th branch point.
static func _walk(problem: Dictionary, solved: Dictionary, chooser: Callable) -> Dictionary:
	var width: int = solved["width"]
	var best: int = solved["best"]
	var layers: Array[PackedInt32Array] = solved["layers"]
	var weights: PackedInt32Array = solved["weights"]
	var base: PackedInt32Array = solved["base"]
	var item_count := weights.size()
	var final_layer: PackedInt32Array = layers[item_count - 1] if item_count > 0 else base
	var counts := PackedInt32Array()
	counts.resize(item_count)
	counts.fill(0)
	var k := 0
	var sizes: Array = []
	for n in range(int(solved["rows"])):
		if final_layer[n * width + best] > 0:
			sizes.append(n)
	var n: int = int(sizes[0])
	if sizes.size() > 1:
		n = int(chooser.call(k, "size", sizes, -1, 0))
		k += 1
	var c := best
	var i := item_count - 1
	while i >= 0:
		var layer: PackedInt32Array = layers[i]
		var prev: PackedInt32Array = layers[i - 1] if i > 0 else base
		var w: int = weights[i]
		var can_stop := prev[n * width + c] > 0
		var can_take := n >= 1 and c >= w and layer[(n - 1) * width + c - w] > 0
		var take := can_take
		if can_stop and can_take:
			take = str(chooser.call(k, "item", ["take", "stop"], i, counts[i])) == "take"
			k += 1
		if take:
			counts[i] += 1
			n -= 1
			c -= w
		else:
			i -= 1
	var chief_ids: Array = []
	for chief: Dictionary in problem["chiefs"]:
		if int(chief["cost"]) / int(problem["step"]) == c:
			chief_ids.append(chief["id"])
	var chief_id: String = str(chief_ids[0])
	if chief_ids.size() > 1:
		chief_id = str(chooser.call(k, "chieftain", chief_ids, -1, 0))
		k += 1
	return {"counts": counts, "chieftain_id": chief_id, "branch_points": k, "units": n}


static func _result(problem: Dictionary, solved: Dictionary, walk: Dictionary, seed_value: int) -> Dictionary:
	var counts := {}
	var units := 0
	var walk_counts: PackedInt32Array = walk["counts"]
	for i in range(walk_counts.size()):
		if walk_counts[i] > 0:
			counts[(problem["units"][i] as Dictionary)["id"]] = walk_counts[i]
			units += walk_counts[i]
	var tier := 0
	for chief: Dictionary in problem["chiefs"]:
		if chief["id"] == walk["chieftain_id"]:
			tier = int(chief["tier"])
	var spent: int = int(solved["best"]) * int(problem["step"])
	return {
		"ok": true,
		"cap": problem["cap"],
		"seed": seed_value,
		"spent": spent,
		"remaining": int(problem["cap"]) - spent,
		"units": units,
		"counts": counts,
		"chieftain_id": walk["chieftain_id"],
		"chieftain_tier": tier,
		"alternatives": int(solved["ways"]) >= 2,
	}


static func _empty_result(problem: Dictionary, seed_value: int) -> Dictionary:
	return {"ok": false, "cap": problem["cap"], "seed": seed_value, "spent": 0, "remaining": problem["cap"],
		"units": 0, "counts": {}, "chieftain_id": "", "chieftain_tier": 0, "alternatives": false}


## The largest spend a side can reach at this cap without going over, or -1 when nothing is legal.
static func best_spend(cap: int, options: Dictionary = {}) -> int:
	var problem := _problem(cap, options)
	var solved := _solve(problem)
	return -1 if int(solved["best"]) < 0 else int(solved["best"]) * int(problem["step"])


## A seeded random army at the best spend. With avoid (an earlier fill of the same problem), the pick
## leaves that army's walk at a random branch point, so it differs whenever another optimal army exists.
static func random_fill(cap: int, seed_value: int, options: Dictionary = {}, avoid: Dictionary = {}) -> Dictionary:
	var problem := _problem(cap, options)
	if (problem["chiefs"] as Array).is_empty():
		return _empty_result(problem, seed_value)
	var solved := _solve(problem)
	if int(solved["best"]) < 0:
		return _empty_result(problem, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_value)
	var random_choice := func(_k: int, _kind: String, choices: Array, _item: int, _taken: int) -> Variant:
		return choices[rng.randi_range(0, choices.size() - 1)]
	var avoid_check: Variant = _avoid_counts(problem, solved, avoid)
	if avoid_check == null:
		return _result(problem, solved, _walk(problem, solved, random_choice), seed_value)
	var avoid_counts: PackedInt32Array = avoid_check
	var avoid_size := 0
	for count: int in avoid_counts:
		avoid_size += count
	var avoid_chief := str(avoid.get("chieftain_id", ""))
	var previous_choice := func(_k: int, kind: String, choices: Array, item: int, taken: int) -> Variant:
		match kind:
			"size":
				return avoid_size
			"item":
				return "take" if taken < avoid_counts[item] else "stop"
		return avoid_chief if choices.has(avoid_chief) else choices[0]
	var previous_walk := _walk(problem, solved, previous_choice)
	var branch_points: int = previous_walk["branch_points"]
	if branch_points == 0:
		return _result(problem, solved, previous_walk, seed_value)
	var diverge_at := rng.randi_range(0, branch_points - 1)
	var steer := func(k: int, kind: String, choices: Array, item: int, taken: int) -> Variant:
		var previous: Variant = previous_choice.call(k, kind, choices, item, taken)
		if k < diverge_at:
			return previous
		if k == diverge_at:
			var others: Array = choices.filter(func(choice: Variant) -> bool: return choice != previous)
			return others[rng.randi_range(0, others.size() - 1)]
		return random_choice.call(k, kind, choices, item, taken)
	return _result(problem, solved, _walk(problem, solved, steer), seed_value)


## Rerolls an earlier fill: a new seed, steered away from the earlier army.
static func reroll(previous: Dictionary, options: Dictionary = {}) -> Dictionary:
	return random_fill(int(previous.get("cap", 0)), int(previous.get("seed", 0)) + 1, options, previous)


## The earlier army as per-preset counts when it is an optimal army of this problem, else null. (A
## Chieftain alone is a valid army with every count at zero, so emptiness cannot mean "no army".)
static func _avoid_counts(problem: Dictionary, solved: Dictionary, avoid: Dictionary) -> Variant:
	var none: Variant = null
	if avoid.is_empty() or avoid.get("ok") != true or int(avoid.get("cap", -1)) != int(problem["cap"]):
		return none
	var counts: Dictionary = avoid.get("counts", {})
	var result := PackedInt32Array()
	var spent := 0
	var size := 0
	var known := 0
	for unit: Dictionary in problem["units"]:
		var count := int(counts.get(unit["id"], 0))
		result.append(count)
		spent += count * int(unit["cost"])
		size += count
		if count > 0:
			known += 1
	if known != counts.size() or size > int(problem["max_units"]):
		return none
	var chief_cost := -1
	for chief: Dictionary in problem["chiefs"]:
		if chief["id"] == str(avoid.get("chieftain_id", "")):
			chief_cost = int(chief["cost"])
	if chief_cost < 0 or spent + chief_cost != int(solved["best"]) * int(problem["step"]):
		return none
	return result


## "Spent 595 of 600 · 5 left" for the builder and the placeholder battle banner.
static func summary(result: Dictionary) -> String:
	return "Spent %d of %d · %d left" % [int(result.get("spent", 0)), int(result.get("cap", 0)), int(result.get("remaining", 0))]
