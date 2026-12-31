extends RefCounted
## Per-region concept plan for the isolated capital review, never called by a campaign.
const Data = preload("res://scripts/core/game_data.gd")
const Capital = preload("res://scripts/tools/capital_layout.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Dressing = preload("res://scripts/core/building_dressing.gd")

const PROFILES := {
	"home":{"title":"Hearth Ring","identity":"Player homeland / flexible Crag-Born example","lineage":Data.Lineage.CRAG_BORN,"role":Data.WarriorClass.SPEARMAN,"motif":"Open crescent homes around a hearth and market lanes","road":"#a58862","accent":"#b58b55","shape":"crescent"},
	"forest":{"title":"Canopy Courts","identity":"Sun-Stalkers / Stalker","lineage":Data.Lineage.STALKER,"role":Data.WarriorClass.ARCHER,"motif":"Woodland courts, hunting lodge and archery approach","road":"#63513a","accent":"#788b55","shape":"groves"},
	"shore":{"title":"Reedbank Spine","identity":"Swift-Fang Clan / Swift-Kin","lineage":Data.Lineage.SWIFT_KIN,"role":Data.WarriorClass.KNIFE_RAIDER,"motif":"Long dry-bank market and fishing-culture storage rows","road":"#b09266","accent":"#8bada2","shape":"linear"},
	"ridge":{"title":"Flint Terraces","identity":"Earth-Root Tribe / Crag-Born","lineage":Data.Lineage.CRAG_BORN,"role":Data.WarriorClass.SPEARMAN,"motif":"Contour-following stone courts with stone and flint workshops","road":"#878a7b","accent":"#a2a9a7","shape":"terraces"},
	"badlands":{"title":"Ember Bastion","identity":"Crag-Goliaths / Goliath","lineage":Data.Lineage.GOLIATH,"role":Data.WarriorClass.SPEARMAN,"motif":"Broad sheltered ring, martial court and stone sentinels","road":"#755149","accent":"#bf7955","shape":"bastion"},
	"canyon":{"title":"Ochre Passage","identity":"Native Ash-Walker bands; no assigned capital clan","lineage":Data.Lineage.ASH_WALKER,"role":Data.WarriorClass.KNIFE_RAIDER,"motif":"Staggered narrow settlement along a dry rock corridor","road":"#b28255","accent":"#c58e59","shape":"corridor"},
	"peaks":{"title":"Crown Shelter","identity":"Native Peaksmen bands; no assigned capital clan","lineage":Data.Lineage.PEAKSMEN,"role":Data.WarriorClass.SPEARMAN,"motif":"Compact wind-sheltered hearth courts and watch post","road":"#8a8d8c","accent":"#b5c0c4","shape":"sheltered"},
	"marsh":{"title":"Sedge Causeways","identity":"Native Fen Tidal bands; no assigned capital clan","lineage":Data.Lineage.FEN_TIDAL,"role":Data.WarriorClass.JAVELINEER,"motif":"Three dry-ground reed-hut pods connected by winding paths","road":"#7e765c","accent":"#80916d","shape":"pods"},
}

static func _row(id:String,type:String,zone:String,offset:Vector2)->Dictionary:
	return {"id":id,"type":type,"zone":zone,"offset":offset}


## Layouts are genuinely different local offsets and programme choices.
static func plan(id:String,scenic_shore:bool=false)->Array[Dictionary]:
	var house:Array[Vector2]=[]
	var anchors:Array[Vector2]=[] # chief, clinic, hall, rack, craft, bench, store, lodge, field A/B, totem
	var extras:Array[Dictionary]=[]
	match id:
		"home":
			house=[Vector2(-22,-6),Vector2(-20,-17),Vector2(-10,-23),Vector2(1,-26),Vector2(12,-23),Vector2(22,-15),Vector2(24,-5)]
			anchors=[Vector2(0,-12),Vector2(-9,0),Vector2(-19,10),Vector2(-19,3),Vector2(13,1),Vector2(18,7),Vector2(21,-5),Vector2(-10,16),Vector2(0,24),Vector2(11,25),Vector2(0,12)]
			extras=[_row("east_depot","STORAGE_PIT","industry",Vector2(20,18))]
		"forest":
			house=[Vector2(-25,-13),Vector2(-23,-22),Vector2(-14,-19),Vector2(16,-22),Vector2(25,-19),Vector2(-25,4),Vector2(-26,13)]
			anchors=[Vector2(-7,-10),Vector2(8,-4),Vector2(18,5),Vector2(23,0),Vector2(-12,12),Vector2(-18,17),Vector2(-14,3),Vector2(8,15),Vector2(22,21),Vector2(11,25),Vector2(0,-19)]
			extras=[_row("lookout","WATCHTOWER","watch",Vector2(26,12)),_row("hunting_depot","STORAGE_PIT","food",Vector2(0,24))]
		"shore":
			house=[Vector2(-13,-27),Vector2(-13,-18),Vector2(-13,-9),Vector2(-13,10),Vector2(-13,19),Vector2(-13,28),Vector2(-22,0)]
			anchors=[Vector2(-20,-12),Vector2(11,-8),Vector2(14,18),Vector2(11,9),Vector2(11,-22),Vector2(20,-22),Vector2(12,-14),Vector2(12,0),Vector2(25,7),Vector2(25,15),Vector2(0,-18)]
			if scenic_shore:
				# Place the real crafting job nearer the central access lane.
				anchors[1]=Vector2(12,-22)
				anchors[4]=Vector2(8,-7)
				anchors[5]=Vector2(20,-8)
			extras=[_row("shore_depot","STORAGE_PIT","food",Vector2(19,1)),_row("reed_gate","STANDING_STONE_GATE","entry",Vector2(0,29))]
		"ridge":
			house=[Vector2(-24,-19),Vector2(-14,-19),Vector2(10,-19),Vector2(22,-19),Vector2(-15,-31),Vector2(-3,-31),Vector2(10,-31)]
			anchors=[Vector2(0,-11),Vector2(-12,1),Vector2(-23,10),Vector2(-25,2),Vector2(12,1),Vector2(21,4),Vector2(20,-7),Vector2(-12,17),Vector2(1,23),Vector2(12,23),Vector2(0,11)]
			extras=[_row("masonry_gate","STANDING_STONE_GATE","entry",Vector2(0,32)),_row("quarry_watch","WATCHTOWER","watch",Vector2(31,3))]
		"badlands":
			house=[Vector2(-27,-15),Vector2(-15,-27),Vector2(5,-29),Vector2(22,-21),Vector2(29,-4),Vector2(-29,8),Vector2(25,17)]
			anchors=[Vector2(0,-18),Vector2(-12,0),Vector2(0,-7),Vector2(-9,-10),Vector2(14,0),Vector2(20,8),Vector2(18,-10),Vector2(-14,13),Vector2(-5,23),Vector2(9,24),Vector2(0,10)]
			extras=[_row("gate","STANDING_STONE_GATE","entry",Vector2(0,33)),_row("west_watch","WATCHTOWER","watch",Vector2(-31,-2)),_row("east_watch","WATCHTOWER","watch",Vector2(33,0)),_row("palisade","PALISADE_WALL","entry",Vector2(-6,33))]
		"canyon":
			house=[Vector2(-10,-29),Vector2(11,-24),Vector2(-11,-17),Vector2(11,-10),Vector2(-11,7),Vector2(11,16),Vector2(-11,28)]
			anchors=[Vector2(0,-20),Vector2(-10,-6),Vector2(0,20),Vector2(11,26),Vector2(10,0),Vector2(17,-2),Vector2(11,8),Vector2(-11,17),Vector2(-12,36),Vector2(0,36),Vector2(0,10)]
			extras=[_row("pass_gate","STANDING_STONE_GATE","entry",Vector2(0,-34)),_row("pass_watch","WATCHTOWER","watch",Vector2(10,-36))]
		"peaks":
			house=[Vector2(-20,-8),Vector2(-16,-17),Vector2(-6,-23),Vector2(6,-23),Vector2(16,-17),Vector2(20,-7),Vector2(-23,6)]
			anchors=[Vector2(0,-11),Vector2(-9,0),Vector2(-16,9),Vector2(-23,15),Vector2(12,1),Vector2(19,5),Vector2(11,-10),Vector2(-8,15),Vector2(1,24),Vector2(11,24),Vector2(0,9)]
			extras=[_row("wind_watch","WATCHTOWER","watch",Vector2(0,32)),_row("stone_screen","PALISADE_WALL","entry",Vector2(25,14))]
		"marsh":
			house=[Vector2(-23,-16),Vector2(-14,-20),Vector2(-21,-7),Vector2(16,-18),Vector2(25,-13),Vector2(18,14),Vector2(25,20)]
			anchors=[Vector2(-3,-10),Vector2(-10,0),Vector2(-18,11),Vector2(-23,17),Vector2(13,-1),Vector2(23,0),Vector2(17,7),Vector2(-6,15),Vector2(-15,25),Vector2(0,27),Vector2(6,-14)]
			extras=[_row("reed_depot","STORAGE_PIT","food",Vector2(14,26)),_row("reed_watch","WATCHTOWER","watch",Vector2(30,7))]
	var rows:Array[Dictionary]=[_row("hearth","CAMPFIRE","social",Vector2.ZERO)]
	var core=[["chief_house","SLEEPING_HUT","chief"],["clinic","SHAMAN_SHACK","healing"],["training","BARRACKS","training"],["rack","WEAPON_RACK","training"],["craft","CRAFTING_PIT","industry"],["bench","WEAPON_BENCH","industry"],["storage","STORAGE_PIT","industry"],["food_lodge","FORAGER_LODGE","food"],["field_a","CROP_FIELD","food"],["field_b","CROP_FIELD","food"],["totem","SACRED_TOTEM","ritual"]]
	for i in core.size():
		rows.append(_row(core[i][0],core[i][1],core[i][2],anchors[i]))
	for i in house.size():
		rows.append(_row("hut_%02d"%(i+1),"SLEEPING_HUT","housing",house[i]))
	rows.append_array(extras)
	return rows


static func rot(offset:Vector2,yaw:float)->Vector3:
	var v:=offset.rotated(yaw)
	return Vector3(v.x,0,v.y)


## Test anchors are selected from the real region only; no permanent map point.
## Require dry terrain at the centre, distance to authored camps and landmarks,
## then score every intended footprint against actual ground.
static func _defence_anchor_gaps(state:Node,id:String,centre:Vector3)->int:
	# Provisional capital selection only: favour a real dry terrace capable
	# of supporting a closed wall rather than force a ring across a cliff.
	var nav:RefCounted=state.valley_nav
	var source:Resource=state.valley_layout.source
	var best:=9999
	for radius in [40.0,44.0,48.0,52.0]:
		var gaps:=0
		var steps:=ceili(radius*2.0/3.2)
		for side in [-1.0,1.0]:
			for i in steps:
				var tangent:float=-radius+(float(i)+.5)*(radius*2.0/steps)
				for spec in [[Vector2(tangent,side*radius),Vector3.RIGHT],[Vector2(side*radius,tangent),Vector3.BACK]]:
					var p:Vector3=nav.ground(centre+Vector3(spec[0].x,0,spec[0].y))
					if not p.is_finite() or source.region_at(Capital.xy(p))!=id or not Placement.is_dry(nav,p) or not state.world_node.footprint_obstruction(p,.65).is_empty():
						gaps+=1
						continue
					var a:Vector3=nav.ground(p-spec[1]*1.6)
					var b:Vector3=nav.ground(p+spec[1]*1.6)
					if not a.is_finite() or not b.is_finite() or not Placement.is_dry(nav,a) or not Placement.is_dry(nav,b) or maxf(absf(a.y-p.y),absf(b.y-p.y))>.7:
						gaps+=1
		var gate_sides:=0
		for side in [-1.0,1.0]:
			for x in [0.0,-8.0,8.0,-16.0,16.0,-24.0,24.0]:
				var a:Vector3=nav.ground(centre+Vector3(x,0,side*radius-3.0))
				var b:Vector3=nav.ground(centre+Vector3(x,0,side*radius+3.0))
				if a.is_finite() and b.is_finite() and Placement.is_dry(nav,a) and Placement.is_dry(nav,b) and nav.can_traverse(a,b):
					gate_sides+=1
					break
		best=mini(best,gaps+(2-gate_sides)*18)
		if best==0:break
	return best

static func anchor(state:Node,id:String,scenic_shore:bool=false,defensible:bool=false,household_flat:bool=false)->Dictionary:
	var source:Resource=state.valley_layout.source
	var region:Dictionary=source.regions.filter(func(x):return x.id==id)[0]
	var origin:=Vector3(region.at.x,0,region.at.y)
	var nav:RefCounted=state.valley_nav
	var best:=Vector3.INF
	var best_score:float=-INF
	var best_yaw:=0.0
	var best_ring_gaps:=-1
	var candidates:=0
	var rows:=plan(id,scenic_shore)
	var lake_shore:=PackedVector2Array()
	if scenic_shore and id=="shore":
		for barrier in source.barriers:
			if barrier.id=="lake":lake_shore=barrier.shore
	for radius in [120.0,180.0,240.0,320.0,420.0,520.0,640.0]:
		var samples:=32 if household_flat else 16
		for a in samples:
			var angle:=TAU*a/float(samples)
			var p:Vector3=nav.ground(origin+Vector3(cos(angle),0,sin(angle))*radius)
			if not p.is_finite() or source.region_at(Capital.xy(p))!=id or not Placement.is_dry(nav,p):
				continue
			if source.colonies.any(func(x):return x.at.distance_to(Capital.xy(p))<105.0) or source.landmarks.any(func(x):return x.at.distance_to(Capital.xy(p))<75.0):
				continue
			if not state.world_node.footprint_obstruction(p,2.8).is_empty():
				continue
			var rise_x:float=nav.ground(p+Vector3.RIGHT*6).y-nav.ground(p-Vector3.RIGHT*6).y
			var rise_z:float=nav.ground(p+Vector3.BACK*6).y-nav.ground(p-Vector3.BACK*6).y
			var contour:=atan2(rise_x,-rise_z) if absf(rise_x)+absf(rise_z)>0.1 else 0.0
			var yaw:=contour if id in ["ridge","peaks"] else contour-PI/2.0 if id=="canyon" else 0.0
			var score:=0.0
			for row in rows:
				var spot:Vector3=nav.ground(p+rot(row.offset,yaw))
				if source.region_at(Capital.xy(spot))==id and Placement.is_dry(nav,spot) and absf(spot.y-p.y)<10.0:
					var clear:bool=state.world_node.footprint_obstruction(spot,float(Data.BUILDINGS[row.type].radius)+.35).is_empty()
					score+=3.0 if clear else 1.0
					score-=absf(spot.y-p.y)*.045
			score-=radius*.0009
			if not lake_shore.is_empty():
				var bank_distance:=INF
				for j in lake_shore.size():
					var near:=Geometry2D.get_closest_point_to_segment(Capital.xy(p),lake_shore[j],lake_shore[(j+1)%lake_shore.size()])
					bank_distance=minf(bank_distance,near.distance_to(Capital.xy(p)))
				# Bias toward real dry bank with enough space for the concept footprint.
				score+=maxf(0.0,14.0-absf(bank_distance-85.0)*.10)
			var ring_gaps:=-1
			if household_flat:
				# A provisional capital should not scatter homes on isolated slopes.
				# Sample the entire usable interior, not only intended building centres.
				var dry_count:=0
				var clear_count:=0
				var variation:=0.0
				for iz in range(-5,6):
					for ix in range(-5,6):
						var at:Vector3=nav.ground(p+rot(Vector2(ix*7.0,iz*7.0),yaw))
						if not at.is_finite() or not Placement.is_dry(nav,at) or source.region_at(Capital.xy(at))!=id:continue
						dry_count+=1
						var local_rise:=0.0
						for delta in [Vector3.RIGHT*3.0,Vector3.BACK*3.0,Vector3.LEFT*3.0,Vector3.FORWARD*3.0]:
							var edge:Vector3=nav.ground(at+delta)
							local_rise=maxf(local_rise,absf(at.y-edge.y))
						variation+=minf(4.0,local_rise)
						if local_rise<=.55 and not nav.is_cell_blocked(nav.world_to_cell(at)) and state.world_node.footprint_obstruction(at,1.1).is_empty():clear_count+=1
				if dry_count<112:continue
				score+=float(clear_count)*2.3-variation*1.45
			if defensible:
				if score<42.0:continue
				ring_gaps=_defence_anchor_gaps(state,id,p)
				score-=float(ring_gaps)*4.0
			candidates+=1
			if score>best_score:
				best_score=score
				best=p
				best_yaw=yaw
				best_ring_gaps=ring_gaps
	return {"centre":best,"yaw":best_yaw,"candidates":candidates,"score":best_score,"defence_anchor_estimated_gaps":best_ring_gaps,"defensible":defensible}


static func build(state:Node,id:String,centre:Vector3,yaw:float,scenic_shore:bool=false,faction_id:int=0)->Dictionary:
	var fc:Node=state.faction_controllers[faction_id]
	var records:Array=[]
	var occupied:Array=[]
	var missed:Array=[]
	for row in plan(id,scenic_shore):
		var radius:float=Data.BUILDINGS[row.type].radius
		var desired:=centre+rot(row.offset,yaw)
		var at:=Capital.find_site(state,desired,radius,occupied,14.0)
		if at==Vector3.INF or state.valley_layout.source.region_at(Capital.xy(at))!=id:
			missed.append(row.id)
			continue
		var b:Node3D=fc.spawn_building(row.type,at,-yaw+(PI if row.offset.y>=0 else 0),true)
		if not is_instance_valid(b):
			missed.append(row.id)
			continue
		at=b.global_position
		occupied.append({"pos":at,"radius":radius})
		records.append({"id":row.id,"type":row.type,"zone":row.zone,"pos":at,"x":at.x-centre.x,"y":at.y-centre.y,"z":at.z-centre.z,"radius":radius,"intended":row.offset})
	var fixtures:Array=[]
	var spots=[["TREE",Vector2(-29,15)],["TREE",Vector2(-32,20)],["STONE",Vector2(30,10)],["STONE",Vector2(32,18)],["FLINT",Vector2(30,25)],["FLINT",Vector2(34,25)],["BERRY_BUSH",Vector2(-12,35)],["BERRY_BUSH",Vector2(-6,36)]]
	var inner_badlands:=id=="badlands" and "--badlands-household-fit" in OS.get_cmdline_user_args()
	if inner_badlands:
		# Two berry fixtures at the old outer slope stranded civilians. Keep
		# the same resources, but site the food-gathering fringe on an inner
		# terrace with verified native navigation toward the civic district.
		spots[-2][1]=Vector2(-17,19)
		spots[-1][1]=Vector2(-11,16)
	for spec in spots:
		var at:=Capital.find_site(state,centre+rot(spec[1],yaw),1.6,occupied,12.0)
		if inner_badlands and spec[0]=="BERRY_BUSH":
			at=Vector3.INF
			for offset in [Vector2.ZERO,Vector2(-4,0),Vector2(4,0),Vector2(0,-4),Vector2(0,4),Vector2(-6,-5),Vector2(6,-5),Vector2(-9,0)]:
				var site:=Capital.find_site(state,centre+rot(spec[1]+offset,yaw),1.6,occupied,4.0)
				if not site.is_finite() or Capital.xy(site-centre).length()>28.0 or state.valley_layout.source.region_at(Capital.xy(site))!=id:continue
				at=site
				break
		if at==Vector3.INF or state.valley_layout.source.region_at(Capital.xy(at))!=id:
			continue
		state.world_node._spawn_resource_node(str(spec[0]),at)
		fixtures.append({"type":spec[0],"pos":at,"x":at.x-centre.x,"z":at.z-centre.z})
		occupied.append({"pos":at,"radius":1.6})
	var rally:=Capital.find_site(state,centre+rot(Vector2(-6,7),yaw),3.8,occupied,15.0)
	return {"buildings":records,"missed":missed,"fixtures":fixtures,"occupied":occupied,"rally":rally,"yaw":yaw}


## Connect real building approach points by spaced dry strips along 4
## open lane segments, with extra outline links for the region's geometry.
## Each individual terrain sample/segment avoids building/resource footprints.
static func paths(state:Node,id:String,centre:Vector3,yaw:float,occupied:Array,parent:Node3D)->int:
	var lines:Array=[]
	match PROFILES[id].shape:
		"crescent","sheltered":
			lines=[[Vector2(-30,-6),Vector2(30,-6)],[Vector2(-30,6),Vector2(30,6)],[Vector2(-5,-30),Vector2(-5,30)],[Vector2(5,-30),Vector2(5,30)]]
		"groves","pods":
			lines=[[Vector2(-31,0),Vector2(-4,-5)],[Vector2(-4,-5),Vector2(22,-4)],[Vector2(5,4),Vector2(28,22)],[Vector2(-4,5),Vector2(-21,23)],[Vector2(-29,-9),Vector2(-13,-25)]]
		"linear","corridor":
			lines=[[Vector2(-5,-36),Vector2(-5,36)],[Vector2(5,-36),Vector2(5,36)],[Vector2(-26,-5),Vector2(28,-5)],[Vector2(-26,6),Vector2(28,6)]]
		"terraces":
			lines=[[Vector2(-32,-25),Vector2(32,-25)],[Vector2(-30,-6),Vector2(30,-6)],[Vector2(-30,7),Vector2(30,7)],[Vector2(-5,-34),Vector2(-5,34)]]
		"bastion":
			lines=[[Vector2(-26,-13),Vector2(26,-13)],[Vector2(-28,6),Vector2(28,6)],[Vector2(-6,-32),Vector2(-6,33)],[Vector2(6,-32),Vector2(6,33)]]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=0
	for line in lines:
		var a:=centre+rot(line[0],yaw)
		var b:=centre+rot(line[1],yaw)
		var n:=ceili(a.distance_to(b))
		var side:Vector3=(b-a).normalized().cross(Vector3.UP)*.75
		for i in n:
			var start:=a.lerp(b,float(i)/n)
			var end:=a.lerp(b,float(i+1)/n)
			var mid:=start.lerp(end,.5)
			if occupied.any(func(x):return Capital.xy(mid).distance_to(Capital.xy(x.pos))<float(x.radius)+1.0):
				continue
			var verts: Array=[state.ground_for_overhaul(start-side),state.ground_for_overhaul(start+side),state.ground_for_overhaul(end+side),state.ground_for_overhaul(end-side)]
			if not verts.all(func(v):return v.is_finite() and Placement.is_dry(state.valley_nav,v)):
				continue
			for j in [0,1,2,0,2,3]:st.add_vertex(verts[j]+Vector3.UP*.06)
			count+=1
	if count>0:
		st.generate_normals()
		var mesh:=MeshInstance3D.new()
		mesh.name="RegionalConceptPaths"
		mesh.mesh=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(PROFILES[id].road)
		mat.roughness=1.0
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.material_override=mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mesh)
	return count

