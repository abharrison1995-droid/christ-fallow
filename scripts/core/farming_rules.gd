extends RefCounted
## Shared limits for farm work, livestock, and their save fields.

enum CropStage { EMPTY, GROWING, RIPE }
enum CropWait { NONE, NO_FIELD, OUT_OF_RANGE, GROWING, CLAIMED, BLOCKED }

const CROP_GROW_TIME := GameData.DAY_LENGTH_SECONDS
const CROP_TEND_FRACTION := 0.35
const CROP_TEND_BOOST := CROP_GROW_TIME * (7.0 / 48.0)
const CROP_WORK_TIMES := [2.0, 1.5, 2.5]
const CROP_WORK_RADIUS := 2.7
const CROP_RESERVATION_TIME := 2.0
const CROP_APPROACH_PROGRESS := 0.4
const CROP_RETRY_DELAY := 5.0
const PEN_CAPACITY := 6
const PEN_INTERVAL := GameData.DAY_LENGTH_SECONDS * 0.10
const PEN_RADIUS := 4.0
const FEED_COST := 2.0
const BREED_COST := 6.0
const MATURITY_TIME := GameData.DAY_LENGTH_SECONDS * 0.25
const MOUNT_TRAINING := 2
const TAME_COST := 8.0
const TAME_CHANCES := {"DEER": 0.82, "BOAR": 0.62, "MAMMOTH": 0.40, "TRICERATOPS": 0.35,
	"AZHDARCHID": 0.30, "TERATORN": 0.45}
const ROOST_CAPACITY := 4
const ROOST_RADIUS := 8.0
# Owner-approved blockout seats are actor-local.
const BLOCKOUT_SEATS := {
	"TRICERATOPS": Vector3(0.0, 1.82, 0.22),
	"AZHDARCHID": Vector3(0.0, 1.72, 0.15),
	"TERATORN": Vector3(0.0, 1.25, 0.10),
}
# First-person eye offset in the saddle of a flyer: up, then back (C13).
const FLYER_EYE := Vector3(0.0, 0.10, 0.10)
const TERATORN_EYE := Vector3(0.0, -0.24, 0.10)
const MOUNTS := {
	"TRICERATOPS": {"min_level": 12, "speed_mult": 1.25, "seat": BLOCKOUT_SEATS["TRICERATOPS"], "leg_spread": 50.0},
	"MAMMOTH": {"min_level": 11, "speed_mult": 1.15, "seat": Vector3(0, 2.76, 0.06), "leg_spread": 63.0},
	"BOAR": {"min_level": 9, "speed_mult": 1.32, "seat": Vector3(0, 1.49, 0.15), "leg_spread": 35.0},
	"DEER": {"min_level": 7, "speed_mult": 1.58, "seat": Vector3(0, 1.52, 0.12), "leg_spread": 18.0},
	"TERATORN": {"min_level": 13, "speed_mult": 1.0, "seat": BLOCKOUT_SEATS["TERATORN"], "leg_spread": 28.0, "fp_eye": TERATORN_EYE},
	"AZHDARCHID": {"min_level": 14, "speed_mult": 1.0, "seat": BLOCKOUT_SEATS["AZHDARCHID"], "leg_spread": 38.0, "fp_eye": FLYER_EYE},
}

## Approved O11 rules for all six species. A species can be tamed, ridden or saved only once it is
## in MOUNTS, TAME_CHANCES and GameData.WILDLIFE_DATA. Flyers live at a Sky Roost instead of a pen.
enum MountClass { SMALL, LARGE }
const CAVALRY_CLASSES := [GameData.WarriorClass.SPEARMAN, GameData.WarriorClass.JAVELINEER]
const SCOUT_CLASSES := [GameData.WarriorClass.ARCHER, GameData.WarriorClass.JAVELINEER]
const MOUNT_RULES := {
	"DEER": {"min_level": 7, "class": MountClass.SMALL, "ration": 2.0, "turn_rate": 240.0,
		"rider_classes": CAVALRY_CLASSES, "rider_rank": 3},
	"BOAR": {"min_level": 9, "class": MountClass.SMALL, "ration": 3.0, "turn_rate": 200.0,
		"rider_classes": CAVALRY_CLASSES, "rider_rank": 3},
	"MAMMOTH": {"min_level": 11, "class": MountClass.LARGE, "ration": 5.0, "turn_rate": 70.0},
	"TRICERATOPS": {"min_level": 12, "class": MountClass.LARGE, "ration": 5.0, "turn_rate": 90.0,
		"rider_classes": CAVALRY_CLASSES, "rider_rank": 3, "bond_cap": 4},
	"TERATORN": {"min_level": 13, "class": MountClass.SMALL, "ration": 3.0, "turn_rate": 80.0,
		"rider_classes": SCOUT_CLASSES, "rider_rank": 2, "bond_cap": 2},
	"AZHDARCHID": {"min_level": 14, "class": MountClass.LARGE, "ration": 4.0, "turn_rate": 60.0},
}
const MOUNT_ACCELERATION := 6.0
## Approved gallop and large-mount impact values (C10-C12).
const GALLOP_MULT := 1.40
const GALLOP_SECONDS := {"DEER": 20.0, "BOAR": 16.0, "TRICERATOPS": 14.0, "MAMMOTH": 12.0}
const GALLOP_REFILL_SECONDS := 30.0
const GALLOP_RESTART := 0.15
const TRAMPLE_DAMAGE := 10.0
const TRAMPLE_KNOCKBACK := 5.0
const HORN_DAMAGE := 40.0
const HORN_KNOCKBACK := 11.0
## Head hits on a Triceratops meet its frill (C16).
const FRILL_HEAD_MULT := 0.75
const RIDING_DRILL_TIME := GameData.DAY_LENGTH_SECONDS * 0.5
const MISSED_RATION_LIMIT := 2
const LARGE_MOUNT_SLOPE_DEGREES := 30.0
const LARGE_MOUNT_WADE_DEPTH := 1.2

