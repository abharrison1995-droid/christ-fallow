extends RefCounted
## O14A Daily Cycle: 6-band behavioral schedule, player exhaustion gate (02:00), and 12-step physical sleep transition.

enum Band {
	MORNING_AWAKE,   # 06:00 - 08:00
	WORKDAY,         # 08:00 - 17:00
	WIND_DOWN,       # 17:00 - 19:00
	EVENING_SOCIETY, # 19:00 - 22:00
	NIGHT_WATCH,     # 22:00 - 02:00
	EXHAUSTED,       # 02:00+ (after 20 in-game hours awake)
}

const WAKE_HOUR := 6.0
const DAYS_PER_SEASON := 4
const DAYS_PER_YEAR := DAYS_PER_SEASON * 4
const EXHAUSTION_HOURS_AWAKE := 20.0
## Job 34: tiredness is a soft cap, never a collapse. Past 20 hours awake every action still works, but the
## Chieftain's own yields fall to this share, stamina refills at this share and no XP is earned until rest.
const TIRED_YIELD := 0.5
const TIRED_STAMINA_RECOVERY := 0.5
const SLEEP_INTERACT_RADIUS := 4.8

const BAND_NAMES := {
	Band.MORNING_AWAKE: "Morning Awakening",
	Band.WORKDAY: "Productive Workday",
	Band.WIND_DOWN: "Wind-Down & Supper",
	Band.EVENING_SOCIETY: "Evening Society",
	Band.NIGHT_WATCH: "Night & Watch",
	Band.EXHAUSTED: "Exhausted (Rest at Camp)",
}


## The settlement observes holidays between dawns, even though accounting closes at midnight.
static func dawn_day(day: int, hour: float) -> int:
	return maxi(1, day - (1 if hour < WAKE_HOUR else 0))


static func band_for_hour(hour: float, is_exhausted: bool = false) -> int:
	if is_exhausted:
		return Band.EXHAUSTED
	var h := fposmod(hour, 24.0)
	if h >= 6.0 and h < 8.0:
		return Band.MORNING_AWAKE
	if h >= 8.0 and h < 17.0:
		return Band.WORKDAY
	if h >= 17.0 and h < 19.0:
		return Band.WIND_DOWN
	if h >= 19.0 and h < 22.0:
		return Band.EVENING_SOCIETY
	return Band.NIGHT_WATCH


static func band_name(band: int) -> String:
	return str(BAND_NAMES.get(band, "Daytime"))


static func advance_awake_clock(state: Node, hours_delta: float) -> void:
	if state == null or not state.game_active or state.is_paused or state.campaign_finished:
		return
	if hours_delta <= 0.0:
		return
	var fatigue: float = 1.0 - state.festival_buff("winter", 0.20, 0.30)
	state.hours_awake = minf(24.0, float(state.hours_awake) + hours_delta * fatigue)
	if not bool(state.is_exhausted) and float(state.hours_awake) >= EXHAUSTION_HOURS_AWAKE:
		state.is_exhausted = true
		state.push_log("Exhausted (02:00): half yields, slow stamina and no XP until you rest at your Sleeping Hut or Campfire bedroll ([E]).", "warning")


## True while the Chieftain earns XP. Exhaustion stops XP; every other action stays open at a lower yield.
static func gains_xp(state: Node, faction_id: int = 0) -> bool:
	return state == null or faction_id != 0 or not bool(state.is_exhausted)


## The share of a harvest the Chieftain's own hands bring in.
static func tired_yield(state: Node) -> float:
	return TIRED_YIELD if state != null and bool(state.is_exhausted) else 1.0


## The share of the usual stamina refill while tired.
static func stamina_recovery(state: Node) -> float:
	return TIRED_STAMINA_RECOVERY if state != null and bool(state.is_exhausted) else 1.0


static func exhaustion_message(action_label: String = "act") -> String:
	return "Exhausted: you %s at half yield. Rest at your Sleeping Hut or Campfire bedroll ([E])." % action_label


