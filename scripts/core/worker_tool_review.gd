extends RefCounted
## Opt-in single worker tool-life trial. No live default or equipment stat change.
const Data=preload("res://scripts/core/game_data.gd")
const World=preload("res://scripts/core/overhaul_world_layout.gd")
const KEY="worker_tool_review"
const RECOVERY_PROP="ToolServiceRecoveryBundle"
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

static func recovery_enabled()->bool:
	return enabled() and "--whole-day-custody-review" in OS.get_cmdline_user_args()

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
		if raw.ready.has("serial") and (not _integer(raw.ready.serial) or int(raw.ready.serial)!=int(raw.serial)):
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

static func _receipt_point(r:Dictionary)->Vector3:
	return Vector3(r.ready.depot[0],r.ready.depot[1],r.ready.depot[2])

static func _receipt_depot(state,p:Vector3)->Node3D:
	for kind in ["CAMPFIRE","STORAGE_PIT","FORAGER_LODGE"]:
		for b in state.get_faction_buildings(0,kind,true):
			if is_instance_valid(b) and not b.is_destroyed and b.hp>0 and b.global_position.distance_to(p)<0.15:
				return b
	return null

static func _sync_recovery_prop(state,r:Dictionary)->void:
	if not recovery_enabled() or not is_instance_valid(state.world_node):
		return
	var prop:=state.world_node.get_node_or_null(RECOVERY_PROP) as Node3D
	if r.is_empty() or r.ready.is_empty() or _receipt_depot(state,_receipt_point(r))!=null:
		if prop!=null:
			state.world_node.remove_child(prop)
			prop.queue_free()
		return
	if prop==null:
		prop=preload("res://scripts/entities/carry_load.gd").build("bundle")
		prop.name=RECOVERY_PROP
		state.world_node.add_child(prop)
	prop.global_position=state.ground_for_overhaul(_receipt_point(r))+Vector3.UP*0.15

## A single starter work tool, with a stable resident and serial. It is not a global stock grant.
static func tick(state)->void:
	if not enabled() or not state.game_active or state.is_world_held() or state.is_custom_battle():
		return
	var r:=row(state)
	_sync_recovery_prop(state,r)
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
	if recovery_enabled():
		r.ready.serial=int(order.tool_serial)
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
	var p:=_receipt_point(r)
	var depot:=_receipt_depot(state,p)
	if recovery_enabled():
		if int(r.ready.id)!=int(r.service_id) or int(r.ready.get("serial",r.serial))!=int(r.serial):
			return false
		var so:Dictionary=load("res://scripts/core/smith_order_review.gd").order(state)
		if int(so.get("id",0))==int(r.ready.id) and (int(so.get("target",0))!=int(r.worker) or int(so.get("tool_serial",0))!=int(r.serial) or so.get("phase")!="delivered"):
			return false
	if depot==null and not recovery_enabled():
		return false # retained receipt, no remote credit
	# No replacement stock, teleport or charge: recover at the surviving original drop.
	var reach:float=float(Data.BUILDINGS[depot.building_type].radius)+1.5 if depot!=null else 2.0
	if depot==null:
		if not is_instance_valid(state.world_node):
			return false
		_sync_recovery_prop(state,r)
	if u.global_position.distance_to(p)>reach:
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
	_sync_recovery_prop(state,r)
	state.resources_changed.emit(0)
	state.push_log(str(u.unit_name)+(" recovered their serviced tool at the original drop site." if depot==null else " collected their serviced work tool from the depot."),"success")
	return true

static func summary(state,u)->String:
	if not applies(state,u):
		return ""
	var r:=row(state)
	var status: String=" • at depot" if not r.ready.is_empty() else (" • service pending" if int(r.service_id)>0 else "")
	if recovery_enabled() and not r.ready.is_empty() and _receipt_depot(state,_receipt_point(r))==null:
		status=" | recover at lost depot site"
	return "Work tool: %d/%d%s"%[r.uses,CAPACITY,status]

## Presentation only: one paid service, no new priority or automatic reissue.
static func service_quote(state)->String:
	if not enabled() or "--whole-day-tool-service-clarity-review" not in OS.get_cmdline_user_args():return ""
	var r:=row(state)
	if r.is_empty():return ""
	var u:=_worker(state,r)
	var name_text:String=str(u.unit_name) if is_instance_valid(u) else "Original worker #%d"%int(r.worker)
	if not r.ready.is_empty():return name_text+" · Paid tool service awaits physical collection. No second charge."
	if int(r.service_id)>0:return name_text+" · Paid tool service occupies the smith slot; no new charge."
	if not worker_eligible(u):return name_text+" · Tool retained; resident currently unavailable. No automatic reissue."
	var kind:String="review_tool_replace" if r.repaired else "review_tool_repair"
	var costs:Dictionary=RECIPES[kind].costs
	var smith=load("res://scripts/core/smith_order_review.gd")
	var bench:=_bench(state,u.global_position)
	var note:="Automatic reservation at %d uses or fewer, when a smith is free."%WARNING
	if int(r.uses)<=WARNING:
		if smith.pending(state):note="Waiting for current paid smith order."
		elif not state.can_afford(0,costs):note="Waiting for materials; nothing charged."
		elif bench==null or not smith.can_commission(state,bench):note="Waiting for a smith and depot; nothing charged."
	return "%s · %s: %d Wood, %d Stone, %d Fiber. %s"%[name_text,RECIPES[kind].name,int(costs.wood),int(costs.stone),int(costs.fiber),note]