## Flyer turn rates are in MOUNT_RULES. Drain and recovery values are multiples of the cruise drain.
const FLIGHT := {
	"TERATORN": {"cruise_time": 240.0, "climb_speed": 3.5, "glide_drain": 0.5},
	"AZHDARCHID": {"cruise_time": 480.0, "climb_speed": 5.0, "glide_drain": 0.25},
}
const FLIGHT_SPEED := 14.0
const FLIGHT_GLIDE_SPEED := 8.0
const FLIGHT_DESCENT := 6.0
const FLIGHT_LOW_STAMINA := 0.25
const FLIGHT_TRAVEL_STAMINA := 0.15
const FLIGHT_CLIMB_DRAIN := 1.5
const FLIGHT_RECOVERY := 2.0
const FLIGHT_MIN_HEIGHT := 12.0
const FLIGHT_MAX_HEIGHT := 50.0
const FLIGHT_LOOK_AHEAD := 2.0
const FLIGHT_SIGHT := 150.0
const FLIGHT_TARGET_HEIGHT := 3.0
const TAKEOFF_BUILDING_CLEARANCE := 6.0
const LANDING_CAMP_RADIUS := 80.0
const FORCED_LANDING_HP := 0.25
const FORCED_LANDING_DESCENT := 6.0
const FORCED_LANDING_RANGE := 200.0
const DYING_FLYER_DESCENT := 12.0
const SCOUT_TRAVEL_HEIGHT := 40.0
const SCOUT_LAP_HEIGHT := 14.0
const SCOUT_LAP_TIME := 20.0
const SCOUT_RETREAT_HP := 0.5
## A scout lands to rest here instead of gliding on to an empty pool.
const SCOUT_REST_STAMINA := 0.2


static func mount_ration(species: String) -> float:
	return float(MOUNT_RULES[species]["ration"]) if MOUNT_RULES.has(species) else 0.0


## The building a tamed animal lives at, and how close it must be to be fed there.
static func home_building(species: String) -> String:
	return "SKY_ROOST" if FLIGHT.has(species) else "ANIMAL_PEN"


static func home_radius(species: String) -> float:
	return ROOST_RADIUS if FLIGHT.has(species) else PEN_RADIUS


static func is_large_mount(species: String) -> bool:
	return MOUNT_RULES.has(species) and MOUNT_RULES[species]["class"] == MountClass.LARGE


## Most warrior bonds a tribe may hold with a species, or -1 without a limit. The chieftain is not counted.
static func bond_cap(species: String) -> int:
	var rules: Dictionary = MOUNT_RULES.get(species, {})
	return int(rules.get("bond_cap", -1)) if rules.has("rider_classes") else 0


## Whether a warrior may take a new bond. `bonds` counts live, travelling and simplified members.
static func can_bond_warrior(species: String, tribe_level: int, warrior_class: int, rank: int, bonds: int) -> bool:
	var cap := bond_cap(species)
	if cap == 0 or (cap > 0 and bonds >= cap):
		return false
	var rules: Dictionary = MOUNT_RULES[species]
	return tribe_level >= int(rules["min_level"]) and rank >= int(rules["rider_rank"]) \
		and warrior_class in rules["rider_classes"]


## Share of a scout's stamina that a straight cruise of this length takes, with a small reserve.
static func flight_cost(species: String, distance: float) -> float:
	return distance / FLIGHT_SPEED / flight_time(species, false) + 0.02


## Cruise seconds on full stamina. The chieftain outlasts a scout on the same bird.
static func flight_time(species: String, chieftain: bool) -> float:
	if not FLIGHT.has(species):
		return 0.0
	return float(FLIGHT[species]["cruise_time"]) * (1.5 if chieftain and species == "TERATORN" else 1.0)