## These exact approved art files are already in the inherited Git tree.
## They are separate visual objects, never registered as functional buildings.
static func review_art(state:Node,id:String,centre:Vector3,yaw:float,city:Dictionary,parent:Node3D)->Dictionary:
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/capital_review.json"))
	var placed:Array=[]
	var failures:Array=[]
	var validated:=0
	var chief_pos:Vector3=centre
	var craft_pos:Vector3=centre
	var train_pos:Vector3=centre
	for row in city.buildings:
		if row.id=="chief_house":chief_pos=row.pos
		if row.id=="craft":craft_pos=row.pos
		if row.id=="training":train_pos=row.pos
	var specs:Array=[
		["chief_residence_stages.glb",chief_pos+rot(Vector2(6,-3),yaw),3.8,"chief residence art"],
		["tribal_tavern_stages.glb",centre+rot(Vector2(6,5),yaw),3.8,"tavern art"],
		["tribal_forge_workshop_stages.glb",craft_pos+rot(Vector2(6,3),yaw),3.4,"forge art"],
		["training_target.glb" if id=="forest" else "training_dummy.glb",train_pos+rot(Vector2(3,4),yaw),1.4,"training prop"],
		["worksite_loading_bay.glb",centre+rot(Vector2(24,19),yaw),2.2,"loading bay"],
	]
	match id:
		"home","badlands":
			specs.append(["mammoth_skull_fountain.glb",centre+rot(Vector2(-7,-5),yaw),2.4,"civic focal point"])
		"forest":
			specs.append(["lumber_log_stack.glb",centre+rot(Vector2(-29,9),yaw),1.8,"timber stack"])
		"ridge","canyon":
			specs.append(["quarry_face_flint.glb",centre+rot(Vector2(28,13),yaw),2.3,"flint workshop"])
		"peaks":
			specs.append(["quarry_sorted_stone.glb",centre+rot(Vector2(20,-24),yaw),1.5,"stone store"])
		"shore","marsh":
			specs.append(["lumber_cutting_rest.glb",centre+rot(Vector2(-22,21),yaw),1.5,"reed/timber craft yard prop"])
	var rally:=Capital.find_site(state,city.rally if city.rally!=Vector3.INF else centre+rot(Vector2(-8,8),yaw),4.5,city.occupied,18.0)
	if rally!=Vector3.INF:
		specs.append(["regional_rally_point_stages.glb",rally,4.5,"rally surface"])
	for spec in specs:
		var key:String=spec[0]
		var row:Dictionary=manifest.get(key,{})
		var path:="res://"+str(row.get("path",""))
		if row.is_empty() or FileAccess.get_sha256(path)!=row.get("sha256",""):
			failures.append(key+" bytes")
			continue
		var at:=Capital.find_site(state,spec[1],float(spec[2]),city.occupied,18.0)
		if at==Vector3.INF or state.valley_layout.source.region_at(Capital.xy(at))!=id:
			failures.append(key+" site")
			continue
		var scene:=load(path) as PackedScene
		if scene==null:
			failures.append(key+" import")
			continue
		var model:=scene.instantiate() as Node3D
		parent.add_child(model)
		var safe:=model.find_children("*","CollisionObject3D",true,false).is_empty() and model.find_children("*","NavigationRegion3D",true,false).is_empty()
		for label in row.markers:
			var marker:=model.find_child(label,true,false) as Node3D
			var expected:Array=row.markers[label]
			if marker==null or marker.global_position.distance_to(Vector3(expected[0],expected[1],expected[2]))>.0001:
				safe=false
		if not safe:
			model.queue_free()
			failures.append(key+" marker/visual-only contract")
			continue
		if key.ends_with("_stages.glb"):
			for stage in ["Stage_Intact","Stage_Damaged","Stage_Critical","Stage_Rubble"]:
				var child:=model.find_child(stage,true,false) as Node3D
				if child!=null:child.visible=stage=="Stage_Intact"
		model.global_position=at
		model.rotation.y=-yaw
		var marker_records:Dictionary={}
		for label in row.markers:
			var marker:=model.find_child(label,true,false) as Node3D
			marker_records[label]=[marker.global_position.x-centre.x,marker.global_position.y-centre.y,marker.global_position.z-centre.z]
		validated+=row.markers.size()
		placed.append({"asset":key,"purpose":spec[3],"sha256":row.sha256,"x":at.x-centre.x,"y":at.y-centre.y,"z":at.z-centre.z,"radius":spec[2],"markers":marker_records,"visual_only":true})
		city.occupied.append({"pos":at,"radius":float(spec[2])})
		if key=="regional_rally_point_stages.glb":city.rally=at
	return {"placed":placed,"failures":failures,"markers_verified":validated,"expected":specs.size()}


