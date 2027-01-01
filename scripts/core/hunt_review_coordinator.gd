extends RefCounted
## EN2 opt-in native hunt coordinator.
## No combat/damage authority; actual wildlife death calls claim_native_death.
const Ledger = preload("res://scripts/core/hunt_claim_ledger.gd")
const Envelope = preload("res://scripts/core/hunt_save_envelope.gd")
var ledger:Ledger=Ledger.new()
var state:Node
var party:Dictionary={}
var selected:Dictionary={}
var rows:Dictionary={}
var serial:=1
var events:Array=[]
var auto_mode:=false
var auto_next:Dictionary={}

func setup(game_state:Node)->void:
	state=game_state
	auto_mode="--earthroot-hunt-auto" in OS.get_cmdline_user_args()

func enabled()->bool:
	return is_instance_valid(state) and "--earthroot-hunt-review" in OS.get_cmdline_user_args()

func _event(kind:String,extra:Dictionary={}) -> void:
	var e:=extra.duplicate(true);e.kind=kind;e.tick=Engine.get_physics_frames();events.append(e)
	print("HUNT REVIEW ",e)

func _units(fid:int,ids:Array)->Array:
	return state.get_faction_units(fid,true).filter(func(u):return int(u.unit_id) in ids and not u.is_dead and not u.is_child and not u.is_wounded and not u.is_leader and not u._mounted and int(u.role)==GameData.Role.HUNTER and float(u.hp)>=float(u.max_hp)*.22 and float(u._carry_amount)<=0.0 and not u.has_meta("hunt_review_retreat"))

func _eligible_ids(fid:int,ids:Array)->Array:
	return _units(fid,ids).map(func(u):return int(u.unit_id))

func select_prey(fid:int,animal:Node,ids:Array,required:int)->bool:
	if not enabled() or not state.factions.has(fid) or selected.has(fid) or not is_instance_valid(animal):return false
	if fid not in state.get_meta("earthroot_review_owners",[]):return false
	for row in rows.values():
		if row.owner==fid and row.phase!="delivered":return false
	if animal.has_meta("review_hunt_source_token") or animal.is_dead or animal.is_boss or animal.is_raiding or animal.is_arena_opponent or animal.owner_faction>=0 or animal.has_meta("shrine_opponent") or animal.has_meta("opening_foe") or not animal.cave_actor_id.is_empty():return false
	if str(animal.animal_type) not in ["DEER","BOAR"] or not str(animal.regional_species).is_empty():return false
	var site:String=state.settlement_registry.site_for_faction(fid)
	if site.is_empty() or required<1 or ids.size()<required or _eligible_ids(fid,ids).size()!=ids.size():return false
	if animal.global_position.distance_to(state.factions[fid].camp_position)>55.0:return false
	var token:="review_hunt_%d"%serial;serial+=1
	party[fid]=ids.duplicate();selected[fid]={"animal":animal,"token":token,"site":site,"required":required,"type":str(animal.animal_type),"party_damage":{}}
	animal.set_meta("review_hunt_source_token",token)
	for u in _units(fid,ids):u.set_meta("hunt_review_member",true)
	_event("selected",{"owner":fid,"source":token,"type":str(animal.animal_type),"party":ids})
	return true

func target_for(u:Node)->Node:
	if not enabled() or not selected.has(int(u.faction_id)) or int(u.unit_id) not in party.get(int(u.faction_id),[]):return null
	var animal:Variant=selected[int(u.faction_id)].get("animal")
	return animal if is_instance_valid(animal) and not animal.is_dead else null

## Must be called exactly at the real death material credit path. True means
## material payload belongs to ledger, so native instant payout is suppressed.
func note_native_hit(animal:Node,attacker:Node,fid:int,applied:float)->void:
	if not enabled() or applied<=0.0 or not is_instance_valid(attacker) or not selected.has(fid):return
	var who:Variant=attacker.get("unit_id")
	if who==null or int(who) not in party.get(fid,[]):return
	var h:Dictionary=selected[fid]
	if h.animal!=animal or animal.get_meta("review_hunt_source_token","")!=h.token:return
	var contributors:Dictionary=h.party_damage
	contributors[int(who)]=float(contributors.get(int(who),0.0))+applied
	_event("party_native_hit",{"source":h.token,"unit":int(who),"damage":applied})

