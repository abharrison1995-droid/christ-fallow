extends RefCounted
## Opt-in single worker tool-life trial. No live default or equipment stat change.
const Data=preload("res://scripts/core/game_data.gd")
const World=preload("res://scripts/core/overhaul_world_layout.gd")
const KEY="worker_tool_review"
const FLAG="--worker-tools-review"
const CAPACITY=72
const WARNING=18
const REPAIR=36
const RECIPES={
	"review_tool_repair":{"name":"Work tool service","costs":{"wood":1,"stone":1,"fiber":1},"craft_time":3.2,"weapon_bench":true},
	"review_tool_replace":{"name":"Replacement work tool","costs":{"wood":3,"stone":2,"fiber":1},"craft_time":4.0,"weapon_bench":true}
}

static func enabled()->bool:
	return FLAG in OS.get_cmdline_user_args()

static func row(state)->Dictionary:
	return state.factions.get(0,{}).get(KEY,{})

static func _integer(v:Variant)->bool:
	return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v)

static func _valid_pos(raw:Variant)->bool:
	if not raw is Array or raw.size()!=3:
		return false
	for v in raw:
		if not (v is int or v is float) or not is_finite(float(v)):
			return false
	return absf(float(raw[0]))<=World.WORLD_SIZE/2.0 and absf(float(raw[2]))<=World.WORLD_SIZE/2.0 and float(raw[1])>=0 and float(raw[1])<=World.HEIGHTMAP_MAX_M

static func valid(raw:Variant)->bool:
	if not raw is Dictionary:
		return false
	for key in ["worker","serial","uses","cycles","fallback_cycles","service_id","services","retry_after"]:
		if not _integer(raw.get(key)) or int(raw[key])<0:
			return false
	if int(raw.worker)<=0 or int(raw.serial)<=0 or int(raw.uses)>CAPACITY or int(raw.fallback_cycles)>int(raw.cycles) or not raw.get("repaired") is bool or not raw.get("ready") is Dictionary:
		return false
	if not raw.ready.is_empty():
		if not RECIPES.has(raw.ready.get("kind")) or not _valid_pos(raw.ready.get("depot")) or not _integer(raw.ready.get("id")) or int(raw.ready.id)!=int(raw.service_id) or int(raw.service_id)<=0:
			return false
	return true

static func worker_eligible(u)->bool:
	return is_instance_valid(u) and not u.has_meta("personal_party_duty") and u.faction_id==0 and not u.is_dead and not u.is_wounded and not u.is_child and not u.is_leader and not u.is_player_controlled and not u._mounted and not u.is_arena_combatant and not u.is_out_of_commission() and u.assigned_outpost_id.is_empty() and u.role==Data.Role.LUMBERJACK

static func applies(state,u)->bool:
	return enabled() and worker_eligible(u) and not row(state).is_empty() and int(row(state).worker)==int(u.unit_id)

static func speed(state,u)->float:
	return 0.35 if applies(state,u) and int(row(state).uses)==0 else 1.0

## This is invoked only after the native routine completes actual extraction and assigns positive cargo.
static func completed_work(state,u,amount:float)->float:
	if not applies(state,u) or amount<=0:
		return amount
	var r:=row(state)
	r.cycles=int(r.cycles)+1
	if int(r.uses)>0:
		r.uses=int(r.uses)-1
		if int(r.uses)==WARNING:
			state.push_log(str(u.unit_name)+"'s work tool is wearing out.","warning")
		if int(r.uses)==0:
			state.push_log(str(u.unit_name)+"'s work tool is spent. Slow hand gathering until serviced.","warning")
		return amount
	r.fallback_cycles=int(r.fallback_cycles)+1
	return amount*0.4

static func _worker(state,r:Dictionary)->Node3D:
	for u in state.get_faction_units(0,true):
		if int(u.unit_id)==int(r.worker):
			return u
	return null

static func _bench(state,at:Vector3)->Node3D:
	var best:Node3D=null
	var d:=INF
	for b in state.get_faction_buildings(0,"WEAPON_BENCH",true):
		if is_instance_valid(b) and not b.is_destroyed and b.hp>0 and at.distance_to(b.global_position)<d:
			best=b
			d=at.distance_to(b.global_position)
	return best

