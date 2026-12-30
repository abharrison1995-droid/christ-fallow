extends "res://scripts/tools/verify_boss_mechanics.gd"
var Spawns
const Catalog = preload("res://scripts/core/regional_wildlife_catalog.gd")
var Shot
const IDS := ["earthroot_highlands/corsac_fox","earthroot_highlands/steppe_bison"]
var flag := "--wildlife-contact" in OS.get_cmdline_user_args()
var cam: Camera3D
var hero: CharacterBody3D
var station: Vector3
var trace: FileAccess
var profiles: Dictionary
var nav
var movie := "--film" in OS.get_cmdline_user_args()

func _run() -> void:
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
	cam=Camera3D.new()
	game.world_node.add_child(cam)
	cam.make_current()
	game.hud_controller.hide()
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
	trace.close()
	print("CONTACT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func spawn(key: String, where: Vector3):
	var a=Spawns.spawn_animal(game.world_node,Catalog.get_entry(key).base_type,where,key)
	a._roam_wait=10.0
	return a

func eye(a, h: float) -> void:
	var aim: Vector3=a.global_position+Vector3.UP*h*0.52
	cam.global_position=aim+Vector3(1.82,0.44,-0.56)*h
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
		_check(FileAccess.get_sha256(a._contact.model.scene_file_path)==p.sha256 and a._contact.original.visible==false and a._contact.model.is_visible_in_tree(),"approved visible model")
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
		if movie and i%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out_dir.path_join("%s-%03d.jpg"%[key.get_file(),i/2]),0.94)
	print("SAMPLES ",key," active ",act," hit probes ",hit_count)
	_check(a._hit_zones._skeleton==old and hit_count>0,"Original hit registry")
	a.queue_free()
	await _frames(3)

func sample(a,key: String,stage: String,i: int) -> bool:
	var active: bool=a._contact!=null and a._contact.active
	var sk: Skeleton3D=a._contact.rig if active else a._hit_zones._skeleton
	var player: AnimationPlayer=a._contact.player if active else a._bite_player
	var at: Vector3=a.global_position
	var speed:=Vector2(a.velocity.x,a.velocity.z).length()
	var grade: float=absf(nav.ground(at+a.global_basis.z*0.5).y-nav.ground(at-a.global_basis.z*0.5).y)
	var old: Skeleton3D=a._hit_zones._skeleton
	var diff: Array=[]
	for name in ["Head","Body"]:
		diff.append(old.to_global(old.get_bone_global_pose(old.find_bone(name)).origin).distance_to(sk.to_global(sk.get_bone_global_pose(sk.find_bone(name)).origin)))
	for j in 4:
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
	func _physics_process(_dt: float) -> void:
		stamp=Time.get_ticks_usec()

func bench() -> void:
	var first:=TimerNode.new()
	var last:=TimerNode.new()
	first.process_physics_priority=-5000
	last.process_physics_priority=5000
	root.add_child(first)
	root.add_child(last)
	var log:=FileAccess.open(out_dir.path_join("perf.csv"),FileAccess.WRITE)
	log.store_line("count,frame,ms,cpu_ms,physics_ms,active,queries,draws")
	for count in [1,4,12]:
		var actors: Array=[]
		var origin:=station+Vector3.RIGHT*4
		cam.global_position=origin+Vector3(0,10,17)
		cam.look_at(origin)
		for i in count:
			var a=spawn(IDS[i%2],origin+Vector3((i%4-1.5)*3,0,(i/4-1)*3))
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
			log.store_csv_line(PackedStringArray([count,i,(t1-t)*0.001,0,(last.stamp-first.stamp)*0.001,active,queries,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]))
			t=t1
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
	for key in IDS:
		var a=spawn(key,station)
		var h: float=profiles[key].body_height_ref
		eye(a,h)
		await _frames(15)
		var old_root=a._visual_root
		_place_wild(a,nav.ground(station+Vector3.RIGHT*410))
		await _frames(8)
		_check(a._visual_root==null and a._contact==null,"Unloaded "+key)
		_place_wild(a,nav.ground(station))
		await _frames(16)
		_check(not is_instance_valid(old_root) and a._visual_root!=null and (not flag or a._contact.active),"Remounted "+key)
		var home: Vector3=nav.ground(station+Vector3(11,0,0))
		_place(hero,home)
		var aim: Vector3=a.projectile_hit_center()
		var hp: float=a.hp
		var shot=Shot.spawn(hero,0,aim+Vector3.RIGHT*4,aim,9,35,"ARROW")
		var hit:=false
		var fallback:=true
		var attacked:=false
		var took:=false
		var start_hp: float=hero.hp
		var count:=0
		var clip: String=a._attack_clip
		for i in 224:
			await physics_frame
			eye(a,h)
			if a._hit_flash_timer>0:
				hit=true
				fallback=fallback and (not flag or not a._contact.active)
			if a._bite_player.current_animation==clip:
				attacked=true
				fallback=fallback and (not flag or not a._contact.active)
			if hero.hp<start_hp:took=true
			if a.velocity.length()>a.move_speed*0.8:
				if sample(a,key,"run",i):count+=1
			if movie and i%2==0 and i<132:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(out_dir.path_join("%s-chase-%03d.jpg"%[key.get_file(),i/2]),0.94)
		print("COMBAT ",key," attack=",clip," shot=",hp-a.hp," leader loss=",start_hp-hero.hp," run=",count)
		_check(hit and hp>a.hp and fallback,"Projectile reaction "+key)
		_check(attacked and took and fallback,"Attack contact "+key)
		a.queue_free()
		await _frames(5)
		_place(hero,nav.ground(station+Vector3.BACK*45))
	for i in 2:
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
	_check(ids==result and result.size()>=2,"Stable species")
