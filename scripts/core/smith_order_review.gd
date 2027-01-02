extends RefCounted
## One opt-in paid smith order. Native faction stock is the sole treasury.
## No equipment mechanics, combat rates or native pit queue are changed.
const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Perks = preload("res://scripts/core/perk_system.gd")
const Carry = preload("res://scripts/entities/carry_load.gd")
const Tools = preload("res://scripts/core/worker_tool_review.gd")
const KEY := "smith_order_review"
const FLAG := "--smith-order-review"
const PROP := "SmithOrderBundle"
const WORK_SURFACE := "SmithWorkSurface"
const PHASES := ["fetching","to_bench","working","carrying","inputs_stranded","output_stranded","delivered","cancelled"]
const TERMINAL := ["delivered","cancelled"]
const DEPOTS := ["CAMPFIRE","STORAGE_PIT","FORAGER_LODGE"]
const CARRY_META := "smith_review_carry"

static func recipe_for(key:String)->Dictionary:
	var saddle_recipe:Dictionary=preload("res://scripts/core/deer_saddle_review.gd").recipe_for(key)
	if not saddle_recipe.is_empty():
		return saddle_recipe
	return Tools.RECIPES.get(key,Data.CRAFT_RECIPES.get(key,{}))

static func enabled() -> bool:
	return FLAG in OS.get_cmdline_user_args()

static func recovery_enabled() -> bool:
	return enabled() and "--whole-day-custody-review" in OS.get_cmdline_user_args()

static func needs_replacement(state) -> bool:
	var row:=order(state)
	return recovery_enabled() and not row.is_empty() and row.phase in ["fetching","to_bench","working","inputs_stranded"] and _station(state,row)==null

static func replacement_refusal(state, bench:Node3D) -> String:
	if not needs_replacement(state):
		return "No paid order needs a replacement bench."
	if not state.game_active or state.is_paused or state.is_world_held() or state.is_custom_battle():
		return "Replacement unavailable."
	var chief:Node3D=state.get_faction_leader(0)
	if not is_instance_valid(bench) or bench.get("faction_id")!=0 or bench.get("building_type")!="WEAPON_BENCH" or not bench.get("is_constructed") or bench.get("is_destroyed") or bench.get("hp")<=0 or bench!=state.nearby_weapon_bench(chief):
		return "Visit a finished, owned replacement Weapon Bench."
	return ""

# Paid material/work remains on the original row. The existing stranded input
# phase is the physical recovery authority; no second order or refund.
static func _strand_lost_station(state,row:Dictionary,u) -> void:
	if not recovery_enabled() or not row.phase in ["to_bench","working"] or _station(state,row)!=null:
		return
	if is_instance_valid(u):
		row.last=_point(u.global_position)
		_carry(u,false)
	state.activity_registry.release_unit(int(row.worker))
	row.phase="inputs_stranded"

static func rebind_station(state,bench:Node3D) -> bool:
	var reason:=replacement_refusal(state,bench)
	if not reason.is_empty():
		return false
	var row:=order(state)
	_strand_lost_station(state,row,_worker(state,int(row.worker)))
	row.bench=_point(bench.global_position)
	state.resources_changed.emit(0)
	state.push_log("Paid smith order redirected to the replacement bench. No new payment.","info")
	return true

static func order(state) -> Dictionary:
	return state.factions.get(0,{}).get(KEY,{})

static func pending(state) -> bool:
	var row := order(state)
	return not row.is_empty() and not row.phase in TERMINAL

static func _point(p: Vector3) -> Array:
	return [p.x,p.y,p.z]

static func _vec(p: Array) -> Vector3:
	return Vector3(p[0],p[1],p[2])

static func _valid_pos(raw: Variant) -> bool:
	if not raw is Array or raw.size()!=3:
		return false
	for v in raw:
		if not (v is int or v is float) or not is_finite(float(v)):
			return false
	return absf(float(raw[0]))<=World.WORLD_SIZE/2.0 and absf(float(raw[2]))<=World.WORLD_SIZE/2.0 and float(raw[1])>=0.0 and float(raw[1])<=World.HEIGHTMAP_MAX_M

static func _integer(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v))

