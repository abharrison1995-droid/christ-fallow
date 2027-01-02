extends RefCounted
## One-family, opt-in army readiness ledger. Shadow wear only: never changes combat stats.
const Data=preload("res://scripts/core/game_data.gd")
const Pen=preload("res://scripts/core/modular_pen_review.gd")
const KEY="army_upkeep_review"
const FLAG="--army-upkeep-review"
const CAPACITY=100
const SERVICE=25
const GEAR_COST={"hide":1,"fiber":1}
const STATIONS=["WEAPON_RACK","WEAPON_BENCH","CRAFTING_PIT"]

static func enabled()->bool:
	return FLAG in OS.get_cmdline_user_args()

static func row(state)->Dictionary:
	return state.factions.get(0,{}).get(KEY,{})

static func _integer(v:Variant)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v))

static func valid(raw:Variant)->bool:
	if not raw is Dictionary:
		return false
	for k in ["worker","condition","contacts","services"]:
		if not _integer(raw.get(k)) or int(raw[k])<0:
			return false
	return int(raw.worker)>0 and int(raw.condition)<=CAPACITY and raw.get("armor") is String and Data.ARMOR_DEFS.has(raw.armor) and raw.armor!="NONE"

static func warrior(u)->bool:
	return is_instance_valid(u) and u.faction_id==0 and not u.is_dead and not u.is_wounded and not u.is_child and not u.is_leader and not u.is_arena_combatant and not u.is_arena_opponent and not u.is_out_of_commission() and u.role==Data.Role.WARRIOR and u.warrior_class==Data.WarriorClass.SPEARMAN

static func bind_issued(state,u,armor_id:String)->void:
	if not enabled() or not warrior(u) or state.is_custom_battle() or state.is_world_held() or armor_id=="NONE" or not Data.ARMOR_DEFS.has(armor_id):
		return
	if row(state).is_empty():
		state.factions[0][KEY]={"worker":int(u.unit_id),"armor":armor_id,"condition":CAPACITY,"contacts":0,"services":0}
	# Deliberately never reset on role or equipment exchange. Stock-instance mapping remains a later gate.

static func applies(state,u)->bool:
	var r:=row(state)
	return enabled() and warrior(u) and not r.is_empty() and int(r.worker)==int(u.unit_id) and str(u.get_equipped_armor_id())==str(r.armor)

## Actual native accepted damage boundary; never modifies amount, damage type, physical momentum or timings.
## Conservative shadow dedup: same source/target/physics step counts once; multiple distinct sources count.
static func accepted_contact(state,u,attacker:Node,attacker_faction:int,amount:float,mitigated:float,damage_type:int,zone:int,hit:Dictionary)->void:
	if not applies(state,u) or state.is_custom_battle() or state.is_world_held() or attacker_faction==0 or not is_instance_valid(attacker) or amount<=0 or mitigated<=0 or damage_type<0 or zone!=Data.HitZone.TORSO or hit.has("shield"):
		return
	var frame:=Engine.get_physics_frames()
	var receipt:Dictionary=u.get_meta("army_wear_review_receipt",{})
	if int(receipt.get("frame",-1))!=frame:
		receipt={"frame":frame,"sources":[]}
	var aid:=attacker.get_instance_id()
	if aid in receipt.sources:
		return
	receipt.sources.append(aid)
	u.set_meta("army_wear_review_receipt",receipt)
	var r:=row(state)
	r.contacts=int(r.contacts)+1
	r.condition=maxi(0,int(r.condition)-1)
	if int(r.condition)==25:
		state.push_log(str(u.unit_name)+"'s armour needs servicing soon.","warning")

static func readiness(state,u)->Dictionary:
	if not warrior(u):
		return {}
	var stock:Dictionary=state.factions[0].stockpile
	var weapon_id:String=u.get_equipped_weapon_id()
	var armor_id:String=u.get_equipped_armor_id()
	var weapon:Dictionary=Data.WEAPON_DEFS.get(weapon_id,{})
	var armor:Dictionary=Data.ARMOR_DEFS.get(armor_id,{})
	var tracked:=applies(state,u)
	return {"armed":weapon_id!="UNARMED" and not weapon_id.is_empty(),"armored":armor_id!="NONE" and not armor_id.is_empty(),"weapon":weapon_id,"armor":armor_id,"weapon_spares":int(stock.get(str(weapon.get("stock_key","")),0)),"armor_spares":int(stock.get(str(armor.get("stock_key","")),0)),"condition":int(row(state).condition) if tracked else -1}

static func summary(state,u)->String:
	if not enabled():
		return ""
	var info:=readiness(state,u)
	if info.is_empty():
		return ""
	var s: String=("Armed" if info.armed else "Unarmed")+" / "+("Armoured" if info.armored else "Unarmoured")+" • spares %d / %d"%[info.weapon_spares,info.armor_spares]
	if info.condition>=0:
		s+=" • Armour %d/%d (review)"%[info.condition,CAPACITY]
	return s

static func _can_player(state,actor:Node)->bool:
	return enabled() and is_instance_valid(actor) and state.action_allowed(actor) and actor.faction_id==0 and not state.is_custom_battle() and not state.is_world_held() and not actor.is_arena_combatant

