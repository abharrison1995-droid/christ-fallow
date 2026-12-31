extends RefCounted
const Capital=preload("res://scripts/tools/capital_layout.gd")
const Regional=preload("res://scripts/tools/regional_capital_layout.gd")
const Placement=preload("res://scripts/core/world_placement.gd")

## A reserve is only a documented future buildable footprint, not a fake building.
static func find_plots(state:Node,city:Dictionary,id:String,centre:Vector3,yaw:float)->Array:
	var result:Array=[]
	var occupied:Array=city.occupied.duplicate(true)
	var nav:RefCounted=state.valley_nav
	var paved:Array=city.paving.cells
	var half:Vector2=city.defence.size if city.has("defence") else Vector2(36,36)
	var candidates:Array[Vector2]=[]
	for radius in [29.0,33.0,37.0,25.0,42.0]:
		for i in 36:candidates.append(Vector2.from_angle(i*TAU/36.0)*float(radius))
	# The coarse radial search can miss narrow viable terraces. Search the
	# actual dry perimeter on a fine lattice as a deterministic fallback.
	var lattice:Array[Vector2]=[]
	for x in range(-int(half.x)+6,int(half.x)-5,2):
		for y in range(-int(half.y)+6,int(half.y)-5,2):
			var loc:=Vector2(x,y)
			if loc.length()>=19.0:lattice.append(loc)
	lattice.sort_custom(func(a,b):return absf(a.length()-30.0)<absf(b.length()-30.0))
	candidates.append_array(lattice)
	var step:float=city.paving.grid_step_m
	var shift:Vector2=city.defence.get("shift",Vector2.ZERO)
	for loc in candidates:
		if absf(loc.x-shift.x)>half.x-6.0 or absf(loc.y-shift.y)>half.y-6.0:continue
		# Reject paving overlaps before the more expensive native terrain fit.
		if paved.any(func(c):return loc.distance_to(Vector2(c[0],c[1]))<3.65+step*.707):continue
		var at:=Capital.find_site(state,centre+Regional.rot(loc,yaw),3.65,occupied,0.0)
		if not at.is_finite() or state.valley_layout.source.region_at(Capital.xy(at))!=id:continue
		var local:=Capital.xy(at-centre).rotated(-yaw)
		var connected:=false
		for c in paved:
			var xy:=Vector2(c[0],c[1])
			if local.distance_to(xy)>12.0:continue
			var path:Vector3=nav.ground(centre+Regional.rot(xy,yaw))
			if nav.can_traverse(at,path):connected=true;break
		if not connected:continue
		result.append({"position":str(at),"local":[local.x,local.y],"radius_m":3.65,"native_access":true})
		occupied.append({"pos":at,"radius":3.65})
		if result.size()>=3:return result
	return result
