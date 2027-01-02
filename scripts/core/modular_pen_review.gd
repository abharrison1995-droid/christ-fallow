extends RefCounted
## M3 opt-in native player-owned modular pen. Same native building and herd identity; no second stock or animal record.
const FLAG := "--modular-pen-review"
const Farming = preload("res://scripts/core/farming_rules.gd")
const Perks = preload("res://scripts/core/perk_system.gd")
const Data=preload("res://scripts/core/game_data.gd")
const BAY := 4.0
const HALF_GATE := 4.0
const WALL_H := 2.35
const WALL_WIDTH := 0.32
const EXPAND_COST := {"wood":10, "stone":2}

static func enabled()->bool:
	return FLAG in OS.get_cmdline_user_args()

static func applies(pen)->bool:
	return enabled() and is_instance_valid(pen) and pen.get("building_type")=="ANIMAL_PEN" and pen.get("faction_id")==0 and int(pen.get("pen_review_columns")) in [1,2] and int(pen.get("pen_review_rows")) in [1,2]

static func half_size(columns:int,rows:int)->Vector2:
	return Vector2(6.0+2.0*(columns-1),6.0+2.0*(rows-1))

static func half_for(pen)->Vector2:
	return half_size(pen.pen_review_columns,pen.pen_review_rows)

static func radius_for(pen)->float:
	return half_for(pen).length() if applies(pen) else Farming.PEN_RADIUS

static func contains(pen,point:Vector3,margin:=0.0,species:="DEER")->bool:
	if not is_instance_valid(pen):return false
	if not applies(pen):return pen.global_position.distance_to(point)<=Farming.home_radius(species)+margin
	var local:Vector3=pen.to_local(point)
	var half:=half_for(pen)
	return absf(local.x)<=half.x+margin and absf(local.z)<=half.y+margin

static func capacity(pen,faction:int)->int:
	var state=pen.get_tree().root.get_node_or_null("GameState") if is_instance_valid(pen) and pen.is_inside_tree() else null
	var bonus:int=Perks.get_pen_extra_capacity(state.factions.get(faction,{})) if is_instance_valid(state) else 0
	return 6+3*(pen.pen_review_columns-1)+3*(pen.pen_review_rows-1)+bonus if applies(pen) else Farming.PEN_CAPACITY+bonus

static func segments(half:Vector2,opened:bool)->Array:
	var hx:=half.x
	var hz:=half.y
	var path:=[ [Vector2(-hx,-hz),Vector2(hx,-hz)], [Vector2(-hx,-hz),Vector2(-hx,hz)], [Vector2(hx,-hz),Vector2(hx,hz)], [Vector2(-hx,hz),Vector2(-HALF_GATE,hz)], [Vector2(HALF_GATE,hz),Vector2(hx,hz)] ]
	if opened:
		path.append([Vector2(-HALF_GATE,hz),Vector2(-HALF_GATE,hz-HALF_GATE)])
		path.append([Vector2(HALF_GATE,hz),Vector2(HALF_GATE,hz-HALF_GATE)])
	else:
		path.append([Vector2(-HALF_GATE,hz),Vector2(0,hz)])
		path.append([Vector2(0,hz),Vector2(HALF_GATE,hz)])
	return path

static func crosses(pen,from:Vector3,to:Vector3,clearance:=0.12)->bool:
	if not applies(pen) or not pen.is_constructed or pen.is_destroyed:return false
	var l0:Vector3=pen.to_local(from)
	var l1:Vector3=pen.to_local(to)
	var half:=half_for(pen)
	if minf(absf(l0.x),absf(l1.x))>half.x+3.0 and signf(l0.x)==signf(l1.x):return false
	if minf(absf(l0.z),absf(l1.z))>half.y+3.0 and signf(l0.z)==signf(l1.z):return false
	var a:=Vector2(l0.x,l0.z);var b:=Vector2(l1.x,l1.z)
	for span in segments(half,pen.pen_review_gate_open):
		var lo:Vector2=span[0].min(span[1])-Vector2.ONE*clearance
		var hi:Vector2=span[0].max(span[1])+Vector2.ONE*clearance
		var box:=Rect2(lo,hi-lo)
		if box.has_point(a) or box.has_point(b):return true
		var corners:=[lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]
		for i in range(4):
			if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null:return true
	return false