static func valid(raw: Variant) -> bool:
	if not raw is Dictionary or not _integer(raw.get("id")) or int(raw.id)<=0 or int(raw.id)>1000000:
		return false
	if not _integer(raw.get("worker")) or int(raw.worker)<0:
		return false
	if not raw.get("phase") is String or not raw.phase in PHASES or not raw.get("recipe") is String:
		return false
	var recipe:Dictionary=recipe_for(raw.recipe)
	if recipe.get("weapon_bench")!=true:
		return false
	if Tools.RECIPES.has(raw.recipe) and (not _integer(raw.get("target")) or int(raw.target)<=0 or not _integer(raw.get("tool_serial")) or int(raw.tool_serial)<=0):
		return false
	if not _valid_pos(raw.get("bench")) or not _valid_pos(raw.get("last")):
		return false
	var work:Variant=raw.get("work")
	if not (work is float or work is int) or not is_finite(float(work)) or float(work)<0 or float(work)>float(recipe.get("craft_time",3.2))+0.25:
		return false
	if raw.phase in TERMINAL and int(raw.worker)!=0:
		return false
	if raw.phase in ["to_bench","carrying"] and int(raw.worker)==0:
		return false
	return true

static func eligible(u) -> bool:
	return is_instance_valid(u) and not u.has_meta("personal_party_duty") and u.faction_id==0 and not u.is_dead and not u.is_wounded and not u.is_child and not u.is_leader and not u.is_player_controlled and not u.is_arena_combatant and not u.is_out_of_commission() and not u._mounted and not u.is_revolting and u.assigned_outpost_id.is_empty() and u.role==Data.Role.BUILDER_CRAFTER and u._carry_amount<=0.0

static func _worker(state,id: int) -> Node3D:
	for u in state.get_faction_units(0,true):
		if int(u.unit_id)==id:
			return u
	return null

static func choose(state,at: Vector3) -> Node3D:
	var best:Node3D=null
	var dist:=INF
	for u in state.get_faction_units(0,true):
		if not eligible(u):
			continue
		var d:float=u.global_position.distance_to(at)
		if d<dist:
			best=u
			dist=d
	return best

static func _depot(state,at: Vector3) -> Node3D:
	var best:Node3D=null
	var dist:=INF
	for kind in DEPOTS:
		for b in state.get_faction_buildings(0,kind,true):
			if not is_instance_valid(b) or b.is_destroyed or b.hp<=0:
				continue
			var d:float=at.distance_to(b.global_position)
			if d<dist:
				best=b
				dist=d
	return best

static func _station(state,row: Dictionary) -> Node3D:
	for b in state.get_faction_buildings(0,"WEAPON_BENCH",true):
		if is_instance_valid(b) and not b.is_destroyed and b.hp>0 and b.global_position.distance_to(_vec(row.bench))<0.15:
			return b
	return null

static func can_commission(state,bench: Node3D) -> bool:
	return enabled() and is_instance_valid(bench) and not state.is_custom_battle() and not state.is_world_held() and choose(state,bench.global_position)!=null and _depot(state,bench.global_position)!=null

## Controller has already validated the native bench/recipe/tier. Return -1 to preserve manual early fallback.
## One real payment only; no native queue or instant result for a reserved order.
static func commission(state,item_key: String,bench: Node3D) -> int:
	if not enabled() or state.is_custom_battle() or state.is_world_held():
		return -1
	if pending(state):
		state.push_log("Finish the current smith order first.","warning")
		return 0
	var u:=choose(state,bench.global_position)
	if u==null or _depot(state,bench.global_position)==null:
		return -1
	var recipe:Dictionary=recipe_for(item_key)
	if not state.spend_resources(0,recipe.costs):
		return 0
	var next_id:=int(order(state).get("id",0))+1
	state.factions[0][KEY]={"id":next_id,"worker":int(u.unit_id),"phase":"fetching","recipe":item_key,"bench":_point(bench.global_position),"last":_point(u.global_position),"work":0.0}
	state.resources_changed.emit(0)
	state.push_log("Smith order reserved for "+str(u.unit_name)+". Materials paid; result not yet in stock.","info")
	return 1

static func commission_service(state,item_key:String,bench:Node3D,target:int,serial:int)->int:
	if not Tools.enabled() or not Tools.RECIPES.has(item_key) or pending(state) or not can_commission(state,bench):
		return 0
	var u:=choose(state,bench.global_position)
	if not state.spend_resources(0,recipe_for(item_key).costs):
		return 0
	var next_id:=int(order(state).get("id",0))+1
	state.factions[0][KEY]={"id":next_id,"worker":int(u.unit_id),"phase":"fetching","recipe":item_key,"target":target,"tool_serial":serial,"bench":_point(bench.global_position),"last":_point(u.global_position),"work":0.0}
	state.resources_changed.emit(0)
	state.push_log("Smith service reserved for worn work tool.","info")
	return 1

