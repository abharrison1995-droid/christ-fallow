extends "res://scripts/tools/verify_physical_combat.gd"
## Owner-only interactive tour. Reuse the verifier's seeded world, equipment and input.
const NOTES := "res://scratch/combat-playtest/"
const WEAPONS := [
	"UNARMED", "STONE_SPEAR", "GREAT_SPEAR", "DINO_TOOTH_SPEAR", "WOODEN_CLUB", "WAR_CLUB",
	"FLINT_DIRK", "DEEP_SHIV", "OBSIDIAN_CLEAVER", "CRUDE_SPEAR", "ANIMAL_TOOTH_SPEAR",
	"CRUDE_CLUB", "STONE_CLUB", "BARBED_BONE_CLUB", "GLOOM_CLUB", "CRUDE_KNIFE",
	"CRAFTED_FLINT_KNIFE", "BONE_KNIFE", "OBSIDIAN_KNIFE", "CRUDE_CLEAVER", "FLINT_CLEAVER",
	"CRAFTED_FLINT_CLEAVER", "BONE_CLEAVER"]
# Title, starting weapon, prompt, optional setup.
const TRIALS := [
	["Fists", "UNARMED", "Hold LMB or RMB. Place slowly, pull back, then fling. Stop the mouse while held. Step in and repeat."],
	["Spear sweep", "STONE_SPEAR", "Hold RMB. Swing across, stop the mouse and let the arm follow through. Compare a moving step."],
	["Great Spear", "GREAT_SPEAR", "Hold both buttons. Pull back fully, then sweep. Check the rear palm, shoulder and shaft in both views."],
	["Dino Tooth thrust", "DINO_TOOTH_SPEAR", "Hold T and push. Release T into a sweep. Watch the tooth, support hand and actual point of contact.", "thrust"],
	["Light club", "WOODEN_CLUB", "Flick across, reverse and stop. Repeat with both hands. Compare with the next club."],
	["Heavy club", "WAR_CLUB", "Repeat the same flick. Does the extra mass change the lag and carry? Hold after contact to check repeat hits."],
	["Paired knives", "FLINT_DIRK", "Alternate LMB and RMB. Check the left cut across the chest for self-clipping. Try close range in both views."],
	["Short thrust", "DEEP_SHIV", "Hold T. Ease forward, retract and drive fast. Check reach, hit timing and return to free movement.", "thrust"],
	["Cleaver", "OBSIDIAN_CLEAVER", "Compare edge and flat contact, then one hand and two. Watch the wrist and shoulder on release."],
	["First-person timing", "STONE_SPEAR", "Repeat ten sweeps in each view. Note stutter, input delay and early contact. Z changes view.", "fps"],
	["Hollow wall", "DINO_TOOTH_SPEAR", "Turn into the rock. Sweep and release. Repeat with a club. Try Q, E or X during recovery.", "wall"],
	["Grab and kick", "UNARMED", "Hold Q or E to grab. Move, let go, then kick with X. Check that release returns control.", "grab"],
	["Shield duel", "STONE_SPEAR", "A live opponent can fight back. Test guard, parry, feints and a step into your swing.", "duel"],
	["Held javelin", "FLINT_JAVELIN", "Hold middle mouse or Y, draw back and fling. Release in motion. Compare F quick throw.", "range"],
	["Sling", "REINFORCED_SLING", "Hold LMB and circle the mouse. Release at the cue, then early and late. RMB cancels.", "range"],
	["Hunting Bow", "HUNTING_BOW", "Hold LMB to draw. Release to shoot. Compare a partial draw, full draw and RMB cancel.", "range"],
	["Weapon Bench", "UNARMED", "Craft, equip and try a swing. F8 cycles tier lock, shortage and full stock. End refills.", "bench"],
	["Hide Hood", "STONE_SPEAR", "Aim high. Compare a light sweep and a hard blow against all three helmets.", "HIDE_HOOD"],
	["Bone Helm", "STONE_SPEAR", "Try the same shallow swing. Check the tusk silhouette, glance and HP feedback.", "BONE_HELM"],
	["Obsidian Helm", "STONE_SPEAR", "Compare a shallow sweep with direct contact. Check the ridge and glance feedback.", "OBSIDIAN_HELM"],
	["Backward recovery", "WAR_CLUB", "F8 applies a test hit. Watch the heels and hand support, then hit again mid-rise. End resets.", "back"],
	["Forward recovery", "WAR_CLUB", "F8 knocks the fighter face-down. Compare knee support and how soon the fighter can swing.", "front"],
	["Downed opponent", "STONE_SPEAR", "A low-HP opponent. Land a blow, then test the wounded state and follow-up. End replaces the fighter.", "down"],
	["Cave threshold", "STONE_SPEAR", "Use E at Hollow Jaw, walk across the threshold, then return. Check the torch, camera and footing.", "mouth"],
	["Shrine approach", "STONE_SPEAR", "Approach the guardian. Check the opening swipe, hit timing and recovery. Test this last.", "shrine"]]

