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
	check(is_instance_valid(hud._bone_clock) and hud._bone_clock.is_visible_in_tree() and hud._bone_clock.time_text() == "13:00",
		"The bone clock shows the time of day beside the strips")
	check(hud._clock_label.text == "Day %d" % _game.day_count, "The resource strip keeps the date without the time")
	_game.time_of_day = 22.5
	await frames(6)
	check(hud._bone_clock.time_text() == "22:30" and "Night" in hud._bone_clock.tooltip_text, "The bone clock follows the hour into the night")
	await frames(100)
	await _shot("hud-night-clock")
	_game.time_of_day = 19.5
	await frames(100)
	check(hud._bone_clock.phase == "dusk" and "until Night" in hud._bone_clock.tooltip_text, "The bone clock shows the dusk hearth")
	await _shot("hud-dusk-clock")
	_game.time_of_day = 13.0
	await frames(100)
	_check_lower_hud(hud)

	# The vitals slab in a fight: a hit leaves the umber ghost trailing, and under a quarter HP the rim pulses.
	var fighter: Node = _game.get_faction_leader(0)
	var full_hp: float = fighter.hp
	_game.player_controller._chieftain_combat.stamina = 42.0
	fighter.hp = full_hp * 0.55
	hud._update_squad_bar()
	await frames(3)
	check(hud._leader_hp_bar.ghost_value() > hud._leader_hp_bar.value + 1.0 and hud._leader_hp_label.text == "%d / %d" % [ceili(fighter.hp), ceili(fighter.max_hp)],
		"A hit leaves the ghost bar trailing behind the HP fill")
	await _shot("hud-vitals-hit")
	await frames(40)
	check(is_equal_approx(hud._leader_hp_bar.ghost_value(), hud._leader_hp_bar.value), "The ghost bar settles on the new HP")
	fighter.hp = full_hp * 0.16
	_game.player_controller._chieftain_combat.stamina = 12.0
	hud._update_squad_bar()
	await frames(20)
	check(hud._leader_hp_bar.is_critical() and not hud._leader_stamina_bar.is_critical(), "Under a quarter HP the HP bar turns critical")
	await _shot("hud-vitals-low")
	fighter.hp = full_hp
	hud._update_squad_bar()
	await frames(4)
	check(not hud._leader_hp_bar.is_critical(), "Healing clears the critical rim")
	await _capture_a7(hud, fighter)

	hud.toggle_order_strip()
	await frames(6)
	check(hud._warband_panel.is_visible_in_tree() and hud._warband_panel.get_global_rect().end.y <= hud._squad_bar.get_global_rect().position.y
		and not hud._warband_panel.get_global_rect().intersects(hud._vitals_panel.get_global_rect()),
		"The open Warband sits in its own slab above the command slab, clear of the vitals")
	await _shot("hud-order-strip")
	hud.close_order_strip()
	await frames(3)
	check(not hud._warband_panel.visible, "Closing the Warband hides its slab")
	hud.toggle_stockpile_popover()
	await frames(6)
	await _shot("hud-stockpile-popover")
	hud.close_stockpile_popover()
	await frames(3)

	hud.toggle_drawer("COLONY")
	await frames(6)
	check(not hud._vitals_panel.visible and not hud._squad_bar.visible and hud._bone_clock.is_visible_in_tree(),
		"A drawer hides the vitals and command slabs and keeps the clock")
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
	check(not hud._minimap_panel.visible and not hud._squad_bar.visible and not hud._event_panel.visible
		and not hud._vitals_panel.visible,
		"Pause hides the radar, Event Log, vitals and Chieftain panel")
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
	check(hud._minimap_panel.visible and hud._squad_bar.visible and hud._event_panel.visible and hud._vitals_panel.visible,
		"Closing Pause restores the radar, Event Log, vitals and Chieftain panel")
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


