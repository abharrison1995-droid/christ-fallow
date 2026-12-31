extends RefCounted
## Opt-in city preview only. Extend existing tribe-specific home clusters
## on real dry terrain before paving and fortifications are fitted.
const Capital=preload("res://scripts/tools/capital_layout.gd")
const Regional=preload("res://scripts/tools/regional_capital_layout.gd")
const Housing=preload("res://scripts/core/housing_system.gd")


static func extend_homes(state:Node,city:Dictionary,region:String,centre:Vector3,yaw:float,residents:int)->Dictionary:
	var target:=ceili(residents/2.0)+3
	var added:=0
	var initial:int=state.get_faction_buildings(0,"SLEEPING_HUT",true).size()
	var seeds:Array[Vector3]=[]
	for row in city.buildings:
		if row.type=="SLEEPING_HUT":
			seeds.append(row.pos)
	var candidates:Array[Vector2]=[]
	# Respect the existing civic core and keep extensions along the local
	# housing perimeter; the actual region's footprint and terrain decide.
	for r in [27.0,33.0,39.0,44.0]:
		for i in 24:
			candidates.append(Vector2.from_angle(i*TAU/24.0)*r)
	candidates.sort_custom(func(a,b):return _cost(a,seeds,centre,yaw)<_cost(b,seeds,centre,yaw))
	for offset in candidates:
		if initial+added>=target:
			break
		var at:=Capital.find_site(state,centre+Regional.rot(offset,yaw),3.65,city.occupied,2.0)
		if not at.is_finite() or state.valley_layout.source.region_at(Capital.xy(at))!=region or (city.rally.is_finite() and at.distance_to(city.rally)<8.0):
			continue
		if seeds.any(func(q):return Capital.xy(q).distance_to(Capital.xy(at))<7.65):
			continue
		var angle:float=-yaw+(PI if offset.y>=0 else 0.0)
		var hut:Node3D=state.faction_controllers[0].spawn_building("SLEEPING_HUT",at,angle,true)
		if not is_instance_valid(hut):
			continue
		at=hut.global_position
		added+=1
		seeds.append(at)
		city.occupied.append({"pos":at,"radius":2.4})
		city.buildings.append({"id":"family_home_%02d"%added,"type":"SLEEPING_HUT","zone":"family housing extension","pos":at,"x":at.x-centre.x,"y":at.y-centre.y,"z":at.z-centre.z,"radius":2.4,"intended":offset})
	return {"initial":initial,"added":added,"target":target,"actual":initial+added}


static func _cost(offset:Vector2,seeds:Array[Vector3],centre:Vector3,yaw:float)->float:
	var at:=centre+Regional.rot(offset,yaw)
	var nearest:=INF
	for h in seeds:
		nearest=minf(nearest,Capital.xy(h).distance_to(Capital.xy(at)))
	return nearest+offset.length()*0.12


static func usable_capacity(state:Node)->int:
	var total:=0
	for hut in state.get_faction_buildings(0,"SLEEPING_HUT",true):
		total+=Housing.rest_slots(state,hut,0).filter(func(p):return p.is_finite()).size()
	return total