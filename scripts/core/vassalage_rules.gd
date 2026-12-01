extends RefCounted
## O15B & O15C VassalageRules: production-based % tribute (5%-50%, default 20%) with survival reserves
## and fractional carry, vassal loyalty (0-100), telegraphed grievances, and Wars of Independence.

const TRIBUTE_RATE_MIN := 0.05
const TRIBUTE_RATE_MAX := 0.50
const TRIBUTE_RATE_DEFAULT := 0.20
const TRIBUTE_RESOURCES := ["food", "wood", "stone", "flint"]
const REBELLION_COOLDOWN_DAYS := 6

# subject_fid (int) -> Dictionary {
#   "overlord_id": int, "tribute_rate": float, "loyalty": float,
#   "grievance_stage": int, "tribute_carry": Dictionary,
#   "rebellion_cooldown_days": int, "ultimatum_pending": bool
# }
var vassals: Dictionary = {}


func reset() -> void:
	vassals.clear()


func establish_vassal(state: Node, subject_fid: int, overlord_fid: int = 0, initial_rate: float = TRIBUTE_RATE_DEFAULT, initial_loyalty: float = 62.0) -> Dictionary:
	var rate: float = clampf(initial_rate, TRIBUTE_RATE_MIN, TRIBUTE_RATE_MAX)
	var rec := {
		"overlord_id": overlord_fid,
		"tribute_rate": rate,
		"loyalty": clampf(initial_loyalty, 0.0, 100.0),
		"grievance_stage": 0,
		"tribute_carry": {"food": 0.0, "wood": 0.0, "stone": 0.0, "flint": 0.0},
		"rebellion_cooldown_days": 2,
		"ultimatum_pending": false,
	}
	vassals[subject_fid] = rec
	if state != null and state.world_history != null and state.factions.has(subject_fid):
		var sname: String = str(state.factions[subject_fid].get("name", "Tribe"))
		var oname: String = str(state.factions.get(overlord_fid, {}).get("name", "Overlord"))
		state.world_history.record(int(state.day_count), "vassal", "%s became a Vassal Tribe of %s (%.0f%% tribute)." % [sname, oname, rate * 100.0])
	return rec


func release_vassal(subject_fid: int) -> void:
	vassals.erase(subject_fid)


func is_vassal(subject_fid: int, overlord_fid: int = -1) -> bool:
	if not vassals.has(subject_fid):
		return false
	if overlord_fid >= 0:
		return int(vassals[subject_fid]["overlord_id"]) == overlord_fid
	return true


func get_vassal_record(subject_fid: int) -> Dictionary:
	return vassals.get(subject_fid, {})


func set_tribute_rate(state: Node, subject_fid: int, new_rate: float) -> bool:
	if not vassals.has(subject_fid):
		return false
	var rec: Dictionary = vassals[subject_fid]
	var clamped: float = clampf(new_rate, TRIBUTE_RATE_MIN, TRIBUTE_RATE_MAX)
	var diff: float = clamped - float(rec["tribute_rate"])
	rec["tribute_rate"] = snappedf(clamped, 0.01)
	if absf(diff) >= 0.01:
		# Lowering tribute earns loyalty goodwill; raising tribute creates immediate friction
		rec["loyalty"] = clampf(float(rec["loyalty"]) - diff * 35.0, 0.0, 100.0)
		if state != null and int(rec["overlord_id"]) == 0:
			var sname: String = str(state.factions.get(subject_fid, {}).get("name", "Vassal"))
			state.push_log("%s tribute rate set to %d%% (Loyalty %.0f%%)." % [sname, roundi(clamped * 100.0), float(rec["loyalty"])], "info")
			state.diplomacy_changed.emit()
	return true


static func loyalty_band(loyalty: float) -> String:
	if loyalty >= 80.0:
		return "Loyal"
	if loyalty >= 60.0:
		return "Content"
	if loyalty >= 40.0:
		return "Discontented"
	if loyalty >= 20.0:
		return "Restless"
	return "Rebellious"


