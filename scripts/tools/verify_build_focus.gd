extends "res://scripts/tools/verify_campaign_ui.gd"
## Check actual Normal and Large preferences. The campaign UI verifier also covers placement.
const Harness = preload("res://scripts/tools/verify_harness.gd")


func run() -> void:
	if not Harness.isolated_user_data():
		push_error("Use isolated application data.")
		quit(1)
		return
	_game = root.get_node("GameState")
	_data = root.get_node("GameData")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames()
	check(not _data.FAITH_ENABLED and _game.start_new_campaign("Ena", "Build", _data.Lineage.CRAG_BORN), "Faith-off valley start")
	await frames(8)
	var hud: Node = _game.hud_controller
	var resources: Dictionary = _game.factions[0]["resources"]
	var prefs: Node = root.get_node("Preferences")
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 810)]:
		root.size = resolution
		for scale in [1.0, 1.1]:
			prefs.set_value("ui_scale", scale)
			await frames(6)
			print("BUILD ", root.size, " scale ", root.content_scale_factor, " logical ", hud.size)
			check(root.size == resolution and is_equal_approx(root.content_scale_factor, scale), "Display settings applied")
			resources.wood = 8.0
			resources.stone = 4.0
			key(KEY_B)
			await frames(6)
			var view: Node = hud._drawer_views["BUILD"]
			var place: Button = _find_tagged_button(view, "place")
			var shortage: Label = view.find_child("Shortage", true, false)
			var preview: Node = view.find_child("BuildingPreview", true, false)
			check(preview.size.y >= 200 and preview._model != null, "Larger 3D model preview")
			check(place.get_theme_stylebox("normal") is StyleBoxTexture and place.theme_type_variation == &"PrimaryButton",
				"Place uses the Ochre & Bone red ochre button")
			var catalogue: ScrollContainer = view.find_children("*", "ScrollContainer", true, false)[0]
			var last: Control = null
			for item: Control in catalogue.get_child(0).get_children():
				if item.position.y + item.size.y <= catalogue.size.y + 0.5:
					last = item
			check(last is Button and absf(last.position.y + last.size.y - catalogue.size.y) <= 0.5,
				"Building list ends on a whole button (%s)" % (last.text if last is Button else str(last)))
			check(place.disabled and shortage.text == "Short: 2 Stone (4/6)", "Exact stone shortage beside disabled Place")
			var hut := _find_tagged_button(view, "SLEEPING_HUT")
			hut.grab_focus()
			key(KEY_ENTER)
			await frames(3)
			check(view.get_selected_building() == "SLEEPING_HUT" and place.disabled and place.text == "Requires a Campfire",
				"Selecting another building retains its founding lock")
			_find_tagged_button(view, "CAMPFIRE").grab_focus()
			key(KEY_ENTER)
			await frames(3)
			check(view.get_selected_building() == "CAMPFIRE", "Keyboard returns to Campfire")
			resources.wood = 5.0
			_game.resources_changed.emit(0)
			check(shortage.text.contains("3 Wood (5/8)") and shortage.text.contains("2 Stone (4/6)"), "All deficits visible")
			hud._on_raid_alert(1, 0, "Raiders approach the camp")
			hud._update_clock()
			hud._update_tutorial_and_banners()
			await frames(6)
			check(hud._raid_panel.is_visible_in_tree() and hud._resource_values.stone.is_visible_in_tree()
				and not hud._raid_panel.get_global_rect().intersects(hud._drawer_panel.get_global_rect()), "Resources and raid remain clear")
			check(not hud._tutorial_panel.visible and not hud._event_panel.visible and not hud._squad_bar.visible
				and not hud._status_pills_bar.visible and not hud._minimap_panel.visible and not hud._objective_panel.visible, "Other HUD stays hidden")
			print("BUILD panel ", hud._drawer_panel.get_global_rect(), " raid ", hud._raid_panel.get_global_rect(),
				" resources ", hud._top_bar.get_global_rect(), " model ", preview.get_global_rect())
			print("BUILD bounds ", hud._drawer_scroll.get_global_rect(), " Place ", place.get_global_rect(), " shortage ", shortage.get_global_rect())
			check(hud._drawer_scroll.get_global_rect().encloses(place.get_global_rect())
				and not place.get_global_rect().intersects(shortage.get_global_rect()), "Action fits beside shortage")
			resources.wood = 8.0
			resources.stone = 6.0
			_game.resources_changed.emit(0)
			check(not place.disabled and not shortage.visible, "Affordable immediately")
			key(KEY_ESCAPE)
			await frames()
			check(hud._squad_bar.visible and hud._minimap_panel.visible and hud._objective_panel.visible and hud._event_panel.visible
				and hud._tutorial_panel.visible and hud._status_pills_bar.visible and not hud._drawer_panel.visible, "Escape restores HUD")
			click_at(hud._drawer_links["BUILD"].get_global_rect().get_center())
			await frames(4)
			check(hud._active_tab == "BUILD", "Clicking Build opens the drawer")
			press(view, "Place Campfire")
			await frames()
			check(_game.player_controller.is_build_mode and hud._minimap_panel.visible and not hud._drawer_panel.visible, "HUD button to Place restores HUD")
			key(KEY_ESCAPE)
			await frames()
	if not _failed:
		print("BUILD FOCUS PASSED")
	quit(1 if _failed else 0)
