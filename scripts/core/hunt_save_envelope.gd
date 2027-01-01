extends RefCounted
## Pure data validation for the EN2 hunt save envelope.

const Ledger = preload("res://scripts/core/hunt_claim_ledger.gd")
const MAX_ID := 9007199254740991
const ENVELOPE_KEYS := ["version", "next_source", "ledger", "rows"]
const ROW_KEYS := ["id", "owner", "site", "type", "position", "party"]


static func _integer(value: Variant, low: int, high: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var n := float(value)
	return is_finite(n) and n >= float(low) and n <= float(high) and n == floor(n)


static func _number(value: Variant) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value))


static func _keys(value: Dictionary, expected: Array) -> bool:
	if value.size() != expected.size():
		return false
	for key: Variant in expected:
		if not value.has(key):
			return false
	return true


## Only canonical decimal source tokens are accepted.
static func _source_id(value: Variant) -> int:
	if typeof(value) != TYPE_STRING:
		return -1
	var source: String = value
	if not source.begins_with("review_hunt_"):
		return -1
	var suffix := source.trim_prefix("review_hunt_")
	if suffix.is_empty() or suffix.length() > 16 or not suffix.is_valid_int():
		return -1
	var n := suffix.to_int()
	if not _integer(n, 1, MAX_ID) or str(n) != suffix:
		return -1
	return n


## Returns a new canonical dictionary, or {} on any failure. Never mutates value.
## Row id is the numeric N in review_hunt_N, independent of the ledger claim id.
static func validate(value: Variant, allow_processing: bool = false) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var envelope: Dictionary = value
	if not _keys(envelope, ENVELOPE_KEYS) or not _integer(envelope.version, 1, 1):
		return {}
	if not _integer(envelope.next_source, 1, MAX_ID):
		return {}
	if typeof(envelope.ledger) != TYPE_STRING or typeof(envelope.rows) != TYPE_ARRAY:
		return {}
	var next_source := int(envelope.next_source)
	var ledger := Ledger.new()
	if not ledger.restore_json(envelope.ledger):
		return {}
	var canonical_ledger: String = ledger.to_json()
	var parser := JSON.new()
	if parser.parse(canonical_ledger) != OK:
		return {}
	var data: Dictionary = parser.data
	var claims: Array = data.claims
	var rows: Array = envelope.rows
	if claims.size() != rows.size():
		return {}

	var by_source: Dictionary = {}
	var active_owners: Dictionary = {}
	for claim: Dictionary in claims:
		var source_id := _source_id(claim.source)
		if source_id < 1 or source_id >= next_source or by_source.has(source_id):
			return {}
		if claim.state not in [Ledger.ACQUIRED, Ledger.CARRIED, Ledger.CLAIMED] and not (allow_processing and claim.state in [Ledger.STATION,Ledger.READY]):
			return {}
		if allow_processing and claim.output!=null and not Ledger._same_payload(claim.input,claim.output):
			return {} # this EN3 review explicitly allows only identity preparation
		var owner := int(claim.faction)
		if claim.state != Ledger.CLAIMED:
			if active_owners.has(owner):
				return {}
			active_owners[owner] = true
		by_source[source_id] = claim

	var seen: Dictionary = {}
	var clean_rows: Array = []
	for item: Variant in rows:
		if typeof(item) != TYPE_DICTIONARY:
			return {}
		var row: Dictionary = item
		if not _keys(row, ROW_KEYS) or not _integer(row.id, 1, MAX_ID):
			return {}
		var id := int(row.id)
		if id >= next_source or seen.has(id) or not by_source.has(id):
			return {}
		if not _integer(row.owner, 0, MAX_ID) or typeof(row.site) != TYPE_STRING:
			return {}
		if typeof(row["type"]) != TYPE_STRING or row["type"] not in ["DEER", "BOAR"]:
			return {}
		var claim: Dictionary = by_source[id]
		if int(row.owner) != int(claim.faction) or row.site != claim.site:
			return {}
		if typeof(row.position) != TYPE_ARRAY or row.position.size() != 3:
			return {}
		var position: Array = []
		for coord: Variant in row.position:
			if not _number(coord):
				return {}
			position.append(float(coord))
		if typeof(row.party) != TYPE_ARRAY or row.party.size() < int(claim.required):
			return {}
		var party: Array = []
		var members: Dictionary = {}
		for unit: Variant in row.party:
			if not _integer(unit, 1, MAX_ID):
				return {}
			var uid := int(unit)
			if members.has(uid):
				return {}
			members[uid] = true
			party.append(uid)
		for carrier: Variant in claim.carriers:
			if not members.has(int(carrier)):
				return {}
		seen[id] = true
		clean_rows.append({"id": id, "owner": int(row.owner), "site": row.site,
			"type": row["type"], "position": position, "party": party})
	if seen.size() != by_source.size():
		return {}
	clean_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	return {"version": 1, "next_source": next_source, "ledger": canonical_ledger, "rows": clean_rows}


## Parse untrusted JSON without silently accepting duplicate object keys.
static func validate_json(raw: String, allow_processing: bool = false) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(raw) != OK or not Ledger._unique_json_keys(raw):
		return {}
	return validate(parser.data,allow_processing)