## Computes strictly production-based % tribute for one vassal using DailyReport's PRODUCTION ledger.
## Never taxes accumulated stockpiles, transfers, loot, or refunds; protects 1.5 days of survival food.
func compute_production_tribute(state: Node, subject_fid: int) -> Dictionary:
	if state == null or not vassals.has(subject_fid) or not state.factions.has(subject_fid):
		return {"cargo": {}, "used_ledger": false, "shortfall": false}
	var rec: Dictionary = vassals[subject_fid]
	var rate: float = float(rec["tribute_rate"])
	if int(rec["grievance_stage"]) >= 2:
		rate *= 0.5 # Restless vassals withhold half tribute before declaring independence
	var prod: Dictionary = state.daily_report.get_daily_production(subject_fid) if state.daily_report != null else {}
	var has_prod := false
	for rk in TRIBUTE_RESOURCES:
		if float(prod.get(rk, 0.0)) > 0.01:
			has_prod = true
			break
	if not has_prod:
		return {"cargo": {}, "used_ledger": false, "shortfall": false}

	var stock: Dictionary = state.factions[subject_fid]["resources"]
	var carry: Dictionary = rec["tribute_carry"]
	var food_reserve: float = state.get_daily_food_cost(subject_fid) * 1.5
	var cargo := {}
	var shortfall := false
	for rk in TRIBUTE_RESOURCES:
		var earned: float = maxf(0.0, float(prod.get(rk, 0.0)))
		var due_exact: float = earned * rate + float(carry.get(rk, 0.0))
		var whole: float = floorf(due_exact)
		carry[rk] = due_exact - whole
		if whole <= 0.0:
			continue
		var avail: float = float(stock.get(rk, 0.0))
		if rk == "food":
			avail = maxf(0.0, avail - food_reserve)
		else:
			avail = maxf(0.0, avail - 4.0)
		var pay: float = minf(whole, floorf(avail))
		if pay < whole:
			shortfall = true
		if pay > 0.0:
			cargo[rk] = pay
	return {"cargo": cargo, "used_ledger": true, "shortfall": shortfall}


## Updates daily loyalty drift and telegraphed rebellion progression for all vassals.
func tick_daily_loyalty(state: Node) -> void:
	if state == null:
		return
	for fid_raw in vassals.keys().duplicate():
		var fid: int = int(fid_raw)
		if not state.factions.has(fid) or state.factions[fid].get("is_defeated") == true:
			vassals.erase(fid)
			continue
		var rec: Dictionary = vassals[fid]
		var overlord: int = int(rec["overlord_id"])
		if state.get_diplomatic_state(overlord, fid) != GameData.DiplomaticState.TRIBUTARY:
			vassals.erase(fid)
			continue

		rec["rebellion_cooldown_days"] = maxi(0, int(rec["rebellion_cooldown_days"]) - 1)
		var rate: float = float(rec["tribute_rate"])
		var delta_l := 0.0
		if rate <= 0.15:
			delta_l += 3.0
		elif rate <= 0.22:
			delta_l += 0.5
		elif rate >= 0.45:
			delta_l -= 8.5
		elif rate >= 0.35:
			delta_l -= 5.0
		else:
			delta_l -= 2.0

		# Food security & military power ratio influence loyalty
		var food_stock: float = float(state.factions[fid]["resources"].get("food", 0.0))
		var food_need: float = state.get_daily_food_cost(fid)
		if food_stock < food_need * 1.2:
			delta_l -= 4.0
		var op: int = state.get_diplomatic_opinion(overlord, fid)
		if op >= 75:
			delta_l += 1.5
		elif op < 20:
			delta_l -= 2.5
		var my_pow: float = state.get_faction_military_power(fid)
		var ov_pow: float = maxf(1.0, state.get_faction_military_power(overlord))
		if my_pow > ov_pow * 1.15:
			delta_l -= 3.5

		rec["loyalty"] = clampf(float(rec["loyalty"]) + delta_l, 0.0, 100.0)
		var loy: float = float(rec["loyalty"])
		var sname: String = str(state.factions[fid].get("name", "Vassal"))

		# Telegraphed rebellion escalation (check highest severity band first)
		if loy >= 55.0:
			rec["grievance_stage"] = 0
			rec["ultimatum_pending"] = false
		elif loy < 18.0 and int(rec["rebellion_cooldown_days"]) <= 0 and not bool(rec["ultimatum_pending"]):
			rec["grievance_stage"] = 3
			rec["ultimatum_pending"] = true
			if overlord == 0:
				state.push_log("INDEPENDENCE ULTIMATUM: %s demands freedom or tribute relief! Open [D] Diplomacy." % sname, "danger")
				state.vassal_ultimatum_triggered.emit(fid)
			else:
				# O15E: AI-vs-AI vassal rebellion resolves directly into a real War of Independence
				resolve_ultimatum(state, fid, "REFUSE_AND_FIGHT")
		elif loy < 30.0 and int(rec["grievance_stage"]) < 2:
			rec["grievance_stage"] = 2
			if overlord == 0:
				state.push_log("UNREST: %s is Restless (Loyalty %.0f%%) and withholding half tribute!" % [sname, loy], "warning")
		elif loy < 45.0 and int(rec["grievance_stage"]) < 1:
			rec["grievance_stage"] = 1
			if overlord == 0:
				state.push_log("GRIEVANCE: %s voices discontent over tribute terms (Loyalty %.0f%%)." % [sname, loy], "warning")


