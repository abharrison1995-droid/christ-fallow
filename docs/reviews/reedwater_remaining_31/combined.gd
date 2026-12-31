extends "res://docs/reviews/reedwater_remaining_31/benchmark.gd"
## Matched counts for newly qualified routes and a mixed twenty-route regression.
func visual_trial(_key: String, _enabled: bool) -> void:
	rows = FileAccess.open(out_dir.path_join("frames.csv"), FileAccess.WRITE)
	rows.store_line("route,count,frame,wall_ms,draw_calls,render_primitives")
	for id: String in Routes.ADMITTED:
		for count in [1, 4, 12]:
			await measure([Routes.key(id)], count, Routes.enabled(id))
	var keys: Array = PRIOR.map(func(id): return Routes.key(id))
	for group in Routes.BATCHES.values():
		keys.append_array(group.map(func(id): return Routes.key(id)))
	await measure(keys, 2, Art.LEGACY not in OS.get_cmdline_user_args())
	rows.close()