## Choose a clear, genuinely continuous through-route in the real nav system
## without claiming that decorative art is a registered obstacle. Sample the
## entire leg against both gameplay and preview footprint exclusion.
static func through_lane(state:Node,id:String,centre:Vector3,yaw:float,occupied:Array,parent:Node3D)->Dictionary:
	var nav:RefCounted=state.valley_nav
	var best:PackedVector3Array=PackedVector3Array()
	var best_len:=0.0
	# Parallel direct lanes are intentionally tested along both local axes.
	for axis in [0,1]:
		for off in [-28.0,-24.0,-20.0,-16.0,-12.0,-8.0,-4.0,4.0,8.0,12.0,16.0,20.0,24.0,28.0]:
			var a:=centre+rot(Vector2(-37,off) if axis==0 else Vector2(off,-37),yaw)
			var b:=centre+rot(Vector2(37,off) if axis==0 else Vector2(off,37),yaw)
			var candidate:=PackedVector3Array()
			var dist:=0.0
			for i in range(75):
				var p:Vector3=nav.ground(a.lerp(b,float(i)/74.0))
				var clear:bool=p.is_finite() and state.valley_layout.source.region_at(Capital.xy(p))==id and Placement.is_dry(nav,p) and not occupied.any(func(ob):return Capital.xy(p).distance_to(Capital.xy(ob.pos))<float(ob.radius)+.85)
				if clear and not state.world_node.footprint_obstruction(p,.7).is_empty():clear=false
				if clear and not candidate.is_empty() and not nav.can_traverse(candidate[-1],p):clear=false
				if not clear:
					candidate=PackedVector3Array()
					dist=0.0
					continue
				if not candidate.is_empty():dist+=candidate[-1].distance_to(p)
				candidate.append(p)
				if dist>best_len:
					best_len=dist
					best=candidate.duplicate()
	if best.size()<12:
		return {"length":best_len,"points":best,"validated":false}
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,best.size()):
		var a:=best[i-1]
		var b:=best[i]
		var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*.75
		var corners: Array=[nav.ground(a-side),nav.ground(a+side),nav.ground(b+side),nav.ground(b-side)]
		for j in [0,1,2,0,2,3]:st.add_vertex(corners[j]+Vector3.UP*.074)
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.name="VerifiedThroughLane"
	mesh.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(PROFILES[id].road).lightened(.13)
	mat.roughness=1.0
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return {"length":best_len,"points":best,"validated":best_len>=18.0}