func claim_native_death(animal:Node,killer:Node,fid:int,payload:Dictionary)->bool:
	if not enabled() or not is_instance_valid(animal) or not is_instance_valid(killer):return false
	if animal.has_meta("review_hunt_paid_claim"):return true
	if not selected.has(fid):return false
	var h:Dictionary=selected[fid]
	if h.animal!=animal or animal.get_meta("review_hunt_source_token","")!=h.token:return false
	var who:Variant=killer.get("unit_id")
	if who==null or h.party_damage.is_empty():
		_event("unqualified_death",{"source":h.token,"faction":fid,"killer":int(who) if who!=null else -1})
		return false
	# A resident may finish a selected prey while defending the village. Only
	# accept same-owner finishes if actual selected hunters already dealt damage.
	var assisted:bool=int(who) not in party.get(fid,[])
	_event("native_finish",{"source":h.token,"killer":int(who),"assisted":assisted,"contributors":h.party_damage.duplicate(true)})
	var claim:int=ledger.acquire(h.token,h.site,fid,payload,h.required)
	if claim<1:return false
	animal.set_meta("review_hunt_paid_claim",claim)
	var at:Vector3=animal.global_position
	var prop:=_make_carcass(str(h.type),at)
	var native_visual:Variant=animal.get("_visual_root")
	if is_instance_valid(native_visual):prop.hide()
	rows[claim]={"id":claim,"owner":fid,"site":h.site,"type":h.type,"position":at,"prop":prop,"phase":"pickup","carriers":[],"required":h.required,"party":party[fid].duplicate(),"native_visual":native_visual}
	selected.erase(fid)
	_event("native_death_claim",{"id":claim,"owner":fid,"payload":payload,"position":str(at),"before":state.factions[fid].resources.duplicate(true)})
	return true

func note_deferred(animal:Node,fid:int)->void:
	var id:int=int(animal.get_meta("review_hunt_paid_claim",0))
	if id<1 or not rows.has(id):return
	var before:Dictionary={}
	for e in events:
		if e.kind=="native_death_claim" and int(e.id)==id:before=e.before;break
	if before.is_empty():return
	var material_delta:Dictionary={}
	for key in ["food","hide","bone"]:material_delta[key]=float(state.factions[fid].resources[key])-float(before[key])
	_event("native_deferred",{"id":id,"delta":material_delta})

func _make_carcass(kind:String,at:Vector3)->Node3D:
	var parent:=Node3D.new();parent.name="HuntCargo_"+kind
	state.world_node.add_child(parent)
	parent.global_position=at
	var mesh:Node3D=state.get_node("/root/MeshFactory").build_wildlife_mesh(kind,"","")
	parent.add_child(mesh);mesh.rotation.z=PI/2.0;mesh.position.y=.32
	# Imported marker meshes are hidden by normal wildlife binding. Cargo is
	# purely visual, so hide the same markers without creating a hit-zone rig.
	for marker in mesh.find_children("HitZone_*","MeshInstance3D",true,false):marker.hide()
	var anim:=mesh.find_child("BiteAnimation",true,false) as AnimationPlayer
	if anim!=null:
		if anim.has_animation(&"Death"):
			anim.play(&"Death");anim.advance(0.0);anim.seek(anim.get_animation(&"Death").length,true);anim.pause()
		else:anim.stop()
	# A shared wooden litter makes the two grips readable without adding physics
	# or a second carcass. It is shown only once the actual group carries it.
	if kind=="BOAR":
		var litter:=Node3D.new();litter.name="CarryLitter";parent.add_child(litter)
		var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#705033");mat.roughness=.93
		for x in [-.28,.28]:
			var pole:=CylinderMesh.new();pole.top_radius=.033;pole.bottom_radius=.045;pole.height=2.0;pole.radial_segments=6;pole.material=mat
			var mi:=MeshInstance3D.new();mi.mesh=pole;litter.add_child(mi);mi.rotation.x=PI/2.0;mi.position=Vector3(x,-.10,0)
		litter.hide()
	# Collision is deliberately not created. Native original dead animal cleans up normally.
	return parent

func _station(fid:int)->Node3D:
	var candidates:Array=state.get_faction_buildings(fid,"STORAGE_PIT",true)
	return candidates[0] if not candidates.is_empty() else null