## Resolves a pending Independence Ultimatum via player diplomacy or AI overlord decision.
func resolve_ultimatum(state: Node, subject_fid: int, response: String) -> Dictionary:
	if state == null or not vassals.has(subject_fid) or not state.factions.has(subject_fid):
		return {"ok": false, "reason": "No active vassal record."}
	var rec: Dictionary = vassals[subject_fid]
	var overlord: int = int(rec["overlord_id"])
	var sname: String = str(state.factions[subject_fid].get("name", "Vassal"))

	match response:
		"LOWER_TRIBUTE":
			rec["tribute_rate"] = clampf(float(rec["tribute_rate"]) - 0.10, TRIBUTE_RATE_MIN, TRIBUTE_RATE_MAX)
			rec["loyalty"] = clampf(float(rec["loyalty"]) + 20.0, 0.0, 100.0)
			rec["grievance_stage"] = 1 if float(rec["loyalty"]) < 45.0 else 0
			rec["ultimatum_pending"] = false
			rec["rebellion_cooldown_days"] = REBELLION_COOLDOWN_DAYS
			state.modify_opinion(overlord, subject_fid, 12)
			if overlord == 0:
				state.push_log("Lowered %s's tribute to %d%%. They remain loyal for now." % [sname, roundi(float(rec["tribute_rate"]) * 100.0)], "success")
			state.diplomacy_changed.emit()
			return {"ok": true, "outcome": "appeased"}
		"SEND_GIFT":
			if not state.spend_resources(overlord, {"food": 25.0}):
				return {"ok": false, "reason": "Need 25 Food to send emergency relief."}
			state.add_resource(subject_fid, "food", 25.0, "TRANSFER")
			rec["loyalty"] = clampf(float(rec["loyalty"]) + 24.0, 0.0, 100.0)
			rec["grievance_stage"] = 0
			rec["ultimatum_pending"] = false
			rec["rebellion_cooldown_days"] = REBELLION_COOLDOWN_DAYS
			state.modify_opinion(overlord, subject_fid, 18)
			if overlord == 0:
				state.push_log("Sent emergency food relief to %s (+24 Loyalty)." % sname, "success")
			state.diplomacy_changed.emit()
			return {"ok": true, "outcome": "gifted"}
		"GRANT_INDEPENDENCE":
			vassals.erase(subject_fid)
			state.begin_truce(overlord, subject_fid)
			state.modify_opinion(overlord, subject_fid, 20)
			if state.world_history != null:
				state.world_history.record(int(state.day_count), "independence", "%s was peacefully granted independence." % sname)
			if overlord == 0:
				state.push_log("Granted peaceful independence to %s (2-day truce)." % sname, "info")
			state.diplomacy_changed.emit()
			return {"ok": true, "outcome": "independent"}
		_: # REFUSE_AND_FIGHT
			vassals.erase(subject_fid)
			var dkey: String = state.get_diplomatic_key(overlord, subject_fid)
			if state.diplomacy.has(dkey):
				state.diplomacy[dkey]["truce_timer"] = 0.0
			state.set_diplomatic_state(overlord, subject_fid, GameData.DiplomaticState.AT_WAR)
			state.modify_opinion(overlord, subject_fid, -45)
			if state.world_history != null:
				state.world_history.record(int(state.day_count), "rebellion", "%s declared a War of Independence!" % sname)
			if overlord == 0:
				var msg := "WAR OF INDEPENDENCE: %s broke vassalage and took up arms!" % sname
				state.raid_alert.emit(subject_fid, 0, msg)
				state.push_log(msg, "danger")
			state.diplomacy_changed.emit()
			return {"ok": true, "outcome": "war"}


func serialize() -> Dictionary:
	var out := {}
	for fid_raw in vassals.keys():
		out[str(fid_raw)] = (vassals[fid_raw] as Dictionary).duplicate(true)
	return out


func restore(data: Variant) -> void:
	reset()
	if typeof(data) != TYPE_DICTIONARY:
		return
	for k in (data as Dictionary).keys():
		var fid: int = int(k)
		var r: Dictionary = (data as Dictionary)[k]
		var carry: Dictionary = {"food": 0.0, "wood": 0.0, "stone": 0.0, "flint": 0.0}
		if typeof(r.get("tribute_carry")) == TYPE_DICTIONARY:
			for rk in TRIBUTE_RESOURCES:
				carry[rk] = maxf(0.0, float((r["tribute_carry"] as Dictionary).get(rk, 0.0)))
		vassals[fid] = {
			"overlord_id": int(r.get("overlord_id", 0)),
			"tribute_rate": clampf(float(r.get("tribute_rate", TRIBUTE_RATE_DEFAULT)), TRIBUTE_RATE_MIN, TRIBUTE_RATE_MAX),
			"loyalty": clampf(float(r.get("loyalty", 62.0)), 0.0, 100.0),
			"grievance_stage": clampi(int(r.get("grievance_stage", 0)), 0, 3),
			"tribute_carry": carry,
			"rebellion_cooldown_days": maxi(0, int(r.get("rebellion_cooldown_days", 0))),
			"ultimatum_pending": bool(r.get("ultimatum_pending", false)),
		}
