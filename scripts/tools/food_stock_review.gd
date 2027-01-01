extends RefCounted
## Visual only: never create or change resource balances.
const KEY:="food_stock_review"
const DISPLAY_FLAG:="--earthroot-food-stock-review"

static func enabled(state:Node,building:Node)->bool:
	return DISPLAY_FLAG in OS.get_cmdline_user_args() and building.building_type=="STORAGE_PIT" and int(building.faction_id) in state.get_meta("earthroot_review_owners",[]) and not building.is_persistent_ruin

static func snapshot(state:Node,fid:int)->Dictionary:
	var ownersites:Array=state.settlement_registry.sites.values().filter(func(s):return int(s.owner_faction_id)==fid and str(s.status)=="ACTIVE")
	if ownersites.size()!=1 or not state.factions.has(fid):return {"valid":false,"food":0.0,"due":0.0,"band":0}
	var faction:Dictionary=state.factions[fid]
	# Use the existing authoritative food estimate, including mounted and travelled residents.
	var food:=maxf(0.0,float(faction.resources.get("food",0)))
	var due:float=state.get_daily_food_cost(fid)
	var band:=0
	if due>0.0 and food>0.0:band=1 if food<due else 2 if food<due*2.0 else 3
	return {"valid":due>0.0,"site":str(ownersites[0].id),"food":food,"due":due,"band":band}

static func make(root:Node3D,slot:Vector3,half_width:float)->Node3D:
	var prop:=Node3D.new();prop.name=KEY;prop.position=slot;prop.set_meta("dressing_radius",half_width);root.add_child(prop)
	var wood:=StandardMaterial3D.new();wood.albedo_color=Color("6d5338");wood.roughness=1.0
	var hide:=StandardMaterial3D.new();hide.albedo_color=Color("b69a67");hide.roughness=1.0
	for z in [-.29,-.10,.09,.28]:
		var plank:=BoxMesh.new();plank.size=Vector3(1.42,.07,.19);_mesh(prop,plank,Vector3(0,.13,z),wood)
	for x in [-.55,.55]:
		var rail:=BoxMesh.new();rail.size=Vector3(.11,.13,.83);_mesh(prop,rail,Vector3(x,.065,0),wood)
	var contents:=Node3D.new();contents.name="Contents";prop.add_child(contents)
	for i in 6:
		var holder:=Node3D.new();holder.name="Bundle%d"%i;contents.add_child(holder)
		holder.position=Vector3((float(i%3)-1.0)*.40,.32+(.17 if i>=3 else 0.0),-.11 if i>=3 else .12)
		var sack:=SphereMesh.new();sack.radius=.22;sack.height=.31;sack.radial_segments=8;sack.rings=3
		var item:=_mesh(holder,sack,Vector3.ZERO,hide);item.scale=Vector3(.86,1.0,.77);item.rotation.z=.08*(i-3)
		var cord:=BoxMesh.new();cord.size=Vector3(.05,.02,.28);_mesh(holder,cord,Vector3(0,.145,0),wood)
		holder.hide()
	return prop

static func _mesh(root:Node3D,mesh:Mesh,at:Vector3,material:Material)->MeshInstance3D:
	var item:=MeshInstance3D.new();item.mesh=mesh;item.material_override=material;root.add_child(item);item.position=at;return item

static func sync(state:Node,building:Node,root:Node3D)->void:
	if root==null:return
	var prop:=root.get_node_or_null(KEY) as Node3D
	if prop==null:return
	if not enabled(state,building):
		prop.hide();return
	var snap:=snapshot(state,int(building.faction_id))
	prop.visible=snap.valid and building.is_constructed and not building.is_destroyed and building.damage_stage<3
	prop.set_meta("stock_snapshot",snap)
	var count:int=[0,1,3,6][int(snap.band)]
	var children:=prop.get_node("Contents").get_children()
	for i in children.size():children[i].visible=i<count and prop.visible
