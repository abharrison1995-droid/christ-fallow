extends RefCounted
## O14A Daily Tribal Report & source-tagged resource provenance ledger (also feeds O15B % tribute).

const TRACKED_RESOURCES := ["food", "wood", "stone", "flint", "hide", "bone", "faith"]
const PROVENANCE_PRODUCTION := "PRODUCTION"
const PROVENANCE_CONSUMPTION := "CONSUMPTION"
const PROVENANCE_TRIBUTE := "TRIBUTE"
const PROVENANCE_LOOT := "LOOT"
const PROVENANCE_TRANSFER := "TRANSFER"
const PROVENANCE_REFUND := "REFUND"

# Per-faction daily accumulators: { fid: { "produced": {}, "consumed": {}, "non_prod_in": {} } }
var _ledgers: Dictionary = {}
var _events: Array[String] = []
var latest_report: Dictionary = {}
var history: Array[Dictionary] = []
const MAX_HISTORY := 14
## True during a custom battle (B0): no gains, spends or events are recorded. reset() clears it.
var suspended := false


func reset() -> void:
	suspended = false
	_ledgers.clear()
	_events.clear()
	latest_report.clear()
	history.clear()


func _ensure_faction(fid: int) -> Dictionary:
	if not _ledgers.has(fid):
		var prod := {}
		var cons := {}
		var other := {}
		for rk in TRACKED_RESOURCES:
			prod[rk] = 0.0
			cons[rk] = 0.0
			other[rk] = 0.0
		_ledgers[fid] = {"produced": prod, "consumed": cons, "non_prod_in": other}
	return _ledgers[fid]


func record_gain(fid: int, res_key: String, amount: float, provenance: String = PROVENANCE_PRODUCTION) -> void:
	if suspended or amount <= 0.0 or not (res_key in TRACKED_RESOURCES):
		return
	var entry: Dictionary = _ensure_faction(fid)
	if provenance == PROVENANCE_PRODUCTION:
		entry["produced"][res_key] = float(entry["produced"][res_key]) + amount
	else:
		entry["non_prod_in"][res_key] = float(entry["non_prod_in"][res_key]) + amount


func record_spend(fid: int, res_key: String, amount: float) -> void:
	if suspended or amount <= 0.0 or not (res_key in TRACKED_RESOURCES):
		return
	var entry: Dictionary = _ensure_faction(fid)
	entry["consumed"][res_key] = float(entry["consumed"][res_key]) + amount


func record_event(summary: String) -> void:
	if suspended or summary.is_empty():
		return
	_events.append(summary)
	if _events.size() > 24:
		_events.remove_at(0)


func get_daily_production(fid: int) -> Dictionary:
	return _ensure_faction(fid)["produced"].duplicate()


func finalize_day(state: Node, settled_day: int) -> Dictionary:
	var f0_ledger: Dictionary = _ensure_faction(0)
	var economy := {}
	for rk in TRACKED_RESOURCES:
		var prod: float = float(f0_ledger["produced"].get(rk, 0.0))
		var cons: float = float(f0_ledger["consumed"].get(rk, 0.0))
		economy[rk] = {"produced": snappedf(prod, 0.1), "consumed": snappedf(cons, 0.1), "net": snappedf(prod - cons, 0.1)}

	var pop: int = state.get_faction_units(0, true).size()
	var housing: int = state.get_housing_capacity(0)
	var avg_morale: float = snappedf(state.get_average_morale(0), 0.1)
	var report := {
		"day": settled_day,
		"population": pop,
		"housing": housing,
		"homeless": maxi(0, pop - housing),
		"average_morale": avg_morale,
		"economy": economy,
		"events": _events.duplicate(),
	}
	latest_report = report
	history.append(report)
	if history.size() > MAX_HISTORY:
		history.remove_at(0)
	_ledgers.clear()
	_events.clear()
	return report


func format_summary(report: Dictionary = {}) -> String:
	var r: Dictionary = report if not report.is_empty() else latest_report
	if r.is_empty():
		return "No settled Daily Tribal Report yet."
	var eco: Dictionary = r.get("economy", {})
	var food: Dictionary = eco.get("food", {"produced": 0.0, "consumed": 0.0, "net": 0.0})
	var wood: Dictionary = eco.get("wood", {"produced": 0.0, "consumed": 0.0, "net": 0.0})
	var stone: Dictionary = eco.get("stone", {"produced": 0.0, "consumed": 0.0, "net": 0.0})
	var header := "Day %d Report — Pop %d/%d · Morale %.0f%%" % [
		int(r.get("day", 1)), int(r.get("population", 0)), int(r.get("housing", 0)), float(r.get("average_morale", 100.0)),
	]
	if int(r.get("homeless", 0)) > 0:
		header += " · %d Homeless" % int(r.get("homeless", 0))
	var line2 := "Food %+.0f (+%.0f/-%.0f) · Wood %+.0f · Stone %+.0f" % [
		float(food["net"]), float(food["produced"]), float(food["consumed"]),
		float(wood["net"]), float(stone["net"]),
	]
	return header + "\n" + line2


func serialize() -> Dictionary:
	return {
		"latest_report": latest_report.duplicate(true),
		"events": _events.duplicate(),
	}


func restore(data: Dictionary) -> void:
	reset()
	if typeof(data.get("latest_report")) == TYPE_DICTIONARY:
		latest_report = (data["latest_report"] as Dictionary).duplicate(true)
	if typeof(data.get("events")) == TYPE_ARRAY:
		for ev in data["events"]:
			_events.append(str(ev))