# Pen-only conservative ground-mount envelope. The legacy upright capsule does not
# cover the boar muzzle. Allow retreat from a near-wall position, never cross the rail.
static func mounted_blocks(pen,from:Vector3,to:Vector3,radius:float)->bool:
	if not applies(pen) or not pen.is_constructed or pen.is_destroyed:return false
	if crosses(pen,from,to):return true
	var a3:Vector3=pen.to_local(from);var b3:Vector3=pen.to_local(to)
	var a:=Vector2(a3.x,a3.z);var b:=Vector2(b3.x,b3.z);var half:=half_for(pen)
	if absf(a.x)>half.x+radius+2.0 or absf(a.y)>half.y+radius+2.0:return false
	for span in segments(half,pen.pen_review_gate_open):
		var d0:=a.distance_to(Geometry2D.get_closest_point_to_segment(a,span[0],span[1]))
		var d1:=b.distance_to(Geometry2D.get_closest_point_to_segment(b,span[0],span[1]))
		if d1<radius and d1<d0-0.00001:return true
	return false

static func nav_cells(nav,pen)->Array[Vector2i]:
	var cells:Array[Vector2i]=[]
	var radius:float=radius_for(pen)+float(nav.CELL_SIZE)
	var lo:Vector2i=nav.world_to_cell(pen.global_position-Vector3(radius,0,radius))
	var hi:Vector2i=nav.world_to_cell(pen.global_position+Vector3(radius,0,radius))
	var half:=half_for(pen)
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var cell:=Vector2i(x,z)
			var local:Vector3=pen.to_local(nav.cell_to_world(cell))
			var q:=Vector2(local.x,local.z)
			for span in segments(half,pen.pen_review_gate_open):
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q,span[0],span[1])) <= 2.0:
					cells.append(cell)
					break
	return cells

static func _mat(color:Color)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.95
	return mat

static func _box(parent:Node3D,pos:Vector3,size:Vector3,mat:Material,yaw:=0.0)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var item:=MeshInstance3D.new()
	item.mesh=mesh;item.material_override=mat;item.position=pos;item.rotation.y=yaw
	parent.add_child(item)
	return item

static func _ground_y(root:Node3D,point:Vector2,terrain:bool)->float:
	if not terrain:return 0.0
	var world:=root.to_global(Vector3(point.x,0,point.y))
	var state=root.get_tree().root.get_node_or_null("GameState")
	return root.to_local(state.ground_for_overhaul(world)).y if is_instance_valid(state) else 0.0

static func _rail_span(root:Node3D,a:Vector2,b:Vector2,solid:bool,wood:Material,post:Material,terrain:bool)->void:
	var length:=a.distance_to(b)
	var count:=maxi(1,ceili(length/BAY))
	for i in range(count):
		var start:=a.lerp(b,float(i)/count)
		var end:=a.lerp(b,float(i+1)/count)
		var mid:Vector2=(start+end)*0.5
		var width:=start.distance_to(end)
		var yaw:=atan2(-(end.y-start.y),end.x-start.x)
		var y0:=_ground_y(root,start,terrain);var y1:=_ground_y(root,end,terrain)
		var low:=minf(y0,y1);var high:=maxf(y0,y1)
		var y:float=(y0+y1)*0.5
		# Visible timber gate/fence rails and stout continuous collision; no invisible wall above the posts.
		for h in [0.42,1.12,1.83]:
			_box(root,Vector3(mid.x,y+h,mid.y),Vector3(width+0.10,0.24,0.23),wood,yaw)
		_box(root,Vector3(start.x,y0+WALL_H/2,start.y),Vector3(WALL_WIDTH,WALL_H,WALL_WIDTH),post)
		_box(root,Vector3(end.x,y1+WALL_H/2,end.y),Vector3(WALL_WIDTH,WALL_H,WALL_WIDTH),post)
		if solid:
			var body:=StaticBody3D.new();body.name="FenceContact";body.collision_layer=1;body.collision_mask=1
			body.position=Vector3(mid.x,(low+high+WALL_H)*0.5,mid.y);body.rotation.y=yaw
			root.add_child(body)
			var shape:=BoxShape3D.new();shape.size=Vector3(width+0.18,WALL_H+high-low,WALL_WIDTH)
			var collider:=CollisionShape3D.new();collider.shape=shape;body.add_child(collider)

