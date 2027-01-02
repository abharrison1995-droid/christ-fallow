extends RefCounted
## Pure data. IDs are JSON-safe integers; source and site IDs are persistent strings.

const MAX_ID := 9007199254740991
const MAX_CARRIERS := 64
const VERSION := 1
const ACQUIRED := "acquired"
const CARRIED := "carried"
const STATION := "station"
const READY := "ready"
const CLAIMED := "claimed"
const STATES := [ACQUIRED, CARRIED, STATION, READY, CLAIMED]
const KEYS := ["food", "hide", "bone"]
const RECORD_KEYS := ["id", "source", "site", "faction", "required", "state", "carriers", "input", "output", "delivered", "converted"]

var _next_id: int = 1
var _claims: Dictionary = {}
var _sources: Dictionary = {}
var _reserved: Dictionary = {}


static func _integer(value: Variant, low: int, high: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var n := float(value)
	return is_finite(n) and n >= float(low) and n <= float(high) and n == floor(n)


static func _token(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var s: String = value
	if s.is_empty() or s.length() > 128:
		return false
	for i in range(s.length()):
		var c := s.unicode_at(i)
		if not ((c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c in [45, 46, 58, 95]):
			return false
	return true


static func _payload(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = value
	if d.size() != KEYS.size():
		return false
	for key: String in KEYS:
		if not d.has(key) or (typeof(d[key]) != TYPE_INT and typeof(d[key]) != TYPE_FLOAT):
			return false
		var n := float(d[key])
		if not is_finite(n) or n < 0.0:
			return false
	return true


static func _copy_payload(value: Dictionary) -> Dictionary:
	return {"food": float(value.food), "hide": float(value.hide), "bone": float(value.bone)}


static func _ids(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY:
		return false
	var seen: Dictionary = {}
	for v: Variant in value:
		if not _integer(v, 1, MAX_ID):
			return false
		var id := int(v)
		if seen.has(id):
			return false
		seen[id] = true
	return true


func _owned(id: int, site: String, faction: int) -> Dictionary:
	if not _claims.has(id):
		return {}
	var r: Dictionary = _claims[id]
	if r.site != site or r.faction != faction:
		return {}
	return r


## source must identify one actual death globally for the lifetime of this ledger.
## Returns -1 on rejection. IDs and source tokens are never recycled.
func acquire(source: String, site: String, faction: int, payload: Dictionary, required: int) -> int:
	if not _token(source) or not _token(site) or not _integer(faction, 0, MAX_ID):
		return -1
	if not _payload(payload) or required < 1 or required > MAX_CARRIERS or _sources.has(source) or _next_id >= MAX_ID:
		return -1
	var id := _next_id
	_next_id += 1
	_claims[id] = {
		"id": id, "source": source, "site": site, "faction": faction,
		"required": required, "state": ACQUIRED, "carriers": [],
		"input": _copy_payload(payload), "output": null, "delivered": null, "converted": false
	}
	_sources[source] = id
	return id


## living is the caller's current authoritative set of living eligible IDs.
## A group is reserved atomically and must have exactly the requested size.
func reserve(id: int, site: String, faction: int, group: Array, living: Array) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != ACQUIRED or not r.carriers.is_empty():
		return false
	if not _ids(group) or not _ids(living) or group.size() != int(r.required):
		return false
	for v: Variant in group:
		if not living.has(v) or _reserved.has(int(v)):
			return false
	r.carriers = group.duplicate()
	for v: Variant in group:
		_reserved[int(v)] = id
	return true


func _group_alive(r: Dictionary, living: Array) -> bool:
	if not _ids(living) or r.carriers.size() != int(r.required):
		return false
	for v: Variant in r.carriers:
		if not living.has(v):
			return false
	return true


func begin_carry(id: int, site: String, faction: int, living: Array) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != ACQUIRED or not _group_alive(r, living):
		return false
	r.state = CARRIED
	return true


func _clear_group(r: Dictionary) -> void:
	for v: Variant in r.carriers:
		_reserved.erase(int(v))
	r.carriers = []


## Interruption preserves payload. Caller must reconcile the physical location.
func release(id: int, site: String, faction: int) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.carriers.is_empty() or r.state not in [ACQUIRED, CARRIED]:
		return false
	_clear_group(r)
	r.state = ACQUIRED
	return true


## A lost carrier invalidates the whole group. No payload is credited or discarded.
func carrier_lost(id: int, site: String, faction: int, carrier: int) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or not r.carriers.has(carrier):
		return false
	return release(id, site, faction)


## Call only after the world confirms arrival at the correct processing station.
func arrive(id: int, site: String, faction: int, living: Array) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != CARRIED or not _group_alive(r, living):
		return false
	_clear_group(r)
	r.state = STATION
	return true


## A lost preparation station may return the SAME unprocessed carcass to pickup.
## Caller must retain its physical location and require an actual new haul.
func reopen_raw_station(id: int, site: String, faction: int) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != STATION or not r.carriers.is_empty() or r.output != null or r.delivered != null or r.converted:
		return false
	r.state = ACQUIRED
	return true


## Default is identity. An explicit conversion is the caller's approved recipe.
func process_claim(id: int, site: String, faction: int, conversion: Variant = null) -> bool:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != STATION:
		return false
	if conversion != null and not _payload(conversion):
		return false
	r.output = _copy_payload(r.input if conversion == null else conversion)
	r.converted = conversion != null
	r.state = READY
	return true


## Read-only preview for the caller's synchronous credit transaction.
func preview_deposit(id: int, site: String, faction: int) -> Dictionary:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != READY:
		return {}
	return r.output.duplicate(true)


## Terminal consume. Caller credits exactly the returned payload once in the same
## synchronous transaction. Empty means rejected and must never be credited.
func claim_deposit(id: int, site: String, faction: int) -> Dictionary:
	var r := _owned(id, site, faction)
	if r.is_empty() or r.state != READY:
		return {}
	r.delivered = r.output.duplicate(true)
	r.state = CLAIMED
	return r.delivered.duplicate(true)


func inspect_claim(id: int, site: String, faction: int) -> Dictionary:
	var r := _owned(id, site, faction)
	return r.duplicate(true)


func to_json() -> String:
	var records: Array = []
	for id in range(1, _next_id):
		records.append(_claims[id].duplicate(true))
	return JSON.stringify({"version": VERSION, "next_id": _next_id, "claims": records}, "", true, true)


static func _same_keys(d: Dictionary, keys: Array) -> bool:
	if d.size() != keys.size():
		return false
	for key: Variant in keys:
		if not d.has(key):
			return false
	return true


static func _same_payload(a: Dictionary, b: Dictionary) -> bool:
	for key: String in KEYS:
		if float(a[key]) != float(b[key]):
			return false
	return true


# Godot's JSON parser accepts repeated object keys. Reject them before using
# the parsed value, including keys that differ only by JSON escape spelling.
static func _unique_json_keys(raw: String) -> bool:
	var stack: Array = []
	var i := 0
	while i < raw.length():
		var c := raw.unicode_at(i)
		if c == 34:
			var start := i
			i += 1
			while i < raw.length() and raw.unicode_at(i) != 34:
				if raw.unicode_at(i) == 92:
					i += 1
				i += 1
			if i >= raw.length():
				return false
			if not stack.is_empty():
				var frame: Dictionary = stack.back()
				if frame.object and frame.expect_key:
					var key_parser := JSON.new()
					if key_parser.parse(raw.substr(start, i - start + 1)) != OK:
						return false
					var key: Variant = key_parser.data
					if typeof(key) != TYPE_STRING or frame.seen.has(key):
						return false
					frame.seen[key] = true
					frame.expect_key = false
		elif c == 123:
			stack.append({"object": true, "expect_key": true, "seen": {}})
		elif c == 91:
			stack.append({"object": false, "expect_key": false, "seen": {}})
		elif c == 125 or c == 93:
			if stack.is_empty():
				return false
			stack.pop_back()
		elif c == 44 and not stack.is_empty():
			var top: Dictionary = stack.back()
			if top.object:
				top.expect_key = true
		i += 1
	return stack.is_empty()

## Fail closed. Builds temporary indexes and swaps only after complete validation.
## No partial restore, even when called on a populated ledger.
func restore_json(raw: String) -> bool:
	var parser := JSON.new()
	if parser.parse(raw) != OK or not _unique_json_keys(raw):
		return false
	var parsed: Variant = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var root: Dictionary = parsed
	if not _same_keys(root, ["version", "next_id", "claims"]):
		return false
	if not _integer(root.version, VERSION, VERSION) or not _integer(root.next_id, 1, MAX_ID):
		return false
	if typeof(root.claims) != TYPE_ARRAY:
		return false
	var rows: Array = root.claims
	if int(root.next_id) != rows.size() + 1:
		return false
	var claims: Dictionary = {}
	var sources: Dictionary = {}
	var reserved: Dictionary = {}
	for index in range(rows.size()):
		if typeof(rows[index]) != TYPE_DICTIONARY:
			return false
		var r: Dictionary = rows[index]
		if not _same_keys(r, RECORD_KEYS) or not _integer(r.id, index + 1, index + 1):
			return false
		if not _token(r.source) or not _token(r.site) or not _integer(r.faction, 0, MAX_ID):
			return false
		if sources.has(r.source) or not _integer(r.required, 1, MAX_CARRIERS):
			return false
		if typeof(r.state) != TYPE_STRING or r.state not in STATES or typeof(r.converted) != TYPE_BOOL:
			return false
		if not _payload(r.input) or not _ids(r.carriers):
			return false
		var group: Array = r.carriers
		if not group.is_empty() and (r.state not in [ACQUIRED, CARRIED] or group.size() != int(r.required)):
			return false
		if r.state == CARRIED and group.is_empty():
			return false
		if r.state in [ACQUIRED, CARRIED, STATION]:
			if r.output != null or r.delivered != null or r.converted:
				return false
		else:
			if not _payload(r.output):
				return false
			if not r.converted and not _same_payload(r.input, r.output):
				return false
			if r.state == READY and r.delivered != null:
				return false
			if r.state == CLAIMED:
				if not _payload(r.delivered) or not _same_payload(r.output, r.delivered):
					return false
		var id := index + 1
		for v: Variant in group:
			if reserved.has(int(v)):
				return false
			reserved[int(v)] = id
		var clean: Dictionary = r.duplicate(true)
		clean.id = id
		clean.faction = int(r.faction)
		clean.required = int(r.required)
		clean.carriers = []
		for v: Variant in group:
			clean.carriers.append(int(v))
		clean.input = _copy_payload(r.input)
		if r.output != null:
			clean.output = _copy_payload(r.output)
		if r.delivered != null:
			clean.delivered = _copy_payload(r.delivered)
		claims[id] = clean
		sources[r.source] = id
	_claims = claims
	_sources = sources
	_reserved = reserved
	_next_id = int(root.next_id)
	return true
