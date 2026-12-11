extends RefCounted
## O15F WorldHistory: bounded rolling valley chronicle of conquests, disbands, vassalage,
## rebellions, emergent tribe foundings, and Valley Victory for long-running endless campaigns.

const MAX_ENTRIES := 80

var entries: Array[Dictionary] = []
## True during a custom battle (B0): nothing is recorded. reset() clears it.
var suspended := false


func reset() -> void:
	entries.clear()
	suspended = false


func record(day: int, kind: String, summary: String) -> void:
	if summary.is_empty() or suspended:
		return
	entries.append({"day": maxi(1, day), "kind": kind, "summary": summary})
	if kind == "festival" or kind == "consecration":
		return
	var permanent := 0
	for e: Dictionary in entries:
		if e["kind"] in ["festival", "consecration"]:
			permanent += 1
	if entries.size() - permanent > MAX_ENTRIES:
		# Prune oldest minor entries first while preserving major milestones where possible
		var drop_idx := -1
		for i in range(entries.size()):
			var entry_kind: String = entries[i]["kind"]
			if entry_kind in ["festival", "consecration"]:
				continue
			if drop_idx < 0:
				drop_idx = i
			if not entry_kind in ["victory", "founding", "rebellion"]:
				drop_idx = i
				break
		entries.remove_at(drop_idx)


func recent(limit: int = 8) -> Array[Dictionary]:
	var count: int = mini(limit, entries.size())
	var out: Array[Dictionary] = []
	for i in range(entries.size() - count, entries.size()):
		out.append(entries[i])
	return out


func serialize() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in entries:
		out.append(e.duplicate())
	return out


func restore(data: Variant) -> void:
	reset()
	if typeof(data) != TYPE_ARRAY:
		return
	for item in (data as Array):
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item
			record(int(d.get("day", 1)), str(d.get("kind", "event")), str(d.get("summary", "")))
