extends RefCounted
## G1 is a disposable title sandbox, not the authored campaign Gauntlet.
const FLAG := "--gauntlet-review"
const MODE := "ochre_ring_g1"
const SEED := 46192
const Points = preload("res://scripts/core/battle_points.gd")

static func enabled() -> bool:
	return FLAG in OS.get_cmdline_user_args()

static func kit() -> Dictionary:
	var result := {}
	for slot in Points.SLOTS:
		result[slot] = "UNARMED" if slot == "equipped_weapon_id" else "NONE"
	return result

static func setup() -> Dictionary:
	return {"gauntlet_mode": MODE, "seed": SEED, "gauntlet_attempt": 1,
		"sandbox": {"kit": kit(), "mount": "NONE", "foes": [{"type": "HUMAN", "level": 1, "kit": kit()}]}}

static func valid(candidate: Dictionary) -> bool:
	return enabled() and candidate.get("gauntlet_mode") == MODE and candidate.get("seed") == SEED \
		and candidate.get("sandbox") == setup().sandbox and candidate.get("gauntlet_attempt", 0) is int \
		and candidate.gauntlet_attempt >= 1 and candidate.get("lineage", GameData.Lineage.CRAG_BORN) == GameData.Lineage.CRAG_BORN

static func active(state) -> bool:
	return enabled() and state.is_custom_battle() and state.custom_battle.get("gauntlet_mode") == MODE

static func rival_rolls() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 1
	return {"base_hp_stat": rng.randf_range(88.0, 114.0), "base_melee_stat": rng.randf_range(9.5, 14.5),
		"base_ranged_stat": rng.randf_range(8.5, 13.5), "morale": rng.randf_range(72.0, 86.0)}

static func verdict(player_ko: bool, rival_ko: bool) -> String:
	if player_ko and rival_ko:
		return "draw"
	if player_ko:
		return "loss"
	return "win" if rival_ko else ""

static func title(result: String) -> String:
	return {"win": "Ash — victory", "loss": "Ash — knocked out", "draw": "Both down — draw", "void": "Bout unavailable — retry"}.get(result, "Bout unavailable — retry")
