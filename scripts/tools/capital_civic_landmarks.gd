extends RefCounted
## Optional, review-only verges for a recognisable regional civic district.
## Reuses existing settlement props. No new buildings, collision, jobs or lore.
const Capital=preload("res://scripts/tools/capital_layout.gd")
const Regional=preload("res://scripts/tools/regional_capital_layout.gd")
const Placement=preload("res://scripts/core/world_placement.gd")

const ROOT="res://assets/models/environment/settlement/"
const INVENTORY="res://scripts/tools/capital_civic_landmarks.json"
# Asset id, native conservative radius, existing building anchor, offset from anchor.
const PROGRAMMES={
	"home":[["feast_table",1.05,"hearth",Vector2(10,3)],["feast_bench",.95,"chief_house",Vector2(5,1)],["bake_oven",.91,"food_lodge",Vector2(2,6)],["outpost_brazier",.55,"totem",Vector2(-5,-3)]],
	"forest":[["bowyer_bench",.95,"training",Vector2(-5,4)],["fletcher_bench",.95,"training",Vector2(-7,4)],["hide_tanning_frame",.95,"craft",Vector2(4,-5)],["beehive_row",1.4,"food_lodge",Vector2(5,3)]],
	"shore":[["fish_drying_rack",1.1,"shore_depot",Vector2(2,-5)],["water_sling",1.01,"storage",Vector2(3,4)],["seed_hampers",.79,"field_a",Vector2(5,-4)],["outpost_brazier",.55,"reed_gate",Vector2(6,-7)]],
	"ridge":[["knapping_station",.69,"craft",Vector2(4,-2)],["grinding_quern",.66,"craft",Vector2(5,2)],["fuel_bay",1.4,"storage",Vector2(-4,3)],["outpost_brazier",.55,"totem",Vector2(5,2)]],
	"badlands":[["practice_mask",.50,"training",Vector2(6,2)],["knapping_station",.69,"bench",Vector2(4,5)],["outpost_brazier",.55,"totem",Vector2(5,0)],["feast_bench",.95,"chief_house",Vector2(-8,-4)]],
	"canyon":[["coil_bench",1.8,"storage",Vector2(-4,-5)],["water_sling",1.01,"storage",Vector2(-6,-3)],["seed_hampers",.79,"food_lodge",Vector2(-4,5)],["grinding_quern",.66,"craft",Vector2(4,4)]],
	"peaks":[["knapping_station",.69,"bench",Vector2(5,5)],["grinding_quern",.66,"storage",Vector2(-4,-5)],["outpost_brazier",.55,"hearth",Vector2(-4,-9)],["practice_mask",.50,"training",Vector2(4,5)]],
	"marsh":[["rush_loom",1.8,"craft",Vector2(-4,5)],["stilt_granary",1.3,"reed_depot",Vector2(-5,0)],["fish_drying_rack",1.1,"reed_depot",Vector2(-4,-3)],["water_sling",1.01,"storage",Vector2(3,4)]],
}
static func _collect(node:Node,occupied:Array)->void:
	if node is Node3D and node.has_meta("dressing_radius"):
		occupied.append({"pos":node.global_position,"radius":float(node.get_meta("dressing_radius"))})
	for child in node.get_children():_collect(child,occupied)