func _row_for_unit(u:Node)->Dictionary:
	for row in rows.values():
		if row.owner==int(u.faction_id) and row.phase!="delivered" and int(u.unit_id) in party.get(row.owner,[]):return row
	return {}

func _clear_pose(ids:Array,fid:int)->void:
	for u in state.get_faction_units(fid,true):
		if int(u.unit_id) in ids and u.has_meta("hunt_review_carry"):u.remove_meta("hunt_review_carry")

func _interrupted(row:Dictionary)->bool:
	if row.carriers.is_empty():return false
	var ready:Array=_eligible_ids(row.owner,row.carriers)
	if ready.size()==row.carriers.size():return false
	ledger.release(row.id,row.site,row.owner)
	_clear_pose(row.carriers,row.owner)
	row.carriers=[];row.phase="pickup"
	if is_instance_valid(row.prop):
		row.prop.global_position=row.position
		var litter:Node3D=row.prop.get_node_or_null("CarryLitter")
		if litter!=null:litter.hide()
	_event("interrupted",{"id":row.id,"owner":row.owner})
	return true

## Review-only autonomous choice. The owner and exact target are selected by
## native work ticks, not by the validation harness. Keep one group per site.
func _maybe_auto_select(fid:int)->void:
	if not auto_mode or fid not in state.get_meta("earthroot_review_owners",[]) or selected.has(fid):return
	for row in rows.values():
		if row.owner==fid and row.phase!="delivered":return
	var now:int=Engine.get_physics_frames()
	if now<int(auto_next.get(fid,0)):return
	auto_next[fid]=now+300
	if not state.factions.has(fid) or not is_instance_valid(_station(fid)) or not is_instance_valid(state.wildlife_container):return
	var camp:Vector3=state.factions[fid].camp_position
	var all:Array=state.get_faction_units(fid,true).map(func(u):return int(u.unit_id))
	var available:Array=_units(fid,all).filter(func(u):return u.global_position.distance_to(camp)<=100.0)
	if available.is_empty():return
	var prey:Array=state.wildlife_container.get_children().filter(func(a):
		return not a.is_dead and not a.is_boss and not a.is_raiding and not a.is_arena_opponent and a.owner_faction<0 and a.cave_actor_id.is_empty() and str(a.regional_species).is_empty() and str(a.animal_type) in ["DEER","BOAR"] and not a.has_meta("review_hunt_source_token") and a.global_position.distance_to(camp)<=55.0)
	prey.sort_custom(func(a,b):return a.global_position.distance_squared_to(camp)<b.global_position.distance_squared_to(camp))
	for animal in prey:
		var required:int=2 if animal.animal_type=="BOAR" else 1
		if available.size()<required:continue
		available.sort_custom(func(a,b):return a.global_position.distance_squared_to(animal.global_position)<b.global_position.distance_squared_to(animal.global_position))
		var ids:Array=available.slice(0,mini(2,available.size())).map(func(u):return int(u.unit_id))
		if select_prey(fid,animal,ids,required):
			_event("auto_selection",{"owner":fid,"source":selected[fid].token,"party":ids})
			return

## Conscious injured hunters retreat before the normal civilian threat routine.
## Downed/wounded characters remain governed by the native rescue/healer system.
func try_retreat(u:Node)->bool:
	if not enabled() or not u.has_meta("hunt_review_member") or int(u.role)!=GameData.Role.HUNTER or u.is_wounded or u.is_dead:return false
	var urgent:bool=float(u.hp)<float(u.max_hp)*.22 or (u.has_meta("hunt_review_retreat") and float(u.hp)<float(u.max_hp)*.45)
	if not urgent:
		if u.has_meta("hunt_review_retreat"):
			u.remove_meta("hunt_review_retreat");_event("recovered",{"unit":int(u.unit_id),"hp":float(u.hp)})
		return false
	if not u.has_meta("hunt_review_retreat"):
		u.set_meta("hunt_review_retreat",true);_event("retreat",{"unit":int(u.unit_id),"hp":float(u.hp)})
	var row:=_row_for_unit(u)
	if not row.is_empty():_interrupted(row)
	var home:Vector3=u._get_home_camp_pos()
	u.is_crouching=false
	if u.global_position.distance_to(home)>5.0:
		u._steer_toward(home,u.move_speed,true);return true
	if int(state.current_phase)!=GameData.SchedulePhase.DAY_WORK:return false
	u.velocity.x=0.0;u.velocity.z=0.0
	return true