## Side job A7's slices: the boss bar on its slab, the roll cooldown tick and the Hunting Bow's draw readout. The
## controller is held still so the cooldown and the pull stay where they were set for the shot.
func _capture_a7(hud: Node, fighter: Node) -> void:
	var pc: Node = _game.player_controller
	pc.set_physics_process(false)
	var refresh: float = hud._ui_refresh_timer
	hud._ui_refresh_timer = -1000.0
	pc._dash_cd = 2.0
	await frames(2)
	pc._dash_cd = 0.9
	pc._bow_drawing = true
	fighter.bow_draw_ratio = 0.62
	hud._boss_bar.present("Bone-Tooth", 2, 0.48, "Spear throw")
	hud._align_upper_hud()
	await frames(4)
	check(hud._roll_tick.share > 0.5 and hud._roll_tick.share < 0.6 and hud._roll_tick.modulate.a == 1.0,
		"The roll tick refills over the cooldown (%.2f)" % hud._roll_tick.share)
	check(hud._bow_tick.share > 0.6 and hud._bow_tick.mark > 0.4 and hud._javelin_label.text == "Drawing · release LMB",
		"The bow's pull replaces the throw hint, with the shortest-draw mark (%s)" % hud._javelin_label.text)
	var bar: Control = hud._boss_bar
	check(bar.visible and bar._title.uppercase and bar._phase.text == "Phase 2 · Spear throw"
		and is_equal_approx(bar._meter.value, 0.48) and bar._meter.get_node("Threshold65") != null
		and bar.get_theme_stylebox("panel") is StyleBoxTexture,
		"The boss bar sits on the limestone slab with its phase, tell and notches")
	var view := Rect2(Vector2.ZERO, hud.size)
	check(view.encloses(bar.get_global_rect()) and not bar.get_global_rect().intersects(hud._top_bar.get_global_rect())
		and not bar.get_global_rect().intersects(hud._objective_panel.get_global_rect()),
		"The boss bar fits on screen clear of the strips and the objective (%s)" % bar.get_global_rect())
	await _shot("a7-boss-roll-bow")
	fighter.bow_draw_ratio = 1.0
	pc._dash_cd = 0.0
	await frames(3)
	check(hud._javelin_label.text == "Full draw · release LMB" and hud._roll_tick.modulate.a == 0.0,
		"Full draw reads as ready and a recovered roll hides its tick")
	await _shot("a7-bow-full-draw")
	pc._bow_drawing = false
	fighter.bow_draw_ratio = -1.0
	bar.hide()
	await frames(3)
	check(hud._bow_tick.modulate.a == 0.0 and (hud._javelin_label.text.contains("Throw Rock") or hud._javelin_label.text.contains("Javelin") or hud._javelin_label.text.contains("Draw bow")),
		"Letting go of the bow gives the throw hint back (%s)" % hud._javelin_label.text)
	hud._ui_refresh_timer = refresh
	pc.set_physics_process(true)
	hud._align_upper_hud()
	await frames(3)


func _shot(name: String) -> void:
	await frames(2)
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_dir.path_join(name + ".png")) == OK:
		_shots += 1
	else:
		check(false, "save " + name)


## The bottom edge: vitals centred, the command slab right, the radar and Event Log left, none touching or clipped.
func _check_lower_hud(hud: Node) -> void:
	var view: Rect2 = hud.get_viewport_rect()
	var vitals: Rect2 = hud._vitals_panel.get_global_rect()
	var command: Rect2 = hud._squad_bar.get_global_rect()
	var radar: Rect2 = hud._minimap_panel.get_global_rect()
	var events: Rect2 = hud._event_panel.get_global_rect()
	check(hud._vitals_panel.is_visible_in_tree() and view.encloses(vitals) and view.encloses(command),
		"The vitals and command slabs fit on screen (%s, %s in %s)" % [vitals, command, view.size])
	check(absf(vitals.get_center().x - view.size.x * 0.5) < 1.0 and vitals.size.y <= 100.0,
		"The vitals slab is centred and slim (%.0f px tall)" % vitals.size.y)
	check(command.position.x - vitals.end.x >= 20.0 and vitals.position.x - radar.end.x >= 20.0 and not vitals.intersects(events),
		"The vitals slab keeps clear of the command slab (%.0f px), the radar (%.0f px) and the Event Log" % [command.position.x - vitals.end.x, vitals.position.x - radar.end.x])
	check(hud._bone_clock.get_global_rect().end.x <= hud._top_bar.get_global_rect().end.x
		and not hud._bone_clock.get_global_rect().intersects(hud._objective_panel.get_global_rect()),
		"The bone clock sits left of the strips, clear of the objective")
	print("LOWER HUD view=%s vitals=%s command=%s radar=%s clock=%s" % [view.size, vitals, command, radar, hud._bone_clock.get_global_rect()])
