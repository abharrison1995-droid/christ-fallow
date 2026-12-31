extends "res://docs/reviews/splitstone_visual_activation_31/benchmark.gd"
## Matched counts for newly qualified routes and a mixed twenty-route regression.
func visual_trial(key: String, _enabled: bool) -> void:
	if key != Routes.key(Routes.ids()[0]): return
	rows = FileAccess.open(out_dir.path_join("frames.csv"), FileAccess.WRITE)
	rows.store_line("route,count,frame,wall_ms,draw_calls,render_primitives")
	if "--combined-only" not in OS.get_cmdline_user_args():
		for id: String in Routes.ADMITTED:
			for count in [1, 4, 12]:
				await measure([Routes.key(id)], count, Routes.enabled(id))
	var keys: Array = []
	for group in Routes.BATCHES.values():
		keys.append_array(group.map(func(id): return Routes.key(id)))
	await measure(keys, 2, Art.LEGACY not in OS.get_cmdline_user_args())
	rows.close()