class TourLayer extends CanvasLayer:
	var event_handler: Callable
	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo:
			if event_handler.call(event):
				get_viewport().set_input_as_handled()

var panel: Control
var trial_menu := OptionButton.new()
var loadout := OptionButton.new()
var empty_lane := CheckButton.new()
var vacant := false
var contacts := Label.new()
var drive := CheckButton.new()
var note := TextEdit.new()
var verdict := OptionButton.new()
var now := Label.new()
var feedback := Label.new()
var trial := 0
var held := "UNARMED"
var foe: CharacterBody3D
var bench: Node3D
var busy := true
var smoke := "--tour-check" in OS.get_cmdline_user_args()
var path := NOTES + ("checks/smoke.txt" if smoke else "Combat-notes.txt")
var saved_mode: Input.MouseMode
var recent_fps := 0
var saved_count := 0
var stock_mode := 0
var save_button: Button
var start_button: Button
var shot := CheckBox.new()
var snapshot: Image
var session := Time.get_datetime_string_from_system().replace(":", "-")

func _run() -> void:
	if not play_k1j or not Harness.isolated_user_data():
		push_error("FAIL Start with tools/play_combat.ps1")
		quit(1)
		return
	await super._run()
	if not is_instance_valid(leader):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	_build_overlay()
	legend.position = Vector2(18, 94)
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color("191510db")
	backing.set_content_margin_all(8)
	backing.set_corner_radius_all(6)
	legend.add_theme_stylebox_override("normal", backing)
	legend.modulate = Color("ffedcb")
	legend.add_theme_font_size_override("font_size", 16)
	legend.add_theme_constant_override("outline_size", 4)
	await _start(0, "UNARMED", true)
	var clock := Timer.new()
	root.add_child(clock)
	clock.timeout.connect(_status)
	clock.start(0.5)
	if smoke:
		await _test()