static func status_text(state) -> String:
	var row:=order(state)
	if row.is_empty():
		return "Commission a resident crafter, or craft by hand if no smith and depot are available."
	var n: String=str(recipe_for(row.recipe).name)
	if needs_replacement(state):
		return "%s: bench lost. Paid materials retained. Visit a replacement bench." % n
	var u:=_worker(state,int(row.worker))
	var name_text:String=str(u.unit_name) if is_instance_valid(u) else "Awaiting smith"
	var status_label: String = {"fetching":"Collecting reserved materials","to_bench":"Carrying materials to bench","working":"Working at bench","carrying":"Delivering finished item","inputs_stranded":"Materials awaiting recovery","output_stranded":"Finished item awaiting recovery","delivered":"Delivered to tribal stores","cancelled":"Cancelled before pickup"}[row.phase]
	return "%s • %s\n%s" % [n,name_text,status_label]

static func cancel(state) -> bool:
	var row:=order(state)
	if not enabled() or row.is_empty() or row.phase!="fetching":
		return false
	var u:=_worker(state,int(row.worker))
	if is_instance_valid(u):
		u.remove_meta(CARRY_META)
		state.activity_registry.release_unit(int(u.unit_id))
	row.phase="cancelled"
	row.worker=0
	for key in recipe_for(row.recipe).costs:
		var cost: float=float(recipe_for(row.recipe).costs[key])
		state.add_resource(0,key,ceilf(cost) if key in ["wood","stone"] else cost,"REFUND")
	if Tools.RECIPES.has(row.recipe):
		Tools.cancelled(state,row)
	return true

static func _carry(u, yes: bool) -> void:
	if yes:
		u.set_meta(CARRY_META,true)
	elif u.has_meta(CARRY_META):
		u.remove_meta(CARRY_META)

static func _steer(u,at: Vector3,reach: float) -> bool:
	if u.global_position.distance_to(at)>reach:
		u._steer_toward(at,u.move_speed)
		return false
	u.velocity.x=0.0
	u.velocity.z=0.0
	u._face_point(at)
	return true

static func _finish(state,u,row: Dictionary,depot:Node3D) -> void:
	var service:=Tools.RECIPES.has(row.recipe)
	if service and not Tools.delivered(state,row,depot):
		return
	# Change state before publishing stock; repeated frames cannot credit twice.
	row.phase="delivered"
	row.worker=0
	_carry(u,false)
	state.activity_registry.release_unit(int(u.unit_id))
	var stock:Dictionary=state.factions[0].stockpile
	var key:String=row.recipe
	if not service:
		stock[key]=int(stock.get(key,0))+1
	state.award_xp(0,1.0,"Equipment crafted")
	state.resources_changed.emit(0)
	state.push_log("Smith delivered one "+str(recipe_for(key).name)+" to tribal stores.","success")

static func try_work(state,u,delta: float, craft_activity: int) -> bool:
	if not enabled() or not pending(state):
		return false
	var row:=order(state)
	if int(row.worker)!=int(u.unit_id) or not eligible(u):
		return false
	_strand_lost_station(state,row,u)
	var phase:String=row.phase
	var bench:=_station(state,row)
	if recovery_enabled() and bench==null and phase in ["fetching","inputs_stranded"]:
		_carry(u,false)
		u.velocity.x=0.0
		u.velocity.z=0.0
		return true
	u._active_craft_item=""
	u._work_activity=craft_activity
	row.last=_point(u.global_position) if not phase in ["inputs_stranded","output_stranded"] else row.last
	if phase in ["inputs_stranded","output_stranded"]:
		_carry(u,false)
		if _steer(u,_vec(row.last),2.0):
			row.phase="to_bench" if phase=="inputs_stranded" else "carrying"
			row.last=_point(u.global_position)
			_carry(u,true)
		return true
	if phase=="fetching":
		_carry(u,false)
		var source:=_depot(state,_vec(row.bench))
		if source!=null and _steer(u,source.global_position,float(Data.BUILDINGS[source.building_type].radius)+1.5):
			row.phase="to_bench"
			_carry(u,true)
		return true
	if phase=="to_bench" or phase=="working":
		_carry(u,phase=="to_bench")
		if bench==null:
			return true
		if not _steer(u,bench.global_position,float(Data.BUILDINGS.WEAPON_BENCH.radius)+1.35):
			return true
		if state.activity_registry.reserve(int(u.unit_id),"SMITH_BENCH",bench,1.0,1)<0:
			return true
		_carry(u,false)
		row.phase="working"
		u._is_working_this_frame=true
		var time:float=float(recipe_for(row.recipe).get("craft_time",3.2))
		row.work=minf(time,float(row.work)+delta*Perks.get_work_speed_mult(state.factions[0]))
		if float(row.work)>=time:
			row.phase="carrying"
			state.activity_registry.release_unit(int(u.unit_id))
			_carry(u,true)
		return true
	if phase=="carrying":
		_carry(u,true)
		var destination:=_depot(state,u.global_position)
		if destination!=null and _steer(u,destination.global_position,float(Data.BUILDINGS[destination.building_type].radius)+1.5):
			_finish(state,u,row,destination)
		return true
	return false