static func _distance(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()

static func build(state:Node,id:String,centre:Vector3,yaw:float,city:Dictionary,parent:Node3D)->Dictionary:
	var props:Script=load("res://scripts/systems/settlement_props.gd")
	var inventory:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(INVENTORY))
	var placed:Array=[]
	var held:Array=[]
	var occupied:Array=city.occupied.duplicate(true)
	var buildings:Array=state.get_faction_buildings(0,"",true)
	for building in buildings:
		_collect(building,occupied)
	for plot in city.get("growth_plots",[]):
		var v:Array=plot.local
		occupied.append({"pos":centre+Regional.rot(Vector2(v[0],v[1]),yaw),"radius":float(plot.radius_m)})
	var paving:Array=[]
	for cell in city.paving.cells:
		paving.append(centre+Regional.rot(Vector2(cell[0],cell[1]),yaw))
	var step:float=city.paving.grid_step_m
	var half:Vector2=city.defence.size
	var nav:RefCounted=state.valley_nav
	for spec in PROGRAMMES.get(id,[]):
		var asset:String=spec[0]
		var radius:float=spec[1]
		var source:Dictionary=inventory.get(asset,{})
		var path:String=ROOT+asset+".glb"
		if source.is_empty() or int(source.tris)>1430 or FileAccess.get_sha256(path)!=source.sha256:
			held.append({"asset":asset,"reason":"source contract"})
			continue
		var anchor:Vector3=centre
		for row in city.buildings:
			if row.id==spec[2]:anchor=row.pos;break
		var desired:Vector3=anchor+Regional.rot(spec[3],yaw)
		var best:=Vector3.INF
		var best_cost:=INF
		for ring in (13 if id in ["shore","home","peaks","badlands"] else 7):
			var count:=1 if ring==0 else ring*8
			for i in count:
				var offset:=Vector3(cos(i*TAU/count),0,sin(i*TAU/count))*ring*1.5
				var at:Vector3=nav.ground(desired+offset)
				if not at.is_finite() or not Placement.is_dry(nav,at) or state.valley_layout.source.region_at(Capital.xy(at))!=id:continue
				var local:Vector2=Capital.xy(at-centre).rotated(-yaw)
				if absf(local.x)>half.x-radius-4.0 or absf(local.y)>half.y-radius-4.0:continue
				if occupied.any(func(ob):return _distance(ob.pos,at)<float(ob.radius)+radius+.9):continue
				if not state.world_node.footprint_obstruction(at,radius+.45).is_empty():continue
				var clear:=true
				for edge in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
					var ground:Vector3=nav.ground(at+edge*radius)
					if not ground.is_finite() or absf(ground.y-at.y)>.23 or not Placement.is_dry(nav,ground):clear=false;break
				if not clear:continue
				for building in buildings:
					if _distance(at,building.global_position)<10.0 and not props._clears_access(building,at,radius):clear=false;break
				if not clear:continue
				var road_distance:=INF
				var near:=Vector3.INF
				for road in paving:
					var d:=_distance(at,road)
					if d<road_distance:road_distance=d;near=road
				# Road edge, not within the usable paving and not detached from it.
				if road_distance<radius+step*.72+.55 or road_distance>radius+step*.72+3.1:continue
				var access:Vector3=nav.ground(at.lerp(near,.55))
				if not nav.can_traverse(access,nav.ground(near)):continue
				var cost:=_distance(at,desired)+absf(road_distance-(radius+step*.72+1.0))
				if cost<best_cost:best=at;best_cost=cost
			if best.is_finite():break
		if not best.is_finite():
			held.append({"asset":asset,"reason":"no safe verge near district"})
			continue
		var scene:=load(path) as PackedScene
		if scene==null:held.append({"asset":asset,"reason":"import"});continue
		var model:=scene.instantiate() as Node3D
		if model==null:held.append({"asset":asset,"reason":"not Node3D"});continue
		if not model.find_children("*","CollisionObject3D",true,false).is_empty():
			model.free();held.append({"asset":asset,"reason":"not visual only"});continue
		parent.add_child(model)
		model.global_position=best
		model.rotation.y=-yaw
		model.set_meta("dressing_radius",radius)
		props._apply_prop_materials(model)
		occupied.append({"pos":best,"radius":radius})
		placed.append({"asset":asset,"anchor":spec[2],"pos":str(best),"tris":source.tris,"sha256":source.sha256,"visual_only":true,"footprint_and_access_checked":true})
	return {"placed":placed,"held":held,"expected":PROGRAMMES.get(id,[]).size()}
