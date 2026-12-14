extends "res://scripts/tools/verify_campaign_ui.gd"
## Job 36 Build-menu review: the drawer in the v2 mockup's state (Campfire chosen, 8 Wood and 4 Stone so Place shows
## "Short: 2 Stone (4/6)", an urgent raid strip above), saved as one PNG per --size and --scale. Scratch output only.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 `
##   -Script res://scripts/tools/capture_build_menu.gd -CaseArgs @('--out-dir=<abs dir>', '--size=1920x1080', '--scale=1.0')
const Harness = preload("res://scripts/tools/verify_harness.gd")


func run() -> void:
	var out_dir := ""
	var sizes: Array[Vector2i] = []
	var scales: Array[float] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			sizes.append(Vector2i(int(parts[0]), int(parts[1])))
		elif arg.begins_with("--scale="):
			scales.append(float(arg.trim_prefix("--scale=")))
	if sizes.is_empty():
		sizes.append(Vector2i(1920, 1080))
	if scales.is_empty():
		scales.append(1.0)
	if not Harness.isolated_user_data() or not out_dir.is_absolute_path() or DirAccess.make_dir_recursive_absolute(out_dir) != OK:
		push_error("FAIL Use isolated application data and a writable --out-dir")
		quit(1)
		return
	_game = root.get_node("GameState")
	_data = root.get_node("GameData")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames()
	check(_game.start_new_campaign("Ena", "Build", _data.Lineage.CRAG_BORN), "Valley start")
	await frames(30)
	var hud: Node = _game.hud_controller
	var prefs: Node = root.get_node("Preferences")
	var resources: Dictionary = _game.factions[0]["resources"]
	var shots := 0
	for size in sizes:
		for scale in scales:
			root.size = size
			prefs.set_value("ui_scale", scale)
			resources.wood = 8.0
			resources.stone = 4.0
			_game.time_of_day = 13.0
			await frames(8)
			key(KEY_B)
			await frames(6)
			hud._on_raid_alert(1, 0, "Raiders approach the camp")
			hud._update_clock()
			hud._update_tutorial_and_banners()
			await frames(30)
			var view: Node = hud._drawer_views["BUILD"]
			var preview: Control = view.find_child("BuildingPreview", true, false)
			var shortage: Label = view.find_child("Shortage", true, false)
			var place: Button = _find_tagged_button(view, "place")
			check(hud._raid_panel.is_visible_in_tree() and preview.is_visible_in_tree() and preview._model != null,
				"Raid strip and 3D preview both showing")
			check(not hud._raid_panel.get_global_rect().intersects(hud._drawer_panel.get_global_rect()), "Raid strip clears the panel")
			check(shortage.text == "Short: 2 Stone (4/6)" and place.disabled, "Exact shortage beside Place")
			var panel_rect: Rect2 = hud._drawer_panel.get_global_rect()
			var visible_rect := Rect2(Vector2.ZERO, hud.size)
			check(visible_rect.encloses(panel_rect), "Panel inside the screen")
			for control: Control in view.find_children("*", "Control", true, false):
				if control.is_visible_in_tree() and (control is Label or control is Button) and control.size.x > 0.0:
					var rect := control.get_global_rect()
					var scroller := control.get_parent()
					while scroller != null and not scroller is ScrollContainer:
						scroller = scroller.get_parent()
					# Rows scrolled out of a list are clipped by design; only what the list shows must fit.
					if scroller != null and scroller != hud._drawer_scroll and not (scroller as Control).get_global_rect().intersects(rect):
						continue
					if not hud._drawer_panel.get_global_rect().grow(1.0).encloses(rect):
						check(false, "%s stays inside the panel (%s)" % [control.name, rect])
			print("BUILD CAPTURE %s scale %.2f panel %s raid %s preview %s place %s" % [size, scale, panel_rect,
				hud._raid_panel.get_global_rect(), preview.get_global_rect(), place.get_global_rect()])
			if OS.get_cmdline_user_args().has("--layout"):
				for node: Control in [hud._drawer_scroll, view, view.get_child(0), view.get_child(0).get_child(0), view.get_child(0).get_child(2), hud._drawer_title.get_parent().get_parent()]:
					print("LAYOUT %s %s min %s" % [node.get_class(), node.get_global_rect(), node.get_combined_minimum_size()])
				for node: Control in view.get_child(0).get_child(2).get_children():
					print("LAYOUT detail %s %s min %s" % [node.get_class(), node.size, node.get_combined_minimum_size()])
			await RenderingServer.frame_post_draw
			var name := "build-%dx%d-%s" % [size.x, size.y, str(scale).replace(".", "_")]
			if root.get_texture().get_image().save_png(out_dir.path_join(name + ".png")) == OK:
				shots += 1
			key(KEY_ESCAPE)
			await frames(4)
			check(not hud._drawer_panel.visible and hud._minimap_panel.visible and hud._squad_bar.visible, "Escape restores HUD")
			# The world HUD with the urgent raid strip: both top-right strips on screen, the date without the time,
			# and the raid strip clear of the strips, the objective and the guide.
			hud._on_raid_alert(1, 0, "Raiders approach the camp")
			await frames(20)
			var strips: Rect2 = hud._top_bar.get_global_rect()
			var raid_rect: Rect2 = hud._raid_panel.get_global_rect()
			check(Rect2(Vector2.ZERO, hud.size).encloses(strips) and hud._resource_values.stone.is_visible_in_tree()
				and hud._weather_pill_btn.is_visible_in_tree() and hud._pause_btn.is_visible_in_tree(), "Both strips on screen")
			check(hud._clock_label.text == "Day %d" % _game.day_count, "Status strip shows the date, not the time")
			var objective_rect: Rect2 = hud._objective_panel.get_global_rect()
			check(absf(objective_rect.position.y - strips.position.y) < 1.0 and objective_rect.end.x < strips.position.x
				and hud._tutorial_panel.get_global_rect().position.y - objective_rect.end.y <= 6.0,
				"Objective strip sits level with the top-right strips and the guide tucks under it")
			# The lower HUD: radar, Event Log and command panel on screen, each clear of the others.
			var lower: Array[Control] = [hud._minimap_panel, hud._event_panel, hud._squad_bar]
			for panel: Control in lower:
				check(Rect2(Vector2.ZERO, hud.size).encloses(panel.get_global_rect()), "%s on screen" % panel.name)
			check(not hud._event_panel.get_global_rect().intersects(hud._minimap_panel.get_global_rect())
				and not hud._squad_bar.get_global_rect().intersects(hud._minimap_panel.get_global_rect()), "Lower HUD panels stay apart")
			check(hud.get_radar_widget() != null and hud.get_radar_widget().is_visible_in_tree(), "Radar map sits inside the bone ring")
			for other: Control in [hud._top_bar, hud._objective_panel, hud._tutorial_panel]:
				if other.is_visible_in_tree():
					check(not raid_rect.intersects(other.get_global_rect()), "Raid strip clears %s" % other.name)
			print("HUD CAPTURE %s scale %.2f strips %s raid %s" % [size, scale, strips, raid_rect])
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out_dir.path_join("hud-%dx%d-%s.png" % [size.x, size.y, str(scale).replace(".", "_")])) == OK:
				shots += 1
			if size == sizes[0] and scale == scales[0]:
				_game.time_of_day = 23.0
				hud._update_clock()
				await frames(30)
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(out_dir.path_join("hud-night.png")) == OK:
					shots += 1
				hud._toggle_event_log()
				await frames(10)
				await RenderingServer.frame_post_draw
				check(hud._event_expanded and Rect2(Vector2.ZERO, hud.size).encloses(hud._event_panel.get_global_rect())
					and not hud._event_panel.get_global_rect().intersects(hud._minimap_panel.get_global_rect()),
					"Open Event Log fits above the radar")
				if root.get_texture().get_image().save_png(out_dir.path_join("hud-log-open.png")) == OK:
					shots += 1
				hud._toggle_event_log()
				await frames(5)
				# Nameplates and keycaps up close: stand the Chieftain beside the nearest wanderer.
				var leader: Node3D = _game.get_faction_leader(0) as Node3D
				var wanderer: Node3D = null
				for u: Node in _game.units_container.get_children():
					if u is Node3D and int(u.get("faction_id")) == -1 and (wanderer == null
							or leader.global_position.distance_to((u as Node3D).global_position) < leader.global_position.distance_to(wanderer.global_position)):
						wanderer = u as Node3D
				if wanderer != null:
					leader.global_position = wanderer.global_position + Vector3(2.6, 0.0, 1.2)
					_game.spatial_index.update_unit(leader)
					await frames(20)
					await RenderingServer.frame_post_draw
					check(not hud._world_prompts.get_active_keycap().is_empty(), "A lit keycap shows beside the wanderer")
					if root.get_texture().get_image().save_png(out_dir.path_join("hud-keycaps.png")) == OK:
						shots += 1
			hud._raid_panel.hide()
	if not _failed:
		print("BUILD MENU CAPTURE COMPLETE (%d shots)" % shots)
	quit(1 if _failed else 0)