static func _safe_station(state,u,actor:Node3D)->Node3D:
	for kind in STATIONS:
		for b in state.get_faction_buildings(0,kind,true):
			if is_instance_valid(b) and not b.is_destroyed and b.hp>0 and b._combat_timer<=0.0 and b.global_position.distance_to(actor.global_position)<=float(Data.BUILDINGS[kind].radius)+2.0 and b.global_position.distance_to(u.global_position)<=float(Data.BUILDINGS[kind].radius)+2.0:
				return b
	return null

static func gear_quote(state,u)->Dictionary:
	var actor:Node3D=state.commander(1)
	if not _can_player(state,actor) or not applies(state,u):
		return {}
	var r:=row(state)
	if int(r.condition)>=CAPACITY or u._hit_flash_timer>0.0 or u._stagger_remaining>0.0:
		return {}
	var station:=_safe_station(state,u,actor)
	if station==null:
		return {}
	return {"amount":mini(SERVICE,CAPACITY-int(r.condition)),"costs":GEAR_COST,"can_pay":state.can_afford(0,GEAR_COST)}

## Manual paid service while fighter and commander are physically at one actual safe equipment station.
## This repairs shadow condition only; no armor stats or health are changed.
static func repair_gear(state,u)->bool:
	var q:=gear_quote(state,u)
	if q.is_empty() or not q.can_pay or not state.spend_resources(0,q.costs):
		return false
	var r:=row(state)
	r.condition=int(r.condition)+int(q.amount)
	r.services=int(r.services)+1
	state.resources_changed.emit(0)
	return true

static func pen_repair_review_enabled()->bool:
	return enabled() and Pen.enabled() and "--whole-day-pen-repair-review" in OS.get_cmdline_user_args()

static func _pen_repair_distance(state,b,actor:Node3D)->float:
	var nav=state.get_overhaul_navigation()
	if nav==null or not nav.is_ready():return INF
	var local:Vector3=b.to_local(actor.global_position)
	var from:=Vector2(local.x,local.z)
	var best:float=INF
	# Repair an actual rail within arm's reach from its current side. Do not
	# require stepping into the solid fence's deliberately coarse nav cells.
	for span in Pen.segments(Pen.half_for(b),b.pen_review_gate_open):
		var edge:Vector2=Geometry2D.get_closest_point_to_segment(from,span[0],span[1])
		var offset:Vector2=from-edge
		if offset.length()<=.30 or offset.length()>2.0:continue
		var approach:Vector2=edge+offset.normalized()*minf(.45,offset.length())
		var point:Vector3=state.ground_for_overhaul(b.to_global(Vector3(edge.x,0,edge.y)))
		var reach:Vector3=state.ground_for_overhaul(b.to_global(Vector3(approach.x,0,approach.y)))
		if not point.is_finite() or not reach.is_finite() or not nav.has_pen_clearance(actor.global_position,reach):continue
		var d:float=actor.global_position.distance_to(point)
		if d<=2.0:best=minf(best,d)
	return best

static func building_quote(state,b,actor:Node3D)->Dictionary:
	if not _can_player(state,actor) or not is_instance_valid(b) or b.faction_id!=0 or not b.is_constructed or b.is_destroyed or b.hp<=0 or b.hp>=b.max_hp or b._combat_timer>0.0 or b.has_meta("liberated_site") or b.is_persistent_ruin:
		return {}
	var original:Dictionary=Data.BUILDINGS.get(b.building_type,{})
	if original.is_empty():return {}
	var pen_repair:bool=pen_repair_review_enabled() and Pen.applies(b)
	var distance:float=_pen_repair_distance(state,b,actor) if pen_repair else b.global_position.distance_to(actor.global_position)
	if not is_finite(distance) or (not pen_repair and distance>float(original.radius)+2.0):return {}
	var amount:=minf(float(b.max_hp-b.hp),float(b.max_hp)*0.25)
	var costs:Dictionary={}
	# Candidate maintenance price: proportion of original fictional material cost.
	for key in original.costs:
		if key in ["wood","stone","hide","fiber","flint","bone"]:
			costs[key]=maxi(1,ceili(float(original.costs[key])*amount/float(b.max_hp)*0.4))
	if costs.is_empty():
		return {}
	var result:Dictionary={"amount":amount,"costs":costs,"can_pay":state.can_afford(0,costs)}
	if pen_repair:
		var half:Vector2=Pen.half_for(b)
		result.edge_distance=distance
		result.label="%s %dx%d m"%[original.name,int(half.x*2),int(half.y*2)]
	return result

static func nearby_repair(state)->Node3D:
	var actor:Node3D=state.commander(1)
	if not _can_player(state,actor):
		return null
	var best:Node3D=null
	var nearest:=INF
	for b in state.get_faction_buildings(0,"",true):
		var q:Dictionary=building_quote(state,b,actor)
		if not q.is_empty():
			var d:float=float(q.get("edge_distance",actor.global_position.distance_to(b.global_position)))
			if d<nearest:
				best=b
				nearest=d
	return best

static func repair_building(state,b)->bool:
	var actor:Node3D=state.commander(1)
	var q:=building_quote(state,b,actor)
	if q.is_empty() or not q.can_pay or not state.spend_resources(0,q.costs):
		return false
	# Existing actual HP and visuals are authoritative, no maintenance tax or repair of ruins.
	b.repair(float(q.amount))
	state.resources_changed.emit(0)
	return true