## Called via existing day-work path before selecting a new hunt. Native threat handling wins.
## Returning true means coordinator owns this unit's work steering this tick only.
func try_work(u:Node,_delta:float)->bool:
	if not enabled() or int(u.role)!=GameData.Role.HUNTER:return false
	var fid:int=u.faction_id
	if auto_mode:_maybe_auto_select(fid)
	if not u.has_meta("hunt_review_member"):return false
	if try_retreat(u):return true
	var row:=_row_for_unit(u)
	if row.is_empty():
		if selected.has(fid):
			if is_instance_valid(selected[fid].animal) and not selected[fid].animal.is_dead:return false
			_event("selection_lost",{"owner":fid,"source":selected[fid].token});selected.erase(fid)
		u.remove_meta("hunt_review_member")
		return false
	_interrupted(row)
	var id:int=row.id
	var position:Vector3=row.position
	var ids:Array=party.get(fid,[])
	if row.phase=="pickup" and row.carriers.is_empty():
		var eligible:Array=_eligible_ids(fid,ids)
		if eligible.size()>=int(row.required):
			var group:Array=eligible.slice(0,int(row.required))
			if ledger.reserve(id,row.site,fid,group,eligible):row.carriers=group;_event("reserved",{"id":id,"group":group})
	if int(u.unit_id) not in row.carriers:
		u.velocity.x=0.0;u.velocity.z=0.0
		return true
	var group_units:Array=_units(fid,row.carriers)
	if group_units.size()!=row.carriers.size():return true
	if row.phase=="pickup":
		if not is_instance_valid(row.get("native_visual")) and is_instance_valid(row.prop):row.prop.show()
		var target:Vector3=position+Vector3((row.carriers.find(int(u.unit_id))-.5*(row.carriers.size()-1))*1.1,0,0)
		u.is_crouching=false
		if u.global_position.distance_to(target)>1.2:u._steer_toward(target,u.move_speed*.72,true)
		else:u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(position)
		if group_units.all(func(member):return member.global_position.distance_to(position)<2.3):
			if ledger.begin_carry(id,row.site,fid,_eligible_ids(fid,row.carriers)):
				row.phase="carried"
				if is_instance_valid(row.get("native_visual")):row.native_visual.hide()
				if is_instance_valid(row.prop):
					row.prop.show()
					var litter:Node3D=row.prop.get_node_or_null("CarryLitter")
					if litter!=null:litter.show()
				for member in group_units:member.set_meta("hunt_review_carry",true)
				_event("picked_up",{"id":id,"group":row.carriers})
		return true
	if row.phase=="carried":
		var store:Node3D=_station(fid)
		if not is_instance_valid(store):
			ledger.release(id,row.site,fid);_clear_pose(row.carriers,fid);row.phase="pickup";row.carriers=[];return true
		var toward:Vector3=store.global_position-position;toward.y=0.0
		var side:=toward.normalized().cross(Vector3.UP) if toward.length()>0.2 else Vector3.RIGHT
		var target:Vector3=store.global_position+side*(row.carriers.find(int(u.unit_id))-.5*(row.carriers.size()-1))*1.3
		u.is_crouching=false
		var wait_for_partner:=false
		for member in group_units:
			if member!=u and u.global_position.distance_to(member.global_position)>1.9 and u.global_position.distance_to(store.global_position)<member.global_position.distance_to(store.global_position):
				wait_for_partner=true
		if wait_for_partner:u.velocity.x=0.0;u.velocity.z=0.0
		elif u.global_position.distance_to(target)>3.6:u._steer_toward(target,u.move_speed*.55,true)
		else:u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(store.global_position)
		var midpoint:=Vector3.ZERO
		for member in group_units:midpoint+=member.global_position
		midpoint/=float(group_units.size());row.position=midpoint
		if is_instance_valid(row.prop):
			var hands:=Vector3.ZERO
			for member in group_units:hands+=(member as Node3D).to_global(Vector3(0,.98,-.34))
			hands/=float(group_units.size())
			row.prop.global_position=hands
			var facing:Vector3=(group_units[1] as Node3D).global_position-(group_units[0] as Node3D).global_position if group_units.size()>1 else (group_units[0] as Node3D).global_transform.basis.x
			facing.y=0.0
			if facing.length_squared()>.1:row.prop.look_at(hands+facing,Vector3.UP)
		if group_units.all(func(member):return member.global_position.distance_to(store.global_position)<4.8):
			if ledger.arrive(id,row.site,fid,_eligible_ids(fid,row.carriers)):
				_clear_pose(row.carriers,fid);row.carriers=[];row.phase="station"
				_event("arrived",{"id":id,"owner":fid,"store":str(store.global_position)})
				# EN2 transport only. EN3 replaces the identity conversion with timed
				# physical processing/cooking at own hearth then store delivery.
				if ledger.process_claim(id,row.site,fid):
					var material:Dictionary=ledger.claim_deposit(id,row.site,fid)
					var before:Dictionary=state.factions[fid].resources.duplicate(true)
					for key in material:state.add_resource(fid,key,float(material[key]))
					var credited:Dictionary={}
					for key in material:credited[key]=float(state.factions[fid].resources[key])-float(before[key])
					row.phase="delivered";_event("deposited",{"id":id,"owner":fid,"payload":material,"credited":credited})
					if is_instance_valid(row.prop):row.prop.queue_free()
		return true
	return false