static func make_visual(parent:Node3D,half:Vector2,opened:bool,solid:bool,terrain:=true)->Node3D:
	var root:=Node3D.new();root.name="ModularPen";parent.add_child(root)
	var wood:=_mat(Color("876342"));var post:=_mat(Color("5a402c"))
	for span in segments(half,opened):_rail_span(root,span[0],span[1],solid,wood,post,terrain)
	if solid:
		var trough=load("res://assets/models/environment/settlement/pen_feed_trough.glb")
		if trough is PackedScene:
			var prop:Node3D=trough.instantiate();root.add_child(prop);prop.position=Vector3(-half.x+1.2,_ground_y(root,Vector2(-half.x+1.2,-half.y+1.0),terrain),-half.y+1.0)
	return root

static func rebuild(pen)->void:
	var old:Node=pen.get_node_or_null("ModularPen")
	if is_instance_valid(old):pen.remove_child(old);old.queue_free()
	if not applies(pen) or pen.is_destroyed:return
	make_visual(pen,half_for(pen),pen.pen_review_gate_open,pen.is_constructed)

static func local_refusal(state,pen)->String:
	if not applies(pen) or not pen.is_constructed or pen.is_destroyed or not state.game_active or state.is_paused or state.is_custom_battle() or pen._combat_timer>0.0:return "Pen review unavailable."
	var chief=state.commander(1)
	if not is_instance_valid(chief) or not state.action_allowed(chief) or not contains(pen,chief.global_position,2.5):return "Visit this owned pen first."
	return ""

static func occupied_gate(state,pen)->bool:
	var half:=half_for(pen)
	for container in [state.units_container,state.wildlife_container]:
		if not is_instance_valid(container):continue
		for actor in container.get_children():
			if not actor is Node3D or actor.get("is_dead")==true:continue
			var local:Vector3=pen.to_local(actor.global_position)
			if absf(local.x)<HALF_GATE+0.9 and absf(local.z-half.y)<1.4:return true
			# Open gate leaves occupy two side strips; avoid spawning a leaf on an actor.
			if not pen.pen_review_gate_open and absf(absf(local.x)-HALF_GATE)<0.9 and local.z>half.y-HALF_GATE-0.9 and local.z<half.y+0.9:return true
	return false

static func clearance_review_enabled()->bool:
	return enabled() and "--whole-day-pen-clearance-review" in OS.get_cmdline_user_args()

# Preserve the exact existing motion envelope for construction and gate checks.
static func mounted_clearance(radius:float)->float:
	return maxf(1.45,radius+0.25)

static func _mounted_perimeter_refusal(state,pen,next_spans:Array,previous_spans:Array)->String:
	if not clearance_review_enabled():return ""
	var new_spans:Array=next_spans.filter(func(span):return not span in previous_spans)
	if new_spans.is_empty() or not is_instance_valid(state.wildlife_container):return ""
	for animal in state.wildlife_container.get_children():
		if not animal is Node3D or animal.get("is_dead")==true or not animal.has_method("get_mount_shape") or int(animal.rider_unit_id)<=0:continue
		var shape:CapsuleShape3D=animal.get_mount_shape()
		var radius:float=mounted_clearance(shape.radius) if is_instance_valid(shape) else mounted_clearance(0.0)
		var local:Vector3=pen.to_local(animal.global_position)
		var point:=Vector2(local.x,local.z)
		for span in new_spans:
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point,span[0],span[1]))<radius:
				return "Mounted animal too close to the new rail. Move clear and retry."
	return ""