static func find_sleep_spot(state: Node, from_pos: Vector3) -> Dictionary:
	if state == null or not state.factions.has(0):
		return {}
	# 1. Nearby constructed Sleeping Hut (preferred)
	var best_hut: Node3D = null
	var best_d2 := SLEEP_INTERACT_RADIUS * SLEEP_INTERACT_RADIUS
	for b in state.get_faction_buildings(0, "SLEEPING_HUT", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var d2: float = from_pos.distance_squared_to((b as Node3D).global_position)
		if d2 <= best_d2:
			best_d2 = d2
			best_hut = b as Node3D
	if best_hut != null:
		return {"kind": "SLEEPING_HUT", "node": best_hut, "pos": best_hut.global_position}
	# 2. Fallback Campfire bedroll (prevents softlocks if no huts exist)
	var best_fire: Node3D = null
	best_d2 = SLEEP_INTERACT_RADIUS * SLEEP_INTERACT_RADIUS
	for b in state.get_faction_buildings(0, "CAMPFIRE", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var d2: float = from_pos.distance_squared_to((b as Node3D).global_position)
		if d2 <= best_d2:
			best_d2 = d2
			best_fire = b as Node3D
	if best_fire != null:
		return {"kind": "CAMPFIRE_BEDROLL", "node": best_fire, "pos": best_fire.global_position}
	return {}


static func can_sleep_now(state: Node) -> String:
	if state == null or not state.game_active or state.campaign_finished:
		return "Campaign not active."
	if state.has_method("custom_battle_refusal") and not str(state.custom_battle_refusal()).is_empty():
		return str(state.custom_battle_refusal())
	if state.is_arena_bout_active():
		return "Finish the Trial Arena bout before sleeping."
	if not state._conquest_pending_factions.is_empty():
		return "Resolve pending conquest before sleeping."
	var h: float = fposmod(float(state.time_of_day), 24.0)
	if not bool(state.is_exhausted) and h >= 6.0 and h < 19.0:
		return "You can rest at camp after 19:00 or once exhausted."
	return ""


## Executes the idempotent 12-step sleep & daily accounting boundary.
static func execute_sleep_transition(state: Node, autosave_path: String = "") -> Dictionary:
	var err: String = can_sleep_now(state)
	if not err.is_empty():
		return {"ok": false, "reason": err}
	var before_day: int = int(state.day_count)

	# Steps 1-2: Preserve carried cargo from player workers and release transient work leases
	for u in state.get_faction_units(0, true):
		if is_instance_valid(u) and float(u.get("_carry_amount")) > 0.0 and not str(u.get("_carry_type")).is_empty():
			state.add_resource(0, str(u._carry_type), float(u._carry_amount), "PRODUCTION")
			u._carry_amount = 0.0
			u._carry_type = ""
	if state.get("activity_registry") != null:
		state.activity_registry.clear_transient_work()

	# Steps 3-10: Settle the day exactly once (idempotent via last_settled_day).
	# If sleeping after midnight (00:00-05:59), midnight already settled yesterday and incremented day_count,
	# so wake cleanly at 06:00 of the current day without double-charging rations or skipping a day.
	var hour_now: float = fposmod(float(state.time_of_day), 24.0)
	if hour_now >= WAKE_HOUR:
		if int(state.last_settled_day) < before_day:
			state.day_count = before_day + 1
			state._on_new_day()
		else:
			state.day_count = before_day + 1

	# Step 11: Advance clock to 06:00 Dawn, clear exhaustion, refresh living tribe needs
	state.time_of_day = WAKE_HOUR
	state.current_phase = GameData.SchedulePhase.DAY_WORK
	state.is_exhausted = false
	state.hours_awake = 0.0
	for fid in state.factions.keys():
		for u in state.get_faction_units(int(fid), true):
			if is_instance_valid(u) and not u.is_wounded:
				u.energy = minf(100.0, float(u.energy) + 55.0)
				u.heal(15.0)
	state.sync_festival_dawn()
	# Player nodes due by dawn stand again before the wake-up and its autosave.
	if state.has_method("refresh_player_nodes"):
		state.refresh_player_nodes()
	state.time_changed.emit(state.time_of_day, state.day_count, state.current_phase)
	state.push_log("Dawn of Day %d (06:00). Your tribe awakens rested." % int(state.day_count), "success")

	# Step 12: Optional autosave after all prior steps succeed
	if not autosave_path.is_empty():
		state.save_game(autosave_path)

	return {"ok": true, "day": int(state.day_count), "report": state.daily_report.latest_report.duplicate(true)}