## Save snapshots preserve cargo and terminal history, not an unnumbered live
## prey's pursuit; after a reload active cargo returns to its ground position.
func snapshot()->Dictionary:
	var packed:Array=[]
	for row in rows.values():
		var claim:Dictionary=ledger.inspect_claim(row.id,row.site,row.owner)
		var n:int=str(claim.source).trim_prefix("review_hunt_").to_int()
		var at:Vector3=row.position
		packed.append({"id":n,"owner":int(row.owner),"site":str(row.site),"type":str(row.type),"position":[at.x,at.y,at.z],"party":row.party.duplicate()})
	return Envelope.validate({"version":1,"next_source":serial,"ledger":ledger.to_json(),"rows":packed})

func clear_world()->void:
	for row in rows.values():
		if is_instance_valid(row.prop):row.prop.queue_free()
	for fid in party.keys():
		for u in state.get_faction_units(int(fid),true):
			for tag in ["hunt_review_member","hunt_review_carry","hunt_review_retreat"]:
				if u.has_meta(tag):u.remove_meta(tag)
	for h in selected.values():
		if is_instance_valid(h.animal) and h.animal.has_meta("review_hunt_source_token"):h.animal.remove_meta("review_hunt_source_token")
	party.clear();selected.clear();rows.clear()

## Campaign unpack already checked the structure and ownership. Revalidate,
## release old reservations and recompute ground props; never credit on load.
func restore_snapshot(raw:Dictionary)->bool:
	var packet:Dictionary=Envelope.validate(raw)
	if packet.is_empty() or not ledger.restore_json(packet.ledger):return false
	serial=int(packet.next_source)
	var claims:Array=JSON.parse_string(ledger.to_json()).claims
	var by_source:Dictionary={}
	for claim in claims:by_source[str(claim.source)]=claim
	for item in packet.rows:
		var owner:int=item.owner
		var site:String=item.site
		var claim:Dictionary=by_source["review_hunt_%d"%int(item.id)]
		var id:int=claim.id
		var at:=Vector3(float(item.position[0]),float(item.position[1]),float(item.position[2]))
		var terminal:bool=claim.state==Ledger.CLAIMED
		if not terminal and not claim.carriers.is_empty():
			if not ledger.release(id,site,owner):return false
		var prop:Node3D=null
		if not terminal:
			var grounded:Vector3=state.ground_for_overhaul(at)
			if grounded.is_finite():at=grounded
			prop=_make_carcass(str(item.type),at)
			party[owner]=item.party.duplicate()
			for u in state.get_faction_units(owner,true):
				if int(u.unit_id) in item.party:u.set_meta("hunt_review_member",true)
		rows[id]={"id":id,"owner":owner,"site":site,"type":str(item.type),"position":at,"prop":prop,"phase":"delivered" if terminal else "pickup","carriers":[],"required":int(claim.required),"party":item.party.duplicate(),"native_visual":null}
	_event("cargo_restored",{"rows":rows.size(),"source_next":serial})
	return true
