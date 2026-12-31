extends "res://docs/reviews/wildlife_motion_rollout/qa/inspect.gd"

const ID := "awakening_valley/glyptotherium"
const NEW := "res://assets/models/review_or8/eden/glyptotherium.glb"
const OLD := "res://assets/models/wildlife/regional/awakening_valley/glyptotherium.glb"
const FIXTURE_HP := 17.25

func _run() -> void:
	var save := "user://christ_fallow_save.json"
	if not Harness.isolated_user_data() or FileAccess.file_exists(save):
		quit(1)
		return
	var source := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="): source = arg.trim_prefix("--source-save=")
		if arg.begins_with("--out-dir="): out_dir = arg.trim_prefix("--out-dir=")
	var expected := OLD if "--legacy-regional-visual-art" in OS.get_cmdline_user_args() else NEW
	game = root.get_node("GameState")
	prefs = root.get_node("Preferences")
	Spawns = load("res://scripts/systems/world_spawners.gd")
	game._placement_seed_rng.seed = 3719
	seed(3719)
	if not source.is_empty():
		if not _check(DirAccess.copy_absolute(source, ProjectSettings.globalize_path(save)) == OK, "Copy isolated fixture save"):
			quit(1)
			return
	title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if source.is_empty():
		if not await _new_game("Awaken in the Valley"):
			quit(1)
			return
		nav = game.get_overhaul_navigation()
		hero = game.get_faction_leader(0)
		station = _open_ground(hero.global_position)
		var animal = spawn(ID, station)
		await _frames(18)
		# Explicit save identity fixture only; combat tested independently.
		animal.hp = FIXTURE_HP
		_check(animal._animal_pivot != null and animal._animal_pivot.get_child(0).scene_file_path == expected, "New campaign fixture uses expected model")
		_check(game.save_game(), "Write disposable campaign fixture")
	else:
		if _button(title,"Continue") == null: _click(title,"Start")
		await _frames(4)
		if not _check(_click(title,"Continue"),"Title Continue") or not await _wait_for_campaign():
			quit(1)
			return
		await _frames(30)
		var matches := []
		for animal in game.wildlife_container.get_children():
			if animal.regional_species == ID and is_equal_approx(animal.hp, FIXTURE_HP):
				matches.append(animal)
		if _check(matches.size() == 1, "Exact saved species and HP restored once"):
			var animal = matches[0]
			_check(animal._animal_pivot != null and animal._animal_pivot.get_child(0).scene_file_path == expected, "Cold Continue materializes expected model")
			_check(animal.animal_type == Catalog.get_entry(ID).base_type, "Original animal type retained")
			_check(not animal.is_dead, "Fixture remains alive")
	print("VISUAL SAVE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
