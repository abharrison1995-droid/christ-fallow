extends RefCounted
## Isolated candidate policy. Only the review harness calls this, never the campaign.
const Housing=preload("res://scripts/core/housing_system.gd")
const Upkeep=preload("res://scripts/core/colony_upkeep.gd")
const Capital=preload("res://scripts/tools/capital_layout.gd")
const Town=preload("res://scripts/tools/regional_town_layout.gd")
const Data=preload("res://scripts/core/game_data.gd")

static func homes(state:Node,faction_id:int=0)->Dictionary:
	var capacity:=0
	var vacant_homes:=0
	var occupied:=0
	for hut in state.get_faction_buildings(faction_id,"SLEEPING_HUT",true):
		var slots:=Housing.rest_slots(state,hut,faction_id)
		var count:=slots.filter(func(p):return p.is_finite()).size()
		var residents:=Housing.occupants_of_hut(state,faction_id,hut)
		capacity+=count
		occupied+=residents.size()
		if count>0 and residents.is_empty():vacant_homes+=1
	return {"capacity":capacity,"occupied":occupied,"vacancies":capacity-occupied,"vacant_homes":vacant_homes}

static func queue_house(state:Node,city:Dictionary,plots:Array,region:String,centre:Vector3,yaw:float,faction_id:int=0)->Dictionary:
	var data:Dictionary=homes(state,faction_id)
	if data.vacancies>=2 and data.vacant_homes>0:return {"status":"reserve sufficient"}
	for b in state.get_faction_buildings(faction_id,"SLEEPING_HUT",false):
		if not b.is_constructed:return {"status":"already building"}
	var faction:Dictionary=state.factions[faction_id]
	var food:float=Upkeep.food_required(faction,state.get_faction_units(faction_id,true))
	if float(faction.resources.get("food",0))<food+2.0:return {"status":"ration reserve"}
	var costs:Dictionary=Data.BUILDINGS["SLEEPING_HUT"].costs
	if not state.can_afford(faction_id,costs,true):return {"status":"materials"}
	for i in plots.size():
		var plot:Dictionary=plots[i]
		var at:Vector3=Capital.find_site(state,plot.position,5.4,city.occupied,0.0)
		if not at.is_finite() or state.valley_layout.source.region_at(Capital.xy(at))!=region or not state.valley_nav.can_traverse(at,plot.access):continue
		var before:Dictionary=faction.resources.duplicate(true)
		if not state.spend_resources(faction_id,costs,true):return {"status":"materials"}
		var house:Node3D=state.faction_controllers[faction_id].spawn_building("SLEEPING_HUT",at,-yaw+(PI if plot.offset.y>=0 else 0),false)
		if not is_instance_valid(house):
			for k in costs:state.add_resource(faction_id,k,float(before[k])-float(faction.resources[k]))
			return {"status":"spawn failed"}
		Town.add_record(city,"growth_home_%02d"%city.buildings.size(),"SLEEPING_HUT","housing growth",house.global_position,centre,yaw,plot.offset,5.4)
		plots.remove_at(i)
		return {"status":"queued","house":house,"position":house.global_position,"before":before,"costs":costs}
	return {"status":"no dry connected plot"}
