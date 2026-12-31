extends "res://docs/reviews/wildlife_motion_rollout/qa/inspect.gd"
## Independent owner-reviewed allowlist, not derived from runtime selection.
const QUALIFIED := [
	"earthroot_highlands/corsac_fox", "earthroot_highlands/steppe_bison",
	"earthroot_highlands/european_mouflon", "earthroot_highlands/wild_yak",
	"splitstone_canyon/desert_bighorn_sheep", "crown_peaks/harrington_goat",
	"crown_peaks/broad_fronted_moose", "earthroot_highlands/plains_zebra",
	"splitstone_canyon/cave_hyena", "splitstone_canyon/golden_jackal",
	"sunbough_forest/amphicyon", "crown_peaks/cave_lion",
	"earthroot_highlands/homotherium", "splitstone_canyon/cougar",
	"sunbough_forest/eurasian_lynx", "splitstone_canyon/arctodus",
	"splitstone_canyon/daeodon", "sunbough_forest/brown_bear",
	"crown_peaks/bootherium", "earthroot_highlands/titanohyrax",
	"earthroot_highlands/toxodon", "sunbough_forest/sivatherium",
	"crown_peaks/edmontosaurus", "earthroot_highlands/ankylosaurus",
	"earthroot_highlands/diplodocus",
	"earthroot_highlands/iguanodon",
	"earthroot_highlands/paraceratherium",
	"earthroot_highlands/styracosaurus",
	"splitstone_canyon/amargasaurus",
	"splitstone_canyon/kentrosaurus",
	"sunbough_forest/american_mastodon",
	"sunbough_forest/brachiosaurus_fernback",
	"sunbough_forest/gigantopithecus",
	"sunbough_forest/stegosaurus_mossplate",
	"crown_peaks/giant_pika",
	"splitstone_canyon/leptictidium",
	"splitstone_canyon/rock_hyrax",
	"sunbough_forest/european_badger",
	"splitstone_canyon/megalania",
	"sunbough_forest/red_squirrel",
	"earthroot_highlands/albertosaurus",
	"earthroot_highlands/pachycephalosaurus",
	"splitstone_canyon/acrocanthosaurus",
	"splitstone_canyon/dilophosaurus",
	"splitstone_canyon/therizinosaurus",
	"sunbough_forest/allosaurus",
]
const HELD := [
	"earthroot_highlands/irish_elk", "earthroot_highlands/saiga",
	"splitstone_canyon/macrauchenia", "sunbough_forest/roe_deer",
	"sunbough_forest/chalicotherium",
	"crown_peaks/himalayan_marmot",
	"earthroot_highlands/european_ground_squirrel",
	"splitstone_canyon/chuckwalla",
	"splitstone_canyon/ringtail",
	"sunbough_forest/mesopithecus",
	"sunbough_forest/pine_marten",
	"crown_peaks/cryolophosaurus",
	"splitstone_canyon/coelophysis",
	"sunbough_forest/heterodontosaurus",
	"sunbough_forest/sinosauropteryx",
	"crown_peaks/alpine_chough",
	"crown_peaks/golden_eagle",
	"earthroot_highlands/common_kestrel",
	"earthroot_highlands/great_bustard",
	"splitstone_canyon/bearded_vulture",
	"splitstone_canyon/canyon_wren",
	"sunbough_forest/microraptor",
	"sunbough_forest/tawny_owl",
	"sunbough_forest/wild_turkey",
]

func _run() -> void:
	flag = "--legacy-wildlife-contact" not in OS.get_cmdline_user_args()
	IDS.assign(QUALIFIED)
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
	profiles=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/wildlife_contact_profiles.json"))
	var gate=load("res://scripts/entities/wildlife_contact.gd")
	for key in QUALIFIED:
		_check(gate.enabled({"regional_species":key,"animal_type":Catalog.get_entry(key).base_type})==flag,"Default exact type "+key)
		_check(not gate.enabled({"regional_species":key,"animal_type":"INVALID"}),"Wrong type rejected "+key)
	for key in HELD:
		_check(not gate.enabled({"regional_species":key,"animal_type":Catalog.get_entry(key).base_type}),"Held remains legacy "+key)
	cam=Camera3D.new()
	game.world_node.add_child(cam)
	cam.make_current()
	game.hud_controller.hide()
	surface_log=FileAccess.open(out_dir.path_join("skin.csv"),FileAccess.WRITE)
	surface_log.store_line("species,stage,tick,active,vertices,min_gap")
	trace=FileAccess.open(out_dir.path_join("trace.csv"),FileAccess.WRITE)
	trace.store_line("species,stage,tick,x,y,z,speed,clip,active,leg,stance,sx,sy,sz,gap,anchor,clamp,grade,queries,head_delta,body_delta,floor,dy,vy")
	if "--mixed-bench" in OS.get_cmdline_user_args():
		await mixed_bench()
	else:
		for key in QUALIFIED:
			await trial(key)
		for key in HELD:
			var actor=spawn(key,station)
			eye(actor,profiles[key].body_height_ref)
			await _frames(16)
			_check(actor._contact==null and actor._animal_pivot.get_child(0).scene_file_path==Catalog.glb_path_for(key),"Actual held actor on original rig "+key)
			actor.queue_free()
			await _frames(3)
	surface_log.close()
	trace.close()
	print("DEFAULT CONTACT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func mixed_bench() -> void:
	var first:=TimerNode.new()
	var last:=TimerNode.new()
	first.process_priority=-5000
	last.process_priority=5000
	first.process_physics_priority=-5000
	last.process_physics_priority=5000
	root.add_child(first)
	root.add_child(last)
	var log:=FileAccess.open(out_dir.path_join("mixed.csv"),FileAccess.WRITE)
	log.store_line("count,frame,ms,cpu_ms,physics_ms,active,queries,draws,root_x_sum,root_z_sum")
	for count in [4,12,20,24,28,32,36,40,43,46]:
		var actors:Array=[]
		var origin:=station+Vector3.RIGHT*4
		cam.global_position=origin+Vector3(0,8,14)
		cam.look_at(origin)
		for i in count:
			var actor=spawn(QUALIFIED[i],origin+Vector3((i%5-2)*3,0,(i/5-1)*3))
			actor._roam_target=actor.global_position+Vector3.LEFT*12
			actors.append(actor)
		await _frames(50)
		_check(actors.all(func(a): return (a._contact != null)==flag),"All mixed selected routes "+str(count))
		var t:=Time.get_ticks_usec()
		var max_active:=0
		for i in 240:
			await process_frame
			var t1:=Time.get_ticks_usec()
			var active:=0
			var queries:=0
			var sx:=0.0
			var sz:=0.0
			for a in actors:
				if i==100:a._roam_target=a.home_pos+Vector3.RIGHT*5
				sx+=a.global_position.x
				sz+=a.global_position.z
				if a._contact!=null and a._contact.active:
					active+=1
					queries+=a._contact.queries
			max_active=maxi(max_active,active)
			log.store_csv_line(PackedStringArray([count,i,(t1-t)*0.001,(last.idle_stamp-first.idle_stamp)*0.001,(last.stamp-first.stamp)*0.001,active,queries,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),sx,sz]))
			t=t1
		_check(max_active>0 and max_active<=12 if flag else max_active==0,"Mixed visual adapter cap "+str(count))
		for a in actors:a.queue_free()
		await _frames(5)
	log.close()
