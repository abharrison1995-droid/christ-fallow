extends "res://scripts/tools/verify_campaign_ui.gd"
## Job 36 artist brief: every in-game menu and drawer the campaign UI verifier does not already capture, at
## 1920x1080 and UI scale 1.0 (or --size=WxH and --ui-scale=S), saved to --out-dir. Scratch output only.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 `
##   -Script res://scripts/tools/capture_ui_inventory.gd -CaseArgs @('--out-dir=<abs dir>')
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")

var _dir := ""
var _size := Vector2i(1920, 1080)
var _scale := 1.0
var _shots := 0


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_dir = arg.trim_prefix("--out-dir=")
		elif arg.begins_with("--size="):
			var wh := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(wh[0]), int(wh[1]))
		elif arg.begins_with("--ui-scale="):
			_scale = float(arg.trim_prefix("--ui-scale="))
	if not Harness.isolated_user_data() or not _dir.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_dir) != OK:
		push_error("FAIL Use isolated application data and a writable --out-dir")
		quit(1)
		return
	_game = root.get_node("GameState")
	_data = root.get_node("GameData")
	root.size = _size
	root.get_node("Preferences").set_value("ui_scale", _scale)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames()
	check(_game.start_new_campaign("Ena", "Inventory", _data.Lineage.CRAG_BORN), "Valley start")
	await frames(30)
	var hud: Node = _game.hud_controller
	var resources: Dictionary = _game.factions[0]["resources"]
	for key_name in resources:
		resources[key_name] = 40.0
	_game.time_of_day = 13.0
	await frames(10)
	await _shot("hud-in-game")

	hud.toggle_order_strip()
	await frames(6)
	await _shot("hud-order-strip")
	hud.close_order_strip()
	hud.toggle_stockpile_popover()
	await frames(6)
	await _shot("hud-stockpile-popover")
	hud.close_stockpile_popover()
	await frames(3)

	hud.toggle_drawer("COLONY")
	await frames(6)
	var colony: Node = hud._drawer_views["COLONY"]
	for section in ["Roster", "Households", "Workforce", "Crafting", "Fields & Herds", "Outposts", "Arena", "Chronicle"]:
		colony.select_section(section)
		await frames(6)
		await _shot("colony-" + section.to_lower().replace(" & ", "-").replace(" ", "-"))
	hud.close_drawer()
	for tab in ["PERKS", "DIPLOMACY", "MENU"]:
		hud.toggle_drawer(tab)
		await frames(8)
		await _shot("drawer-" + tab.to_lower())
		hud.close_drawer()
		await frames(3)

	var leader: Node = _game.get_faction_leader(0)
	hud.open_dialogue({"title": "A Stranger at the Fire", "speaker": leader, "name": "Wanderer · Crag-Born",
		"line": "The valley is wide, chieftain. Will your fire take one more?",
		"replies": [{"text": "Join me (10 Food)", "action": func(): pass}, {"text": "Not tonight", "action": func(): pass}]})
	await frames(8)
	await _shot("dialogue")
	hud.close_dialogue()
	await frames(3)

	hud._overlays.open_daily_report()
	await frames(8)
	await _shot("daily-report")
	hud._overlays.close_daily_report()
	await frames(3)

	# The modals (Job 36 batch 2): inspector, Pause, in-campaign Settings, a confirmation, the map, Conquest and results.
	var overlays: Node = hud._overlays
	hud.inspect_unit(leader)
	await frames(8)
	await _shot("unit-inspector")
	hud._inspector_panel.close()
	await frames(3)
	overlays.toggle_pause()
	await frames(8)
	check(not hud._minimap_panel.visible and not hud._squad_bar.visible and not hud._event_panel.visible,
		"Pause hides the radar, Event Log and Chieftain panel")
	await _shot("pause")
	overlays._open_settings()
	await frames(8)
	await _shot("settings")
	overlays._settings.closed.emit()
	await frames(3)
	overlays._confirm_title()
	await frames(8)
	await _shot("confirm-title")
	overlays._close_confirmation()
	await frames(3)
	overlays.toggle_pause()
	await frames(6)
	check(hud._minimap_panel.visible and hud._squad_bar.visible and hud._event_panel.visible,
		"Closing Pause restores the radar, Event Log and Chieftain panel")
	hud.toggle_world_map()
	await frames(10)
	await _shot("world-map")
	hud.toggle_world_map()
	await frames(3)
	overlays._on_conquest_triggered(1)
	await frames(8)
	await _shot("conquest")
	overlays._conquest_panel.hide()
	overlays.uncover_requested.emit()
	await frames(3)
	overlays._show_results("The Valley United", "You united the Valley! (0 conquered/disbanded, 4 allied/vassal tribes)", Look.GOLD)
	await frames(8)
	await _shot("victory")
	overlays._endgame_panel.hide()
	overlays.uncover_requested.emit()
	await frames(6)
	check(hud._minimap_panel.visible and hud._squad_bar.visible, "Closing the results restores the HUD")
	await frames(3)

	if not _failed:
		print("UI INVENTORY CAPTURE COMPLETE (%d shots)" % _shots)
	quit(1 if _failed else 0)


func _shot(name: String) -> void:
	await frames(2)
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_dir.path_join(name + ".png")) == OK:
		_shots += 1
	else:
		check(false, "save " + name)