## A single starter work tool, with a stable resident and serial. It is not a global stock grant.
static func tick(state)->void:
	if not enabled() or not state.game_active or state.is_world_held() or state.is_custom_battle():
		return
	var r:=row(state)
	if r.is_empty():
		for u in state.get_faction_units(0,true):
			if worker_eligible(u):
				state.factions[0][KEY]={"worker":int(u.unit_id),"serial":1,"uses":CAPACITY,"repaired":false,"cycles":0,"fallback_cycles":0,"service_id":0,"services":0,"retry_after":0,"ready":{}}
				return
		return
	var u:=_worker(state,r)
	if not worker_eligible(u) or int(r.uses)>WARNING or int(r.service_id)!=0 or int(r.cycles)<int(r.retry_after):
		return
	var smith=load("res://scripts/core/smith_order_review.gd")
	if not smith.enabled() or smith.pending(state):
		return
	var bench:=_bench(state,u.global_position)
	if bench==null:
		return
	var kind: String="review_tool_replace" if r.repaired else "review_tool_repair"
	if not state.can_afford(0,RECIPES[kind].costs) or not smith.can_commission(state,bench):
		return
	if smith.commission_service(state,kind,bench,int(r.worker),int(r.serial))==1:
		r.service_id=int(smith.order(state).id)

static func delivered(state,order:Dictionary,depot:Node3D)->bool:
	var r:=row(state)
	if r.is_empty() or int(r.service_id)!=int(order.id) or int(r.worker)!=int(order.target) or int(r.serial)!=int(order.tool_serial) or not r.ready.is_empty():
		return false
	var p:Vector3=depot.global_position
	r.ready={"kind":str(order.recipe),"id":int(order.id),"depot":[p.x,p.y,p.z]}
	return true

static func cancelled(state,order:Dictionary)->void:
	var r:=row(state)
	if not r.is_empty() and int(r.service_id)==int(order.id) and r.ready.is_empty():
		r.service_id=0
		r.retry_after=int(r.cycles)+1

## Worker leaves the normal work route only to collect a physically delivered service.
## Role changes neither renew nor move the tool or its receipt.
static func try_collect(state,u)->bool:
	if not applies(state,u):
		return false
	var r:=row(state)
	if r.ready.is_empty():
		return false
	var p:=Vector3(r.ready.depot[0],r.ready.depot[1],r.ready.depot[2])
	var depot:Node3D=null
	for kind in ["CAMPFIRE","STORAGE_PIT","FORAGER_LODGE"]:
		for b in state.get_faction_buildings(0,kind,true):
			if is_instance_valid(b) and not b.is_destroyed and b.hp>0 and b.global_position.distance_to(p)<0.15:
				depot=b
				break
		if depot!=null:
			break
	if depot==null:
		return false # retained receipt, no remote credit
	if u.global_position.distance_to(p)>float(Data.BUILDINGS[depot.building_type].radius)+1.5:
		u._steer_toward(p,u.move_speed)
		return true
	u.velocity.x=0.0
	u.velocity.z=0.0
	if r.ready.kind=="review_tool_repair" and not r.repaired:
		r.uses=mini(CAPACITY,int(r.uses)+REPAIR)
		r.repaired=true
	elif r.ready.kind=="review_tool_replace" and r.repaired:
		r.serial=int(r.serial)+1
		r.uses=CAPACITY
		r.repaired=false
	else:
		return false
	r.services=int(r.services)+1
	r.service_id=0
	r.ready={}
	state.resources_changed.emit(0)
	state.push_log(str(u.unit_name)+" collected their serviced work tool from the depot.","success")
	return true

static func summary(state,u)->String:
	if not applies(state,u):
		return ""
	var r:=row(state)
	var status: String=" • at depot" if not r.ready.is_empty() else (" • service pending" if int(r.service_id)>0 else "")
	return "Work tool: %d/%d%s"%[r.uses,CAPACITY,status]
