extends "res://docs/reviews/wildlife_motion_rollout/qa/live_combat.gd"
const Art = preload("res://scripts/core/regional_visual_art.gd")
const EDEN_NEXT := ["awakening_valley/stockoceros","awakening_valley/dryosaurus","awakening_valley/hypsilophodon","awakening_valley/orodromeus","awakening_valley/psittacosaurus"]
const PEAKS_NEXT := ["crown_peaks/siberian_ibex", "crown_peaks/himalayan_tahr", "crown_peaks/leaellynasaura", "crown_peaks/woolly_rhinoceros", "crown_peaks/pachyrhinosaurus", "crown_peaks/scolosaurus"]
const NEW_DEFAULTS := [
	"awakening_valley/elk_wapiti",
	"awakening_valley/western_horse",
	"crown_peaks/scolosaurus",
	"crown_peaks/pachyrhinosaurus",
	"crown_peaks/woolly_rhinoceros",
]
const MARSH_BADLANDS_NEXT := [
	"embercrest_badlands/camelops",
	"embercrest_badlands/oviraptor",
	"embercrest_badlands/collared_peccary",
	"embercrest_badlands/protoceratops",
	"embercrest_badlands/doedicurus",
	"embercrest_badlands/uintatherium",
	"siltfen_marsh/corythosaurus",
	"siltfen_marsh/ouranosaurus",
	"siltfen_marsh/moeritherium",
	"siltfen_marsh/diprotodon",
	"siltfen_marsh/nigersaurus",
]
const MARSH_BADLANDS_CLEARED := [
	"embercrest_badlands/protoceratops",
	"embercrest_badlands/doedicurus",
	"embercrest_badlands/uintatherium",
	"siltfen_marsh/moeritherium",
	"siltfen_marsh/diprotodon",
	"siltfen_marsh/nigersaurus",
]
const PEAKS_GROUND_REMAINING := [
	"crown_peaks/harrington_goat",
	"crown_peaks/broad_fronted_moose",
	"crown_peaks/bootherium",
	"crown_peaks/edmontosaurus",
	"crown_peaks/snow_leopard",
	"crown_peaks/cave_lion",
	"crown_peaks/wolverine",
	"crown_peaks/cryolophosaurus",
	"crown_peaks/nanuqsaurus",
	"crown_peaks/giant_pika",
	"crown_peaks/himalayan_marmot",
]
const EXPECTED_DEFAULTS := [
	"embercrest_badlands/camelops",
	"embercrest_badlands/oviraptor",
	"embercrest_badlands/collared_peccary",
	"siltfen_marsh/corythosaurus",
	"siltfen_marsh/ouranosaurus",
	"embercrest_badlands/protoceratops",
	"embercrest_badlands/doedicurus",
	"embercrest_badlands/uintatherium",
	"siltfen_marsh/moeritherium",
	"siltfen_marsh/diprotodon",
	"siltfen_marsh/nigersaurus",
	"crown_peaks/siberian_ibex",
	"crown_peaks/himalayan_tahr",
	"crown_peaks/leaellynasaura",
	"awakening_valley/elk_wapiti",
	"awakening_valley/western_horse",
	"crown_peaks/scolosaurus",
	"crown_peaks/pachyrhinosaurus",
	"crown_peaks/woolly_rhinoceros",
	"awakening_valley/stockoceros",
	"awakening_valley/orodromeus",
	"awakening_valley/hypsilophodon",
	"awakening_valley/dryosaurus",
	"awakening_valley/glyptotherium",
	"awakening_valley/maiasaura",
	"awakening_valley/jefferson_ground_sloth",
	"awakening_valley/struthiomimus",
	"embercrest_badlands/pronghorn",
	"siltfen_marsh/capybara",
]