func _button(row: Control, title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(140, 44)
	row.add_child(b)
	b.pressed.connect(action)
	return b


func _build_overlay() -> void:
	var layer := TourLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.layer = 110
	layer.event_handler = _controls
	root.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color("100e0ad9")
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = shade
	panel.hide()
	var center := CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("241f1b")
	skin.set_corner_radius_all(12)
	skin.set_content_margin_all(28)
	frame.add_theme_stylebox_override("panel", skin)
	center.add_child(frame)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 850
	col.add_theme_constant_override("separation", 12)
	frame.add_child(col)
	now.add_theme_font_size_override("font_size", 24)
	now.modulate = Color("ffd193")
	col.add_child(now)
	contacts.modulate = Color("dfc39d")
	col.add_child(contacts)
	col.add_child(note)
	note.custom_minimum_size.y = 140
	note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	note.placeholder_text = "What did your hand do? What did the body and weapon do? What would you change?"
	var actions := HBoxContainer.new()
	col.add_child(actions)
	for label in ["Observation", "Feels right", "Needs tuning", "Broken"]:
		verdict.add_item(label)
	actions.add_child(verdict)
	shot.text = "Attach screenshot"
	actions.add_child(shot)
	save_button = _button(actions, "Save   Ctrl + Enter", _save)
	_button(actions, "Resume   Home", _toggle)
	feedback.modulate = Color("ffd193")
	col.add_child(feedback)
	col.add_child(HSeparator.new())
	var desc := Label.new()
	desc.text = "Choose a trial. Change the weapon for melee or wall tests. Start resets your position."
	col.add_child(desc)
	var choices := HBoxContainer.new()
	col.add_child(choices)
	for i in TRIALS.size():
		trial_menu.add_item("%02d    %s" % [i + 1, TRIALS[i][0]])
	for id in WEAPONS:
		loadout.add_item(id.capitalize())
	empty_lane.text = "Air only"
	drive.text = "K1j drive"
	drive.button_pressed = true
	for item in [trial_menu, loadout, drive, empty_lane]:
		choices.add_child(item)
	trial_menu.item_selected.connect(_select)
	start_button = _button(choices, "Start trial", _apply)
	var hint := Label.new()
	hint.text = "PgUp / PgDn   cycle      End   reset      Z   view      J   look      F7   drive      F8   recovery hit / stock"
	col.add_child(hint)


func _select(i: int) -> void:
	trial_menu.select(i)
	var idx := WEAPONS.find(TRIALS[i][1])
	empty_lane.visible = _kind(i) in ["", "thrust", "fps"]
	loadout.disabled = idx < 0 or (not empty_lane.visible and _kind(i) != "wall")
	loadout.select(maxi(0, idx))
	loadout.visible = idx >= 0


func _kind(i: int) -> String:
	return TRIALS[i][3] if TRIALS[i].size() == 4 else ""


func _context() -> String:
	return "%02d  %s   /   %s   /   %s   /   %s   /   %d FPS" % [trial + 1, TRIALS[trial][0],
		leader.get_equipped_weapon_id().capitalize(), "K1j" if pc.k1j_enabled else "Legacy",
		"First" if pc.is_first_person else "Third", recent_fps]


func _contacts() -> String:
	var solid: RefCounted = combat.solid
	if solid == null:
		return "No melee contacts"
	return "Melee hits %d     Glances %d     Rock %d     Shield %d     Last %s  %s  %.1f m/s" % [
		solid.hit_count, solid.glance_count, solid.wall_stop_count, solid.shield_stop_count,
		solid.last_band_name, solid.last_part, solid.last_head_speed]


func _status() -> void:
	if busy or paused or not is_instance_valid(leader):
		return
	recent_fps = roundi(Engine.get_frames_per_second())
	legend.visible = _kind(trial) != "bench" or _bench_control("family:Spears") == null
	legend.text = _context() + ("   /   Air" if vacant else "") + "     Home   notes & trials     End   reset\n" + TRIALS[trial][2]
	legend.reset_size()


func _save() -> void:
	var text := note.text.strip_edges()
	if text.is_empty() and verdict.selected == 0 and not shot.button_pressed:
		feedback.text = "Add a note or select a verdict."
		return
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		feedback.text = "Cannot open " + path
		return
	var attachment := ""
	if shot.button_pressed:
		var name := "%s-%s-%03d.png" % ["test" if smoke else "capture", session, saved_count + 1]
		if snapshot == null or snapshot.save_png(path.get_base_dir().path_join(name)) != OK:
			feedback.text = "Could not save screenshot. Untick the box to save text only."
			return
		attachment = "   /   " + name
	file.seek_end()
	file.store_line(Time.get_datetime_string_from_system(false, true) + "   " + now.text + "   /   " + verdict.text)
	file.store_line(contacts.text + attachment)
	file.store_line(text + "\n")
	file.flush()
	if file.get_error() != OK:
		feedback.text = "Write failed. Your note is still here."
		return
	saved_count += 1
	shot.button_pressed = false
	note.clear()
	verdict.select(0)
	feedback.text = "Saved (%d this run) in scratch/combat-playtest/Combat-notes.txt" % saved_count


func _has_draft() -> bool:
	return shot.button_pressed or verdict.selected != 0 or not note.text.strip_edges().is_empty()


func _toggle() -> void:
	if panel.visible:
		if _has_draft():
			_save()
			if _has_draft():
				return
		snapshot = null
		panel.hide()
		paused = false
		Input.mouse_mode = saved_mode
		pc.sync_mouse_capture()
	else:
		snapshot = root.get_texture().get_image()
		_release_inputs()
		saved_mode = Input.mouse_mode
		paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		now.text = _context() + ("   /   Air" if vacant else "")
		contacts.text = _contacts()
		empty_lane.button_pressed = vacant
		feedback.text = "Saved notes stay in scratch/combat-playtest/Combat-notes.txt"
		_select(trial)
		if held in WEAPONS:
			loadout.select(WEAPONS.find(held))
		drive.button_pressed = pc.k1j_enabled
		panel.show()
		note.grab_focus()


func _apply() -> void:
	var i := trial_menu.selected
	var id: String = TRIALS[i][1] if loadout.disabled else WEAPONS[loadout.selected]
	_change(i, id, drive.button_pressed, empty_lane.visible and empty_lane.button_pressed)


func _change(i: int, id: String, modern: bool, air := false, keep_first = null) -> void:
	if panel.visible:
		_toggle()
		if panel.visible:
			return
	_start(i, id, modern, air, keep_first)


func _controls(event: InputEventKey) -> bool:
	if busy or state.is_paused:
		return false
	if event.keycode == KEY_HOME:
		_toggle()
		return true
	if panel.visible:
		if event.ctrl_pressed and event.keycode == KEY_ENTER:
			_save()
			return true
		return false
	if event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		var i := wrapi(trial + (1 if event.keycode == KEY_PAGEDOWN else -1), 0, TRIALS.size())
		_change(i, TRIALS[i][1], pc.k1j_enabled)
	elif event.keycode in [KEY_END, KEY_F7]:
		var use_first: bool = pc.is_first_person
		_change(trial, held, pc.k1j_enabled != (event.keycode == KEY_F7), vacant, use_first)
	elif event.keycode == KEY_F8 and _kind(trial) == "bench":
		_stock((stock_mode + 1) % 3)
		hud.close_drawer()
		hud.open_weapon_bench_drawer(bench)
	elif event.keycode == KEY_F8 and _kind(trial) in ["back", "front"] and is_instance_valid(foe) and is_instance_valid(foe._physical_body):
		_k1d_hit(foe, Vector3.BACK if _kind(trial) == "front" else Vector3.FORWARD)
	else:
		return false
	return true

func _stock(mode: int) -> void:
	stock_mode = mode
	var f: Dictionary = state.factions[0]
	f.tech_tier = 1 if mode == 1 else 3
	for key in ["wood", "stone", "hide", "flint", "bone", "obsidian"]:
		f.resources[key] = 0.0 if mode == 2 else 500.0


func _start(i: int, id: String, modern: bool, air := false, keep_first = null) -> void:
	busy = true
	legend.text = "Preparing " + TRIALS[i][0]
	hud.close_drawer()
	_release_inputs()
	if is_instance_valid(foe):
		_free_k1c_units([foe])
	foe = null
	var hollow: Node = state.opening_cavern()
	var jaw: Node = state.world_node.cave_expedition
	if jaw.is_active():
		jaw.exit(leader, pc)
	if hollow.is_active():
		hollow.emerge(leader, pc)
	await _steps(3)
	trial = i
	held = id
	pc.k1j_enabled = modern
	vacant = air
	var kind := _kind(i)
	var gap := 0.69
	if kind == "range":
		gap = 5.0
	elif id != "UNARMED":
		gap = _thrust_gap(WeaponGeometry.spec_for(id)) if kind == "thrust" else _haft_gap(id)
	_reset_lane(id, kind in ["fps", "range"], 8.0 if vacant else gap)
	if combat.solid != null:
		combat.solid.k1j = modern
	pc.camera.current = true
	if kind == "wall":
		hollow._enter(leader, pc)
		await _steps(8)
		var spot := Vector2(-1.6, 58)
		_reset_lane(id, true, 4.0, "NONE", 1, 90.0, Hollow.ORIGIN + Vector3(spot.x, Hollow.floor_y(spot), spot.y))
		Harness.place_unit(state, target, site + Vector3(16, 0, 0))
	elif kind in ["mouth", "shrine"]:
		Harness.place_unit(state, target, site + Vector3(16, 0, 0))
		jaw._teleport(leader, jaw.safe_exterior_arrival(), pc)
		if kind == "shrine":
			jaw._enter(leader, pc, jaw._pilot_cave())
			jaw._teleport(leader, jaw.INTERIOR_ORIGIN + Vector3(18.9, 0.04, -54.8), pc)
			pc.cam_yaw = -90.0
	elif kind == "bench":
		var station: Vector3 = state.ground_for_overhaul(site + Vector3(-7, 0, 0))
		_reset_lane(id, false, 2.5, "NONE", 1, 0.0, station)
		var fc: Node = state.faction_controllers[0]
		if not is_instance_valid(bench):
			bench = fc.spawn_building("WEAPON_BENCH", station + Vector3(-2, 0, 0), 0.0, true)
		_stock(0)
		hud.open_weapon_bench_drawer(bench)
	elif kind in ["grab", "duel", "front", "back", "down", "HIDE_HOOD", "BONE_HELM", "OBSIDIAN_HELM"]:
		Harness.place_unit(state, target, site + Vector3(16, 0, 0))
		var dist := 2.0 if kind in ["front", "back"] else (3.0 if kind == "duel" else gap)
		foe = _spawn_k1c_warrior(Vector3.FORWARD * dist, 1, "WAR_CLUB" if kind in ["front", "back", "duel"] else "UNARMED", "WOOD_SHIELD" if kind == "duel" else "NONE", 3, true)
		foe.rotation.y = PI
		if kind in ["HIDE_HOOD", "BONE_HELM", "OBSIDIAN_HELM"]:
			foe.equip_loadout("UNARMED", "NONE", {"equipped_head_id": kind})
		if kind == "down":
			foe.hp = 10.0
		if kind != "duel":
			foe.move_speed = 0.0
			foe._attack_cd = 3600.0
			foe._tactical_think_cd = 3600.0
			foe._scan_enemy = leader
		state.physical_tiers.promote_now(state, foe)
	if keep_first != null:
		pc.set_first_person(keep_first)
	await _steps(6)
	hud._update_squad_bar()
	hud._update_tutorial_and_banners()
	busy = false
	_status()
	print("TOUR READY ", trial + 1, " ", _context())


func _test() -> void:
	pc.follow_window_focus = false
	await _steps(20)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(26)
	for j in 2:
		_mouse_move(-12, -60)
		await _steps(1)
	await _steps(24)
	_check(combat.solid != null and combat.solid.k1j and combat.solid.hit_count > 0, "Live K1j jab")
	_release_inputs()
	_key(KEY_HOME, true)
	_key(KEY_HOME, false)
	_check(panel.visible and paused, "Home pauses for notes")
	if not panel.visible:
		quit(1)
		return
	await _photo_tour("notes")
	note.text = "Isolated test entry"
	shot.button_pressed = true
	await _bench_click(save_button)
	_check(saved_count == 1 and FileAccess.file_exists(NOTES + "checks/test-" + session + "-001.png"), "Save button and screenshot")
	note.text = "Test shortcut"
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_ENTER
	shortcut.ctrl_pressed = true
	shortcut.pressed = true
	root.push_input(shortcut, true)
	_check(saved_count == 2 and FileAccess.get_file_as_string(path).ends_with("Test shortcut\n\n"), "Ctrl Enter appends notes")
	_toggle()
	_key(KEY_PAGEDOWN, true)
	_key(KEY_PAGEDOWN, false)
	await _steps(16)
	_check(trial == 1 and not busy, "Next trial")
	for i in TRIALS.size():
		await _start(i, TRIALS[i][1], true)
		var expected := Data.resolve_weapon_def(held, leader.role, leader.warrior_class, true, false)
		_check(hud._leader_weapon_label.text == str(expected.get("name", "Unarmed")), "HUD " + held)
		_check(leader.get_equipped_weapon_id() == held and pc.k1j_enabled, "Equipment " + TRIALS[i][0])
		var kind := _kind(i)
		if kind == "wall":
			_check(state.opening_cavern().is_active() and pc.is_first_person, "Hollow")
		if kind == "bench":
			_check(_bench_control("family:Spears") != null, "Bench")
			for mode in [1, 2, 0]:
				_key(KEY_F8, true)
				_key(KEY_F8, false)
				await _steps(6)
				_check(stock_mode == mode and _bench_control("family:Spears") != null, "Bench stock %d" % mode)
		if kind == "mouth":
			await _steps(40)
			_check(state.world_node.cave_expedition.can_enter(leader, pc), "Cave entrance in reach")
		if kind == "shrine":
			_check(state.world_node.cave_expedition.is_active(), "Shrine")
		if kind in ["front", "back"]:
			await _steps(26)
			_key(KEY_F8, true)
			_key(KEY_F8, false)
			await _steps(66)
			_check(foe.knocked_down and foe._physical_body.recovery != null, "Active recovery " + kind)
			await _steps(120)
			_check(not foe.knocked_down, "Recovered " + kind)
		if kind in ["wall", "bench", "shrine", "fps", "back", "OBSIDIAN_HELM"]:
			await _photo_tour(kind)
	await _start(0, "UNARMED", true)
	_toggle()
	_select(3)
	drive.button_pressed = false
	empty_lane.button_pressed = true
	await _bench_click(start_button)
	if panel.visible:
		_check(false, "Start trial button")
		_toggle()
	await _steps(24)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(10)
	_check(vacant and held == "DINO_TOOTH_SPEAR" and not pc.k1j_enabled and not combat.solid.k1j, "Comparison")
	_release_inputs()
	_key(KEY_END, true)
	_key(KEY_END, false)
	await _steps(18)
	_check(not busy and vacant and target.global_position.distance_to(leader.global_position) > 6.0, "Reset free swing")
	await _start(0, "UNARMED", true)
	_check(pc.k1j_enabled, "Restore drive")
	_key(KEY_Z, true)
	_key(KEY_Z, false)
	await _steps(8)
	_key(KEY_F7, true)
	_key(KEY_F7, false)
	await _steps(20)
	_check(pc.is_first_person and not pc.k1j_enabled, "F7 compares the same view")
	_toggle()
	note.text = "Autosave on resume"
	_toggle()
	_check(saved_count == 3 and not paused and FileAccess.get_file_as_string(path).ends_with("Autosave on resume\n\n"), "Resume saves pending text")
	print("COMBAT TOUR VERIFICATION ", "PASSED" if failures == 0 else "FAILED", " (", checks, " checks)")
	quit(0 if failures == 0 else 1)


func _photo_tour(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			root.get_texture().get_image().save_png(arg.trim_prefix("--out-dir=").path_join(label + ".png"))