static func gate_refusal(state,pen)->String:
	var refusal:=local_refusal(state,pen)
	if not refusal.is_empty():return refusal
	if occupied_gate(state,pen):return "Gate occupied. Let the rider or animal clear it."
	var mounted_refusal:=_mounted_perimeter_refusal(state,pen,segments(half_for(pen),not pen.pen_review_gate_open),segments(half_for(pen),pen.pen_review_gate_open))
	if not mounted_refusal.is_empty():return mounted_refusal
	return ""

static func toggle_gate(state,pen)->bool:
	var refusal:=gate_refusal(state,pen)
	if not refusal.is_empty():state.push_log(refusal,"warning");return false
	pen.pen_review_gate_open=not pen.pen_review_gate_open
	rebuild(pen)
	pen._sync_nav_registration()
	state.push_log("Animal pen gate %s."%("opened" if pen.pen_review_gate_open else "closed"),"info")
	return true

static func expansion_refusal(state,pen,axis:String)->String:
	var refusal:=local_refusal(state,pen)
	if not refusal.is_empty():return refusal
	if axis not in ["width","length"]:return "Unknown pen module."
	var cols:int=pen.pen_review_columns+(1 if axis=="width" else 0);var rows:int=pen.pen_review_rows+(1 if axis=="length" else 0)
	if cols>2 or rows>2:return "Maximum review enclosure reached."
	if occupied_gate(state,pen):return "Clear the gate before expansion."
	var half:=half_size(cols,rows)
	var mounted_refusal:=_mounted_perimeter_refusal(state,pen,segments(half,pen.pen_review_gate_open),segments(half_for(pen),pen.pen_review_gate_open))
	if not mounted_refusal.is_empty():return mounted_refusal
	if not state.can_afford(0,EXPAND_COST):return "Expansion needs 10 Wood and 2 Stone."
	var nav=state.get_overhaul_navigation()
	if nav!=null:
		var terrain:String=load("res://scripts/core/overhaul_ground_motion.gd").placement_message(nav,pen.global_position,half.length(),pen.rotation.y)
		if not terrain.is_empty():return terrain
	if is_instance_valid(state.world_node) and not state.world_node.footprint_obstruction(pen.global_position,half.length()).is_empty():return "Expansion overlaps natural obstacles."
	for building in state.buildings_container.get_children():
		if building==pen or not is_instance_valid(building) or building.get("is_destroyed")==true:continue
		var point:Vector3=pen.to_local(building.global_position)
		var other:float=radius_for(building) if applies(building) else float(Data.BUILDINGS.get(building.building_type,{}).get("radius",2.0))
		if absf(point.x)<half.x+other+0.7 and absf(point.z)<half.y+other+0.7:return "Expansion overlaps a nearby building."
	for container in [state.units_container,state.wildlife_container]:
		for actor in container.get_children():
			if not actor is Node3D or actor.get("is_dead")==true:continue
			var pos:Vector3=pen.to_local(actor.global_position)
			var point:=Vector2(pos.x,pos.z)
			for span in segments(half,pen.pen_review_gate_open):
				if point.distance_to(Geometry2D.get_closest_point_to_segment(point,span[0],span[1]))<1.0:return "An actor is too close to the new perimeter."
	return ""

static func expand(state,pen,axis:String)->bool:
	var refusal:=expansion_refusal(state,pen,axis)
	if not refusal.is_empty():state.push_log(refusal,"warning");return false
	if not state.spend_resources(0,EXPAND_COST):return false
	if axis=="width":pen.pen_review_columns+=1
	else:pen.pen_review_rows+=1
	rebuild(pen);pen._sync_nav_registration()
	state.push_log("Animal pen expanded to %dm x %dm."%[int(half_for(pen).x*2),int(half_for(pen).y*2)],"success")
	return true
