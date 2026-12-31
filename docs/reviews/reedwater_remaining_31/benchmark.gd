extends "res://docs/reviews/reedwater_remaining_31/verify.gd"
## Matched camera, seed, spacing and physics for legacy and candidate.
## Wall time includes the Forward+ renderer. Run through the shared runner.

const PRIOR := ["oryctodromeus", "anzu", "parasaurolophus_reedbank", "scelidosaurus", "giant_beaver", "stupendemys"]
var rows: FileAccess

func expected_visual(key: String) -> String:
	var id := key.get_file()
	var enabled := Routes.enabled(id) if id in Routes.HEIGHTS else (id in PRIOR and Art.LEGACY not in OS.get_cmdline_user_args())
	return Art.PILOT[key] if enabled else Catalog.glb_path_for(key)

func visual_trial(key: String, enabled: bool) -> void:
	if rows == null:
		rows = FileAccess.open(out_dir.path_join("frames.csv"), FileAccess.WRITE)
		rows.store_line("route,count,frame,wall_ms,draw_calls,render_primitives")
	for count in [1, 4, 12]:
		await measure([key], count, enabled)
	if key == Routes.key(Routes.ids()[-1]):
		var keys: Array = Routes.ids().map(func(id): return Routes.key(id))
		await measure(keys, 2, enabled)
		rows.close()

func measure(keys: Array, count: int, enabled: bool) -> void:
	var actors: Array = []
	var origin := station
	_place(hero, nav.ground(origin + Vector3.BACK * 18))
	cam.global_position = origin + Vector3(9, 8, 17)
	cam.look_at(origin + Vector3.UP)
	for k in keys.size():
		for i in count:
			var offset := Vector3((i % 4 - 1.5) * 3, 0, (k * 3 + i / 4 - 2) * 3)
			if keys.size() > 1:
				offset = Vector3((k % 5 * 2 + i % 2 - 4.5) * 2.5, 0, (k / 5 * 2 + i / 2 - 3) * 3)
			var at: Vector3 = nav.ground(origin + offset)
			var a = spawn(keys[k], at)
			a._roam_target = nav.ground(at + Vector3.FORWARD * 7)
			actors.append(a)
	await _frames(45)
	for a in actors:
		var key: String = a.regional_species
		_check(a._animal_pivot != null and a._animal_pivot.get_child(0).scene_file_path == expected_visual(key), key + " benchmark visual")
	var label := str(keys[0]) if keys.size() == 1 else "combined"
	var last := Time.get_ticks_usec()
	var times: Array[float] = []
	for frame in 180:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) * 0.001
		last = now
		times.append(ms)
		rows.store_csv_line(PackedStringArray([label, actors.size(), frame, ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]))
	times.sort()
	print("REEDWATER PERF ", label, " n=", actors.size(), " p50_ms=", times[89], " p95_ms=", times[170], " p99_ms=", times[178], " max_ms=", times[179])
	rows.flush()
	for a in actors: a.queue_free()
	await _frames(5)
