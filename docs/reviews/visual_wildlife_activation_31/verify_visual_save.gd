extends "res://docs/reviews/wildlife_motion_rollout/qa/inspect.gd"

const ID := "awakening_valley/glyptotherium"
const NEW := "res://assets/models/review_or8/eden/glyptotherium.glb"
const OLD := "res://assets/models/wildlife/regional/awakening_valley/glyptotherium.glb"
const FIXTURE_HP := 17.25
const PATHS := {
	"embercrest_badlands/camelops":"res://assets/models/geometry62/embercrest_badlands/camelops.glb",
	"embercrest_badlands/oviraptor":"res://assets/models/geometry62/embercrest_badlands/oviraptor.glb",
	"embercrest_badlands/collared_peccary":"res://assets/models/geometry62/embercrest_badlands/collared_peccary.glb",
	"siltfen_marsh/corythosaurus":"res://assets/models/geometry62/siltfen_marsh/corythosaurus.glb",
	"siltfen_marsh/ouranosaurus":"res://assets/models/geometry62/siltfen_marsh/ouranosaurus.glb",
	"embercrest_badlands/protoceratops":"res://assets/models/geometry62/embercrest_badlands/protoceratops.glb",
	"embercrest_badlands/doedicurus":"res://assets/models/geometry62/embercrest_badlands/doedicurus.glb",
	"embercrest_badlands/uintatherium":"res://assets/models/geometry62/embercrest_badlands/uintatherium.glb",
	"siltfen_marsh/moeritherium":"res://assets/models/geometry62/siltfen_marsh/moeritherium.glb",
	"siltfen_marsh/diprotodon":"res://assets/models/geometry62/siltfen_marsh/diprotodon.glb",
	"siltfen_marsh/nigersaurus":"res://assets/models/geometry62/siltfen_marsh/nigersaurus.glb",
	"crown_peaks/siberian_ibex":"res://assets/models/geometry62/crown_peaks/siberian_ibex.glb",
	"crown_peaks/himalayan_tahr":"res://assets/models/geometry62/crown_peaks/himalayan_tahr.glb",
	"crown_peaks/leaellynasaura":"res://assets/models/geometry62/crown_peaks/leaellynasaura.glb",
	"awakening_valley/elk_wapiti":"res://assets/models/wildlife/review30/elk_wapiti.scn",
	"awakening_valley/western_horse":"res://assets/models/wildlife/review30/western_horse.scn",
	"crown_peaks/scolosaurus":"res://assets/models/geometry62/crown_peaks/scolosaurus.glb",
	"crown_peaks/pachyrhinosaurus":"res://assets/models/geometry62/crown_peaks/pachyrhinosaurus.glb",
	"crown_peaks/woolly_rhinoceros":"res://assets/models/geometry62/crown_peaks/woolly_rhinoceros.glb",
	"awakening_valley/stockoceros":"res://assets/models/wildlife/review30/stockoceros.scn",
	"awakening_valley/orodromeus":"res://assets/models/wildlife/review30/orodromeus.scn",
	"awakening_valley/hypsilophodon":"res://assets/models/wildlife/review30/hypsilophodon.scn",
	"awakening_valley/dryosaurus":"res://assets/models/wildlife/review30/dryosaurus.scn",
	"awakening_valley/maiasaura":"res://assets/models/review_or8/eden/maiasaura.glb",
	"awakening_valley/glyptotherium":"res://assets/models/review_or8/eden/glyptotherium.glb",
	"awakening_valley/jefferson_ground_sloth":"res://assets/models/review_or8/eden/jefferson_ground_sloth.glb",
	"awakening_valley/struthiomimus":"res://assets/models/review_or8/eden/struthiomimus.glb",
	"embercrest_badlands/pronghorn":"res://assets/models/geometry62/embercrest_badlands/pronghorn.glb",
	"siltfen_marsh/capybara":"res://assets/models/geometry62/siltfen_marsh/capybara.glb",
}

func expected_path(key: String) -> String:
	return Catalog.glb_path_for(key) if "--legacy-regional-visual-art" in OS.get_cmdline_user_args() else PATHS[key]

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
			var at: Vector3 = nav.ground(station + Vector3.RIGHT * ((i % 5) * 4.0) + Vector3.FORWARD * (floori(i / 5.0) * 4.0))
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
