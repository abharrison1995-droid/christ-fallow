extends "res://scripts/tools/verify_boss_mechanics.gd"
const Solids = preload("res://scripts/systems/solid_props.gd")
const Motion = preload("res://scripts/core/overhaul_ground_motion.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
var Spawns
const Catalog = preload("res://scripts/core/regional_wildlife_catalog.gd")
var Shot
var IDS: Array[String] = []
var flag := false
var batch := "01"
var cam: Camera3D
var hero: CharacterBody3D
var station: Vector3
var trace: FileAccess
var profiles: Dictionary
var nav
var surface_log: FileAccess
var movie := "--film" in OS.get_cmdline_user_args()

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--batch="):batch=arg.trim_prefix("--batch=")
	var specs: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/reviews/wildlife_motion_rollout/batch_specs.json"))
	if not specs.has(batch):
		quit(1)
		return
	flag=specs[batch].flag in OS.get_cmdline_user_args()
	var held: Dictionary=specs[batch].get("held_species",{})
	for key in specs[batch].species:
		if flag and held.has(key) and not held[key] in OS.get_cmdline_user_args():continue
		IDS.append(key)
	Spawns=load("res://scripts/systems/world_spawners.gd")
	Shot=load("res://scripts/entities/projectile_3d.gd")
	if not Harness.isolated_user_data() or FileAccess.file_exists("user://christ_fallow_save.json"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="): out_dir=arg.trim_prefix("--out-dir=")
	game=root.get_node("GameState")
	prefs=root.get_node("Preferences")
	game._placement_seed_rng.seed=3719
	seed(3719)
	title=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if not await _new_game("Awaken in the Valley"):
		quit(1)
		return
	nav=game.get_overhaul_navigation()
	hero=game.get_faction_leader(0)
	station=_open_ground(hero.global_position)
	print("SEED ",game.campaign_seed," center ",station," pilot ",flag)
	profiles=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/wildlife_contact_profiles.json"))
	var gate=load("res://scripts/entities/wildlife_contact.gd")
	for key in held:
		_check(gate.enabled({"regional_species":key,"animal_type":Catalog.get_entry(key).base_type})==(held[key] in OS.get_cmdline_user_args()),"Held species requires separate diagnostic flag "+key)
	for key in IDS:
		_check(gate.enabled({"regional_species":key,"animal_type":Catalog.get_entry(key).base_type})==flag,"Batch flag and type "+key)
	for other in specs:
		if other==batch:continue
		for key in specs[other].species:
			_check(not gate.enabled({"regional_species":key,"animal_type":Catalog.get_entry(key).base_type}),"No other batch activation "+key)
	_check(not gate.enabled({"regional_species":"earthroot_highlands/corsac_fox","animal_type":"WOLF"}) and not gate.enabled({"regional_species":"earthroot_highlands/steppe_bison","animal_type":"BOAR"}) and not gate.enabled({"regional_species":"earthroot_highlands/european_mouflon","animal_type":"DEER"}),"No cross-pilot activation")
	cam=Camera3D.new()
	game.world_node.add_child(cam)
	cam.make_current()
	game.hud_controller.hide()
	surface_log=FileAccess.open(out_dir.path_join("skin.csv"),FileAccess.WRITE)
	surface_log.store_line("species,stage,tick,active,vertices,min_gap")
	trace=FileAccess.open(out_dir.path_join("trace.csv"),FileAccess.WRITE)
	trace.store_line("species,stage,tick,x,y,z,speed,clip,active,leg,stance,sx,sy,sz,gap,anchor,clamp,grade,queries,head_delta,body_delta,floor,dy,vy")
	if "--bench" in OS.get_cmdline_user_args():
		await bench()
	else:
		if "--extra" in OS.get_cmdline_user_args():
			await extra()
		for key in IDS:
			if "--extra" in OS.get_cmdline_user_args():break
			await trial(key)
	surface_log.close()
	trace.close()
	print("CONTACT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func spawn(key: String, where: Vector3):
	var a=Spawns.spawn_animal(game.world_node,Catalog.get_entry(key).base_type,where,key)
	a._roam_wait=10.0
	# Controlled trial only; prevent incidental hero proximity from changing path.
	a._spook_scan_cd=60.0
	# Controlled neutral route/contact staging; dedicated chase tests set a real target.
	a._prey_scan_cd=60.0
	return a

func eye(a, h: float) -> void:
	var aim: Vector3=a.global_position+Vector3.UP*h*0.52
	var framing:float=profiles.get(a.regional_species,{}).get("review_camera_extent",h)
	cam.global_position=aim+Vector3(1.82,0.44,-0.56)*framing
	cam.look_at(aim)
	cam.make_current()

func trial(key: String) -> void:
	var p: Dictionary=profiles[key]
	var h: float=p.body_height_ref
	var a=spawn(key,station)
	var start: Vector3=a.global_position
	eye(a,h)
	await _frames(12)
	print("ACTOR ",key," ",a.animal_type," scale ",a.scale," speed ",a.move_speed," attack ",a._attack_clip," original ",a._animal_pivot.get_child(0).scene_file_path," grounded ",a.is_on_floor()," delta ",a.global_position.y-nav.ground(a.global_position).y)
	_check(a._animal_pivot.get_child(0).scene_file_path==Catalog.glb_path_for(key),"original")
	_check(flag==(a._contact!=null),"opt in")
	var old=a._hit_zones._skeleton
	if flag:
		if not _check(a._contact!=null and a._contact.active,"active"):return
		print("MODEL ",a._contact.model.scene_file_path," scale ",a._contact.rig.global_basis.get_scale()," binds ",a._contact.rig.get_bone_count())
		_check(FileAccess.get_sha256(a._contact.model.scene_file_path)==p.sha256 and a._contact.skins.all(func(m): return not m.visible) and a._contact.model.is_visible_in_tree(),"approved visible model")
	var hit_count:=0
	var act:=0
	for i in 360:
		if i==30: a._roam_target=start+Vector3.FORWARD*7
		if i==156:a._roam_target=start+Vector3.RIGHT*5+Vector3.FORWARD*5
		if i==224:a._roam_target=a.global_position
		if i==295:a._roam_target=start
		await physics_frame
		eye(a,h)
		var stage: String="idle" if i<30 else ("roam" if i<156 else ("turn" if i<224 else ("stop" if i<295 else "return")))
		if sample(a,key,stage,i):act+=1
		if i%5==0 and a._contact!=null and a._contact.active:
			for zone in ["Head","Body","Legs_FL","Legs_FR","Legs_HL","Legs_HR"]:
				var markers: Array=a._contact.model.find_children("HitZone_"+zone+"*","MeshInstance3D",true,false)
				if markers.is_empty():continue
				var marker: MeshInstance3D=markers[0]
				if marker==null:continue
				var pos: Vector3=marker.to_global(marker.get_aabb().get_center())
				var side: Vector3=a.global_basis.x*3
				var probe: Dictionary=a.projectile_contact(pos+side,pos-side)
				print("PROBE ",key.get_file()," ",stage," ",zone," ",probe.get("zone",-1))
		if i%30==0:
			var at: Vector3=a.projectile_head_center()
			var axis: Vector3=a.global_basis.x*2
			var hit: Dictionary=a.projectile_contact(at+axis,at-axis)
			if not hit.is_empty():hit_count+=1
		await RenderingServer.frame_post_draw
		if movie or i in [20,102,190,280]:
			root.get_texture().get_image().save_jpg(out_dir.path_join("%s-%03d.jpg"%[key.get_file(),i]),0.94)
	print("SAMPLES ",key," active ",act," hit probes ",hit_count)
	_check(a._hit_zones._skeleton==old and hit_count>0,"Original hit registry")
	a.queue_free()
	await _frames(3)

func sample(a,key: String,stage: String,i: int) -> bool:
	var active: bool=a._contact!=null and a._contact.active
	var sk: Skeleton3D=a._contact.rig if active else a._hit_zones._skeleton
	var player: AnimationPlayer=a._contact.player if active else a._bite_player
	if i % 10 == 0:
		# Sample the full deformed skin separately from sole markers and timing runs.
		var low := INF
		var count := 0
		for mesh: MeshInstance3D in sk.find_children("*","MeshInstance3D",true,false):
			if mesh.skin == null or not mesh.is_visible_in_tree(): continue
			var posed := mesh.bake_mesh_from_current_skeleton_pose()
			for surface in posed.get_surface_count():
				var vertices: PackedVector3Array = posed.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for vertex in vertices:
					var world := mesh.to_global(vertex)
					low = minf(low, world.y - nav.ground(world).y)
				count += vertices.size()
		surface_log.store_csv_line(PackedStringArray([key.get_file(),stage,i,int(active),count,low]))
	var at: Vector3=a.global_position
	var speed:=Vector2(a.velocity.x,a.velocity.z).length()
	var grade: float=absf(nav.ground(at+a.global_basis.z*0.5).y-nav.ground(at-a.global_basis.z*0.5).y)
	var old: Skeleton3D=a._hit_zones._skeleton
	var diff: Array=[]
	for name in ["Head","Body"]:
		diff.append(old.to_global(old.get_bone_global_pose(old.find_bone(name)).origin).distance_to(sk.to_global(sk.get_bone_global_pose(sk.find_bone(name)).origin)))
	for j in profiles[key].legs.size():
		var spec: Dictionary=profiles[key].legs[j]
		var xyz: Array=spec.sole_local
		var bone:=sk.find_bone(spec.foot)
		if bone<0:continue
		var sole:=sk.to_global(sk.get_bone_global_pose(bone)*Vector3(xyz[0],xyz[1],xyz[2]))
		var leg: Dictionary=a._contact.legs[j] if active else {}
		trace.store_csv_line(PackedStringArray([key.get_file(),stage,i,at.x,at.y,at.z,speed,player.current_animation,int(active),j,int(leg.get("stance",false)),sole.x,sole.y,sole.z,sole.y-nav.ground(sole).y,sole.distance_to(leg.get("target",sole)),leg.get("reach",0),grade,a._contact.queries if active else 0,diff[0],diff[1],int(a.is_on_floor()),at.y-nav.ground(at).y,a.velocity.y]))
	return active

class TimerNode extends Node:
	var stamp: int
	var idle_stamp: int
	func _process(_dt: float) -> void:
		idle_stamp=Time.get_ticks_usec()
	func _physics_process(_dt: float) -> void:
		stamp=Time.get_ticks_usec()

func bench() -> void:
	var first:=TimerNode.new()
	var last:=TimerNode.new()
	first.process_priority=-5000
	last.process_priority=5000
	first.process_physics_priority=-5000
	last.process_physics_priority=5000
	root.add_child(first)
	root.add_child(last)
	var log:=FileAccess.open(out_dir.path_join("perf.csv"),FileAccess.WRITE)
	log.store_line("count,frame,ms,cpu_ms,physics_ms,active,queries,draws,species,x,z")
	for key in IDS:
		for count in [1,4,12]:
			var actors: Array=[]
			var origin:=station+Vector3.RIGHT*4
			cam.global_position=origin+Vector3(0,8,14)
			cam.look_at(origin)
			for i in count:
				var a=spawn(key,origin+Vector3((i%4-1.5)*3,0,(i/4-1)*3))
				a._roam_target=a.global_position+Vector3.LEFT*12
				actors.append(a)
			await _frames(50)
			var t:=Time.get_ticks_usec()
			for i in 240:
				await process_frame
				var t1:=Time.get_ticks_usec()
				var active:=0
				var queries:=0
				for a in actors:
					if i==100:a._roam_target=a.home_pos+Vector3.RIGHT*5
					if a._contact!=null and a._contact.active:
						active+=1
						queries+=a._contact.queries
				log.store_csv_line(PackedStringArray([count,i,(t1-t)*0.001,(last.idle_stamp-first.idle_stamp)*0.001,(last.stamp-first.stamp)*0.001,active,queries,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),key.get_file(),actors[0].global_position.x,actors[0].global_position.z]))
				t=t1
			print("BENCH ",key," count ",count," end ",actors[0].global_position)
			_check(actors.all(func(a): return a._contact != null and a._contact.active if flag else a._contact == null), "Benchmark models "+key+" x"+str(count))
			log.flush()
			for a in actors:
				a.queue_free()
			await _frames(5)
	log.close()

func extra() -> void:
	var best:=0.0
	var lane:=station
	for x in range(-120,121,4):
		for z in range(-120,121,4):
			var p: Vector3=nav.ground(station+Vector3(x,0,z))
			var end: Vector3=nav.ground(p+Vector3.FORWARD*9)
			var rise: float=(end.y-p.y)/9.0
			if rise>best and rise<0.39 and nav.can_traverse(p,end) and game.world_node.footprint_obstruction(p,1.5).is_empty():
				best=rise
				lane=p
	print("LANE ",lane," grade ",best)
	for key in IDS:
		var a=spawn(key,lane)
		eye(a,profiles[key].body_height_ref)
		await _frames(35)
		a._roam_target=lane+Vector3.FORWARD*9
		for i in 166:
			await physics_frame
			eye(a,profiles[key].body_height_ref)
			sample(a,key,"slope",i)
		print("SLOPE ",key," from ",lane," to ",a.global_position)
		a.queue_free()
		await _frames(3)
	await obstacles()
	_place(hero,nav.ground(station+Vector3.BACK*45))
	for i in IDS.size():
		var a=spawn(IDS[i],station+Vector3.RIGHT*i*5)
		eye(a,1.3)
	await _frames(10)
	var ids: Array=[]
	for a in game.wildlife_container.get_children():
		if a.regional_species in IDS:ids.append(a.regional_species)
	ids.sort()
	_check(game.save_game(),"Real campaign save")
	_check(game.load_game(),"Real campaign load")
	await _frames(20)
	var result: Array=[]
	for a in game.wildlife_container.get_children():
		if a.regional_species in IDS:result.append(a.regional_species)
	result.sort()
	print("RESTORE ",ids," -> ",result)
	_check(ids==result and result.size()>=IDS.size(),"Stable species")

# Stage one real stone footprint and use an existing authored cliff boundary.
func obstacles() -> void:
	var rock := Solids.node_body("STONE")
	game.world_node.add_child(rock)
	rock.global_position = nav.ground(station + Vector3.RIGHT*6)
	Solids.add_node_obstacle(rock)
	var record := Solids.record_from_body(rock)
	var edge := cliff_lane()
	_check(not edge.is_empty(), "Authored cliff lane")
	for key in IDS:
		var a = spawn(key,rock.global_position + Vector3.BACK*4)
		var h: float = profiles[key].body_height_ref
		eye(a,h)
		await _frames(15)
		a.set_rider(1)
		_check(not flag or not a._contact.active, "Rider suppresses overlay "+key)
		a.set_rider(0)
		_place_wild(a,a.global_position + Vector3.UP*1.2)
		await _frames(3)
		_check(not a.is_on_floor() and (not flag or not a._contact.active), "Airborne "+key)
		await _frames(30)
		_check(a.is_on_floor() and (not flag or a._contact.active), "Replant "+key)
		var home: Vector3 = a.global_position
		_place_wild(a,nav.ground(home+Vector3.LEFT*3))
		await _frames(6)
		if flag and "--long-body-teleport-proof" in OS.get_cmdline_user_args():
			# The original height bound cannot contain the Chuckwalla's natural stance radius.
			# Recheck each actual target against its own transformed rest sole / IK reach,
			# and verify that it is not still anchored near the previous root.
			var replanted:bool=a._contact.active
			for leg in a._contact.legs:
				var ideal:Vector3=nav.ground(a._contact.model.to_global(leg.rest))
				var err:float=Vector3(leg.target).distance_to(ideal)
				var old_distance:float=Vector3(leg.target).distance_to(home)
				print("TELEPORT_PROOF ",key," root_radius=",leg.target.distance_to(a.global_position)," height=",h," ideal_error=",err," leg_length=",leg.length," old_distance=",old_distance)
				replanted=replanted and err<maxf(.02,leg.length*.65) and old_distance>1.5
			_check(replanted,"Anatomical near teleport "+key)
		else:
			_check(not flag or (a._contact.active and a._contact.legs.all(func(leg): return leg.target.distance_to(a.global_position)<h)), "Near teleport "+key)
		_place_wild(a,home)
		await _frames(6)
		a._roam_target = rock.global_position + Vector3.FORWARD*5
		var closest := INF
		for i in 175:
			await physics_frame
			eye(a,h)
			sample(a,key,"stone",i)
			var at: Vector3 = a.global_position
			closest = minf(closest,Solids.footprint_distance(record,0,Vector2(at.x,at.z)))
		print("STONE ",key," min ",closest," radius ",Motion.solid_radius(a)," end ",a.global_position)
		_check(closest >= Motion.solid_radius(a)-0.005 and closest < 2.0, "Stone clearance "+key)
		a.queue_free()
		await _frames(3)
		if edge.is_empty(): continue
		var origin: Vector3 = hero.global_position
		var outside: Vector3 = (edge[0]-edge[1])*Vector3(1,0,1)
		_place(hero,nav.ground(edge[0]+outside.normalized()*22))
		await _frames(15)
		a = spawn(key,edge[0])
		eye(a,h)
		await _frames(24)
		a._roam_target = edge[1]
		var crossed := false
		var duty := 0
		for i in 135:
			await physics_frame
			eye(a,h)
			if sample(a,key,"cliff",i): duty += 1
			crossed = crossed or (nav.contact_flags(a.global_position) & Terrain.CLIFF) != 0
		var remaining: Vector3 = (a.global_position-edge[1])*Vector3(1,0,1)
		print("CLIFF ",key," ",edge," end ",a.global_position," active ",duty)
		_check(not crossed and remaining.length() < 3.5 and (not flag or duty >= 12), "Cliff refusal "+key)
		a.queue_free()
		_place(hero,origin)
		await _frames(3)


func cliff_lane() -> Array:
	for barrier in game.valley_layout.source.barriers:
		if barrier.kind in ["river","lake","lava"]: continue
		var line: PackedVector2Array = barrier.get("line",barrier.get("outline",PackedVector2Array()))
		for i in range(1,line.size()):
			var axis := (line[i]-line[i-1]).normalized().orthogonal()
			for step in range(1,100):
				var mid := line[i-1].lerp(line[i],step*0.01)
				for signum in [-1,1]:
					var dir: Vector3 = Vector3(axis.x,0,axis.y)*signum
					var boundary := Vector3(mid.x,0,mid.y)+dir*float(barrier.get("half_width_m",0))
					var start: Vector3 = nav.ground(boundary+dir*4)
					var goal: Vector3 = nav.ground(boundary-dir*3)
					if (nav.contact_flags(goal) & Terrain.CLIFF) == 0 or nav.contact_flags(start)!=0:
						continue
					# Only the approach must be walkable. The goal lies inside the cliff.
					var lip: Vector3 = nav.ground(boundary+dir*0.05)
					if absf(lip.y-start.y) >= 1.2: continue
					# Reject transverse slides as well as steep longitudinal approaches.
					var safe := true
					for j in 5:
						var at := boundary+dir*j
						var dx: float = nav.ground(at+Vector3.RIGHT).y-nav.ground(at+Vector3.LEFT).y
						var dz: float = nav.ground(at+Vector3.BACK).y-nav.ground(at+Vector3.FORWARD).y
						if Vector2(dx,dz).length() > 0.65:
							safe = false
							break
					if safe and game.world_node.footprint_obstruction(start,4.5).is_empty():
						print("LANE ",barrier.id," lip ",lip)
						return [start,goal]
	return []

# Diagnostic only. A marker ray is a prediction, the projectile must travel.
# Keep the complete miss count in the report independently of the harness exit.
