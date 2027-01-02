extends RefCounted
## Presentation only. Never spend or grant Food. Forecasts are not meals.
const Upkeep=preload("res://scripts/core/colony_upkeep.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
const Pen=preload("res://scripts/core/modular_pen_review.gd")
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")

static func enabled()->bool:
	return "--whole-day-ration-clarity-review" in OS.get_cmdline_user_args()

static func snapshot(state,fid:int)->Dictionary:
	if not state.factions.has(fid):return {}
	var mounts:float=Upkeep.mount_food_required(Upkeep.trained_mounts(state,fid))
	var due:float=state.get_daily_food_cost(fid)
	return {"stored":float(state.factions[fid].resources.get("food",0.0)),"daily":due,"mounts":mounts,"people":maxf(0.0,due-mounts)}

## Next interval, if current occupants and training persist. Breeding may cost more.
static func pen_feed_estimate(pen)->float:
	var feed:float=0.0
	if not is_instance_valid(pen) or pen.is_destroyed or not pen.is_constructed:return feed
	for animal in pen.get_herd():
		if animal.rider_unit_id!=0 or not Pen.contains(pen,animal.global_position,0.0,animal.animal_type):continue
		if animal.is_trained_mount(pen.faction_id) and animal.missed_rations<Farming.MISSED_RATION_LIMIT:continue
		feed+=Farming.FEED_COST
	return feed

static func summary(state,fid:int)->String:
	var s:=snapshot(state,fid)
	if s.is_empty():return "Food information unavailable."
	return "Tribal stores: %.1f Food (credited only).\nMidnight estimate: %.1f (people & militia %.1f, trained mounts %.1f).\nPen feed, breeding and captive upkeep are separate. Food in transit is not stored. Evening gatherings do not prove rations were paid."%[s.stored,s.daily,s.people,s.mounts]

static func pen_summary(state,pen)->String:
	var label:="Next regular feed estimate %.1f; breeding extra."%pen_feed_estimate(pen)
	if pen.building_type=="ANIMAL_PEN" and pen.faction_id==0 and (Saddle.enabled("DEER") or Saddle.enabled("BOAR")):
		label+=" Optional riding reserve %.1f (conservative buffer, not a bill)."%Saddle.reserve(state,pen)
	return label