## Temporary low work surface for the native kneeling WorkCraft clip.
## The table and collision remain untouched. This is a visual work mat, not a native building.
static func _work_piece(root:Node3D,size:Vector3,at:Vector3,color:Color) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=1.0
	mesh.material=mat
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.position=at
	root.add_child(part)

static func _sync_work_surface(state,row:Dictionary,u:Node3D) -> void:
	var surface:=state.world_node.get_node_or_null(WORK_SURFACE) as Node3D
	if row.phase!="working" or not eligible(u):
		if surface!=null:
			state.world_node.remove_child(surface)
			surface.queue_free()
		return
	if surface==null:
		surface=Node3D.new()
		surface.name=WORK_SURFACE
		_work_piece(surface,Vector3(0.82,0.12,0.58),Vector3(0,0.24,0),Color("79502e"))
		for x in [-0.30,0.30]:
			_work_piece(surface,Vector3(0.14,0.19,0.45),Vector3(x,0.095,0),Color("503720"))
		_work_piece(surface,Vector3(0.52,0.045,0.39),Vector3(0,0.324,0),Color("ba8e60"))
		_work_piece(surface,Vector3(0.20,0.08,0.18),Vector3(-0.25,0.34,0.12),Color("9c8267"))
		state.world_node.add_child(surface)
		var dir:=_vec(row.bench)-u.global_position
		dir.y=0
		if dir.length_squared()>0.001:
			dir=dir.normalized()
			var at:Vector3=state.ground_for_overhaul(u.global_position+dir*0.58)
			surface.global_position=at
			surface.look_at(at+dir)

## Reconcile unavailable workers without refunding or teleporting physical cargo.
static func reconcile(state) -> void:
	if not enabled() or not state.game_active or state.is_world_held() or state.is_custom_battle():
		return
	var row:=order(state)
	if row.is_empty():
		return
	var u:=_worker(state,int(row.worker))
	if not row.phase in TERMINAL:
		_strand_lost_station(state,row,u)
		if not eligible(u):
			if int(row.worker)>0:
				if is_instance_valid(u):
					_carry(u,false)
					if row.phase in ["to_bench","carrying"]:
						row.last=_point(u.global_position)
				state.activity_registry.release_unit(int(row.worker))
				if row.phase=="to_bench":
					row.phase="inputs_stranded"
				elif row.phase=="carrying":
					row.phase="output_stranded"
				row.worker=0
			var replacement:=choose(state,_vec(row.last))
			if replacement!=null:
				row.worker=int(replacement.unit_id)
		elif row.phase in ["to_bench","carrying"]:
			_carry(u,true)
			row.last=_point(u.global_position)
	if not is_instance_valid(state.world_node):
		return
	_sync_work_surface(state,row,u)
	var prop:=state.world_node.get_node_or_null(PROP) as Node3D
	if row.phase in ["inputs_stranded","output_stranded"]:
		if prop==null:
			prop=Carry.build("bundle")
			prop.name=PROP
			state.world_node.add_child(prop)
		prop.global_position=state.ground_for_overhaul(_vec(row.last))+Vector3.UP*0.15
	elif prop!=null:
		state.world_node.remove_child(prop)
		prop.queue_free()
