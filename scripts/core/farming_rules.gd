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
const TAME_CHANCES := {"DEER": 0.82, "BOAR": 0.62, "MAMMOTH": 0.40}
const MOUNTS := {
	"MAMMOTH": {"min_level": 11, "speed_mult": 1.15, "seat": Vector3(0, 2.76, 0.06), "leg_spread": 63.0},
	"BOAR": {"min_level": 9, "speed_mult": 1.32, "seat": Vector3(0, 1.49, 0.15), "leg_spread": 35.0},
	"DEER": {"min_level": 7, "speed_mult": 1.58, "seat": Vector3(0, 1.52, 0.12), "leg_spread": 18.0},
}