func _run() -> void:
	if not Harness.isolated_user_data() or FileAccess.file_exists("user://christ_fallow_save.json"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="): out_dir=arg.trim_prefix("--out-dir=")
	Spawns=load("res://scripts/systems/world_spawners.gd")
	Shot=load("res://scripts/entities/projectile_3d.gd")
	Sweep=load("res://scripts/entities/player_combat_sweep.gd")
	game=root.get_node("GameState")
	prefs=root.get_node("Preferences")
	game._placement_seed_rng.seed=3719
	seed(3719)
	title=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if not await _new_game("Awaken in the Valley"):
		quit(1)
		return
	nav=game.get_overhaul_navigation()
	hero=game.get_faction_leader(0)
	station=_open_ground(hero.global_position)
	profiles={
		"crown_peaks/harrington_goat":{"body_height_ref":1.367},
		"crown_peaks/broad_fronted_moose":{"body_height_ref":2.566},
		"crown_peaks/bootherium":{"body_height_ref":1.902},
		"crown_peaks/edmontosaurus":{"body_height_ref":1.973},
		"crown_peaks/snow_leopard":{"body_height_ref":1.0},
		"crown_peaks/cave_lion":{"body_height_ref":1.444},
		"crown_peaks/wolverine":{"body_height_ref":0.65},
		"crown_peaks/cryolophosaurus":{"body_height_ref":1.866},
		"crown_peaks/nanuqsaurus":{"body_height_ref":2.1},
		"crown_peaks/giant_pika":{"body_height_ref":0.33},
		"crown_peaks/himalayan_marmot":{"body_height_ref":0.405},
		"embercrest_badlands/camelops":{"body_height_ref":2.22},
		"embercrest_badlands/oviraptor":{"body_height_ref":1.26},
		"embercrest_badlands/collared_peccary":{"body_height_ref":0.81},
		"embercrest_badlands/protoceratops":{"body_height_ref":1.04},
		"embercrest_badlands/doedicurus":{"body_height_ref":1.7},
		"embercrest_badlands/uintatherium":{"body_height_ref":1.93},
		"siltfen_marsh/corythosaurus":{"body_height_ref":2.08},
		"siltfen_marsh/ouranosaurus":{"body_height_ref":2.32},
		"siltfen_marsh/moeritherium":{"body_height_ref":1.08},
		"siltfen_marsh/diprotodon":{"body_height_ref":1.89},
		"siltfen_marsh/nigersaurus":{"body_height_ref":1.82},
		"embercrest_badlands/pronghorn":{"body_height_ref":1.3},
		"siltfen_marsh/capybara":{"body_height_ref":0.9},
		"awakening_valley/struthiomimus":{"body_height_ref":1.8},
		"awakening_valley/glyptotherium":{"body_height_ref":1.3},
		"awakening_valley/maiasaura":{"body_height_ref":3.0},
		"awakening_valley/jefferson_ground_sloth":{"body_height_ref":2.3},
		"awakening_valley/stockoceros":{"body_height_ref":1.2},
		"awakening_valley/dryosaurus":{"body_height_ref":1.3},
		"awakening_valley/hypsilophodon":{"body_height_ref":1.0},
		"awakening_valley/orodromeus":{"body_height_ref":0.9},
		"awakening_valley/psittacosaurus":{"body_height_ref":1.2},
		"awakening_valley/elk_wapiti":{"body_height_ref":2.0},
		"awakening_valley/western_horse":{"body_height_ref":1.7},
		"crown_peaks/siberian_ibex":{"body_height_ref":1.5},
		"crown_peaks/himalayan_tahr":{"body_height_ref":1.4},
		"crown_peaks/leaellynasaura":{"body_height_ref":1.1},
		"crown_peaks/woolly_rhinoceros":{"body_height_ref":2.2},
		"crown_peaks/pachyrhinosaurus":{"body_height_ref":2.5},
		"crown_peaks/scolosaurus":{"body_height_ref":1.7},
	}
	cam=Camera3D.new()
	game.world_node.add_child(cam)
	cam.make_current()
	game.hud_controller.hide()
	var args := OS.get_cmdline_user_args()
	for key: String in Art.PILOT:
		if "--visual-eden" in OS.get_cmdline_user_args() and not key.begins_with("awakening_valley/"):
			continue
		if "--visual-glyptotherium" in args and key != "awakening_valley/glyptotherium":
			continue
		if "--visual-new-defaults" in args and key not in NEW_DEFAULTS:
			continue
		if "--visual-marsh-badlands-cleared" in args and key not in MARSH_BADLANDS_CLEARED:
			continue
		if "--visual-marsh-badlands" in args and key not in MARSH_BADLANDS_NEXT:
			continue
		if "--visual-peaks-ground" in args and key not in PEAKS_GROUND_REMAINING:
			continue
		if "--visual-peaks-next" in args and key not in PEAKS_NEXT:
			continue
		if "--visual-eden-timing" in args and key not in ["awakening_valley/elk_wapiti","awakening_valley/western_horse"]:
			continue
		if "--visual-psitta" in args and key != "awakening_valley/psittacosaurus":
			continue
		if "--visual-eden-next" in args and key not in EDEN_NEXT:
			continue
		if "--visual-qualified" in args and key not in EXPECTED_DEFAULTS:
			continue
		if "--visual-maiasaura" in args and key != "awakening_valley/maiasaura":
			continue
		# Independent expected default, not derived from the selector.
		var enabled: bool = Art.LEGACY not in args and (Art.ENABLE in args or key in EXPECTED_DEFAULTS)
		await visual_trial(key, enabled)
	print("VISUAL ART checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func visual_trial(key: String, enabled: bool) -> void:
	var a=spawn(key,station)
	_place(hero,nav.ground(station+Vector3.BACK*45.0))
	await _frames(18)
	var path: String=a._animal_pivot.get_child(0).scene_file_path
	_check(path==(Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key+" actual visual route")
	_check(a._contact==null,key+" no contact overlay")
	for name in a._bite_player.get_animation_list():
		_check(not str(name).begins_with("BS_"),key+" no visual-study dispatch "+str(name))
	var expected: Node3D = load(Catalog.glb_path_for(key)).instantiate()
	var ep:=expected.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_check(a._bite_player.get_animation_list()==ep.get_animation_list(),key+" exact source clip names")
	for name in ep.get_animation_list():
		if a._bite_player.has_animation(name):
			_check(is_equal_approx(a._bite_player.get_animation(name).length,ep.get_animation(name).length),key+" clip duration "+str(name))
	expected.free()
	eye(a,profiles[key].body_height_ref)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out_dir.path_join(key.get_file()+"-actual.jpg"),0.94)
	a.queue_free()
	await _frames(3)
	for pose in ["idle","walk","stop"]:
		for part in DAMAGE:
			await fire(key,pose,part)
	for part in ["Head","Body","Legs_FL","Legs_HR","Miss"]:
		await melee(key,part)
	await attacks(key)

func sample(a,key: String,stage: String,i: int) -> bool:
	# Contact overlay not in scope; attack timing/HP remains logged by inherited test.
	return false
