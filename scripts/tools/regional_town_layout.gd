extends RefCounted
## Isolated smaller-settlement programme; uses real buildings, dry terrain and native navigation.
const Capital = preload("res://scripts/tools/capital_layout.gd")
const Regional = preload("res://scripts/tools/regional_capital_layout.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Housing = preload("res://scripts/core/housing_system.gd")
const Paving = preload("res://scripts/tools/capital_connected_paving.gd")

static func plan(region: String, tier: String) -> Array:
	# Two or four homes split into a recognisable local pattern; facilities are
	# intentionally a fraction of the capital programme.
	var homes: Array
	var industry := Vector2(15,7)
	var food := Vector2(-15,7)
	match region:
		"home": homes = [Vector2(-12,-9),Vector2(12,-9),Vector2(-15,4),Vector2(15,-9)]
		"forest": homes = [Vector2(-14,-10),Vector2(15,-12),Vector2(-19,1),Vector2(19,1)]
		"shore":
			homes = [Vector2(-10,-14),Vector2(-10,10),Vector2(-10,-26),Vector2(-10,23)]
			industry=Vector2(12,-10);food=Vector2(12,10)
		"ridge":
			homes = [Vector2(-17,-11),Vector2(17,-11),Vector2(-7,-23),Vector2(8,-23)]
			industry=Vector2(18,8);food=Vector2(-18,8)
		"badlands": homes = [Vector2(-14,-12),Vector2(14,-12),Vector2(-18,1),Vector2(18,1)]
		"canyon":
			homes = [Vector2(-11,-13),Vector2(11,12),Vector2(12,-25),Vector2(-12,26)]
			industry=Vector2(12,-5);food=Vector2(-12,8)
		"peaks": homes = [Vector2(-12,-9),Vector2(12,-9),Vector2(-13,7),Vector2(13,7)]
		"marsh":
			homes = [Vector2(-14,-9),Vector2(15,9),Vector2(-23,-16),Vector2(23,17)]
			industry=Vector2(16,-11);food=Vector2(-16,11)
		_: homes = [Vector2(-12,-10),Vector2(12,-10),Vector2(-12,10),Vector2(12,10)]
	var rows: Array = [{"id":"hearth","type":"CAMPFIRE","zone":"social","offset":Vector2.ZERO}]
	for i in (4 if tier=="town" else 2):
		rows.append({"id":"home_%02d"%(i+1),"type":"SLEEPING_HUT","zone":"housing","offset":homes[i]})
	if tier=="town":
		rows.append_array([
			{"id":"workshop","type":"CRAFTING_PIT","zone":"industry","offset":industry},
			{"id":"provisions","type":"FORAGER_LODGE","zone":"food","offset":food},
			{"id":"depot","type":"STORAGE_PIT","zone":"industry","offset":Vector2(0,15)},
			{"id":"lookout","type":"WATCHTOWER","zone":"watch","offset":Vector2(0,28)},
			{"id":"entrance","type":"STANDING_STONE_GATE","zone":"entry","offset":Vector2(0,35)},
		])
	else:
		rows.append({"id":"depot","type":"STORAGE_PIT","zone":"industry","offset":Vector2(0,13)})
	return rows

# Badlands' escarpments defeated the small-radius quick score: the selected
# terrace had three unusable hut footprints. Search the wider region and
# preflight the exact town programme and spacing, not merely building centres.
static func _badlands_town_anchor(state:Node)->Dictionary:
	var source:Resource=state.valley_layout.source
	var reg:Dictionary=source.regions.filter(func(x):return x.id=="badlands")[0]
	var origin:=Vector3(reg.at.x,0,reg.at.y)
	var nav:RefCounted=state.valley_nav
	var ranked:Array=[]
	for rad in range(180,1801,90):
		for i in 48:
			var angle:=TAU*i/48.0
			var at:Vector3=nav.ground(origin+Vector3(cos(angle),0,sin(angle))*rad)
			if not at.is_finite() or source.region_at(Capital.xy(at))!="badlands" or not Placement.is_dry(nav,at):continue
			if source.colonies.any(func(x):return x.at.distance_to(Capital.xy(at))<110.0) or source.landmarks.any(func(x):return x.at.distance_to(Capital.xy(at))<80.0):continue
			# Separate from the previous provisional capital and tribal review footprints.
			if Capital.xy(at).distance_to(Vector2(-221.97,2349.27))<145.0 or Capital.xy(at).distance_to(Vector2(-1050.19,2376.47))<100.0:continue
			var score:=0.0
			var valid:=0
			for z in range(-3,4):
				for x in range(-3,4):
					var p:Vector3=nav.ground(at+Vector3(x*7,0,z*7))
					if not p.is_finite() or not Placement.is_dry(nav,p) or source.region_at(Capital.xy(p))!="badlands" or nav.is_cell_blocked(nav.world_to_cell(p)):continue
					valid+=1
					var rise:=0.0
					for dx in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
						rise=maxf(rise,absf(nav.ground(p+dx*3).y-p.y))
					score+=4.0 if rise<=.55 else -rise*3.0
					if state.world_node.footprint_obstruction(p,1.2).is_empty():score+=1.0
			if valid<42:continue
			var rx:float=nav.ground(at+Vector3.RIGHT*6).y-nav.ground(at-Vector3.RIGHT*6).y
			var rz:float=nav.ground(at+Vector3.BACK*6).y-nav.ground(at-Vector3.BACK*6).y
			var contour:=atan2(rx,-rz) if absf(rx)+absf(rz)>.1 else 0.0
			ranked.append({"centre":at,"score":score,"contour":contour})
	ranked.sort_custom(func(a,b):return a.score>b.score)
	var tested:=0
	for candidate in ranked.slice(0,64):
		for yaw in [0.0,float(candidate.contour),float(candidate.contour)+PI*.5]:
			var occupied:Array=[]
			var ok:=true
			var centre:Vector3=candidate.centre
			tested+=1
			for row in plan("badlands","town"):
				var radius:float=Data.BUILDINGS[row.type].radius
				var spacing:=5.4 if row.type=="SLEEPING_HUT" else radius
				var at:=Capital.find_site(state,centre+Regional.rot(row.offset,yaw),spacing,occupied,10.0)
				if not at.is_finite() or source.region_at(Capital.xy(at))!="badlands":
					ok=false;break
				occupied.append({"pos":at,"radius":spacing})
			if not ok:continue
			for spec in [["TREE",Vector2(-24,9)],["BERRY_BUSH",Vector2(0,20)],["STONE",Vector2(24,5)],["FLINT",Vector2(22,-8)],["TREE",Vector2(-28,14)],["BERRY_BUSH",Vector2(-6,25)]]:
				var at:=Capital.find_site(state,centre+Regional.rot(spec[1],yaw),1.6,occupied,10.0)
				if not at.is_finite() or source.region_at(Capital.xy(at))!="badlands":
					ok=false;break
				occupied.append({"pos":at,"radius":1.6})
			if ok:
				return {"centre":centre,"yaw":yaw,"score":candidate.score,"candidates":ranked.size(),"full_preflight":tested}
	return {"centre":Vector3.INF,"yaw":0.0,"score":-INF,"candidates":ranked.size(),"full_preflight":tested}


static func anchor(state:Node,region:String,tier:String,excluded:Array=[],near:Vector3=Vector3.INF)->Dictionary:
	if region=="badlands" and tier=="town":
		return _badlands_town_anchor(state)
	var source:Resource=state.valley_layout.source
	var reg:Dictionary=source.regions.filter(func(x):return x.id==region)[0]
	var origin:=Vector3(reg.at.x,0,reg.at.y)
	var nav:RefCounted=state.valley_nav
	var best:=Vector3.INF
	var best_score:float=-INF
	var best_yaw:=0.0
	var count:=0
	var rows:=plan(region,tier)
	# Distinct provisional site searches for towns and basic settlements.
	for rad in ([160.0,240.0,320.0,420.0,520.0,620.0] if tier=="town" else [180.0,260.0,360.0,460.0,560.0,660.0]):
		for i in 32:
			var angle:=TAU*(i+(.5 if tier=="tribal" else 0.0))/32.0
			var p:Vector3=nav.ground(origin+Vector3(cos(angle),0,sin(angle))*rad)
			if not p.is_finite() or source.region_at(Capital.xy(p))!=region or not Placement.is_dry(nav,p):continue
			if excluded.any(func(at):return Capital.xy(at).distance_to(Capital.xy(p))<145.0):continue
			if near.is_finite() and Capital.xy(near).distance_to(Capital.xy(p))>420.0:continue
			if source.colonies.any(func(x):return x.at.distance_to(Capital.xy(p))<110.0) or source.landmarks.any(func(x):return x.at.distance_to(Capital.xy(p))<80.0):continue
			var rise_x:float=nav.ground(p+Vector3.RIGHT*6).y-nav.ground(p-Vector3.RIGHT*6).y
			var rise_z:float=nav.ground(p+Vector3.BACK*6).y-nav.ground(p-Vector3.BACK*6).y
			var contour:=atan2(rise_x,-rise_z) if absf(rise_x)+absf(rise_z)>.1 else 0.0
			var yaw:=contour if region in ["ridge","peaks"] else contour-PI/2.0 if region=="canyon" else 0.0
			var score:=0.0
			var safe:=true
			for row in rows:
				var at:Vector3=nav.ground(p+Regional.rot(row.offset,yaw))
				if not at.is_finite() or source.region_at(Capital.xy(at))!=region or not Placement.is_dry(nav,at):
					safe=false; break
				var radius:float=Data.BUILDINGS[row.type].radius
				score+=3.0 if state.world_node.footprint_obstruction(at,radius+.35).is_empty() else -3.0
				for dx in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
					var edge:Vector3=nav.ground(at+dx*radius)
					score-=absf(edge.y-at.y)*2.0
			if not safe:continue
			for z in range(-3,4):
				for x in range(-3,4):
					var at:Vector3=nav.ground(p+Regional.rot(Vector2(x*6,z*6),yaw))
					if at.is_finite() and Placement.is_dry(nav,at) and source.region_at(Capital.xy(at))==region and not nav.is_cell_blocked(nav.world_to_cell(at)):
						score+=1.0
						for dx in [Vector3.RIGHT,Vector3.BACK]:
							score-=absf(nav.ground(at+dx*3).y-at.y)*1.1
			count+=1
			if score>best_score:
				best_score=score;best=p;best_yaw=yaw
	return {"centre":best,"yaw":best_yaw,"score":best_score,"candidates":count}

static func build(state:Node,region:String,tier:String,centre:Vector3,yaw:float,faction_id:int=0)->Dictionary:
	var city:Dictionary={"buildings":[],"occupied":[],"fixtures":[],"missed":[],"rally":Vector3.INF,"yaw":yaw}
	var fc:Node=state.faction_controllers[faction_id]
	for row in plan(region,tier):
		var radius:float=Data.BUILDINGS[row.type].radius
		var spacing:=5.4 if row.type=="SLEEPING_HUT" else radius
		var at:=Capital.find_site(state,centre+Regional.rot(row.offset,yaw),spacing,city.occupied,10.0)
		if not at.is_finite() or state.valley_layout.source.region_at(Capital.xy(at))!=region:
			city.missed.append(row.id);continue
		var building:Node3D=fc.spawn_building(row.type,at,-yaw+(PI if row.offset.y>=0 else 0),true)
		if not is_instance_valid(building):
			city.missed.append(row.id);continue
		add_record(city,row.id,row.type,row.zone,building.global_position,centre,yaw,row.offset,spacing)
	# Real, gatherable nodes, sized to the smaller population. No synthetic deliveries.
	var sources:Array=[["TREE",Vector2(-24,9)],["BERRY_BUSH",Vector2(0,20)],["STONE",Vector2(24,5)],["FLINT",Vector2(22,-8)]]
	if tier=="town":sources.append_array([["TREE",Vector2(-28,14)],["BERRY_BUSH",Vector2(-6,25)]])
	for spec in sources:
		var at:=Capital.find_site(state,centre+Regional.rot(spec[1],yaw),1.6,city.occupied,10.0)
		if not at.is_finite() or state.valley_layout.source.region_at(Capital.xy(at))!=region:
			city.missed.append(str(spec[0]));continue
		state.world_node._spawn_resource_node(str(spec[0]),at)
		city.fixtures.append({"type":spec[0],"pos":at})
		city.occupied.append({"pos":at,"radius":1.6})
	city.rally=Capital.find_site(state,centre+Regional.rot(Vector2(-5,5),yaw),2.0,city.occupied,9.0)
	return city

static func add_record(city:Dictionary,id:String,type:String,zone:String,at:Vector3,centre:Vector3,yaw:float,offset:Vector2,spacing:float)->void:
	city.occupied.append({"pos":at,"radius":spacing})
	city.buildings.append({"id":id,"type":type,"zone":zone,"pos":at,"radius":float(Data.BUILDINGS[type].radius),"intended":offset,"x":at.x-centre.x,"y":at.y-centre.y,"z":at.z-centre.z})

static func reserve_plots(state:Node,city:Dictionary,region:String,centre:Vector3,yaw:float)->Array:
	var plots:Array=[]
	var occupied:Array=city.occupied.duplicate(true)
	var nav:RefCounted=state.valley_nav
	var step:float=city.paving.grid_step_m
	for rad in [20.0,24.0,28.0,32.0,36.0]:
		for i in 36:
			var local:Vector2=Vector2.from_angle(i*TAU/36.0)*rad
			if city.paving.cells.any(func(c):return local.distance_to(Vector2(c[0],c[1]))<6.0+step*.707):continue
			var at:=Capital.find_site(state,centre+Regional.rot(local,yaw),5.4,occupied,0.0)
			if not at.is_finite() or state.valley_layout.source.region_at(Capital.xy(at))!=region:continue
			var access:=Vector3.INF
			for c in city.paving.cells:
				if local.distance_to(Vector2(c[0],c[1]))>15.0:continue
				var lane:Vector3=nav.ground(centre+Regional.rot(Vector2(c[0],c[1]),yaw))
				if lane.is_finite() and nav.can_traverse(at,lane):
					access=lane;break
			if not access.is_finite():continue
			plots.append({"position":at,"offset":local,"access":access})
			occupied.append({"pos":at,"radius":5.4})
			if plots.size()==3:return plots
	return plots
