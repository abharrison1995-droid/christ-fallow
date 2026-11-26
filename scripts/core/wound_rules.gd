extends RefCounted
## Combat injuries shared by live humans and their distant simulation records.

const Data = preload("res://scripts/core/game_data.gd")

const INJURY_THRESHOLD := 0.12
const HEAVY_HEAD_THRESHOLD := 0.25
const LIMB_RECOVERY_DAYS := 2.0
const DAZE_SECONDS := 1.0
const HEAVY_DAZE_SECONDS := 3.0
const BLEED_HP_PER_SECOND := 0.45
const ARM_DAMAGE_MULT := 0.75
const ARM_COOLDOWN_MULT := 1.25
const LEG_SPEED_MULT := 0.75
const SHACK_RECOVERY_MULT := 4.0
const CAMPFIRE_RADIUS := 10.0
const SHACK_RADIUS := 6.5
const SHAMAN_RADIUS := 3.0


static func add_hit(wounds: Dictionary, damage_type: int, zone: int, damage_ratio: float) -> void:
	if damage_ratio < INJURY_THRESHOLD:
		return
	if damage_type == Data.DamageType.SLASH or damage_type == Data.DamageType.STAB:
		wounds["bleeding"] = true
	match zone:
		Data.HitZone.ARMS:
			wounds["arm_days"] = LIMB_RECOVERY_DAYS
		Data.HitZone.LEGS:
			wounds["leg_days"] = LIMB_RECOVERY_DAYS
		Data.HitZone.HEAD:
			if damage_type == Data.DamageType.BLUNT:
				var duration := HEAVY_DAZE_SECONDS if damage_ratio >= HEAVY_HEAD_THRESHOLD else DAZE_SECONDS
				wounds["daze_seconds"] = maxf(float(wounds.get("daze_seconds", 0.0)), duration)


static func advance(wounds: Dictionary, hp: float, seconds: float, day_length: float, recovery_mult: float = 1.0) -> float:
	var days := seconds * recovery_mult / maxf(day_length, 30.0)
	_count_down(wounds, "arm_days", days)
	_count_down(wounds, "leg_days", days)
	_count_down(wounds, "daze_seconds", seconds)
	if wounds.get("bleeding") == true and hp > 1.0:
		return maxf(1.0, hp - seconds * BLEED_HP_PER_SECOND)
	return hp


static func _count_down(wounds: Dictionary, key: String, elapsed: float) -> void:
	if not wounds.has(key):
		return
	var remaining := float(wounds[key]) - elapsed
	if remaining <= 0.0:
		wounds.erase(key)
	else:
		wounds[key] = remaining


static func is_valid_snapshot(wounds: Dictionary) -> bool:
	for key in wounds:
		if key == "bleeding":
			if wounds[key] is not bool or wounds[key] == false:
				return false
			continue
		var limit := HEAVY_DAZE_SECONDS if key == "daze_seconds" else LIMB_RECOVERY_DAYS
		var remaining: Variant = wounds[key]
		if key not in ["arm_days", "leg_days", "daze_seconds"] or (remaining is not float and remaining is not int):
			return false
		if not is_finite(float(remaining)) or remaining <= 0.0 or remaining > limit:
			return false
	return true


static func status(wounds: Dictionary) -> String:
	var labels := PackedStringArray()
	if wounds.has("bleeding"):
		labels.append("Bleeding")
	if wounds.has("arm_days"):
		labels.append("Arm injury")
	if wounds.has("leg_days"):
		labels.append("Leg injury")
	if wounds.has("daze_seconds"):
		labels.append("Dazed")
	return " · ".join(labels)
