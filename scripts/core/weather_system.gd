extends RefCounted
## O16 WeatherSystem & Environmental Hazards:
## Deterministic random Rain / Overcast / Storm days weighted by season,
## rain gameplay modifiers (crop growth boost, wet-ground stealth bonus),
## regional environmental hazards (Badlands ember vents, Siltfen Marsh bog mud),
## and rare alpha wildlife scaling.

enum WeatherType {
	CLEAR,
	OVERCAST,
	RAIN,
	STORM,
}

const WEATHER_NAMES := ["Clear", "Overcast", "Rain", "Storm"]
const RAIN_CROP_GROWTH_MULT := 1.18
const RAIN_STEALTH_DETECT_MULT := 0.85
const MARSH_BOG_SLOW_MULT := 0.82
const BADLANDS_VENT_DPS := 3.5

# Season rain probabilities (Spring, Summer, Autumn, Winter)
const SEASON_RAIN_CHANCE := [0.38, 0.18, 0.34, 0.26]
const SEASON_STORM_SHARE := [0.22, 0.33, 0.24, 0.16]

var weather_type: int = WeatherType.CLEAR
var rain_intensity: float = 0.0
var weather_day: int = 1
var last_roll_value: int = 0


func reset() -> void:
	weather_type = WeatherType.CLEAR
	rain_intensity = 0.0
	weather_day = 1
	last_roll_value = 0


func is_raining() -> bool:
	return weather_type == WeatherType.RAIN or weather_type == WeatherType.STORM


func get_weather_name() -> String:
	return WEATHER_NAMES[clampi(weather_type, 0, WEATHER_NAMES.size() - 1)]


func get_crop_growth_mult() -> float:
	if weather_type == WeatherType.STORM:
		return RAIN_CROP_GROWTH_MULT + 0.07
	if weather_type == WeatherType.RAIN:
		return RAIN_CROP_GROWTH_MULT
	return 1.0


func get_stealth_detect_mult() -> float:
	if weather_type == WeatherType.STORM:
		return 0.78
	if weather_type == WeatherType.RAIN:
		return RAIN_STEALTH_DETECT_MULT
	return 1.0


func set_weather(wtype: int, day_num: int = -1) -> void:
	weather_type = clampi(wtype, WeatherType.CLEAR, WeatherType.STORM)
	if day_num > 0:
		weather_day = day_num
	match weather_type:
		WeatherType.CLEAR: rain_intensity = 0.0
		WeatherType.OVERCAST: rain_intensity = 0.0
		WeatherType.RAIN: rain_intensity = 0.58
		WeatherType.STORM: rain_intensity = 0.95


## Deterministically rolls daily weather from (campaign_seed, day_count, season_index).
## Day 1 is always Clear so the Awakening tutorial opens under clear skies.
func roll_for_day(campaign_seed: int, day_count: int, season_idx: int) -> int:
	weather_day = maxi(1, day_count)
	if weather_day <= 1:
		set_weather(WeatherType.CLEAR, weather_day)
		last_roll_value = 0
		return weather_type
	var sidx: int = clampi(season_idx, 0, 3)
	var h: int = abs((campaign_seed * 1103515245 + weather_day * 12345 + sidx * 265443) % 1000)
	last_roll_value = h
	var roll: float = float(h) / 1000.0
	var rain_prob: float = float(SEASON_RAIN_CHANCE[sidx])
	var storm_prob: float = rain_prob * float(SEASON_STORM_SHARE[sidx])
	if roll < storm_prob:
		set_weather(WeatherType.STORM, weather_day)
	elif roll < rain_prob:
		set_weather(WeatherType.RAIN, weather_day)
	elif roll < rain_prob + 0.22:
		set_weather(WeatherType.OVERCAST, weather_day)
	else:
		set_weather(WeatherType.CLEAR, weather_day)
	return weather_type


## Returns movement multiplier for a unit at world_pos based on Siltfen Marsh bog mud.
## Fen-Tidal / Mire-Folk glide cleanly through marsh bogs without penalty.
static func terrain_hazard_speed_mult(state: Node, unit: Node, world_pos: Vector3) -> float:
	if state == null or state.valley_layout == null or not is_instance_valid(unit):
		return 1.0
	if unit.get("lineage") == GameData.Lineage.FEN_TIDAL and unit.get("is_caveman") != true:
		return 1.0
	# Only slow inside deterministic wet silt pockets in the authored marsh.
	var patch := sin(world_pos.x * 0.065) * cos(world_pos.z * 0.065)
	if patch <= 0.35 or state.valley_layout.source.region_at(Vector2(world_pos.x, world_pos.z)) != "marsh":
		return 1.0
	var footwear: Dictionary = GameData.FEET_DEFS.get(unit.get("equipped_feet_id"), {})
	return lerpf(MARSH_BOG_SLOW_MULT, 1.0, float(footwear.get("bog_resistance", 0.0)))


## Evaluates whether a world position in Embercrest Badlands is inside an active volcanic ember vent pulse.
## Returns damage per second (0.0 if safe or if Ash-Born lineage).
static func badlands_ember_vent_dps(state: Node, unit: Node, world_pos: Vector3, time_sec: float) -> float:
	if state == null or state.valley_layout == null or not is_instance_valid(unit):
		return 0.0
	var reg: String = state.valley_layout.region_at(Vector2(world_pos.x, world_pos.z))
	if reg != "badlands":
		return 0.0
	if int(unit.get("lineage")) == GameData.Lineage.ASH_WALKER and not (unit.get("is_caveman") == true):
		return 0.0
	# Periodic vent flare every 12 seconds lasting 3 seconds at specific volcanic hotspots
	var cycle := fmod(maxf(0.0, time_sec), 12.0)
	if cycle > 3.0:
		return 0.0
	var hotspot := sin(world_pos.x * 0.09) * sin(world_pos.z * 0.09)
	if hotspot > 0.78:
		return BADLANDS_VENT_DPS
	return 0.0


## Promotes a wildlife entity to a rare Regional Alpha with boosted scale, HP, damage, and trophy yield.
static func promote_rare_alpha(animal: Node) -> bool:
	if not is_instance_valid(animal):
		return false
	if animal.get("is_rare_alpha") == true:
		return false
	animal.set("is_rare_alpha", true)
	if animal.get("max_hp") != null:
		var new_max: float = float(animal.get("max_hp")) * 1.45
		animal.set("max_hp", new_max)
		animal.set("hp", new_max)
	if animal.get("damage") != null:
		animal.set("damage", float(animal.get("damage")) * 1.30)
	if animal is Node3D:
		(animal as Node3D).scale *= 1.20
	return true


func serialize() -> Dictionary:
	return {
		"weather_type": weather_type,
		"rain_intensity": snappedf(rain_intensity, 0.01),
		"weather_day": weather_day,
		"last_roll_value": last_roll_value,
	}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty():
		return
	var wt: int = clampi(int(data.get("weather_type", WeatherType.CLEAR)), WeatherType.CLEAR, WeatherType.STORM)
	var wd: int = maxi(1, int(data.get("weather_day", 1)))
	set_weather(wt, wd)
	if data.has("rain_intensity"):
		rain_intensity = clampf(float(data["rain_intensity"]), 0.0, 1.0)
	last_roll_value = maxi(0, int(data.get("last_roll_value", 0)))
