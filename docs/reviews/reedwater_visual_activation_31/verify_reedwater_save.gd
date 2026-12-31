extends "res://docs/reviews/wildlife_motion_rollout/qa/inspect.gd"

const ID := "reedwater_shore/oryctodromeus"
const FIXTURE_HP := 17.25
const PATHS := {
	"reedwater_shore/oryctodromeus":"res://assets/models/review_or8/reedwater/oryctodromeus.glb",
	"reedwater_shore/anzu":"res://assets/models/review_or8/reedwater/anzu.glb",
	"reedwater_shore/parasaurolophus_reedbank":"res://assets/models/review_or8/reedwater/parasaurolophus_reedbank.glb",
	"reedwater_shore/scelidosaurus":"res://assets/models/review_or8/reedwater/scelidosaurus.glb",
	"reedwater_shore/giant_beaver":"res://assets/models/review_or8/reedwater/giant_beaver.glb",
	"reedwater_shore/stupendemys":"res://assets/models/review_or8/reedwater/stupendemys.glb",
}
const QUALIFIED_REEDWATER := [
	"reedwater_shore/oryctodromeus",
	"reedwater_shore/anzu",
	"reedwater_shore/parasaurolophus_reedbank",
	"reedwater_shore/scelidosaurus",
	"reedwater_shore/giant_beaver",
	"reedwater_shore/stupendemys",
]

func expected_path(key: String) -> String:
	var args := OS.get_cmdline_user_args()
	if "--legacy-regional-visual-art" in args or ("--regional-visual-art-pilot" not in args and key not in QUALIFIED_REEDWATER):
		return Catalog.glb_path_for(key)
	return PATHS[key]

func _run() -> void:
	var save := "user://christ_fallow_save.json"
	if not Harness.isolated_user_data() or FileAccess.file_exists(save):
		quit(1)
		return
	var source := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="): source = arg.trim_prefix("--source-save=")
		if arg.begins_with("--out-dir="): out_dir = arg.trim_prefix("--out-dir=")
	var ids: Array = PATHS.keys() if "--visual-multi-save" in OS.get_cmdline_user_args() else [ID]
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
		var i := 0
		for key: String in ids:
			var at: Vector3 = nav.ground(station + Vector3.RIGHT * (i * 4.0))
			i += 1
			var animal = spawn(key, at)
			await _frames(18)
			# Explicit save identity fixture only; combat tested independently.
			animal.hp = FIXTURE_HP
			_check(animal._animal_pivot != null and animal._animal_pivot.get_child(0).scene_file_path == expected_path(key), key + " new campaign fixture uses expected model")
		_check(game.save_game(), "Write disposable campaign fixture")
	else:
		if _button(title,"Continue") == null: _click(title,"Start")
		await _frames(4)
		if not _check(_click(title,"Continue"),"Title Continue") or not await _wait_for_campaign():
			quit(1)
			return
		await _frames(30)
		for key: String in ids:
			var matches := []
			for animal in game.wildlife_container.get_children():
				if animal.regional_species == key and is_equal_approx(animal.hp, FIXTURE_HP):
					matches.append(animal)
			if _check(matches.size() == 1, key + " exact saved species and HP restored once"):
				var animal = matches[0]
				_check(animal._animal_pivot != null and animal._animal_pivot.get_child(0).scene_file_path == expected_path(key), key + " cold Continue materializes expected model")
				_check(animal.animal_type == Catalog.get_entry(key).base_type, key + " original animal type retained")
				_check(not animal.is_dead, key + " fixture remains alive")
	print("VISUAL SAVE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
